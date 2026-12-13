import http.server, threading, functools, sys, shutil, os
from playwright.sync_api import sync_playwright
# Serves this directory with the package's module and loader copied in, and
# runs worker.js in Chrome. Architecture: Tom Dyer. Coding: Claude (Opus 5.5).
root = os.path.dirname(os.path.abspath(__file__)) if len(sys.argv) < 2 else sys.argv[1]
pkg = os.path.dirname(root)
shutil.copy(os.path.join(pkg, 'native', 'crypto_wasm.wasm'), root)
shutil.copy(os.path.join(pkg, 'js', 'crypto_wasm_loader.js'), root)
chrome = os.environ.get('CHROME', '/usr/bin/google-chrome')
handler = functools.partial(http.server.SimpleHTTPRequestHandler, directory=root)
http.server.SimpleHTTPRequestHandler.extensions_map['.wasm'] = 'application/wasm'
srv = http.server.ThreadingHTTPServer(('127.0.0.1', 0), handler)
threading.Thread(target=srv.serve_forever, daemon=True).start()
url = 'http://127.0.0.1:%d/index.html' % srv.server_address[1]
with sync_playwright() as p:
    b = p.chromium.launch(executable_path=chrome, args=['--no-sandbox']) if os.path.exists(chrome) else p.chromium.launch()
    pg = b.new_page()
    pg.goto(url)
    pg.wait_for_function('window.RESULT !== undefined', timeout=120000)
    print(pg.evaluate('navigator.userAgent'))
    for line in pg.evaluate('window.RESULT'):
        print(line)
    b.close()
srv.shutdown()
