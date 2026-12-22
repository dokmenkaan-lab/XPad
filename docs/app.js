(async function () {
  const btn = document.getElementById("download-btn");
  const meta = document.getElementById("release-meta");
  try {
    const res = await fetch("https://api.github.com/repos/dokmenkaan-lab/XPad/releases/latest");
    if (!res.ok) {
      meta.textContent = "No published IPA release yet — triggering first GitHub Actions build.";
      return;
    }
    const rel = await res.json();
    const ipa = (rel.assets || []).find((a) => a.name && a.name.endsWith(".ipa"));
    if (ipa && ipa.browser_download_url) {
      btn.href = ipa.browser_download_url;
      btn.textContent = `Download ${ipa.name} (${rel.tag_name})`;
      const mb = (ipa.size / (1024 * 1024)).toFixed(1);
      meta.textContent = `Latest: ${rel.name || rel.tag_name} · ${mb} MB · Published ${new Date(rel.published_at).toLocaleDateString()}`;
    } else {
      meta.textContent = `Latest release ${rel.tag_name} has no .ipa asset yet.`;
    }
  } catch (err) {
    meta.textContent = "View Releases on GitHub for the latest XPad.ipa build.";
  }
})();
