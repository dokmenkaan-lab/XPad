(function () {
  const RELEASES_API = "https://api.github.com/repos/dokmenkaan-lab/XPad/releases/latest";
  const DEFAULT_RELEASES_URL = "https://github.com/dokmenkaan-lab/XPad/releases";

  const DEVICE_PROFILES = {
    "a16-6": { label: "iPad (A16), 6 GB", short: "A16 6 GB", ramGB: 6, ogScale: 1, ogRAM: 64, x360Scale: 1.0, metalFX: "Balanced", jitFree: 64, jitPaid: 96, readback: false, targetFPS: 60 },
    "m13-8": { label: "iPad Air / Pro (M1–M3), 8 GB", short: "M1–M3 8 GB", ramGB: 8, ogScale: 2, ogRAM: 64, x360Scale: 1.25, metalFX: "Quality", jitFree: 96, jitPaid: 128, readback: false, targetFPS: 60 },
    "m45-8": { label: "iPad Air / Pro (M4–M5), 8 GB", short: "M4–M5 8 GB", ramGB: 8, ogScale: 2, ogRAM: 128, x360Scale: 1.5, metalFX: "Quality", jitFree: 96, jitPaid: 128, readback: true, targetFPS: 120 },
    "m15-16": { label: "iPad Pro (M1–M5), 16 GB", short: "M1–M5 16 GB", ramGB: 16, ogScale: 3, ogRAM: 128, x360Scale: 2.0, metalFX: "Quality", jitFree: 128, jitPaid: 256, readback: true, targetFPS: 120 },
  };

  // 48 entries: 18 Original Xbox, 22 Xbox 360, 5 XBLA, 3 open-source homebrew suites
  const GAMES = [
    // Original Xbox (18)
    { slug: "halo-ce", title: "Halo: Combat Evolved", gen: "og", genre: "FPS", storageGB: 3.1, minSpec: "A16, 6 GB", recSpec: "M1+, 8 GB", notes: "Runs well on A16 at 1x and scales cleanly to 2x–3x on M-series iPads with shader caching on.", fpsByTier: { "a16-6": "45–60", "m13-8": "60", "m45-8": "60", "m15-16": "60" }, weight: 1 },
    { slug: "halo-2", title: "Halo 2", gen: "og", genre: "FPS", storageGB: 4.5, minSpec: "A16, 6 GB", recSpec: "M2+, 8 GB", notes: "Leave disk shader cache enabled to reduce hitching during campaign cutscenes.", fpsByTier: { "a16-6": "35–50", "m13-8": "50–60", "m45-8": "60", "m15-16": "60" }, weight: 2 },
    { slug: "jet-set-radio-future", title: "Jet Set Radio Future", gen: "og", genre: "Action", storageGB: 3.4, minSpec: "A16, 6 GB", recSpec: "M1+, 8 GB", notes: "Cel-shaded art holds up well at 2x–3x over MoltenVK.", fpsByTier: { "a16-6": "40–55", "m13-8": "55–60", "m45-8": "60", "m15-16": "60" }, weight: 1 },
    { slug: "ninja-gaiden-black", title: "Ninja Gaiden Black", gen: "og", genre: "Action", storageGB: 6.1, minSpec: "A16, 6 GB", recSpec: "M1+, 8 GB", notes: "Stay at 1x on A16 to keep combat frame pacing steady.", fpsByTier: { "a16-6": "35–50", "m13-8": "55–60", "m45-8": "60", "m15-16": "60" }, weight: 2 },
    { slug: "forza-motorsport", title: "Forza Motorsport", gen: "og", genre: "Racing", storageGB: 5.2, minSpec: "M1, 8 GB", recSpec: "M3+, 8–16 GB", notes: "Heavy NV2A reflections; M-series GPUs and 128 MB RAM mode help noticeably.", fpsByTier: { "a16-6": "25–35", "m13-8": "40–55", "m45-8": "55–60", "m15-16": "60" }, weight: 3 },
    { slug: "fable-tlc", title: "Fable: The Lost Chapters", gen: "og", genre: "Action RPG", storageGB: 4.3, minSpec: "A16, 6 GB", recSpec: "M1+, 8 GB", notes: "Light VRAM usage and comfortable with on-screen or Bluetooth controls.", fpsByTier: { "a16-6": "45–60", "m13-8": "60", "m45-8": "60", "m15-16": "60" }, weight: 1 },
    { slug: "star-wars-kotor", title: "Star Wars: Knights of the Old Republic", gen: "og", genre: "RPG", storageGB: 3.9, minSpec: "A16, 6 GB", recSpec: "M1+, 8 GB", notes: "Turn-based combat works great with touch controls.", fpsByTier: { "a16-6": "45–60", "m13-8": "60", "m45-8": "60", "m15-16": "60" }, weight: 1 },
    { slug: "star-wars-kotor-2", title: "Star Wars: KOTOR II", gen: "og", genre: "RPG", storageGB: 4.2, minSpec: "A16, 6 GB", recSpec: "M1+, 8 GB", notes: "Easy on the GPU; crisp at 2x–3x on M-series iPads.", fpsByTier: { "a16-6": "45–60", "m13-8": "60", "m45-8": "60", "m15-16": "60" }, weight: 1 },
    { slug: "burnout-3-takedown", title: "Burnout 3: Takedown", gen: "og", genre: "Racing", storageGB: 2.8, minSpec: "A16, 6 GB", recSpec: "M1+, 8 GB", notes: "Keep VSync enabled for steady 60 FPS arcade racing.", fpsByTier: { "a16-6": "38–52", "m13-8": "55–60", "m45-8": "60", "m15-16": "60" }, weight: 2 },
    { slug: "splinter-cell-chaos-theory", title: "Splinter Cell: Chaos Theory", gen: "og", genre: "Stealth", storageGB: 4.1, minSpec: "M1, 8 GB", recSpec: "M2+, 8–16 GB", notes: "Dynamic shadows can stutter on first visit while shaders compile.", fpsByTier: { "a16-6": "28–40", "m13-8": "48–60", "m45-8": "58–60", "m15-16": "60" }, weight: 2 },
    { slug: "panzer-dragoon-orta", title: "Panzer Dragoon Orta", gen: "og", genre: "Shooter", storageGB: 3.3, minSpec: "A16, 6 GB", recSpec: "M1+, 8 GB", notes: "Scales cleanly up to 3x on M1–M5 iPad Pro screens.", fpsByTier: { "a16-6": "40–55", "m13-8": "55–60", "m45-8": "60", "m15-16": "60" }, weight: 1 },
    { slug: "gta-san-andreas-og", title: "Grand Theft Auto: San Andreas", gen: "og", genre: "Open World", storageGB: 4.1, minSpec: "A16, 6 GB", recSpec: "M1+, 8 GB", notes: "Use 1x on A16 or 2x–3x on M-series iPads.", fpsByTier: { "a16-6": "35–50", "m13-8": "55–60", "m45-8": "60", "m15-16": "60" }, weight: 2 },
    { slug: "project-gotham-racing-2", title: "Project Gotham Racing 2", gen: "og", genre: "Racing", storageGB: 4.7, minSpec: "M1, 8 GB", recSpec: "M3+, 8–16 GB", notes: "Reflections benefit from 128 MB RAM mode when available.", fpsByTier: { "a16-6": "25–36", "m13-8": "45–58", "m45-8": "55–60", "m15-16": "60" }, weight: 2 },
    { slug: "psychonauts", title: "Psychonauts", gen: "og", genre: "Platformer", storageGB: 3.2, minSpec: "A16, 6 GB", recSpec: "M1+, 8 GB", notes: "Low CPU/GPU load across every supported iPad.", fpsByTier: { "a16-6": "42–58", "m13-8": "60", "m45-8": "60", "m15-16": "60" }, weight: 1 },
    { slug: "dead-or-alive-3", title: "Dead or Alive 3", gen: "og", genre: "Fighting", storageGB: 2.4, minSpec: "A16, 6 GB", recSpec: "M1+, 8 GB", notes: "Fast load times and steady 60 FPS rounds.", fpsByTier: { "a16-6": "48–60", "m13-8": "60", "m45-8": "60", "m15-16": "60" }, weight: 1 },
    { slug: "crimson-skies", title: "Crimson Skies: High Road to Revenge", gen: "og", genre: "Flight Combat", storageGB: 3.6, minSpec: "A16, 6 GB", recSpec: "M1+, 8 GB", notes: "Vulkan/MoltenVK renderer avoids old OpenGL HUD glitches.", fpsByTier: { "a16-6": "38–52", "m13-8": "55–60", "m45-8": "60", "m15-16": "60" }, weight: 1 },
    { slug: "ssx-3", title: "SSX 3", gen: "og", genre: "Sports", storageGB: 2.7, minSpec: "A16, 6 GB", recSpec: "M1+, 8 GB", notes: "Runs comfortably at 2x on M1–M5.", fpsByTier: { "a16-6": "42–56", "m13-8": "58–60", "m45-8": "60", "m15-16": "60" }, weight: 1 },
    { slug: "conker-live-reloaded", title: "Conker: Live & Reloaded", gen: "og", genre: "Platformer", storageGB: 4.9, minSpec: "M1, 8 GB", recSpec: "M3+, 8–16 GB", notes: "Dense fur shaders run much steadier on M-series than A16.", fpsByTier: { "a16-6": "22–34", "m13-8": "42–56", "m45-8": "55–60", "m15-16": "60" }, weight: 3 },
    { slug: "jade-empire", title: "Jade Empire", gen: "og", genre: "Action RPG", storageGB: 5.4, minSpec: "A16, 6 GB", recSpec: "M1+, 8 GB", notes: "Classic BioWare martial-arts RPG; smooth frame pacing on A16 and M-series.", fpsByTier: { "a16-6": "44–58", "m13-8": "60", "m45-8": "60", "m15-16": "60" }, weight: 1 },
    { slug: "morrowind", title: "The Elder Scrolls III: Morrowind", gen: "og", genre: "RPG", storageGB: 1.8, minSpec: "A16, 6 GB", recSpec: "Any iPad", notes: "Compact 1.8 GB image; 128 MB RAM mode cuts loading times dramatically.", fpsByTier: { "a16-6": "48–60", "m13-8": "60", "m45-8": "60", "m15-16": "60" }, weight: 1 },
    { slug: "outrun-2", title: "OutRun 2", gen: "og", genre: "Racing", storageGB: 2.3, minSpec: "A16, 6 GB", recSpec: "M1+, 8 GB", notes: "Arcade 60 FPS classic; gorgeous at 2x–3x over MoltenVK.", fpsByTier: { "a16-6": "45–60", "m13-8": "60", "m45-8": "60", "m15-16": "60" }, weight: 1 },
    { slug: "battlefront-2-og", title: "Star Wars: Battlefront II", gen: "og", genre: "Shooter", storageGB: 3.5, minSpec: "A16, 6 GB", recSpec: "M1+, 8 GB", notes: "Instant Action battles run smoothly at 1x on A16 and 2x+ on M-series.", fpsByTier: { "a16-6": "42–58", "m13-8": "60", "m45-8": "60", "m15-16": "60" }, weight: 1 },
    { slug: "nfs-underground-2", title: "Need for Speed: Underground 2", gen: "og", genre: "Racing", storageGB: 3.1, minSpec: "A16, 6 GB", recSpec: "M1+, 8 GB", notes: "Keep shader cache enabled for stutter-free neon street races.", fpsByTier: { "a16-6": "34–48", "m13-8": "52–60", "m45-8": "60", "m15-16": "60" }, weight: 2 },
    { slug: "oddworld-strangers-wrath", title: "Oddworld: Stranger's Wrath", gen: "og", genre: "Action", storageGB: 2.9, minSpec: "A16, 6 GB", recSpec: "M1+, 8 GB", notes: "Hybrid FPS/platformer that scales cleanly to 2x on M-series iPads.", fpsByTier: { "a16-6": "36–50", "m13-8": "55–60", "m45-8": "60", "m15-16": "60" }, weight: 2 },

    // Xbox 360 (24)
    { slug: "halo-3", title: "Halo 3", gen: "x360", genre: "FPS", storageGB: 6.4, minSpec: "M1, 8 GB", recSpec: "M4/M5, 16 GB", notes: "Turn on MetalFX and keep JIT cache clamped on free Apple IDs.", fpsByTier: { "a16-6": "15–24", "m13-8": "28–40", "m45-8": "40–55", "m15-16": "55–60" }, weight: 3 },
    { slug: "halo-reach", title: "Halo: Reach", gen: "x360", genre: "FPS", storageGB: 6.6, minSpec: "M2, 8 GB", recSpec: "M4/M5, 16 GB", notes: "Large outdoor battles are heavy on PowerPC JIT.", fpsByTier: { "a16-6": "12–20", "m13-8": "24–35", "m45-8": "36–50", "m15-16": "48–60" }, weight: 3 },
    { slug: "halo-3-odst", title: "Halo 3: ODST", gen: "x360", genre: "FPS", storageGB: 5.9, minSpec: "M1, 8 GB", recSpec: "M3+, 16 GB", notes: "Use MetalFX Quality on M-series iPads.", fpsByTier: { "a16-6": "16–24", "m13-8": "28–42", "m45-8": "42–56", "m15-16": "55–60" }, weight: 3 },
    { slug: "gears-of-war", title: "Gears of War", gen: "x360", genre: "Shooter", storageGB: 6.8, minSpec: "M1, 8 GB", recSpec: "M3+, 16 GB", notes: "Unreal Engine 3 title; MetalFX Balanced on A16 or Quality on M-series.", fpsByTier: { "a16-6": "18–25", "m13-8": "30–45", "m45-8": "45–60", "m15-16": "60" }, weight: 3 },
    { slug: "gears-of-war-2", title: "Gears of War 2", gen: "x360", genre: "Shooter", storageGB: 6.9, minSpec: "M2, 8 GB", recSpec: "M4/M5, 16 GB", notes: "Leave Readback Resolve off on 8 GB free-signing installs.", fpsByTier: { "a16-6": "14–22", "m13-8": "26–38", "m45-8": "40–54", "m15-16": "52–60" }, weight: 3 },
    { slug: "gears-of-war-3", title: "Gears of War 3", gen: "x360", genre: "Shooter", storageGB: 7.3, minSpec: "M2, 8 GB", recSpec: "M4/M5, 16 GB", notes: "Heavy EDRAM usage; 16 GB iPad Pro with high-mem entitlement recommended.", fpsByTier: { "a16-6": "12–18", "m13-8": "22–34", "m45-8": "36–48", "m15-16": "48–60" }, weight: 3 },
    { slug: "forza-horizon", title: "Forza Horizon", gen: "x360", genre: "Racing", storageGB: 7.3, minSpec: "M2, 8 GB", recSpec: "M4/M5, 16 GB", notes: "Heavy streaming world; 16 GB iPad Pro recommended.", fpsByTier: { "a16-6": "12–20", "m13-8": "22–32", "m45-8": "32–45", "m15-16": "45–60" }, weight: 3 },
    { slug: "forza-motorsport-4", title: "Forza Motorsport 4", gen: "x360", genre: "Racing", storageGB: 7.8, minSpec: "M2, 8 GB", recSpec: "M4/M5, 16 GB", notes: "Targets 60 FPS; works best on 120 Hz M4/M5 iPad Pros.", fpsByTier: { "a16-6": "14–22", "m13-8": "25–38", "m45-8": "38–52", "m15-16": "50–60" }, weight: 3 },
    { slug: "minecraft-x360", title: "Minecraft: Xbox 360 Edition", gen: "x360", genre: "Sandbox", storageGB: 0.4, minSpec: "A16, 6 GB", recSpec: "M1+, 8 GB", notes: "Very light 360 release and playable on 6 GB iPad A16.", fpsByTier: { "a16-6": "40–60", "m13-8": "60", "m45-8": "60", "m15-16": "60" }, weight: 1 },
    { slug: "left-4-dead-2", title: "Left 4 Dead 2", gen: "x360", genre: "FPS", storageGB: 5.5, minSpec: "M1, 8 GB", recSpec: "M2+, 8–16 GB", notes: "Source Engine runs well after initial shader compilation.", fpsByTier: { "a16-6": "22–32", "m13-8": "38–52", "m45-8": "50–60", "m15-16": "60" }, weight: 2 },
    { slug: "sonic-unleashed", title: "Sonic Unleashed", gen: "x360", genre: "Platformer", storageGB: 6.2, minSpec: "M1, 8 GB", recSpec: "M4/M5, 16 GB", notes: "Turn Readback Resolve off on 6–8 GB devices for faster daytime stages.", fpsByTier: { "a16-6": "18–26", "m13-8": "30–45", "m45-8": "45–60", "m15-16": "60" }, weight: 2 },
    { slug: "sonic-generations", title: "Sonic Generations", gen: "x360", genre: "Platformer", storageGB: 6.9, minSpec: "M1, 8 GB", recSpec: "M3+, 8–16 GB", notes: "Runs well with MetalFX Quality on M-series iPads.", fpsByTier: { "a16-6": "20–30", "m13-8": "35–48", "m45-8": "48–60", "m15-16": "60" }, weight: 2 },
    { slug: "red-dead-redemption", title: "Red Dead Redemption", gen: "x360", genre: "Open World", storageGB: 7.1, minSpec: "M2, 8 GB", recSpec: "M4/M5, 16 GB", notes: "Very heavy; paid high-mem entitlement and 16 GB RAM recommended.", fpsByTier: { "a16-6": "10–16", "m13-8": "20–30", "m45-8": "28–40", "m15-16": "40–55" }, weight: 3 },
    { slug: "gta-iv", title: "Grand Theft Auto IV", gen: "x360", genre: "Open World", storageGB: 6.7, minSpec: "M2, 8 GB", recSpec: "M4/M5, 16 GB", notes: "CPU-bound; keep resolution at 1x on 6–8 GB iPads.", fpsByTier: { "a16-6": "12–18", "m13-8": "22–32", "m45-8": "30–42", "m15-16": "42–58" }, weight: 3 },
    { slug: "gta-v-x360", title: "Grand Theft Auto V", gen: "x360", genre: "Open World", storageGB: 7.8, minSpec: "M3, 16 GB", recSpec: "M4/M5, 16 GB", notes: "Extreme memory pressure. Needs paid high-mem entitlement and 16 GB iPad Pro.", fpsByTier: { "a16-6": "8–14", "m13-8": "16–24", "m45-8": "24–34", "m15-16": "34–48" }, weight: 3 },
    { slug: "skyrim-x360", title: "The Elder Scrolls V: Skyrim", gen: "x360", genre: "RPG", storageGB: 3.9, minSpec: "M1, 8 GB", recSpec: "M3+, 16 GB", notes: "Compact 3.9 GB size; plays well on M3–M5 iPads.", fpsByTier: { "a16-6": "18–26", "m13-8": "28–40", "m45-8": "42–56", "m15-16": "55–60" }, weight: 2 },
    { slug: "cod-black-ops-2", title: "Call of Duty: Black Ops II", gen: "x360", genre: "FPS", storageGB: 7.2, minSpec: "M1, 8 GB", recSpec: "M3+, 16 GB", notes: "Campaign and Zombies benefit from a physical Xbox controller.", fpsByTier: { "a16-6": "16–25", "m13-8": "32–46", "m45-8": "46–60", "m15-16": "58–60" }, weight: 2 },
    { slug: "cod-mw2", title: "Call of Duty: Modern Warfare 2", gen: "x360", genre: "FPS", storageGB: 6.5, minSpec: "M1, 8 GB", recSpec: "M2+, 8–16 GB", notes: "Runs well on ARM64 JIT with MetalFX Quality.", fpsByTier: { "a16-6": "20–30", "m13-8": "36–50", "m45-8": "50–60", "m15-16": "60" }, weight: 2 },
    { slug: "fallout-new-vegas", title: "Fallout: New Vegas", gen: "x360", genre: "RPG", storageGB: 5.9, minSpec: "M1, 8 GB", recSpec: "M2+, 8–16 GB", notes: "V.A.T.S. makes it comfortable even on touch controls.", fpsByTier: { "a16-6": "20–28", "m13-8": "34–48", "m45-8": "48–60", "m15-16": "60" }, weight: 2 },
    { slug: "portal-2", title: "Portal 2", gen: "x360", genre: "Puzzle FPS", storageGB: 5.2, minSpec: "M1, 8 GB", recSpec: "M2+, 8–16 GB", notes: "Smooth Source Engine physics on Apple Silicon.", fpsByTier: { "a16-6": "24–36", "m13-8": "42–56", "m45-8": "55–60", "m15-16": "60" }, weight: 2 },
    { slug: "rayman-legends", title: "Rayman Legends", gen: "x360", genre: "Platformer", storageGB: 6.0, minSpec: "A16, 6 GB", recSpec: "M1+, 8 GB", notes: "Light 2D rendering runs well even on 6 GB iPad A16.", fpsByTier: { "a16-6": "38–54", "m13-8": "58–60", "m45-8": "60", "m15-16": "60" }, weight: 1 },
    { slug: "dark-souls-x360", title: "Dark Souls", gen: "x360", genre: "Action RPG", storageGB: 3.8, minSpec: "M1, 8 GB", recSpec: "M3+, 16 GB", notes: "Compact 3.8 GB dump; Bluetooth controller strongly recommended.", fpsByTier: { "a16-6": "18–26", "m13-8": "28–38", "m45-8": "40–55", "m15-16": "55–60" }, weight: 2 },
    { slug: "bioshock-x360", title: "BioShock", gen: "x360", genre: "FPS RPG", storageGB: 5.7, minSpec: "M1, 8 GB", recSpec: "M2+, 8–16 GB", notes: "Unreal Engine 2.5/3 hybrid runs steadily at 1.25x–1.5x with MetalFX Quality.", fpsByTier: { "a16-6": "20–30", "m13-8": "38–52", "m45-8": "52–60", "m15-16": "60" }, weight: 2 },
    { slug: "mass-effect-2", title: "Mass Effect 2", gen: "x360", genre: "Action RPG", storageGB: 7.0, minSpec: "M1, 8 GB", recSpec: "M3+, 16 GB", notes: "Tactical pause wheel pairs nicely with touch or controller play.", fpsByTier: { "a16-6": "18–26", "m13-8": "32–46", "m45-8": "46–60", "m15-16": "58–60" }, weight: 2 },

    // XBLA (8)
    { slug: "geometry-wars-2", title: "Geometry Wars: Retro Evolved 2", gen: "xbla", genre: "Twin-Stick", storageGB: 0.12, minSpec: "A16, 6 GB", recSpec: "Any iPad", notes: "Very light XBLA title; near locked 60 FPS on A16 and up.", fpsByTier: { "a16-6": "55–60", "m13-8": "60", "m45-8": "60", "m15-16": "60" }, weight: 1 },
    { slug: "castle-crashers", title: "Castle Crashers", gen: "xbla", genre: "Beat 'em Up", storageGB: 0.16, minSpec: "A16, 6 GB", recSpec: "Any iPad", notes: "Tiny 2D arcade download that runs cleanly everywhere.", fpsByTier: { "a16-6": "50–60", "m13-8": "60", "m45-8": "60", "m15-16": "60" }, weight: 1 },
    { slug: "trials-hd", title: "Trials HD", gen: "xbla", genre: "Racing", storageGB: 0.25, minSpec: "A16, 6 GB", recSpec: "M1+, 8 GB", notes: "Analog triggers on an Xbox controller help a lot for throttle control.", fpsByTier: { "a16-6": "45–60", "m13-8": "60", "m45-8": "60", "m15-16": "60" }, weight: 1 },
    { slug: "super-meat-boy", title: "Super Meat Boy", gen: "xbla", genre: "Platformer", storageGB: 0.14, minSpec: "A16, 6 GB", recSpec: "Any iPad", notes: "140 MB footprint and locked 60 FPS from A16 to M5.", fpsByTier: { "a16-6": "55–60", "m13-8": "60", "m45-8": "60", "m15-16": "60" }, weight: 1 },
    { slug: "shadow-complex", title: "Shadow Complex", gen: "xbla", genre: "Metroidvania", storageGB: 0.85, minSpec: "A16, 6 GB", recSpec: "M1+, 8 GB", notes: "Use MetalFX Balanced on A16 for steady frame times.", fpsByTier: { "a16-6": "36–50", "m13-8": "55–60", "m45-8": "60", "m15-16": "60" }, weight: 1 },
    { slug: "braid-xbla", title: "Braid", gen: "xbla", genre: "Puzzle Platformer", storageGB: 0.15, minSpec: "A16, 6 GB", recSpec: "Any iPad", notes: "Tiny footprint, razor-sharp painted art, locked 60 FPS everywhere.", fpsByTier: { "a16-6": "60", "m13-8": "60", "m45-8": "60", "m15-16": "60" }, weight: 1 },
    { slug: "limbo-xbla", title: "LIMBO", gen: "xbla", genre: "Puzzle Platformer", storageGB: 0.13, minSpec: "A16, 6 GB", recSpec: "Any iPad", notes: "Simple 2-button controls make it effortless on touch screen.", fpsByTier: { "a16-6": "60", "m13-8": "60", "m45-8": "60", "m15-16": "60" }, weight: 1 },
    { slug: "bionic-commando-rearmed", title: "Bionic Commando Rearmed", gen: "xbla", genre: "Action", storageGB: 0.36, minSpec: "A16, 6 GB", recSpec: "Any iPad", notes: "Crisp 2.5D action at locked 60 FPS with tiny storage use.", fpsByTier: { "a16-6": "52–60", "m13-8": "60", "m45-8": "60", "m15-16": "60" }, weight: 1 },

    // Free Open-Source Homebrew (4)
    { slug: "nxdk-homebrew", title: "NXDK Open-Source Xbox Homebrew Suite", gen: "homebrew", genre: "SDK / Samples", storageGB: 0.05, minSpec: "A16, 6 GB", recSpec: "Any iPad", notes: "Open-source Original Xbox SDK and sample binaries for testing xemu + MoltenVK.", fpsByTier: { "a16-6": "60", "m13-8": "60", "m45-8": "60", "m15-16": "60" }, weight: 0, externalUrl: "https://github.com/XboxDev/nxdk", externalLabel: "Open on GitHub" },
    { slug: "xemu-test-suite", title: "xemu Open-Source Test & Benchmark Suite", gen: "homebrew", genre: "Benchmarks", storageGB: 0.08, minSpec: "A16, 6 GB", recSpec: "Any iPad", notes: "Rendering diagnostics and tests from the xemu project.", fpsByTier: { "a16-6": "60", "m13-8": "60", "m45-8": "60", "m15-16": "60" }, weight: 0, externalUrl: "https://github.com/xemu-project/xemu", externalLabel: "Open on GitHub" },
    { slug: "xenios-research-demos", title: "Xenia Open-Source Research Demos", gen: "homebrew", genre: "Research Tools", storageGB: 0.06, minSpec: "A16, 6 GB", recSpec: "Any iPad", notes: "PowerPC JIT and Metal shader research tools from XeniOS.", fpsByTier: { "a16-6": "60", "m13-8": "60", "m45-8": "60", "m15-16": "60" }, weight: 0, externalUrl: "https://github.com/xenios-jp/XeniOS", externalLabel: "Open on GitHub" },
    { slug: "nxdk-sdl-demos", title: "NXDK SDL2 Open-Source Mini-Games", gen: "homebrew", genre: "Homebrew Games", storageGB: 0.04, minSpec: "A16, 6 GB", recSpec: "Any iPad", notes: "Community SDL2 homebrew ports & sample games built with NXDK for Original Xbox.", fpsByTier: { "a16-6": "60", "m13-8": "60", "m45-8": "60", "m15-16": "60" }, weight: 0, externalUrl: "https://github.com/XboxDev/nxdk-rdt", externalLabel: "Open on GitHub" },
  ];

  const RECOMMENDED_PACKS = [
    { id: "a16-smooth-60", title: "iPad (A16) 60 FPS Starter Pack", subtitle: "Best-running OG Xbox, XBLA & lightweight 360 hits tuned for 6 GB Jetsam headroom.", badge: "A16–M5 · 60 FPS", slugs: ["halo-ce", "fable-tlc", "star-wars-kotor", "morrowind", "minecraft-x360", "rayman-legends", "geometry-wars-2", "castle-crashers", "super-meat-boy"] },
    { id: "og-classics", title: "Original Xbox Essentials Pack", subtitle: "Iconic 2001–2005 Xbox exclusives tuned for xemu + MoltenVK with shader cache.", badge: "OG Xbox", slugs: ["halo-ce", "halo-2", "jet-set-radio-future", "ninja-gaiden-black", "burnout-3-takedown", "star-wars-kotor", "fable-tlc", "outrun-2", "dead-or-alive-3"] },
    { id: "x360-showcase", title: "Xbox 360 Showcase Pack", subtitle: "Flagship Xbox 360 campaigns balanced for ARM64 JIT + MetalFX Quality.", badge: "Xbox 360", slugs: ["halo-3", "gears-of-war", "portal-2", "left-4-dead-2", "cod-mw2", "fallout-new-vegas", "bioshock-x360", "mass-effect-2"] },
    { id: "m-series-powerhouse", title: "M1–M5 Pro 120 Hz Power Pack", subtitle: "Heavyweight open-world & showcase titles pushed to 2x–3x on 8–16 GB M-series iPads.", badge: "M4–M5 / 16 GB", slugs: ["halo-reach", "forza-horizon", "forza-motorsport-4", "red-dead-redemption", "gears-of-war-3", "gta-iv", "skyrim-x360", "conker-live-reloaded"] },
    { id: "xbla-arcade", title: "XBLA Arcade & Mini-Storage Pack", subtitle: "All 8 Xbox Live Arcade favorites under 2.2 GB total — locked 60 FPS everywhere.", badge: "XBLA · <2.2 GB", slugs: ["geometry-wars-2", "castle-crashers", "trials-hd", "super-meat-boy", "shadow-complex", "braid-xbla", "limbo-xbla", "bionic-commando-rearmed"] },
    { id: "touch-rpg", title: "Touch-Friendly RPG & Adventure Pack", subtitle: "Turn-based & tactical pause games that play comfortably on iPad touch controls.", badge: "Touch Ready", slugs: ["star-wars-kotor", "star-wars-kotor-2", "morrowind", "jade-empire", "fable-tlc", "fallout-new-vegas", "mass-effect-2", "minecraft-x360"] },
    { id: "racing-speed", title: "60 FPS Racing & Action Pack", subtitle: "High-speed arcade and sim racers across Original Xbox and Xbox 360.", badge: "Racing", slugs: ["burnout-3-takedown", "outrun-2", "nfs-underground-2", "forza-motorsport", "project-gotham-racing-2", "forza-horizon", "forza-motorsport-4", "trials-hd"] },
    { id: "homebrew-starter", title: "Free Open-Source & Homebrew Pack", subtitle: "100% legal open-source SDK samples, NV2A benchmarks & XeniOS shader tests.", badge: "Open Source", slugs: ["nxdk-homebrew", "xemu-test-suite", "xenios-research-demos", "nxdk-sdl-demos"] },
  ];

  let latestReleaseUrl = DEFAULT_RELEASES_URL;
  let activeGen = "all";
  let activePackId = null;
  let modalGame = null;

  const deviceSelect = document.getElementById("device-select");
  const signingSelect = document.getElementById("signing-select");
  const sortSelect = document.getElementById("sort-select");
  const searchInput = document.getElementById("game-search");
  const tbody = document.getElementById("games-tbody");
  const packsGrid = document.getElementById("packs-grid");
  const profileBanner = document.getElementById("active-profile-banner");
  const previewStatus = document.getElementById("preview-status");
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

    let ratingLabel = "Great";
    let ratingClass = "status-optimal";
    if (game.gen === "homebrew") {
      ratingLabel = "Open Source";
      ratingClass = "status-free";
    } else if (game.weight === 3 && tierKey === "a16-6") {
      ratingLabel = "Heavy";
      ratingClass = "status-heavy";
    } else if (game.weight === 3 && tierKey === "m13-8") {
      ratingLabel = "Playable";
      ratingClass = "status-playable";
    } else if (game.weight === 2 && tierKey === "a16-6") {
      ratingLabel = "Playable";
      ratingClass = "status-playable";
    }

    const summary = isOG
      ? `${ogScale}x · ${ogRAM} MB RAM · ${jitMB} MB JIT`
      : `${x360Scale}x · MetalFX ${metalFX} · ${jitMB} MB JIT${readback ? " · Readback" : ""}`;

    return { isOG, fps: game.fpsByTier[tierKey] || "30–60", ogScale, ogRAM, x360Scale, metalFX, jitMB, readback, targetFPS: profile.targetFPS, ratingLabel, ratingClass, summary, profile, isPaid };
  }

  function buildConfigFile(game, specs) {
    if (specs.isOG) {
      return {
        filename: `xemu-${game.slug}.toml`,
        mime: "text/plain",
        content: [
          `# XPad config for ${game.title}`,
          `# Profile: ${specs.profile.label} (${specs.isPaid ? "Paid / High-Mem" : "Free Apple ID"})`,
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
          generation: game.gen === "xbla" ? "XBLA" : "Xbox 360",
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
          importFolder: "On My iPad/XPad/Xbox360/ROMs",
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

  function genMeta(gen) {
    if (gen === "og") return { cls: "sys-tag sys-og", label: "OG Xbox" };
    if (gen === "x360") return { cls: "sys-tag sys-x360", label: "Xbox 360" };
    if (gen === "xbla") return { cls: "sys-tag sys-xbla", label: "XBLA" };
    return { cls: "sys-tag sys-homebrew", label: "Homebrew" };
  }

  function renderPacks() {
    if (!packsGrid) return;
    const tierKey = deviceSelect.value;
    const signing = signingSelect.value;
    const profile = DEVICE_PROFILES[tierKey];
    const gameBySlug = Object.fromEntries(GAMES.map((g) => [g.slug, g]));

    packsGrid.innerHTML = "";
    for (const pack of RECOMMENDED_PACKS) {
      const packGames = pack.slugs.map((s) => gameBySlug[s]).filter(Boolean);
      const totalGB = packGames.reduce((sum, g) => sum + g.storageGB, 0).toFixed(1);
      const isSelected = activePackId === pack.id;

      const card = document.createElement("div");
      card.className = `pack-card${isSelected ? " pack-active" : ""}`;
      card.innerHTML = `
        <div class="pack-head">
          <div class="pack-title">${escapeHtml(pack.title)}</div>
          <span class="pack-badge">${escapeHtml(pack.badge)}</span>
        </div>
        <p class="pack-sub">${escapeHtml(pack.subtitle)}</p>
        <div class="pack-meta">${packGames.length} games · ${totalGB} GB · ${escapeHtml(profile.short)}</div>
        <div class="pack-actions">
          <button type="button" class="row-btn row-btn-main" data-pack-filter>${isSelected ? "Show All" : "Filter Pack"}</button>
          <button type="button" class="row-btn" data-pack-download>Pack Preset</button>
        </div>
      `;

      card.querySelector("[data-pack-filter]").addEventListener("click", () => {
        activePackId = isSelected ? null : pack.id;
        renderPacks();
        renderGames();
        if (activePackId) {
          document.getElementById("games-menu")?.scrollIntoView({ behavior: "smooth" });
        }
      });

      card.querySelector("[data-pack-download]").addEventListener("click", () => {
        const bundle = {
          pack: pack.title,
          deviceProfile: profile.label,
          signingMode: signing === "paid" ? "paid-high-memory" : "free-apple-id",
          games: packGames.map((g) => {
            const s = computeTunedSpecs(g, tierKey, signing);
            return {
              title: g.title,
              system: g.gen,
              expectedFPS: s.fps,
              recommended: s.summary,
            };
          }),
        };
        triggerDownload(`xpad-pack-${pack.id}-${tierKey}.json`, JSON.stringify(bundle, null, 2), "application/json");
      });

      packsGrid.appendChild(card);
    }
  }

  function renderGames() {
    const tierKey = deviceSelect.value;
    const signing = signingSelect.value;
    const sortBy = sortSelect.value;
    const query = searchInput.value.trim().toLowerCase();
    const profile = DEVICE_PROFILES[tierKey];
    const activePack = activePackId ? RECOMMENDED_PACKS.find((p) => p.id === activePackId) : null;
    const activePackSet = activePack ? new Set(activePack.slugs) : null;

    if (previewStatus) {
      previewStatus.textContent = `TXM Ready · ${profile.short}`;
    }

    const filtered = GAMES.filter((g) => {
      if (activePackSet && !activePackSet.has(g.slug)) return false;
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

    const packNote = activePack ? ` · Pack: ${activePack.title}` : "";
    profileBanner.textContent = `${filtered.length} of ${GAMES.length} games${packNote} · ${profile.short} (${signing === "paid" ? "paid ent." : `${profile.jitFree} MB JIT cap`})`;

    if (filtered.length === 0) {
      tbody.innerHTML = `<tr><td colspan="6" class="empty-row">No matches for "${escapeHtml(query)}".</td></tr>`;
      return;
    }

    tbody.innerHTML = "";
    for (const game of filtered) {
      const specs = computeTunedSpecs(game, tierKey, signing);
      const gm = genMeta(game.gen);
      const tr = document.createElement("tr");
      tr.innerHTML = `
        <td>
          <div class="game-name">${escapeHtml(game.title)}</div>
          <div class="game-meta">${escapeHtml(game.genre)} · ${game.storageGB} GB · min ${escapeHtml(game.minSpec)}</div>
        </td>
        <td><span class="${gm.cls}">${gm.label}</span></td>
        <td><span class="status-tag ${specs.ratingClass}">${specs.ratingLabel}</span></td>
        <td class="fps-cell">${specs.fps}</td>
        <td class="rec-cell">${escapeHtml(specs.summary)}</td>
        <td class="col-actions">
          <div class="row-actions">
            <button type="button" class="row-btn row-btn-main" data-action="cfg">Config</button>
            <button type="button" class="row-btn" data-action="modal">Setup</button>
          </div>
        </td>
      `;
      tr.querySelector('[data-action="cfg"]').addEventListener("click", () => {
        const cfg = buildConfigFile(game, specs);
        triggerDownload(cfg.filename, cfg.content, cfg.mime);
      });
      tr.querySelector('[data-action="modal"]').addEventListener("click", () => openModal(game, specs));
      tbody.appendChild(tr);
    }
  }

  function openModal(game, specs) {
    modalGame = { game, specs };
    const gm = genMeta(game.gen);
    const modalGen = document.getElementById("modal-gen");
    modalGen.className = gm.cls;
    modalGen.textContent = gm.label;
    document.getElementById("modal-title").textContent = game.title;

    const folderPath = specs.isOG
      ? "On My iPad/XPad/XboxOriginal/ROMs"
      : "On My iPad/XPad/Xbox360/ROMs";

    const extraLink = document.getElementById("modal-extra-link");
    if (game.externalUrl) {
      extraLink.href = game.externalUrl;
      extraLink.textContent = game.externalLabel || "Open on GitHub";
    } else {
      extraLink.href = latestReleaseUrl;
      extraLink.textContent = "Get XPad.ipa";
    }

    document.getElementById("modal-body").innerHTML = `
      <p>${escapeHtml(game.notes)}</p>
      <table class="modal-specs">
        <tbody>
          <tr><td>iPad profile</td><td>${escapeHtml(specs.profile.label)}</td></tr>
          <tr><td>Estimated FPS</td><td>${specs.fps} FPS</td></tr>
          <tr><td>Resolution scale</td><td>${specs.isOG ? `${specs.ogScale}x (MoltenVK)` : `${specs.x360Scale}x (Metal)`}</td></tr>
          <tr><td>${specs.isOG ? "OG console RAM" : "MetalFX"}</td><td>${specs.isOG ? `${specs.ogRAM} MB` : specs.metalFX}</td></tr>
          <tr><td>JIT cache (${specs.isPaid ? "paid" : "free ID"})</td><td>${specs.jitMB} MB</td></tr>
          <tr><td>Minimum / Recommended</td><td>${escapeHtml(game.minSpec)} / ${escapeHtml(game.recSpec)}</td></tr>
          <tr><td>Approximate size</td><td>${game.storageGB} GB</td></tr>
        </tbody>
      </table>
      <ol>
        <li>${game.externalUrl ? `Download the open-source files from <strong>${escapeHtml(game.title)}</strong> on GitHub.` : `Dump your own copy of the game as <code>${specs.isOG ? ".xiso / .iso" : ".iso / .xex / .xbla"}</code>.`}</li>
        <li>Copy it to <code>${folderPath}</code> or add it with the <strong>+ Add Game</strong> button in XPad.</li>
        <li>Download the tuned config below and match those values in <strong>Console Settings</strong>.</li>
      </ol>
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

  document.querySelectorAll("[data-set-theme]").forEach((btn) => {
    btn.addEventListener("click", () => {
      const theme = btn.getAttribute("data-set-theme");
      document.documentElement.setAttribute("data-theme", theme);
      document.querySelectorAll("[data-set-theme]").forEach((b) => b.classList.toggle("active", b === btn));
    });
  });

  document.querySelectorAll(".tab[data-gen]").forEach((tab) => {
    tab.addEventListener("click", () => {
      activeGen = tab.getAttribute("data-gen");
      document.querySelectorAll(".tab[data-gen]").forEach((t) => t.classList.toggle("active", t === tab));
      renderGames();
    });
  });

  deviceSelect.addEventListener("change", () => {
    renderPacks();
    renderGames();
  });
  signingSelect.addEventListener("change", () => {
    renderPacks();
    renderGames();
  });
  sortSelect.addEventListener("change", renderGames);
  searchInput.addEventListener("input", renderGames);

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

  document.getElementById("count-all").textContent = String(GAMES.length);
  renderPacks();
  renderGames();

  (async function fetchLatestRelease() {
    const heroBtn = document.getElementById("download-btn");
    const meta = document.getElementById("release-meta");
    try {
      const res = await fetch(RELEASES_API);
      if (!res.ok) {
        meta.textContent = "First IPA build is compiling on GitHub Actions.";
        return;
      }
      const rel = await res.json();
      const ipa = (rel.assets || []).find((a) => a.name && a.name.endsWith(".ipa"));
      if (ipa && ipa.browser_download_url) {
        latestReleaseUrl = ipa.browser_download_url;
        heroBtn.href = latestReleaseUrl;
        heroBtn.textContent = `Download ${ipa.name}`;
        const mb = (ipa.size / (1024 * 1024)).toFixed(1);
        meta.textContent = `Latest release: ${rel.tag_name} · ${mb} MB · ${new Date(rel.published_at).toLocaleDateString()}`;
      } else {
        meta.textContent = `Release ${rel.tag_name} has no .ipa attached yet.`;
      }
    } catch {
      meta.textContent = "See GitHub Releases for the latest XPad.ipa.";
    }
  })();
})();
