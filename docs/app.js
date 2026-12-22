(function () {
  const RELEASES_API = "https://api.github.com/repos/dokmenkaan-lab/XPad/releases/latest";
  const DEFAULT_RELEASES_URL = "https://github.com/dokmenkaan-lab/XPad/releases";

  const DEVICE_PROFILES = {
    "a16-6": {
      label: "iPad (A16) · 6 GB",
      ramGB: 6,
      ogScale: 1,
      ogRAM: 64,
      x360Scale: 1.0,
      metalFX: "Balanced",
      jitFree: 64,
      jitPaid: 96,
      readback: false,
      targetFPS: 60,
    },
    "m13-8": {
      label: "iPad Air / Pro (M1–M3) · 8 GB",
      ramGB: 8,
      ogScale: 2,
      ogRAM: 64,
      x360Scale: 1.25,
      metalFX: "Quality",
      jitFree: 96,
      jitPaid: 128,
      readback: false,
      targetFPS: 60,
    },
    "m45-8": {
      label: "iPad Air / Pro (M4–M5) · 8 GB",
      ramGB: 8,
      ogScale: 2,
      ogRAM: 128,
      x360Scale: 1.5,
      metalFX: "Quality",
      jitFree: 96,
      jitPaid: 128,
      readback: true,
      targetFPS: 120,
    },
    "m15-16": {
      label: "iPad Pro (M1–M5) · 16 GB",
      ramGB: 16,
      ogScale: 3,
      ogRAM: 128,
      x360Scale: 2.0,
      metalFX: "Quality",
      jitFree: 128,
      jitPaid: 256,
      readback: true,
      targetFPS: 120,
    },
  };

  // Curated catalog: 48 entries (18 Original Xbox, 22 Xbox 360, 5 XBLA, 3 Free Open-Source Homebrew)
  const GAMES = [
    // --- Original Xbox (18) ---
    { slug: "halo-ce", title: "Halo: Combat Evolved", gen: "og", genre: "Sci-Fi FPS", storageGB: 3.1, minSpec: "A16 · 6 GB · JIT", recSpec: "M1+ · 8 GB · 2x", notes: "Smooth on A16 at 1x and razor-sharp at 2x–3x on M-series iPads with disk shader caching enabled.", fpsByTier: { "a16-6": "45–60", "m13-8": "60", "m45-8": "60", "m15-16": "60" }, weight: 1 },
    { slug: "halo-2", title: "Halo 2", gen: "og", genre: "Sci-Fi FPS", storageGB: 4.5, minSpec: "A16 · 6 GB · JIT", recSpec: "M2+ · 8 GB · 2x", notes: "Keep shader cache ON to eliminate first-load stutter during campaign cinematics.", fpsByTier: { "a16-6": "35–50", "m13-8": "50–60", "m45-8": "60", "m15-16": "60" }, weight: 2 },
    { slug: "jet-set-radio-future", title: "Jet Set Radio Future", gen: "og", genre: "Action / Skating", storageGB: 3.4, minSpec: "A16 · 6 GB · JIT", recSpec: "M1+ · 8 GB · 2x", notes: "Cel-shaded visuals scale beautifully on MoltenVK/Metal at 2x–3x.", fpsByTier: { "a16-6": "40–55", "m13-8": "55–60", "m45-8": "60", "m15-16": "60" }, weight: 1 },
    { slug: "ninja-gaiden-black", title: "Ninja Gaiden Black", gen: "og", genre: "Action / Hack & Slash", storageGB: 6.1, minSpec: "A16 · 6 GB · JIT", recSpec: "M1+ · 8 GB · 2x", notes: "Fast 60 FPS target — use 1x scale on A16 for tight combat frame pacing.", fpsByTier: { "a16-6": "35–50", "m13-8": "55–60", "m45-8": "60", "m15-16": "60" }, weight: 2 },
    { slug: "forza-motorsport", title: "Forza Motorsport", gen: "og", genre: "Racing Sim", storageGB: 5.2, minSpec: "M1 · 8 GB · JIT", recSpec: "M3+ · 8/16 GB · 2x", notes: "Heavy NV2A reflections benefit heavily from M-series GPU bandwidth and 128 MB RAM toggle.", fpsByTier: { "a16-6": "25–35", "m13-8": "40–55", "m45-8": "55–60", "m15-16": "60" }, weight: 3 },
    { slug: "fable-tlc", title: "Fable: The Lost Chapters", gen: "og", genre: "Action RPG", storageGB: 4.3, minSpec: "A16 · 6 GB · JIT", recSpec: "M1+ · 8 GB · 2x", notes: "Great handheld RPG pick with low VRAM overhead and responsive virtual Duke layout.", fpsByTier: { "a16-6": "45–60", "m13-8": "60", "m45-8": "60", "m15-16": "60" }, weight: 1 },
    { slug: "star-wars-kotor", title: "Star Wars: Knights of the Old Republic", gen: "og", genre: "Sci-Fi RPG", storageGB: 3.9, minSpec: "A16 · 6 GB · JIT", recSpec: "M1+ · 8 GB · 2x", notes: "Turn-based combat plays wonderfully with touch controls or any Xbox Bluetooth controller.", fpsByTier: { "a16-6": "45–60", "m13-8": "60", "m45-8": "60", "m15-16": "60" }, weight: 1 },
    { slug: "star-wars-kotor-2", title: "Star Wars: KOTOR II", gen: "og", genre: "Sci-Fi RPG", storageGB: 4.2, minSpec: "A16 · 6 GB · JIT", recSpec: "M1+ · 8 GB · 2x", notes: "Very lightweight NV2A load; razor-sharp at 2x–3x resolution scaling on M-series iPads.", fpsByTier: { "a16-6": "45–60", "m13-8": "60", "m45-8": "60", "m15-16": "60" }, weight: 1 },
    { slug: "burnout-3-takedown", title: "Burnout 3: Takedown", gen: "og", genre: "Arcade Racing", storageGB: 2.8, minSpec: "A16 · 6 GB · JIT", recSpec: "M1+ · 8 GB · 2x", notes: "High-speed arcade racer — lock VSync ON for smooth frame pacing at 60 FPS.", fpsByTier: { "a16-6": "38–52", "m13-8": "55–60", "m45-8": "60", "m15-16": "60" }, weight: 2 },
    { slug: "splinter-cell-chaos-theory", title: "Splinter Cell: Chaos Theory", gen: "og", genre: "Stealth Action", storageGB: 4.1, minSpec: "M1 · 8 GB · JIT", recSpec: "M2+ · 8/16 GB · 2x", notes: "Advanced dynamic shadows shine on Metal/MoltenVK; keep shader cache enabled.", fpsByTier: { "a16-6": "28–40", "m13-8": "48–60", "m45-8": "58–60", "m15-16": "60" }, weight: 2 },
    { slug: "panzer-dragoon-orta", title: "Panzer Dragoon Orta", gen: "og", genre: "Rail Shooter", storageGB: 3.3, minSpec: "A16 · 6 GB · JIT", recSpec: "M1+ · 8 GB · 2x", notes: "Stunning art direction scales cleanly up to 3x on M1–M5 iPad Pro displays.", fpsByTier: { "a16-6": "40–55", "m13-8": "55–60", "m45-8": "60", "m15-16": "60" }, weight: 1 },
    { slug: "gta-san-andreas-og", title: "Grand Theft Auto: San Andreas", gen: "og", genre: "Open-World Action", storageGB: 4.1, minSpec: "A16 · 6 GB · JIT", recSpec: "M1+ · 8 GB · 2x", notes: "Classic Original Xbox build runs smoothly with 1x on A16 or 2x–3x on M-series iPads.", fpsByTier: { "a16-6": "35–50", "m13-8": "55–60", "m45-8": "60", "m15-16": "60" }, weight: 2 },
    { slug: "project-gotham-racing-2", title: "Project Gotham Racing 2", gen: "og", genre: "Arcade / Sim Racing", storageGB: 4.7, minSpec: "M1 · 8 GB · JIT", recSpec: "M3+ · 8/16 GB · 2x", notes: "City street reflections benefit from 128 MB RAM mode on Paid/High-Mem installs.", fpsByTier: { "a16-6": "25–36", "m13-8": "45–58", "m45-8": "55–60", "m15-16": "60" }, weight: 2 },
    { slug: "psychonauts", title: "Psychonauts", gen: "og", genre: "3D Platformer", storageGB: 3.2, minSpec: "A16 · 6 GB · JIT", recSpec: "M1+ · 8 GB · 2x", notes: "Light CPU/GPU footprint makes it an awesome pick on every iPad from A16 to M5.", fpsByTier: { "a16-6": "42–58", "m13-8": "60", "m45-8": "60", "m15-16": "60" }, weight: 1 },
    { slug: "dead-or-alive-3", title: "Dead or Alive 3", gen: "og", genre: "Fighting", storageGB: 2.4, minSpec: "A16 · 6 GB · JIT", recSpec: "M1+ · 8 GB · 2x", notes: "Classic launch title — fast loading and snappy 60 FPS rounds.", fpsByTier: { "a16-6": "48–60", "m13-8": "60", "m45-8": "60", "m15-16": "60" }, weight: 1 },
    { slug: "crimson-skies", title: "Crimson Skies: High Road to Revenge", gen: "og", genre: "Air Combat", storageGB: 3.6, minSpec: "A16 · 6 GB · JIT", recSpec: "M1+ · 8 GB · 2x", notes: "Crisp dogfighting with Vulkan/MoltenVK backend eliminating classic OpenGL HUD glitches.", fpsByTier: { "a16-6": "38–52", "m13-8": "55–60", "m45-8": "60", "m15-16": "60" }, weight: 1 },
    { slug: "ssx-3", title: "SSX 3", gen: "og", genre: "Snowboarding / Arcade", storageGB: 2.7, minSpec: "A16 · 6 GB · JIT", recSpec: "M1+ · 8 GB · 2x", notes: "Smooth runs down the mountain; great with 2x scale on M1–M5.", fpsByTier: { "a16-6": "42–56", "m13-8": "58–60", "m45-8": "60", "m15-16": "60" }, weight: 1 },
    { slug: "conker-live-reloaded", title: "Conker: Live & Reloaded", gen: "og", genre: "3D Platformer / Shooter", storageGB: 4.9, minSpec: "M1 · 8 GB · JIT", recSpec: "M3+ · 8/16 GB · 2x", notes: "Uses dense fur shaders — M-series GPUs deliver far steadier frame pacing than A16.", fpsByTier: { "a16-6": "22–34", "m13-8": "42–56", "m45-8": "55–60", "m15-16": "60" }, weight: 3 },

    // --- Xbox 360 (22) ---
    { slug: "halo-3", title: "Halo 3", gen: "x360", genre: "Sci-Fi FPS", storageGB: 6.4, minSpec: "M1 · 8 GB · TXM JIT", recSpec: "M4/M5 · 16 GB · 1.5x–2x", notes: "Enable MetalFX upscaling and keep JIT cache clamped on Free Apple ID installs.", fpsByTier: { "a16-6": "15–24", "m13-8": "28–40", "m45-8": "40–55", "m15-16": "55–60" }, weight: 3 },
    { slug: "halo-reach", title: "Halo: Reach", gen: "x360", genre: "Sci-Fi FPS", storageGB: 6.6, minSpec: "M2 · 8 GB · TXM JIT", recSpec: "M4/M5 · 16 GB · 1.5x–2x", notes: "Large outdoor battles push PowerPC JIT hard — M4/M5 iPad Pro recommended.", fpsByTier: { "a16-6": "12–20", "m13-8": "24–35", "m45-8": "36–50", "m15-16": "48–60" }, weight: 3 },
    { slug: "halo-3-odst", title: "Halo 3: ODST", gen: "x360", genre: "Sci-Fi FPS", storageGB: 5.9, minSpec: "M1 · 8 GB · TXM JIT", recSpec: "M3+ · 16 GB · 1.5x", notes: "Night-time New Mombasa hub runs best with MetalFX Quality on M-series iPads.", fpsByTier: { "a16-6": "16–24", "m13-8": "28–42", "m45-8": "42–56", "m15-16": "55–60" }, weight: 3 },
    { slug: "gears-of-war", title: "Gears of War", gen: "x360", genre: "Tactical TPS", storageGB: 6.8, minSpec: "M1 · 8 GB · TXM JIT", recSpec: "M3+ · 16 GB · 1.5x", notes: "Unreal Engine 3 title; MetalFX Balanced on A16 or Quality on M-series keeps visuals sharp.", fpsByTier: { "a16-6": "18–25", "m13-8": "30–45", "m45-8": "45–60", "m15-16": "60" }, weight: 3 },
    { slug: "gears-of-war-2", title: "Gears of War 2", gen: "x360", genre: "Tactical TPS", storageGB: 6.9, minSpec: "M2 · 8 GB · TXM JIT", recSpec: "M4/M5 · 16 GB · 1.5x", notes: "Heavy particle effects benefit from Readback Resolve OFF on 8 GB Free-ID installs.", fpsByTier: { "a16-6": "14–22", "m13-8": "26–38", "m45-8": "40–54", "m15-16": "52–60" }, weight: 3 },
    { slug: "gears-of-war-3", title: "Gears of War 3", gen: "x360", genre: "Tactical TPS", storageGB: 7.3, minSpec: "M2 · 8 GB · TXM JIT", recSpec: "M4/M5 · 16 GB · 1.5x", notes: "Pushes Xbox 360 EDRAM heavily; 16 GB iPad Pro with high-memory entitlement ideal.", fpsByTier: { "a16-6": "12–18", "m13-8": "22–34", "m45-8": "36–48", "m15-16": "48–60" }, weight: 3 },
    { slug: "forza-horizon", title: "Forza Horizon", gen: "x360", genre: "Open-World Racing", storageGB: 7.3, minSpec: "M2 · 8 GB · TXM JIT", recSpec: "M4/M5 · 16 GB · 1.5x–2x", notes: "Demanding streaming world — 16 GB M-series iPad Pro with Readback Resolve recommended.", fpsByTier: { "a16-6": "12–20", "m13-8": "22–32", "m45-8": "32–45", "m15-16": "45–60" }, weight: 3 },
    { slug: "forza-motorsport-4", title: "Forza Motorsport 4", gen: "x360", genre: "Racing Sim", storageGB: 7.8, minSpec: "M2 · 8 GB · TXM JIT", recSpec: "M4/M5 · 16 GB · 1.5x–2x", notes: "High-precision sim racer; 60 FPS target feels awesome on 120 Hz ProMotion M4/M5 iPad Pros.", fpsByTier: { "a16-6": "14–22", "m13-8": "25–38", "m45-8": "38–52", "m15-16": "50–60" }, weight: 3 },
    { slug: "minecraft-x360", title: "Minecraft: Xbox 360 Edition", gen: "x360", genre: "Sandbox / Survival", storageGB: 0.4, minSpec: "A16 · 6 GB · JIT", recSpec: "M1+ · 8 GB · 1.25x–2x", notes: "One of the lightest Xbox 360 titles — super playable even on 6 GB iPad A16!", fpsByTier: { "a16-6": "40–60", "m13-8": "60", "m45-8": "60", "m15-16": "60" }, weight: 1 },
    { slug: "left-4-dead-2", title: "Left 4 Dead 2", gen: "x360", genre: "Co-op FPS", storageGB: 5.5, minSpec: "M1 · 8 GB · JIT", recSpec: "M2+ · 8/16 GB · 1.5x", notes: "Source Engine title runs strongly on ARM64 PowerPC JIT once initial shaders compile.", fpsByTier: { "a16-6": "22–32", "m13-8": "38–52", "m45-8": "50–60", "m15-16": "60" }, weight: 2 },
    { slug: "sonic-unleashed", title: "Sonic Unleashed", gen: "x360", genre: "Platformer / Speed", storageGB: 6.2, minSpec: "M1 · 8 GB · JIT", recSpec: "M4/M5 · 16 GB · 1.5x", notes: "Disable Readback Resolve on 6–8 GB devices for faster daytime stage frame rates.", fpsByTier: { "a16-6": "18–26", "m13-8": "30–45", "m45-8": "45–60", "m15-16": "60" }, weight: 2 },
    { slug: "sonic-generations", title: "Sonic Generations", gen: "x360", genre: "Platformer / Speed", storageGB: 6.9, minSpec: "M1 · 8 GB · JIT", recSpec: "M3+ · 8/16 GB · 1.5x", notes: "Runs well with MetalFX Quality on M-series; very crisp modern & classic stages.", fpsByTier: { "a16-6": "20–30", "m13-8": "35–48", "m45-8": "48–60", "m15-16": "60" }, weight: 2 },
    { slug: "red-dead-redemption", title: "Red Dead Redemption", gen: "x360", genre: "Open-World Action", storageGB: 7.1, minSpec: "M2 · 8 GB · High-Mem Rec.", recSpec: "M4/M5 · 16 GB · 1.5x–2x", notes: "Very heavy title — paid high-memory entitlement + 16 GB M-series iPad strongly recommended.", fpsByTier: { "a16-6": "10–16", "m13-8": "20–30", "m45-8": "28–40", "m15-16": "40–55" }, weight: 3 },
    { slug: "gta-iv", title: "Grand Theft Auto IV", gen: "x360", genre: "Open-World Action", storageGB: 6.7, minSpec: "M2 · 8 GB · High-Mem Rec.", recSpec: "M4/M5 · 16 GB · 1.5x", notes: "CPU-bound RAGE engine — keep resolution at 1x on 6–8 GB iPads for best stability.", fpsByTier: { "a16-6": "12–18", "m13-8": "22–32", "m45-8": "30–42", "m15-16": "42–58" }, weight: 3 },
    { slug: "gta-v-x360", title: "Grand Theft Auto V", gen: "x360", genre: "Open-World Action", storageGB: 7.8, minSpec: "M3 · 16 GB · High-Mem", recSpec: "M4/M5 · 16 GB · 1x–1.5x", notes: "Extreme memory pressure — requires Paid Dev high-memory entitlement & 16 GB iPad Pro.", fpsByTier: { "a16-6": "8–14", "m13-8": "16–24", "m45-8": "24–34", "m15-16": "34–48" }, weight: 3 },
    { slug: "skyrim-x360", title: "The Elder Scrolls V: Skyrim", gen: "x360", genre: "Open-World RPG", storageGB: 3.9, minSpec: "M1 · 8 GB · TXM JIT", recSpec: "M3+ · 16 GB · 1.5x–2x", notes: "Surprisingly compact install size; huge open world runs smoothly on M3–M5 iPads.", fpsByTier: { "a16-6": "18–26", "m13-8": "28–40", "m45-8": "42–56", "m15-16": "55–60" }, weight: 2 },
    { slug: "cod-black-ops-2", title: "Call of Duty: Black Ops II", gen: "x360", genre: "Military FPS", storageGB: 7.2, minSpec: "M1 · 8 GB · TXM JIT", recSpec: "M3+ · 16 GB · 1.5x", notes: "Campaign and Zombies target 60 FPS; use a physical Xbox controller for tight aiming.", fpsByTier: { "a16-6": "16–25", "m13-8": "32–46", "m45-8": "46–60", "m15-16": "58–60" }, weight: 2 },
    { slug: "cod-mw2", title: "Call of Duty: Modern Warfare 2", gen: "x360", genre: "Military FPS", storageGB: 6.5, minSpec: "M1 · 8 GB · TXM JIT", recSpec: "M2+ · 8/16 GB · 1.5x", notes: "Runs strongly on ARM64 JIT with crisp MetalFX Quality upscaling.", fpsByTier: { "a16-6": "20–30", "m13-8": "36–50", "m45-8": "50–60", "m15-16": "60" }, weight: 2 },
    { slug: "fallout-new-vegas", title: "Fallout: New Vegas", gen: "x360", genre: "Action RPG", storageGB: 5.9, minSpec: "M1 · 8 GB · TXM JIT", recSpec: "M2+ · 8/16 GB · 1.5x", notes: "V.A.T.S. combat makes it super comfy on iPad touch controls too.", fpsByTier: { "a16-6": "20–28", "m13-8": "34–48", "m45-8": "48–60", "m15-16": "60" }, weight: 2 },
    { slug: "portal-2", title: "Portal 2", gen: "x360", genre: "Puzzle FPS", storageGB: 5.2, minSpec: "M1 · 8 GB · JIT", recSpec: "M2+ · 8/16 GB · 1.5x–2x", notes: "Source Engine shines on Apple Silicon — smooth physics & sharp portal rendering.", fpsByTier: { "a16-6": "24–36", "m13-8": "42–56", "m45-8": "55–60", "m15-16": "60" }, weight: 2 },
    { slug: "rayman-legends", title: "Rayman Legends", gen: "x360", genre: "2D Platformer", storageGB: 6.0, minSpec: "A16 · 6 GB · JIT", recSpec: "M1+ · 8 GB · 1.5x–2x", notes: "Gorgeous UbiArt 2D graphics run smoothly even on 6 GB iPad A16!", fpsByTier: { "a16-6": "38–54", "m13-8": "58–60", "m45-8": "60", "m15-16": "60" }, weight: 1 },
    { slug: "dark-souls-x360", title: "Dark Souls", gen: "x360", genre: "Action RPG", storageGB: 3.8, minSpec: "M1 · 8 GB · TXM JIT", recSpec: "M3+ · 16 GB · 1.5x", notes: "Compact 3.8 GB dump — pair with an Xbox Wireless Controller for Lordran.", fpsByTier: { "a16-6": "18–26", "m13-8": "28–38", "m45-8": "40–55", "m15-16": "55–60" }, weight: 2 },

    // --- Xbox Live Arcade / XBLA (5) ---
    { slug: "geometry-wars-2", title: "Geometry Wars: Retro Evolved 2", gen: "xbla", genre: "Twin-Stick Shooter", storageGB: 0.12, minSpec: "A16 · 6 GB · JIT", recSpec: "Any iPad A16–M5", notes: "Ultra-light XBLA classic — neon vector visuals look incredible on OLED/Mini-LED iPads.", fpsByTier: { "a16-6": "55–60", "m13-8": "60", "m45-8": "60", "m15-16": "60" }, weight: 1 },
    { slug: "castle-crashers", title: "Castle Crashers", gen: "xbla", genre: "Co-op Beat 'em Up", storageGB: 0.16, minSpec: "A16 · 6 GB · JIT", recSpec: "Any iPad A16–M5", notes: "Super light 2D arcade hit that flies at 60 FPS on every supported iPad.", fpsByTier: { "a16-6": "50–60", "m13-8": "60", "m45-8": "60", "m15-16": "60" }, weight: 1 },
    { slug: "trials-hd", title: "Trials HD", gen: "xbla", genre: "Physics Stunt Racer", storageGB: 0.25, minSpec: "A16 · 6 GB · JIT", recSpec: "M1+ · 8 GB · 1.25x", notes: "Analog triggers on a Bluetooth Xbox controller shine for throttle precision.", fpsByTier: { "a16-6": "45–60", "m13-8": "60", "m45-8": "60", "m15-16": "60" }, weight: 1 },
    { slug: "super-meat-boy", title: "Super Meat Boy", gen: "xbla", genre: "Precision Platformer", storageGB: 0.14, minSpec: "A16 · 6 GB · JIT", recSpec: "Any iPad A16–M5", notes: "Tiny 140 MB footprint and locked 60 FPS responsiveness from A16 to M5.", fpsByTier: { "a16-6": "55–60", "m13-8": "60", "m45-8": "60", "m15-16": "60" }, weight: 1 },
    { slug: "shadow-complex", title: "Shadow Complex", gen: "xbla", genre: "2.5D Metroidvania", storageGB: 0.85, minSpec: "A16 · 6 GB · JIT", recSpec: "M1+ · 8 GB · 1.5x", notes: "One of the finest XBLA games ever — runs great with MetalFX Balanced on A16.", fpsByTier: { "a16-6": "36–50", "m13-8": "55–60", "m45-8": "60", "m15-16": "60" }, weight: 1 },

    // --- Free Open-Source Homebrew (3) ---
    { slug: "nxdk-homebrew", title: "NXDK Open-Source Xbox Homebrew Suite", gen: "homebrew", genre: "Free Legal Samples & Demos", storageGB: 0.05, minSpec: "A16 · 6 GB", recSpec: "Any iPad A16–M5", notes: "100% legal open-source Original Xbox SDK & test samples — ideal for verifying your xemu + MoltenVK setup.", fpsByTier: { "a16-6": "60", "m13-8": "60", "m45-8": "60", "m15-16": "60" }, weight: 0, externalUrl: "https://github.com/XboxDev/nxdk", externalLabel: "Get Free Homebrew on GitHub" },
    { slug: "xemu-test-suite", title: "xemu Open-Source Test & Benchmark Suite", gen: "homebrew", genre: "Open-Source GPU Benchmarks", storageGB: 0.08, minSpec: "A16 · 6 GB", recSpec: "Any iPad A16–M5", notes: "Official open-source xemu project & rendering diagnostics to benchmark your iPad's MoltenVK speed.", fpsByTier: { "a16-6": "60", "m13-8": "60", "m45-8": "60", "m15-16": "60" }, weight: 0, externalUrl: "https://github.com/xemu-project/xemu", externalLabel: "Open xemu on GitHub" },
    { slug: "xenios-research-demos", title: "Xenia Open-Source Research Demos", gen: "homebrew", genre: "PowerPC & Metal Test Suite", storageGB: 0.06, minSpec: "A16 · 6 GB", recSpec: "Any iPad A16–M5", notes: "Explore XeniOS's open-source Xbox 360 compatibility tools, ARM64 JIT research, and Metal shaders.", fpsByTier: { "a16-6": "60", "m13-8": "60", "m45-8": "60", "m15-16": "60" }, weight: 0, externalUrl: "https://github.com/xenios-jp/XeniOS", externalLabel: "Open XeniOS on GitHub" },
  ];

  let latestReleaseUrl = DEFAULT_RELEASES_URL;
  let activeGen = "all";
  let modalGame = null;

  const deviceSelect = document.getElementById("device-select");
  const signingSelect = document.getElementById("signing-select");
  const sortSelect = document.getElementById("sort-select");
  const searchInput = document.getElementById("game-search");
  const gamesGrid = document.getElementById("games-grid");
  const profileBanner = document.getElementById("active-profile-banner");
  const modalBackdrop = document.getElementById("game-modal");

  function maxFpsValue(fpsStr) {
    const nums = String(fpsStr).match(/\d+/g);
    return nums ? Number(nums[nums.length - 1]) : 0;
  }

  function computeTunedSpecs(game, tierKey, signing) {
    const profile = DEVICE_PROFILES[tierKey];
    const isPaid = signing === "paid";
    const jitMB = isPaid ? profile.jitPaid : profile.jitFree;
    const isOG = game.gen === "og" || game.gen === "homebrew";

    const ogScale = game.weight >= 3 && tierKey === "a16-6" ? 1 : profile.ogScale;
    const ogRAM = isPaid && profile.ramGB >= 8 ? 128 : profile.ogRAM;
    const x360Scale = game.weight >= 3 && profile.ramGB < 16 ? Math.min(profile.x360Scale, 1.0) : profile.x360Scale;
    const metalFX = game.weight >= 3 && tierKey === "a16-6" ? "Balanced" : profile.metalFX;
    const readback = isPaid ? profile.readback : (profile.readback && game.weight <= 2);

    let ratingLabel = "Optimal";
    let ratingClass = "rating-optimal";
    if (game.gen === "homebrew") {
      ratingLabel = "Free Open-Source";
      ratingClass = "rating-free";
    } else if (game.weight === 3 && tierKey === "a16-6") {
      ratingLabel = "Heavy · M-Series Rec.";
      ratingClass = "rating-heavy";
    } else if (game.weight === 3 && tierKey === "m13-8") {
      ratingLabel = "Playable (Tuned)";
      ratingClass = "rating-playable";
    } else if (game.weight === 2 && tierKey === "a16-6") {
      ratingLabel = "Playable (1x)";
      ratingClass = "rating-playable";
    }

    return {
      isOG,
      fps: game.fpsByTier[tierKey] || "30–60",
      ogScale,
      ogRAM,
      x360Scale,
      metalFX,
      jitMB,
      readback,
      targetFPS: profile.targetFPS,
      ratingLabel,
      ratingClass,
      profile,
      isPaid,
    };
  }

  function buildConfigFile(game, specs) {
    if (specs.isOG) {
      return {
        filename: `xemu-${game.slug}.toml`,
        mime: "text/plain",
        content: [
          `# XPad Recommended Original Xbox Config`,
          `# Game: ${game.title}`,
          `# Device: ${specs.profile.label} (${specs.isPaid ? "Paid / High-Mem" : "Free Apple ID"})`,
          `[general]`,
          `show_welcome = false`,
          ``,
          `[display]`,
          `renderer = "VULKAN"`,
          ``,
          `[display.quality]`,
          `surface_scale = ${specs.ogScale}`,
          ``,
          `[display.window]`,
          `vsync = true`,
          `fullscreen_on_startup = true`,
          ``,
          `[sys]`,
          `mem_limit = '${specs.ogRAM}'`,
          ``,
          `[perf]`,
          `hard_fpu = true`,
          `cache_shaders = true`,
          ``,
        ].join("\n"),
      };
    }

    return {
      filename: `xpad-360-${game.slug}.json`,
      mime: "application/json",
      content: JSON.stringify(
        {
          title: game.title,
          slug: game.slug,
          generation: game.gen === "xbla" ? "Xbox 360 XBLA" : "Xbox 360",
          deviceProfile: specs.profile.label,
          signingMode: specs.isPaid ? "paid-high-memory" : "free-apple-id",
          expectedFPS: specs.fps,
          recommendedSettings: {
            resolutionScale: specs.x360Scale,
            metalFX: specs.metalFX,
            jitCacheMB: specs.jitMB,
            readbackResolve: specs.readback,
            vsync: true,
            targetFPS: specs.targetFPS,
          },
          importFolder: "Files/On My iPad/XPad/Xbox360/ROMs",
        },
        null,
        2
      ),
    };
  }

  function triggerDownload(filename, content, mime) {
    const blob = new Blob([content], { type: mime });
    const url = URL.createObjectURL(blob);
    const a = document.createElement("a");
    a.href = url;
    a.download = filename;
    document.body.appendChild(a);
    a.click();
    a.remove();
    setTimeout(() => URL.revokeObjectURL(url), 1000);
  }

  function genBadge(gen) {
    if (gen === "og") return { cls: "badge badge-og", label: "Original Xbox" };
    if (gen === "x360") return { cls: "badge badge-x360", label: "Xbox 360" };
    if (gen === "xbla") return { cls: "badge badge-xbla", label: "Xbox 360 XBLA" };
    return { cls: "badge badge-hb", label: "Free Homebrew" };
  }

  function renderGames() {
    const tierKey = deviceSelect.value;
    const signing = signingSelect.value;
    const sortBy = sortSelect ? sortSelect.value : "recommended";
    const query = searchInput.value.trim().toLowerCase();
    const profile = DEVICE_PROFILES[tierKey];

    const filtered = GAMES.filter((g) => {
      if (activeGen !== "all" && g.gen !== activeGen) return false;
      if (!query) return true;
      return (
        g.title.toLowerCase().includes(query) ||
        g.genre.toLowerCase().includes(query) ||
        g.gen.toLowerCase().includes(query) ||
        g.notes.toLowerCase().includes(query)
      );
    });

    if (sortBy === "fps") {
      filtered.sort((a, b) => maxFpsValue(b.fpsByTier[tierKey]) - maxFpsValue(a.fpsByTier[tierKey]) || a.weight - b.weight);
    } else if (sortBy === "title") {
      filtered.sort((a, b) => a.title.localeCompare(b.title));
    } else if (sortBy === "size") {
      filtered.sort((a, b) => a.storageGB - b.storageGB);
    }

    profileBanner.textContent = `Showing ${filtered.length} of ${GAMES.length} · ${profile.label} · ${signing === "paid" ? "High-Mem Ent." : `Free ID JIT cap ${profile.jitFree} MB`}`;

    if (filtered.length === 0) {
      gamesGrid.innerHTML = `<div class="empty-state">No games match "<strong>${escapeHtml(query)}</strong>". Try clearing the search or switching generations.</div>`;
      return;
    }

    gamesGrid.innerHTML = "";
    for (const game of filtered) {
      const specs = computeTunedSpecs(game, tierKey, signing);
      const badge = genBadge(game.gen);
      const card = document.createElement("article");
      card.className = "game-card";
      card.innerHTML = `
        <div class="game-top">
          <div>
            <span class="${badge.cls}">${badge.label}</span>
            <h3>${escapeHtml(game.title)}</h3>
            <div class="game-genre">${escapeHtml(game.genre)} · ~${game.storageGB} GB</div>
          </div>
          <span class="rating ${specs.ratingClass}">${specs.ratingLabel}</span>
        </div>
        <div class="spec-grid">
          <div class="spec-item"><span>Est. FPS</span><strong>${specs.fps} FPS</strong></div>
          <div class="spec-item"><span>Scale</span><strong>${specs.isOG ? `${specs.ogScale}x OG` : `${specs.x360Scale}x 360`}</strong></div>
          <div class="spec-item"><span>${specs.isOG ? "Console RAM" : "MetalFX"}</span><strong>${specs.isOG ? `${specs.ogRAM} MB` : specs.metalFX}</strong></div>
          <div class="spec-item"><span>Safe JIT Cache</span><strong>${specs.jitMB} MB</strong></div>
        </div>
        <div class="game-reqs"><strong>Min:</strong> ${escapeHtml(game.minSpec)} · <strong>Rec:</strong> ${escapeHtml(game.recSpec)}</div>
        <div class="game-actions">
          <button type="button" class="btn btn-primary btn-sm" data-action="cfg">Download Config</button>
          <button type="button" class="btn btn-secondary btn-sm" data-action="modal">Get Game &amp; Specs</button>
        </div>
      `;
      card.querySelector('[data-action="cfg"]').addEventListener("click", () => {
        const cfg = buildConfigFile(game, specs);
        triggerDownload(cfg.filename, cfg.content, cfg.mime);
      });
      card.querySelector('[data-action="modal"]').addEventListener("click", () => openModal(game, specs));
      gamesGrid.appendChild(card);
    }
  }

  function openModal(game, specs) {
    modalGame = { game, specs };
    const badge = genBadge(game.gen);
    const modalGen = document.getElementById("modal-gen");
    modalGen.className = badge.cls;
    modalGen.textContent = badge.label;
    document.getElementById("modal-title").textContent = game.title;

    const folderPath = specs.isOG
      ? "Files → On My iPad → XPad → XboxOriginal → ROMs"
      : "Files → On My iPad → XPad → Xbox360 → ROMs";

    const extraLink = document.getElementById("modal-extra-link");
    if (game.externalUrl) {
      extraLink.href = game.externalUrl;
      extraLink.textContent = game.externalLabel || "Open Project";
    } else {
      extraLink.href = latestReleaseUrl;
      extraLink.textContent = "Download XPad.ipa";
    }

    document.getElementById("modal-body").innerHTML = `
      <p>${escapeHtml(game.notes)}</p>
      <div>
        <h4>Recommended Specs for ${escapeHtml(specs.profile.label)}</h4>
        <div class="spec-grid">
          <div class="spec-item"><span>Expected Performance</span><strong>${specs.fps} FPS</strong></div>
          <div class="spec-item"><span>Resolution Scale</span><strong>${specs.isOG ? `${specs.ogScale}x (MoltenVK)` : `${specs.x360Scale}x (Metal)`}</strong></div>
          <div class="spec-item"><span>${specs.isOG ? "OG Console RAM" : "MetalFX Upscaling"}</span><strong>${specs.isOG ? `${specs.ogRAM} MB` : specs.metalFX}</strong></div>
          <div class="spec-item"><span>JIT Cache (${specs.isPaid ? "Paid ID" : "Free ID"})</span><strong>${specs.jitMB} MB</strong></div>
          <div class="spec-item"><span>Readback Resolve</span><strong>${specs.isOG ? "N/A (OG Xbox)" : specs.readback ? "On" : "Off"}</strong></div>
          <div class="spec-item"><span>Storage Needed</span><strong>~${game.storageGB} GB</strong></div>
        </div>
      </div>
      <div>
        <h4>How to Add &amp; Run on iPad (Legal Self-Dump)</h4>
        <ol>
          <li>${game.externalUrl ? `Download the free open-source files directly from <strong>${escapeHtml(game.title)}</strong> on GitHub.` : `Dump your own legally owned ${badge.label} title as <code>${specs.isOG ? ".xiso / .iso" : ".iso / .xex / .xbla"}</code>.`}</li>
          <li>Copy the file into <code>${folderPath}</code> (or tap <strong>+ Add Game</strong> inside XPad).</li>
          <li>Click <strong>Download Recommended Config</strong> below and apply those exact settings in <strong>XPad → Console Settings</strong>.</li>
          <li>Ensure <strong>LocalDevVPN</strong> is ON and launch — XPad arms Built-In StikJIT automatically.</li>
        </ol>
      </div>
    `;

    modalBackdrop.hidden = false;
    modalBackdrop.setAttribute("aria-hidden", "false");
  }

  function closeModal() {
    modalBackdrop.hidden = true;
    modalBackdrop.setAttribute("aria-hidden", "true");
    modalGame = null;
  }

  function escapeHtml(str) {
    return String(str)
      .replace(/&/g, "&amp;")
      .replace(/</g, "&lt;")
      .replace(/>/g, "&gt;")
      .replace(/"/g, "&quot;");
  }

  // Theme switcher
  document.querySelectorAll("[data-set-theme]").forEach((btn) => {
    btn.addEventListener("click", () => {
      const theme = btn.getAttribute("data-set-theme");
      document.documentElement.setAttribute("data-theme", theme);
      document.querySelectorAll("[data-set-theme]").forEach((b) => b.classList.toggle("active", b === btn));
    });
  });

  // Generation chips
  document.querySelectorAll(".chip[data-gen]").forEach((chip) => {
    chip.addEventListener("click", () => {
      activeGen = chip.getAttribute("data-gen");
      document.querySelectorAll(".chip[data-gen]").forEach((c) => c.classList.toggle("active", c === chip));
      renderGames();
    });
  });

  // Filter & sort listeners
  deviceSelect.addEventListener("change", renderGames);
  signingSelect.addEventListener("change", renderGames);
  if (sortSelect) sortSelect.addEventListener("change", renderGames);
  searchInput.addEventListener("input", renderGames);

  // Modal listeners
  document.getElementById("modal-close").addEventListener("click", closeModal);
  modalBackdrop.addEventListener("click", (e) => {
    if (e.target === modalBackdrop) closeModal();
  });
  document.addEventListener("keydown", (e) => {
    if (e.key === "Escape" && !modalBackdrop.hidden) closeModal();
  });
  document.getElementById("modal-download-cfg").addEventListener("click", () => {
    if (!modalGame) return;
    const cfg = buildConfigFile(modalGame.game, modalGame.specs);
    triggerDownload(cfg.filename, cfg.content, cfg.mime);
  });

  // Initial render
  document.getElementById("count-all").textContent = String(GAMES.length);
  renderGames();

  // Live GitHub Releases check
  (async function fetchLatestRelease() {
    const heroBtn = document.getElementById("download-btn");
    const cardBtn = document.getElementById("download-btn-card");
    const meta = document.getElementById("release-meta");
    try {
      const res = await fetch(RELEASES_API);
      if (!res.ok) {
        meta.textContent = "CI build in progress — view Actions for live XPad.ipa build status.";
        return;
      }
      const rel = await res.json();
      const ipa = (rel.assets || []).find((a) => a.name && a.name.endsWith(".ipa"));
      if (ipa && ipa.browser_download_url) {
        latestReleaseUrl = ipa.browser_download_url;
        heroBtn.href = latestReleaseUrl;
        heroBtn.textContent = `Download ${ipa.name} (${rel.tag_name})`;
        cardBtn.href = latestReleaseUrl;
        cardBtn.textContent = `Download ${ipa.name}`;
        const mb = (ipa.size / (1024 * 1024)).toFixed(1);
        meta.textContent = `Latest: ${rel.name || rel.tag_name} · ${mb} MB · Published ${new Date(rel.published_at).toLocaleDateString()}`;
      } else {
        meta.textContent = `Latest release ${rel.tag_name} has no .ipa asset yet — check GitHub Actions.`;
      }
    } catch {
      meta.textContent = "View Releases on GitHub for the latest XPad.ipa build.";
    }
  })();
})();
