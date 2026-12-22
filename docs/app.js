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

  // Curated catalog (14 entries: 6 Original Xbox, 7 Xbox 360, 1 Free Open-Source Homebrew)
  const GAMES = [
    {
      slug: "halo-ce",
      title: "Halo: Combat Evolved",
      gen: "og",
      genre: "Sci-Fi FPS",
      storageGB: 3.1,
      minSpec: "A16 · 6 GB · JIT",
      recSpec: "M1+ · 8 GB · 2x",
      notes: "Smooth on A16 at 1x and razor-sharp at 2x–3x on M-series iPads with disk shader caching enabled.",
      fpsByTier: { "a16-6": "45–60", "m13-8": "60", "m45-8": "60", "m15-16": "60" },
      weight: 1,
    },
    {
      slug: "halo-2",
      title: "Halo 2",
      gen: "og",
      genre: "Sci-Fi FPS",
      storageGB: 4.5,
      minSpec: "A16 · 6 GB · JIT",
      recSpec: "M2+ · 8 GB · 2x",
      notes: "Keep shader cache ON to eliminate first-load stutter during campaign cinematics.",
      fpsByTier: { "a16-6": "35–50", "m13-8": "50–60", "m45-8": "60", "m15-16": "60" },
      weight: 2,
    },
    {
      slug: "jet-set-radio-future",
      title: "Jet Set Radio Future",
      gen: "og",
      genre: "Action / Skating",
      storageGB: 3.4,
      minSpec: "A16 · 6 GB · JIT",
      recSpec: "M1+ · 8 GB · 2x",
      notes: "Cel-shaded visuals scale beautifully on MoltenVK/Metal at 2x–3x.",
      fpsByTier: { "a16-6": "40–55", "m13-8": "55–60", "m45-8": "60", "m15-16": "60" },
      weight: 1,
    },
    {
      slug: "ninja-gaiden-black",
      title: "Ninja Gaiden Black",
      gen: "og",
      genre: "Action / Hack & Slash",
      storageGB: 6.1,
      minSpec: "A16 · 6 GB · JIT",
      recSpec: "M1+ · 8 GB · 2x",
      notes: "Fast 60 FPS target — use 1x scale on A16 for tight combat frame pacing.",
      fpsByTier: { "a16-6": "35–50", "m13-8": "55–60", "m45-8": "60", "m15-16": "60" },
      weight: 2,
    },
    {
      slug: "forza-motorsport",
      title: "Forza Motorsport",
      gen: "og",
      genre: "Racing Sim",
      storageGB: 5.2,
      minSpec: "M1 · 8 GB · JIT",
      recSpec: "M3+ · 8/16 GB · 2x",
      notes: "Heavy NV2A reflections benefit heavily from M-series GPU bandwidth and 128 MB RAM toggle.",
      fpsByTier: { "a16-6": "25–35", "m13-8": "40–55", "m45-8": "55–60", "m15-16": "60" },
      weight: 3,
    },
    {
      slug: "fable-tlc",
      title: "Fable: The Lost Chapters",
      gen: "og",
      genre: "Action RPG",
      storageGB: 4.3,
      minSpec: "A16 · 6 GB · JIT",
      recSpec: "M1+ · 8 GB · 2x",
      notes: "Great handheld RPG pick with low VRAM overhead and responsive virtual Duke layout.",
      fpsByTier: { "a16-6": "45–60", "m13-8": "60", "m45-8": "60", "m15-16": "60" },
      weight: 1,
    },
    {
      slug: "halo-3",
      title: "Halo 3",
      gen: "x360",
      genre: "Sci-Fi FPS",
      storageGB: 6.4,
      minSpec: "M1 · 8 GB · TXM JIT",
      recSpec: "M4/M5 · 16 GB · 1.5x–2x",
      notes: "Enable MetalFX upscaling and keep JIT cache clamped on Free Apple ID installs.",
      fpsByTier: { "a16-6": "15–24", "m13-8": "28–40", "m45-8": "40–55", "m15-16": "55–60" },
      weight: 3,
    },
    {
      slug: "gears-of-war",
      title: "Gears of War",
      gen: "x360",
      genre: "Tactical TPS",
      storageGB: 6.8,
      minSpec: "M1 · 8 GB · TXM JIT",
      recSpec: "M3+ · 16 GB · 1.5x",
      notes: "Unreal Engine 3 title; MetalFX Balanced on A16 or Quality on M-series keeps visuals sharp.",
      fpsByTier: { "a16-6": "18–25", "m13-8": "30–45", "m45-8": "45–60", "m15-16": "60" },
      weight: 3,
    },
    {
      slug: "forza-horizon",
      title: "Forza Horizon",
      gen: "x360",
      genre: "Open-World Racing",
      storageGB: 7.3,
      minSpec: "M2 · 8 GB · TXM JIT",
      recSpec: "M4/M5 · 16 GB · 1.5x–2x",
      notes: "Demanding streaming world — 16 GB M-series iPad Pro with Readback Resolve recommended.",
      fpsByTier: { "a16-6": "12–20", "m13-8": "22–32", "m45-8": "32–45", "m15-16": "45–60" },
      weight: 3,
    },
    {
      slug: "minecraft-x360",
      title: "Minecraft: Xbox 360 Edition",
      gen: "x360",
      genre: "Sandbox / Survival",
      storageGB: 0.4,
      minSpec: "A16 · 6 GB · JIT",
      recSpec: "M1+ · 8 GB · 1.25x–2x",
      notes: "One of the lightest Xbox 360 titles — super playable even on 6 GB iPad A16!",
      fpsByTier: { "a16-6": "40–60", "m13-8": "60", "m45-8": "60", "m15-16": "60" },
      weight: 1,
    },
    {
      slug: "left-4-dead-2",
      title: "Left 4 Dead 2",
      gen: "x360",
      genre: "Co-op FPS",
      storageGB: 5.5,
      minSpec: "M1 · 8 GB · JIT",
      recSpec: "M2+ · 8/16 GB · 1.5x",
      notes: "Source Engine title runs strongly on ARM64 PowerPC JIT once initial shaders compile.",
      fpsByTier: { "a16-6": "22–32", "m13-8": "38–52", "m45-8": "50–60", "m15-16": "60" },
      weight: 2,
    },
    {
      slug: "sonic-unleashed",
      title: "Sonic Unleashed",
      gen: "x360",
      genre: "Platformer / Speed",
      storageGB: 6.2,
      minSpec: "M1 · 8 GB · JIT",
      recSpec: "M4/M5 · 16 GB · 1.5x",
      notes: "Disable Readback Resolve on 6–8 GB devices for faster daytime stage frame rates.",
      fpsByTier: { "a16-6": "18–26", "m13-8": "30–45", "m45-8": "45–60", "m15-16": "60" },
      weight: 2,
    },
    {
      slug: "red-dead-redemption",
      title: "Red Dead Redemption",
      gen: "x360",
      genre: "Open-World Action",
      storageGB: 7.1,
      minSpec: "M2 · 8 GB · High-Mem Rec.",
      recSpec: "M4/M5 · 16 GB · 1.5x–2x",
      notes: "Very heavy title — paid high-memory entitlement + 16 GB M-series iPad strongly recommended.",
      fpsByTier: { "a16-6": "10–16", "m13-8": "20–30", "m45-8": "28–40", "m15-16": "40–55" },
      weight: 3,
    },
    {
      slug: "nxdk-homebrew",
      title: "NXDK Open-Source Homebrew Suite",
      gen: "homebrew",
      genre: "Free Legal Samples & Demos",
      storageGB: 0.05,
      minSpec: "A16 · 6 GB",
      recSpec: "Any iPad A16–M5",
      notes: "100% legal open-source Original Xbox SDK & test samples — ideal for verifying your xemu + MoltenVK setup.",
      fpsByTier: { "a16-6": "60", "m13-8": "60", "m45-8": "60", "m15-16": "60" },
      weight: 0,
      externalUrl: "https://github.com/XboxDev/nxdk",
      externalLabel: "Get Free Homebrew on GitHub",
    },
  ];

  let latestReleaseUrl = DEFAULT_RELEASES_URL;
  let activeGen = "all";
  let modalGame = null;

  const deviceSelect = document.getElementById("device-select");
  const signingSelect = document.getElementById("signing-select");
  const searchInput = document.getElementById("game-search");
  const gamesGrid = document.getElementById("games-grid");
  const profileBanner = document.getElementById("active-profile-banner");
  const modalBackdrop = document.getElementById("game-modal");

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
          generation: "Xbox 360",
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
    return { cls: "badge badge-hb", label: "Free Homebrew" };
  }

  function renderGames() {
    const tierKey = deviceSelect.value;
    const signing = signingSelect.value;
    const query = searchInput.value.trim().toLowerCase();
    const profile = DEVICE_PROFILES[tierKey];

    profileBanner.textContent = `Active: ${profile.label} · ${signing === "paid" ? "High-Mem Ent." : `Free ID JIT cap ${profile.jitFree} MB`}`;

    const filtered = GAMES.filter((g) => {
      if (activeGen !== "all" && g.gen !== activeGen) return false;
      if (!query) return true;
      return (
        g.title.toLowerCase().includes(query) ||
        g.genre.toLowerCase().includes(query) ||
        g.notes.toLowerCase().includes(query)
      );
    });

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
          <li>${game.externalUrl ? `Download the free open-source sample package from <strong>XboxDev/nxdk</strong> on GitHub.` : `Dump your own legally owned ${badge.label} disc as <code>${specs.isOG ? ".xiso / .iso" : ".iso / .xex / .xbla"}</code>.`}</li>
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

  // Theme switcher (preview XPad's 3 Xbox Dashboard themes live on the website)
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

  // Filter listeners
  deviceSelect.addEventListener("change", renderGames);
  signingSelect.addEventListener("change", renderGames);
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
