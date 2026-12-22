# Builds XPad's embedded Xbox 360 core (libxpad-xenia-core.dylib) from XeniOS static libs.
# Injected into xenios-src/src/xenia/app/CMakeLists.txt by scripts/patch_xenios_core.py.

add_library(xpad-xenia-core SHARED
  ${CMAKE_CURRENT_LIST_DIR}/xpad_xenia_bridge.mm
  ${PROJECT_SOURCE_DIR}/src/xenia/ui/ios/game/surface_ios.mm
)

set_target_properties(xpad-xenia-core PROPERTIES
  OUTPUT_NAME "xpad-xenia-core"
  INSTALL_NAME_DIR "@rpath"
  MACOSX_RPATH ON
  SKIP_BUILD_RPATH TRUE
  PUBLIC_HEADER "${CMAKE_CURRENT_LIST_DIR}/xpad_xenia_bridge.h"
)

target_include_directories(xpad-xenia-core PRIVATE
  ${CMAKE_CURRENT_LIST_DIR}
  ${PROJECT_SOURCE_DIR}/src
  ${PROJECT_SOURCE_DIR}/third_party/rapidjson/include
)

target_compile_definitions(xpad-xenia-core PRIVATE
  XBYAK_NO_OP_NAMES
  XBYAK_ENABLE_OMITTED_OPERAND
)

target_link_libraries(xpad-xenia-core PRIVATE
  xenia-apu
  xenia-apu-nop
  xenia-apu-phase
  xenia-apu-sdl
  xenia-apu-voice-apple
  xenia-base
  xenia-core
  xenia-cpu
  xenia-cpu-backend-a64
  xenia-gpu
  xenia-gpu-metal
  xenia-gpu-null
  xenia-helper-sdl
  xenia-hid
  xenia-hid-nop
  xenia-hid-sdl
  xenia-hid-touch
  xenia-kernel
  xenia-patcher
  xenia-ui
  xenia-ui-metal
  xenia-vfs
  capstone
  dxbc
  fmt
  libavcodec
  libavformat
  libavutil
  mspack
  snappy
  xxhash
  "-framework AVFoundation"
  "-framework AudioToolbox"
  "-framework CoreFoundation"
  "-framework Foundation"
  "-framework GameController"
  "-framework Metal"
  "-framework MetalKit"
  "-framework Network"
  "-framework QuartzCore"
  "-framework Security"
  "-framework UIKit"
)

target_link_options(xpad-xenia-core PRIVATE
  "-Wl,-u,___clear_cache"
  "-Wl,-install_name,@rpath/libxpad-xenia-core.dylib"
  "-Wl,-rpath,@executable_path/Frameworks"
  "-Wl,-rpath,@loader_path/Frameworks"
)

xe_target_defaults(xpad-xenia-core)
