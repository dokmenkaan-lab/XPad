# XPad — Dual-Generation Xbox Emulator & Dashboard for iPad

**Project Website & Sideload Guide:** https://dokmenkaan-lab.github.io/XPad/

**XPad** is a dual-generation **Original Xbox + Xbox 360** emulator and authentic Xbox Dashboard built for iPadOS (**A16 iPad 6 GB** through **M1–M5 iPads 8 GB / 16 GB**) with **Built-In StikJIT** (`XPadJITHelper.appex`) and sideloading support for **AltStore**, **SideStore**, and **Sideloadly**.

## Key Features

- **Dual-Generation Console Cores:**
  - **Original Xbox** (`libxemu-ios-core.dylib` + `libslirp.0.dylib` + `MoltenVK.framework` via Metal) — includes full Original Xbox Dashboard boot when no disc is loaded.
  - **Xbox 360** (`libxpad-xenia-core.dylib` built from `xenios-jp/XeniOS` with ARM64 PowerPC JIT + Metal / MetalFX upscaling).
- **Authentic 3-Theme Xbox Dashboard UI:**
  - **Xbox Series X|S** — obsidian glass tiles, Quick Resume shelf, dynamic emerald glow, slide-out Xbox Guide.
  - **Xbox 360 Classic Blades** — sliding color-coded vertical blades (Games, Quick Resume, Console BIOS, JIT & System, Themes).
  - **Original Xbox (2001) Orb** — glowing matrix green orb centerpiece with radial menu navigation.
- **Built-In StikJIT (`XPadJITHelper.appex`):**
  - Out-of-process `NSExtension` embedding `StikJIT 2.0.1` (patched for 64-bit JIT addresses and iPadOS 26/27 TXM detection).
  - Supports **Universal (`brk #0xf00d`)** for iPadOS 26+ TXM devices and **Legacy (`brk #0x69`)** fallback.
  - One-tap fallback launchers for **StikDebug**, **AltJIT**, and **SideStore**.
- **A16 → M5 Adaptive Hardware Profiles:**
  - Auto-detects iPad chip tier, RAM capacity, `increased-memory-limit` entitlement, and live `os_proc_available_memory()` Jetsam headroom.
  - Safe presets from 6 GB A16 iPads (1x scale, conservative JIT cache) up to 16 GB M1–M5 iPad Pros (2x–3x scale, MetalFX Quality, 120 Hz ProMotion).
- **Controllers, Touch & External Display:**
  - Physical **Xbox Wireless / Elite**, **DualSense**, and **MFi** controllers with CoreHaptics rumble and dashboard navigation.
  - Customizable multi-touch on-screen Xbox controller with **Series X**, **Xbox 360**, and **Original Xbox Duke/S** layouts.
  - AirPlay / USB-C external display output support.

## Hardware Support Matrix

| Device Tier | RAM | Original Xbox Preset | Xbox 360 Preset | Free Apple ID Safe JIT Cache |
|---|---|---|---|---|
| **iPad (A16)** | 6 GB | 1x (480p/720p), 64 MB RAM | 1x (720p), MetalFX Balanced | 64 MB (clamped safely) |
| **iPad Air / Pro (M1–M3)** | 8 GB | 2x, 64/128 MB RAM | 1x–1.5x, MetalFX Quality | 96 MB |
| **iPad Pro / Air (M4–M5)** | 8 GB | 2x, 128 MB RAM | 1.5x–2x, MetalFX Quality | 96 MB |
| **iPad Pro (M1–M5)** | 16 GB | 3x, 128 MB RAM | 2x (1440p), MetalFX Quality, 120 Hz | 128–256 MB (with high-mem ent.) |

## Legal Notice

XPad **does not** include copyrighted Xbox system files, BIOS ROMs, MCPX boot ROMs, HDD images, NAND dumps, or games. Users must legally supply their own console system files and game backups.

## Sideloading & Built-In JIT Setup

1. Download `XPad.ipa` from [Releases](https://github.com/dokmenkaan-lab/XPad/releases) and install with **AltStore**, **SideStore**, or **Sideloadly**.
2. Enable **Settings → Privacy & Security → Developer Mode**.
3. Create a pairing file (`.mobiledevicepairing` / `.plist`) with `iloader` or `idevice_pair`.
4. Open **XPad → JIT Center**, import your pairing file, turn ON **LocalDevVPN**, and tap **Prepare Device & Mount DDI**.
5. Launch any game — XPad automatically arms Built-In JIT (or falls back to StikDebug / AltJIT / Interpreter if requested).

## Repository Layout

```text
Shared/               Shared IPC protocol between XPad and XPadJITHelper
XPad/                 SwiftUI Xbox Dashboard, core runners, JIT manager, Metal surface, controllers
XPadJITHelper/        Out-of-process NSExtension embedding StikJIT 2.0.1
CoreBridge/Xenia360/  C ABI + ObjC++ bridge compiling XeniOS into libxpad-xenia-core.dylib
scripts/              Icon generator, StikJIT patcher, core stagers/builders, IPA packager
docs/                 GitHub Pages website & AltStore source manifest
.github/workflows/    CI workflows for building XPad.ipa and deploying Pages
project.yml           XcodeGen manifest generating XPad.xcodeproj
```
