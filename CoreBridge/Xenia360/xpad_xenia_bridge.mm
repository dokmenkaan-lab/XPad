#import <Foundation/Foundation.h>
#import <Metal/Metal.h>
#import <QuartzCore/QuartzCore.h>
#import <UIKit/UIKit.h>

#include "xpad_xenia_bridge.h"

#include <atomic>
#include <chrono>
#include <cstring>
#include <filesystem>
#include <memory>
#include <mutex>
#include <string>
#include <thread>
#include <vector>

#include "xenia/apu/nop/nop_audio_system.h"
#include "xenia/apu/phase/phase_audio_system.h"
#include "xenia/apu/sdl/sdl_audio_system.h"
#include "xenia/base/cvar.h"
#include "xenia/base/logging.h"
#include "xenia/cpu/backend/jit_memory_ios.h"
#include "xenia/emulator.h"
#include "xenia/gpu/gpu_flags.h"
#include "xenia/gpu/graphics_system.h"
#include "xenia/gpu/metal/metal_graphics_system.h"
#include "xenia/hid/input.h"
#include "xenia/hid/input_driver.h"
#include "xenia/hid/nop/nop_hid.h"
#include "xenia/hid/sdl/sdl_hid.h"
#include "xenia/ui/ios/game/surface_ios.h"
#include "xenia/ui/presenter.h"
#include "xenia/ui/surface.h"
#include "xenia/ui/window.h"
#include "xenia/ui/windowed_app_context.h"
#include "xenia/xbox.h"

DECLARE_string(gpu);
DECLARE_string(apu);
DECLARE_string(cpu);
DECLARE_bool(metal_presenter_use_metalfx);

namespace {

using xe::X_RESULT;
using xe::X_STATUS;

std::mutex g_bridge_mutex;
std::mutex g_touch_mutex;
xpad_xenia_touch_state_t g_touch_state{};
std::atomic<uint32_t> g_touch_packet_number{1};
std::atomic<bool> g_running{false};
std::atomic<bool> g_paused{false};
std::atomic<bool> g_jit_active{false};
std::atomic<float> g_fps{0.0f};
std::atomic<float> g_frame_time_ms{0.0f};
std::atomic<uint32_t> g_shaders_compiled{0};
std::atomic<uint32_t> g_title_id{0};
std::string g_status = "Idle";
xpad_xenia_config_t g_active_config{};
std::string g_storage_root;
std::string g_content_root;
std::string g_cache_root;
UIView* g_host_view = nil;

void SetStatus(const std::string& msg) {
  std::lock_guard<std::mutex> lock(g_bridge_mutex);
  g_status = msg;
}

class XPadAppContext final : public xe::ui::WindowedAppContext {
 public:
  void NotifyUILoopOfPendingFunctions() override {
    dispatch_async(dispatch_get_main_queue(), ^{
      this->ExecutePendingFunctionsFromUIThread();
    });
  }

  void PlatformQuitFromUIThread() override {
    // Hosted inside SwiftUI; never terminate the host process.
  }
};

class XPadXeniaWindow final : public xe::ui::Window {
 public:
  XPadXeniaWindow(xe::ui::WindowedAppContext& ctx, UIView* view)
      : xe::ui::Window(ctx, "XPad Xbox 360", 1280, 720), view_(view) {}

  ~XPadXeniaWindow() override {
    active_surface_ = nullptr;
    EnterDestructor();
  }

  void SetView(UIView* view) {
    view_ = view;
    if (!view_) {
      active_surface_ = nullptr;
    }
  }

  void NotifyResize(uint32_t width, uint32_t height, double scale) {
    last_width_ = width;
    last_height_ = height;
    last_scale_ = scale > 0.0 ? scale : 1.0;
    if (HasSurface() && active_surface_) {
      active_surface_->ConfigureMetalLayer(width, height, last_scale_);
    }
    WindowDestructionReceiver destruction_receiver(this);
    OnActualSizeUpdate(width, height, destruction_receiver);
  }

  void TriggerPaint() {
    OnPaint();
  }

 protected:
  bool OpenImpl() override {
    if (!view_) {
      return false;
    }
    CGRect bounds = view_.bounds;
    CGFloat scale = view_.contentScaleFactor > 0.0 ? view_.contentScaleFactor : 1.0;
    if (!CGRectIsEmpty(bounds)) {
      last_width_ = std::max<uint32_t>(1, static_cast<uint32_t>(bounds.size.width * scale));
      last_height_ = std::max<uint32_t>(1, static_cast<uint32_t>(bounds.size.height * scale));
      last_scale_ = static_cast<double>(scale);
    }
    {
      WindowDestructionReceiver destruction_receiver(this);
      OnActualSizeUpdate(last_width_, last_height_, destruction_receiver);
      if (destruction_receiver.IsWindowDestroyed()) {
        return true;
      }
    }
    {
      WindowDestructionReceiver destruction_receiver(this);
      OnFocusUpdate(true, destruction_receiver);
    }
    return true;
  }

  void RequestCloseImpl() override {}
  uint32_t GetLatestDpiImpl() const override {
    return static_cast<uint32_t>(std::max(1.0, last_scale_) * 96.0);
  }
  void ApplyNewFullscreen() override {}
  void ApplyNewTitle() override {}
  void LoadAndApplyIcon(const void*, size_t, bool) override {}

  std::unique_ptr<xe::ui::Surface> CreateSurfaceImpl(
      xe::ui::Surface::TypeFlags) override {
    if (!view_) {
      active_surface_ = nullptr;
      return nullptr;
    }
    auto surf = std::make_unique<xe::ui::iOSUIViewSurface>(view_);
    if (last_width_ > 0 && last_height_ > 0) {
      surf->ConfigureMetalLayer(last_width_, last_height_, last_scale_);
    }
    active_surface_ = surf.get();
    return surf;
  }

  void RequestPaintImpl() override;

 private:
  UIView* view_ = nil;
  xe::ui::iOSUIViewSurface* active_surface_ = nullptr;
  uint32_t last_width_ = 1280;
  uint32_t last_height_ = 720;
  double last_scale_ = 1.0;
};

class XPadTouchInputDriver final : public xe::hid::InputDriver {
 public:
  explicit XPadTouchInputDriver(xe::ui::Window* window, size_t z_order)
      : xe::hid::InputDriver(window, z_order) {}

  X_STATUS Setup() override { return X_STATUS_SUCCESS; }

  xe::hid::InputType GetInputType() const override {
    return xe::hid::InputType::Controller;
  }

  std::vector<xe::hid::InputDeviceInfo> EnumerateDevices() override {
    xe::hid::InputDeviceInfo info;
    info.driver_slot = 0;
    info.stable_id = "xpad-virtual-touch-0";
    info.display_name = "XPad Virtual Controller";
    info.subtype = xe::hid::XINPUT_DEVSUBTYPE_GAMEPAD;
    info.preferred_slot = 0;
    info.auto_bind = true;
    return {info};
  }

  X_RESULT GetCapabilities(uint32_t user_index, uint32_t,
                           xe::hid::X_INPUT_CAPABILITIES* out_caps) override {
    if (user_index != 0 || !out_caps) {
      return X_ERROR_DEVICE_NOT_CONNECTED;
    }
    std::memset(out_caps, 0, sizeof(*out_caps));
    out_caps->type = xe::hid::XINPUT_DEVTYPE_GAMEPAD;
    out_caps->sub_type = xe::hid::XINPUT_DEVSUBTYPE_GAMEPAD;
    out_caps->flags = xe::hid::X_INPUT_CAPS_WIRELESS;
    out_caps->gamepad.buttons = uint16_t(0xFFFF);
    out_caps->gamepad.left_trigger = 0xFF;
    out_caps->gamepad.right_trigger = 0xFF;
    return X_ERROR_SUCCESS;
  }

  X_RESULT GetState(uint32_t user_index,
                    xe::hid::X_INPUT_STATE* out_state) override {
    if (user_index != 0 || !out_state) {
      return X_ERROR_DEVICE_NOT_CONNECTED;
    }
    xpad_xenia_touch_state_t snapshot;
    {
      std::lock_guard<std::mutex> lock(g_touch_mutex);
      snapshot = g_touch_state;
    }
    out_state->packet_number = g_touch_packet_number.load(std::memory_order_relaxed);
    out_state->gamepad.buttons = snapshot.buttons;
    out_state->gamepad.left_trigger = snapshot.left_trigger;
    out_state->gamepad.right_trigger = snapshot.right_trigger;
    out_state->gamepad.thumb_lx = snapshot.thumb_lx;
    out_state->gamepad.thumb_ly = snapshot.thumb_ly;
    out_state->gamepad.thumb_rx = snapshot.thumb_rx;
    out_state->gamepad.thumb_ry = snapshot.thumb_ry;
    return X_ERROR_SUCCESS;
  }

  X_RESULT SetState(uint32_t user_index, xe::hid::X_INPUT_VIBRATION*) override {
    return user_index == 0 ? X_ERROR_SUCCESS : X_ERROR_DEVICE_NOT_CONNECTED;
  }

  X_RESULT GetKeystroke(uint32_t user_index, uint32_t,
                        xe::hid::X_INPUT_KEYSTROKE*) override {
    return user_index == 0 ? X_ERROR_EMPTY : X_ERROR_DEVICE_NOT_CONNECTED;
  }
};

std::unique_ptr<XPadAppContext> g_app_context;
std::unique_ptr<XPadXeniaWindow> g_window;
std::unique_ptr<xe::Emulator> g_emulator;
std::thread g_emulator_thread;

void XPadXeniaWindow::RequestPaintImpl() {
  XPadXeniaWindow* expected = this;
  dispatch_async(dispatch_get_main_queue(), ^{
    if (g_window.get() == expected) {
      expected->TriggerPaint();
    }
  });
}

std::unique_ptr<xe::apu::AudioSystem> CreateAudioSystem(
    xe::cpu::Processor* processor) {
  if (g_active_config.mute_audio) {
    return std::make_unique<xe::apu::nop::NopAudioSystem>(processor);
  }
  if (g_active_config.prefer_phase_audio &&
      xe::apu::phase::PHASEAudioSystem::IsAvailable()) {
    return std::make_unique<xe::apu::phase::PHASEAudioSystem>(processor);
  }
  return std::make_unique<xe::apu::sdl::SDLAudioSystem>(processor);
}

std::unique_ptr<xe::gpu::GraphicsSystem> CreateGraphicsSystem() {
  return std::make_unique<xe::gpu::metal::MetalGraphicsSystem>();
}

std::vector<std::unique_ptr<xe::hid::InputDriver>> CreateInputDrivers(
    xe::ui::Window* window) {
  std::vector<std::unique_ptr<xe::hid::InputDriver>> drivers;
  auto touch_driver = std::make_unique<XPadTouchInputDriver>(window, 0);
  if (XSUCCEEDED(touch_driver->Setup())) {
    drivers.push_back(std::move(touch_driver));
  }
  auto sdl = xe::hid::sdl::Create(window, 1);
  if (sdl && XSUCCEEDED(sdl->Setup())) {
    drivers.push_back(std::move(sdl));
  }
  if (drivers.empty()) {
    drivers.push_back(xe::hid::nop::Create(window, 0));
  }
  return drivers;
}

}  // namespace

extern "C" {

bool xpad_xenia_init(const xpad_xenia_config_t* config) {
  if (!config) {
    return false;
  }
  std::lock_guard<std::mutex> lock(g_bridge_mutex);
  g_active_config = *config;
  g_storage_root = config->storage_root ? config->storage_root : "";
  g_content_root = config->content_root ? config->content_root : "";
  g_cache_root = config->cache_root ? config->cache_root : "";

  cvars::gpu = "metal";
  cvars::apu = config->mute_audio ? "nop" : (config->prefer_phase_audio ? "phase" : "sdl");
  cvars::metal_presenter_use_metalfx = (config->metalfx_mode > 0);
  xe::gpu::SetGuestDisplayRefreshCap(config->vsync);
  xe::gpu::SetFramerateLimit(
      config->target_fps > 0 ? static_cast<uint32_t>(config->target_fps) : 0);

  if (!g_app_context) {
    g_app_context = std::make_unique<XPadAppContext>();
  }
  g_status = "Initialized";
  return true;
}

bool xpad_xenia_attach_view(void* ui_view_ptr) {
  if (!ui_view_ptr) {
    return false;
  }
#if __has_feature(objc_arc)
  UIView* view = (__bridge UIView*)ui_view_ptr;
#else
  UIView* view = static_cast<UIView*>(ui_view_ptr);
#endif
  g_host_view = view;
  if (!g_app_context) {
    g_app_context = std::make_unique<XPadAppContext>();
  }
  if (!g_window) {
    g_window = std::make_unique<XPadXeniaWindow>(*g_app_context, view);
  } else {
    g_window->SetView(view);
  }
  return g_window->Open();
}

void xpad_xenia_resize(uint32_t width, uint32_t height, double scale) {
  if (g_window) {
    dispatch_async(dispatch_get_main_queue(), ^{
      if (g_window) {
        g_window->NotifyResize(width, height, scale);
      }
    });
  }
}

bool xpad_xenia_launch(const char* title_path) {
  if (!title_path || title_path[0] == '\0' || !g_window || !g_app_context) {
    SetStatus("Invalid launch parameters");
    return false;
  }
  if (g_running.load(std::memory_order_acquire)) {
    SetStatus("A title is already running");
    return false;
  }

  std::string path_str(title_path);
  bool use_interp = g_active_config.use_interpreter;
  g_jit_active.store(!use_interp, std::memory_order_release);
  g_running.store(true, std::memory_order_release);
  g_paused.store(false, std::memory_order_release);
  SetStatus("Setting up Xbox 360 emulator...");

  if (g_emulator_thread.joinable()) {
    g_emulator_thread.join();
  }

  g_emulator_thread = std::thread([path_str, use_interp]() {
    try {
      g_emulator = std::make_unique<xe::Emulator>(
          path_str,
          std::filesystem::path(g_storage_root),
          std::filesystem::path(g_content_root),
          std::filesystem::path(g_cache_root));

      X_STATUS setup_status = g_emulator->Setup(
          g_window.get(), nullptr, true, CreateAudioSystem,
          CreateGraphicsSystem, CreateInputDrivers, use_interp);
      if (XFAILED(setup_status)) {
        SetStatus("Xbox 360 Setup failed");
        g_running.store(false, std::memory_order_release);
        return;
      }

      g_emulator->MountStandardDrives();

      X_STATUS sub_status = g_emulator->SetupSubsystems();
      if (XFAILED(sub_status)) {
        SetStatus("Xbox 360 Subsystems failed");
        g_running.store(false, std::memory_order_release);
        return;
      }

      g_emulator->MountStandardDrives();

      auto* graphics_system = g_emulator->graphics_system();
      auto* presenter = graphics_system ? graphics_system->presenter() : nullptr;
      if (presenter && g_app_context) {
        g_app_context->CallInUIThreadSynchronous([presenter]() {
          if (g_window) {
            g_window->SetPresenter(presenter);
          }
        });
      }

      SetStatus("Launching Xbox 360 title...");
      X_STATUS launch_status = g_emulator->LaunchPath(std::filesystem::path(path_str));
      if (XFAILED(launch_status)) {
        SetStatus("Failed to launch title");
        g_running.store(false, std::memory_order_release);
        return;
      }

      g_title_id.store(g_emulator->title_id(), std::memory_order_release);
      SetStatus(use_interp ? "Running (Interpreter)" : "Running (ARM64 JIT)");
    } catch (const std::exception& e) {
      SetStatus(std::string("Exception: ") + e.what());
      g_running.store(false, std::memory_order_release);
    }
  });

  return true;
}

void xpad_xenia_set_touch_state(const xpad_xenia_touch_state_t* state) {
  if (!state) return;
  {
    std::lock_guard<std::mutex> lock(g_touch_mutex);
    g_touch_state = *state;
  }
  g_touch_packet_number.fetch_add(1, std::memory_order_relaxed);
}

void xpad_xenia_pause(bool paused) {
  if (!g_emulator) return;
  if (paused && !g_paused.load(std::memory_order_relaxed)) {
    g_emulator->Pause();
    g_paused.store(true, std::memory_order_release);
    SetStatus("Paused");
  } else if (!paused && g_paused.load(std::memory_order_relaxed)) {
    g_emulator->Resume();
    g_paused.store(false, std::memory_order_release);
    SetStatus("Running");
  }
}

void xpad_xenia_stop(void) {
  if (g_window) {
    g_window->SetPresenter(nullptr);
    g_window->SetView(nil);
  }
  g_host_view = nil;
  if (g_emulator) {
    g_emulator->TerminateTitle();
    g_emulator->Shutdown();
  }
  g_running.store(false, std::memory_order_release);
  g_paused.store(false, std::memory_order_release);
  SetStatus("Stopped");
  if (g_emulator_thread.joinable()) {
    g_emulator_thread.detach();
  }
  g_emulator.reset();
}

void xpad_xenia_get_stats(xpad_xenia_stats_t* out_stats) {
  if (!out_stats) return;
  std::memset(out_stats, 0, sizeof(*out_stats));
  out_stats->fps = g_fps.load(std::memory_order_relaxed);
  out_stats->frame_time_ms = g_frame_time_ms.load(std::memory_order_relaxed);
  out_stats->shaders_compiled = g_shaders_compiled.load(std::memory_order_relaxed);
  out_stats->title_id = g_title_id.load(std::memory_order_relaxed);
  out_stats->running = g_running.load(std::memory_order_relaxed);
  out_stats->paused = g_paused.load(std::memory_order_relaxed);
  out_stats->jit_active = g_jit_active.load(std::memory_order_relaxed);
  out_stats->txm_active = xpad_xenia_uses_txm();
  std::lock_guard<std::mutex> lock(g_bridge_mutex);
  std::strncpy(out_stats->status, g_status.c_str(), sizeof(out_stats->status) - 1);
}

bool xpad_xenia_uses_txm(void) {
  return xe::cpu::backend::IOSJitMemory::UsesTXMPreparation();
}

}  // extern "C"
