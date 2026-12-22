#!/usr/bin/env python3
"""
Patches a cloned xenios-jp/XeniOS tree so it builds libxpad-xenia-core.dylib
for iOS/iPadOS 17.4+ (A16 through M1-M5) using CoreBridge/Xenia360/.
"""
import pathlib
import shutil
import sys

XENIOS_ROOT = pathlib.Path(sys.argv[1] if len(sys.argv) > 1 else "xenios-src").resolve()
BRIDGE_DIR = pathlib.Path(sys.argv[2] if len(sys.argv) > 2 else "CoreBridge/Xenia360").resolve()
IOS_MIN = sys.argv[3] if len(sys.argv) > 3 else "17.4"


def patch_root_cmake() -> None:
    cmake = XENIOS_ROOT / "CMakeLists.txt"
    text = cmake.read_text(encoding="utf-8")
    if "xpad_ios_min_patch" in text:
        print("[skip] CMakeLists.txt already patched")
        return

    old = (
        'if(CMAKE_SYSTEM_NAME STREQUAL "iOS")\n'
        '  set(XE_PLATFORM_IOS TRUE)\n'
        '  set(CMAKE_OSX_DEPLOYMENT_TARGET "26.0" CACHE STRING "Minimum iOS version")\n'
        '  # XeniOS supports iOS 26 and later. Raise a build dir configured earlier.\n'
        '  if(CMAKE_OSX_DEPLOYMENT_TARGET VERSION_LESS 26.0)\n'
        '    set(CMAKE_OSX_DEPLOYMENT_TARGET "26.0" CACHE STRING "Minimum iOS version" FORCE)\n'
        '  endif()\n'
        'endif()'
    )
    new = (
        f'if(CMAKE_SYSTEM_NAME STREQUAL "iOS")\n'
        f'  # xpad_ios_min_patch: allow iPadOS {IOS_MIN}+ builds\n'
        f'  set(XE_PLATFORM_IOS TRUE)\n'
        f'  set(CMAKE_OSX_DEPLOYMENT_TARGET "{IOS_MIN}" CACHE STRING "Minimum iOS version")\n'
        f'endif()'
    )
    if old not in text:
        print("[warn] Exact deployment target block not found; attempting regex fallback")
        import re
        patched, count = re.subn(
            r'set\(CMAKE_OSX_DEPLOYMENT_TARGET "26\.0" CACHE STRING "Minimum iOS version"[^)]*\)',
            f'set(CMAKE_OSX_DEPLOYMENT_TARGET "{IOS_MIN}" CACHE STRING "Minimum iOS version") # xpad_ios_min_patch',
            text,
        )
        if count == 0:
            sys.exit("[FAIL] Could not patch iOS deployment target in CMakeLists.txt")
        text = patched.replace("VERSION_LESS 26.0", f"VERSION_LESS {IOS_MIN}")
    else:
        text = text.replace(old, new, 1)

    cmake.write_text(text, encoding="utf-8")
    print(f"[ok]   CMakeLists.txt (deployment target -> {IOS_MIN})")


def inject_bridge() -> None:
    dest_dir = XENIOS_ROOT / "src" / "xenia" / "app" / "xpad_bridge"
    dest_dir.mkdir(parents=True, exist_ok=True)
    for fname in ("xpad_xenia_bridge.h", "xpad_xenia_bridge.mm", "CMakeLists.txt"):
        src = BRIDGE_DIR / fname
        if not src.exists():
            sys.exit(f"[FAIL] Missing bridge file: {src}")
        shutil.copy2(src, dest_dir / fname)
    print(f"[ok]   Copied CoreBridge/Xenia360 -> {dest_dir}")

    app_cmake = XENIOS_ROOT / "src" / "xenia" / "app" / "CMakeLists.txt"
    text = app_cmake.read_text(encoding="utf-8")
    marker = "xpad_xenia_core_injected"
    if marker in text:
        print("[skip] src/xenia/app/CMakeLists.txt already includes xpad_bridge")
        return

    anchor = (
        "if(XE_PLATFORM_IOS)\n"
        "  include(${PROJECT_SOURCE_DIR}/cmake/ios/App.cmake)\n"
        "  return()\n"
        "endif()"
    )
    replacement = (
        "if(XE_PLATFORM_IOS)\n"
        f"  # {marker}\n"
        "  if(XPAD_BUILD_CORE_DYLIB)\n"
        "    include(${CMAKE_CURRENT_SOURCE_DIR}/xpad_bridge/CMakeLists.txt)\n"
        "    return()\n"
        "  endif()\n"
        "  include(${PROJECT_SOURCE_DIR}/cmake/ios/App.cmake)\n"
        "  return()\n"
        "endif()"
    )
    if anchor not in text:
        sys.exit("[FAIL] Could not find XE_PLATFORM_IOS block in src/xenia/app/CMakeLists.txt")
    app_cmake.write_text(text.replace(anchor, replacement, 1), encoding="utf-8")
    print("[ok]   src/xenia/app/CMakeLists.txt patched with XPAD_BUILD_CORE_DYLIB hook")


def patch_phase_audio_ios17() -> None:
    phase_mm = XENIOS_ROOT / "src" / "xenia" / "apu" / "phase" / "phase_audio_driver.mm"
    if not phase_mm.exists():
        print("[skip] phase_audio_driver.mm not found")
        return
    text = phase_mm.read_text(encoding="utf-8")
    marker = "xpad_phase_ios18_guard"
    if marker in text:
        print("[skip] phase_audio_driver.mm already patched")
        return
    old = "    listener_.automaticHeadTrackingFlags = PHASEAutomaticHeadTrackingFlagOrientation;"
    new = (
        f"    // {marker}: API requires iOS 18.0+; XPad targets iOS 17.4+\n"
        "    if (@available(iOS 18.0, *)) {\n"
        "      listener_.automaticHeadTrackingFlags = PHASEAutomaticHeadTrackingFlagOrientation;\n"
        "    }"
    )
    if old not in text:
        print("[warn] PHASE automaticHeadTrackingFlags line not found; skipping guard")
        return
    phase_mm.write_text(text.replace(old, new, 1), encoding="utf-8")
    print("[ok]   phase_audio_driver.mm guarded for iOS 17.4+")


def main() -> None:
    if not XENIOS_ROOT.exists():
        sys.exit(f"[FAIL] XeniOS directory not found: {XENIOS_ROOT}")
    patch_root_cmake()
    inject_bridge()
    patch_phase_audio_ios17()
    print("[done] XeniOS patched for XPad core dylib build.")


if __name__ == "__main__":
    main()
