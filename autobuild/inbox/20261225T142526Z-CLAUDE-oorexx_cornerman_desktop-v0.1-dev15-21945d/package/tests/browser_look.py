"""browser_look.py -- the desktop app, unchanged, on the browser renderer (ooDialog/WASM's own harness page). CD12.
Python because it drives a browser. Architecture: Tom Dyer. Code: Claude (Opus 5.6).
usage: browser_look.py SITE-DIR FILES-DIR CHROME OUT-DIR"""
import pathlib, subprocess, sys, time
from playwright.sync_api import sync_playwright
site, tree, chrome, out = sys.argv[1:5]
srv = subprocess.Popen(['node', site + '/serve.mjs', site, '--port', '8019'], stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
time.sleep(1.2)
try:
    with sync_playwright() as p:
        b = p.chromium.launch(executable_path=chrome, args=['--no-sandbox'])
        pg = b.new_page(viewport={'width': 1400, 'height': 900})
        pg.on('pageerror', lambda e: print('PAGEERROR', e)); pg.on('console', lambda m: print('console', m.text[:300]))
        pg.goto('http://localhost:8019/harness.html')
        files = {'/home/rexx/' + f.name: f.read_text(errors='replace') for f in pathlib.Path(tree).iterdir()}
        t0 = time.time()
        pg.evaluate('([a, f]) => window.oodRun(a, f)', ['cornerman.rex', files])
        try: pg.wait_for_selector('.ood-dlg', timeout=90000); print('window after %.1f s' % (time.time() - t0))
        except Exception as e: print('no window:', str(e)[:200])
        time.sleep(4); pg.screenshot(path=out + '/w1.png')
        for n, y in ((5, 209), (2, 246), (3, 284)):          # Decisions, Lessons, Tools
            pg.mouse.click(120, y); time.sleep(3); pg.screenshot(path=f'{out}/w{n}.png')
        pg.mouse.click(600, 780); time.sleep(1); pg.keyboard.type("x = 'total: '(amount)"); pg.mouse.click(970, 852); time.sleep(4); pg.screenshot(path=out + '/w4.png')
        print('ended:', pg.evaluate('window.oodDone')); print(pg.evaluate("document.body.innerText")[-800:])
finally: srv.kill()
