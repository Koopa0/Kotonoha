{{flutter_js}}
{{flutter_build_config}}

// Flutter 3.50+ Wasm bootstrap:
// - Opts Chromium (Blink), Safari 26.2+ (WebKit), and Firefox 147+ (Gecko) into
//   dart2wasm + skwasm while older browsers automatically fall back to
//   dart2js + CanvasKit.
// - Omits deprecated flutter_service_worker.js settings; immutable caching is
//   handled via `--web-content-hash` + `precache_manifest.json` + `_headers`.
(function () {
  function dismissSplash() {
    var splash = document.getElementById('kotonoha-splash');
    if (!splash) return;
    splash.classList.add('is-hidden');
    window.setTimeout(function () {
      if (splash.parentNode) splash.parentNode.removeChild(splash);
    }, 320);
  }

  function showLoadError(err) {
    console.error('Kotonoha failed to bootstrap:', err);
    var splash = document.getElementById('kotonoha-splash');
    if (!splash) return;
    var sub = splash.querySelector('.kotonoha-sub');
    var bar = splash.querySelector('.kotonoha-bar');
    if (bar && bar.parentNode) bar.parentNode.removeChild(bar);
    if (sub) {
      sub.textContent = '載入時發生錯誤，請確認網路連線後重新整理頁面。';
    }
    var btn = document.createElement('button');
    btn.type = 'button';
    btn.textContent = '重新載入';
    btn.style.cssText =
      'margin-top:8px;padding:8px 18px;border-radius:999px;border:1px solid currentColor;background:transparent;color:inherit;font:inherit;font-size:13px;cursor:pointer;';
    btn.addEventListener('click', function () {
      window.location.reload();
    });
    splash.appendChild(btn);
  }

  try {
    _flutter.loader.load({
      config: {
        wasmAllowList: {
          blink: true,
          webkit: true,
          gecko: true,
        },
      },
      onEntrypointLoaded: async function (engineInitializer) {
        try {
          var appRunner = await engineInitializer.initializeEngine();
          await appRunner.runApp();
          dismissSplash();
        } catch (err) {
          showLoadError(err);
        }
      },
    }).catch(showLoadError);
  } catch (err) {
    showLoadError(err);
  }
})();
