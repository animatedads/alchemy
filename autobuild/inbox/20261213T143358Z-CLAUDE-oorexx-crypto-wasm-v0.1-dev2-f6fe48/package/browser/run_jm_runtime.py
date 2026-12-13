"""Run tests/t_crypto_wasm_browser.rex inside Josep Maria Blasco's ooRexx/WASM
browser runtime, in headless Chromium.

Architecture: Tom Dyer. Coding: Claude (Opus 5.5).

    python3 browser/run_jm_runtime.py RUNTIME_WEB_DIR CRYPTO_SRC RUNTIME_REFERENCE_SRC

RUNTIME_WEB_DIR is the runtime's browser directory: it holds ooRexx.js,
ooRexx-worker.js, rexx.js, rexx.wasm and rexx.data (bin-web of a build, or
the unpacked oorexxwasm-web package).  CRYPTO_SRC is oorexx_crypto_v0.8.6/src,
RUNTIME_REFERENCE_SRC is runtime_reference_v0.4/src.

It builds a temporary site:
  /rt/            the runtime (copied)
  /crypto_wasm/   crypto_wasm.wasm and crypto_wasm_loader.js
  /rexxfiles/     the .cls files and the test program
  /index.html     loads the runtime, writes the files into /home/rexx, runs
serves it cross-origin isolated (COOP/COEP, which the runtime requires), and
prints the program's output.  Exit status 0 only if the program ends with
rc 0 and printed "PASS crypto_wasm browser end to end".
Chrome: the CHROME environment variable, else /usr/bin/google-chrome, else
Playwright's own Chromium.
"""
import functools, http.server, json, os, shutil, sys, tempfile, threading

PAGE = r"""<!doctype html><meta charset="utf-8"><title>crypto_wasm in ooRexx/WASM</title>
<pre id="o">running</pre>
<script src="/rt/ooRexx.js"></script>
<script>
(async () => {
  const out = [];
  try {
    const names = %NAMES%;
    const files = {};
    for (const n of names) {
      const r = await fetch('/rexxfiles/' + n);
      if (!r.ok) throw new Error(n + ': HTTP ' + r.status);
      files['/home/rexx/' + n] = await r.text();
    }
    const rexx = await ooRexx.load('/rt/');
    const run = rexx.run({
      args: ['t_crypto_wasm_browser.rex'], files, js: { worker: true },
      env: { CRYPTO_WASM: '/crypto_wasm/crypto_wasm.wasm', CRYPTO_WASM_LOADER: '/crypto_wasm/crypto_wasm_loader.js' },
      onOut: (t) => out.push(t), onErr: (t) => out.push('[stderr] ' + t)
    });
    const r = await run.done;
    window.RESULT = { rc: r.rc, error: r.error || '', ms: r.ms, out: out.join('') };
  } catch (e) {
    window.RESULT = { rc: null, error: String(e && e.stack || e), out: out.join('') };
  }
  document.getElementById('o').textContent = JSON.stringify(window.RESULT, null, 1);
})();
</script>
"""


class Handler(http.server.SimpleHTTPRequestHandler):
    extensions_map = {**http.server.SimpleHTTPRequestHandler.extensions_map,
                      '.wasm': 'application/wasm', '.js': 'text/javascript', '.data': 'application/octet-stream'}

    def end_headers(self):
        self.send_header('Cross-Origin-Opener-Policy', 'same-origin')
        self.send_header('Cross-Origin-Embedder-Policy', 'require-corp')
        self.send_header('Cross-Origin-Resource-Policy', 'same-origin')
        self.send_header('Cache-Control', 'no-store')
        super().end_headers()

    def log_message(self, *args):
        pass


def main():
    if len(sys.argv) != 4:
        print(__doc__)
        return 2
    runtime, crypto_src, rr_src = (os.path.abspath(a) for a in sys.argv[1:])
    pkg = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
    for need in ('ooRexx.js', 'ooRexx-worker.js', 'rexx.wasm', 'rexx.data'):
        if not os.path.exists(os.path.join(runtime, need)):
            print('STOP: %s is not in %s' % (need, runtime))
            return 2
    site = tempfile.mkdtemp(prefix='crypto-wasm-site-')
    shutil.copytree(runtime, os.path.join(site, 'rt'))
    os.makedirs(os.path.join(site, 'crypto_wasm'))
    shutil.copy(os.path.join(pkg, 'native', 'crypto_wasm.wasm'), os.path.join(site, 'crypto_wasm'))
    shutil.copy(os.path.join(pkg, 'js', 'crypto_wasm_loader.js'), os.path.join(site, 'crypto_wasm'))
    files = {'crypto.cls': crypto_src, 'RuntimeImplementationReference.cls': rr_src,
             'CryptoWasmRuntimeProvider.cls': os.path.join(pkg, 'src'),
             't_crypto_wasm_browser.rex': os.path.join(pkg, 'tests')}
    os.makedirs(os.path.join(site, 'rexxfiles'))
    for name, folder in files.items():
        src = os.path.join(folder, name)
        if not os.path.exists(src):
            print('STOP: missing ' + src)
            return 2
        shutil.copy(src, os.path.join(site, 'rexxfiles'))
    with open(os.path.join(site, 'index.html'), 'w') as f:
        f.write(PAGE.replace('%NAMES%', json.dumps(list(files))))

    srv = http.server.ThreadingHTTPServer(('127.0.0.1', 0), functools.partial(Handler, directory=site))
    threading.Thread(target=srv.serve_forever, daemon=True).start()
    url = 'http://127.0.0.1:%d/index.html' % srv.server_address[1]
    from playwright.sync_api import sync_playwright
    chrome = os.environ.get('CHROME', '/usr/bin/google-chrome')
    with sync_playwright() as p:
        browser = (p.chromium.launch(executable_path=chrome, args=['--no-sandbox'])
                   if os.path.exists(chrome) else p.chromium.launch())
        page = browser.new_page()
        page.goto(url)
        page.wait_for_function('window.RESULT !== undefined', timeout=600000)
        print('BROWSER ' + page.evaluate('navigator.userAgent'))
        print('ISOLATED ' + str(page.evaluate('crossOriginIsolated')))
        result = page.evaluate('window.RESULT')
        browser.close()
    srv.shutdown()
    print(result.get('out', ''))
    if result.get('error'):
        print('ERROR ' + result['error'])
    print('RC %s  MS %s' % (result.get('rc'), result.get('ms')))
    ok = result.get('rc') == 0 and 'PASS crypto_wasm browser end to end' in result.get('out', '')
    print('RESULT ' + ('PASS' if ok else 'FAIL'))
    return 0 if ok else 1


if __name__ == '__main__':
    sys.exit(main())
