#ifndef XPAD_XENIA_BRIDGE_H
#define XPAD_XENIA_BRIDGE_H

#include <stdbool.h>
#include <stdint.h>

#ifdef __cplusplus
extern "C" {
#endif

typedef struct xpad_xenia_config_t {
    const char* storage_root;
    const char* content_root;
    const char* cache_root;
    int32_t resolution_scale;       // 1 = 720p, 2 = 1440p, 3 = 2160p
    int32_t metalfx_mode;           // 0 = Off, 1 = Balanced, 2 = Quality
    int32_t jit_cache_mb;           // Code cache target in MB
    int32_t target_fps;             // 60 or 120
    bool use_interpreter;           // True = fallback interpreter (no JIT)
    bool vsync;
    bool readback_resolve;
    bool mute_audio;
    bool prefer_phase_audio;
} xpad_xenia_config_t;

typedef struct xpad_xenia_stats_t {
    float fps;
    float frame_time_ms;
    uint32_t shaders_compiled;
    uint32_t title_id;
    bool running;
    bool paused;
    bool jit_active;
    bool txm_active;
    char status[256];
} xpad_xenia_stats_t;

// XInput-compatible button bitmask matches xe::hid::X_INPUT_GAMEPAD_* flags
typedef struct xpad_xenia_touch_state_t {
    uint16_t buttons;
    uint8_t left_trigger;
    uint8_t right_trigger;
    int16_t thumb_lx;
    int16_t thumb_ly;
    int16_t thumb_rx;
    int16_t thumb_ry;
} xpad_xenia_touch_state_t;

bool xpad_xenia_init(const xpad_xenia_config_t* config);
bool xpad_xenia_attach_view(void* ui_view_ptr);
void xpad_xenia_resize(uint32_t width, uint32_t height, double scale);
bool xpad_xenia_launch(const char* title_path);
void xpad_xenia_set_touch_state(const xpad_xenia_touch_state_t* state);
void xpad_xenia_pause(bool paused);
void xpad_xenia_stop(void);
void xpad_xenia_get_stats(xpad_xenia_stats_t* out_stats);
bool xpad_xenia_uses_txm(void);

#ifdef __cplusplus
}
#endif

#endif
