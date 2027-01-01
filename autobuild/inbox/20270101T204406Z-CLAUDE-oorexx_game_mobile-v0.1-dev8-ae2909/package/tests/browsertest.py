#!/usr/bin/env python3
"""browsertest.py -- the example games in ooDialog/WASM, in a real browser, touched, with the sound calls counted.
usage: browsertest.py OODIALOG_WASM_DIR GAME_CORE_DIR OUT_DIR [GAME...]     (a phone's size and a finger)
With OOD3D_DIST (ood3d's dist folder, built by its tools/ood3dbuild.rex wasm) Marble is played in 3D.
Needs the branch oodialog-wasm-v0.44.0 (or later) of animatedads/oorexx, node and Playwright.
Python because it drives a browser (Playwright), as that lane's own oodtest.py does.
Architecture: Tom Dyer.  Coding: Claude (Opus 5.6).  CPL 1.0."""
import os, pathlib, subprocess, sys, time
from playwright.sync_api import sync_playwright
wasm, core, out = map(pathlib.Path, sys.argv[1:4]); games = sys.argv[4:] or ['Starfall', 'Doubles', 'Hopper', 'Marble']
pkg = pathlib.Path(__file__).resolve().parent.parent; PORT = 8031; bad = 0
LAYER = ('ooDialog.cls', 'oodWeb.cls', 'ooShapes.cls', 'oodPrint.cls', 'winsystm.cls', 'oodKdeIcons.txt')
def check(what, ok, more=''):
    global bad
    bad += not ok; print('  ' + ('ok  ' if ok else 'FAIL'), what, more, flush=True)
SPY = """(() => { let o; window.heard = []; Object.defineProperty(window, '__ood', { configurable: true, get: () => o, set: (v) => { o = v;
  let p; Object.defineProperty(v, 'soundPlay', { configurable: true, get: () => p && ((...a) => { const r = p(...a); window.heard.push(a[0].split(':')[1] + ' ' + r); return r; }), set: (f) => { p = f; } }); } }); })()"""
srv = subprocess.Popen(['node', str(wasm/'site/serve.mjs'), str(wasm/'site'), '--port', str(PORT)], stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
time.sleep(1.5)
try:
    with sync_playwright() as p:
        b = p.chromium.launch()
        for g in games:
            print(g, flush=True)
            pg = b.new_context(viewport={'width': 400, 'height': 760}, has_touch=True).new_page()
            errors = []; pg.on('pageerror', lambda e: errors.append(str(e))); pg.add_init_script(SPY)
            pg.goto(f'http://localhost:{PORT}/harness.html')
            files = {'/home/rexx/' + f: (wasm/'dist'/f).read_text() for f in LAYER}
            for x in [*(pkg/'src').glob('*.cls'), pkg/f'examples/{g}.cls', pkg/f'examples/{g}.rex', core/'GameCore.cls', core/'Platform.cls']:
                files['/home/rexx/' + x.name] = x.read_text()
            if os.environ.get('OOD3D_DIST'):
                for x in pathlib.Path(os.environ['OOD3D_DIST']).glob('*.cls'): files['/home/rexx/' + x.name] = x.read_text()
            t = time.time(); pg.evaluate('([a, f]) => window.oodRun(a, f)', [g + '.rex', files])
            text = lambda: ''.join(pg.evaluate('window.oodOut'))
            try: pg.wait_for_selector('.ood-dlg', timeout=60000)
            except Exception: check('its window opens', False, text()[-600:]); continue
            check('its window opens', True, f'{time.time() - t:.1f} s')
            pg.wait_for_timeout(2500); box = pg.locator('.ood-dlg').first.bounding_box()
            x, y, w, h = box['x'], box['y'], box['width'], box['height']
            first = pg.screenshot(path=out/f'web_{g}_1.png')
            for k in range(6):                # a finger that goes to and fro; for Doubles a swipe each way
                a, z = ((.3, .7), (.7, .3))[k % 2]; up = k % 3 == 2
                pg.mouse.move(x + w * (.5 if up else a), y + h * (.75 if up else .6)); pg.mouse.down()
                pg.mouse.move(x + w * (.5 if up else z), y + h * (.35 if up else .6), steps=8); pg.wait_for_timeout(250); pg.mouse.up(); pg.wait_for_timeout(500)
            pg.wait_for_timeout(4000); second = pg.screenshot(path=out/f'web_{g}_2.png')
            check('the picture changes', first != second)
            heard = pg.evaluate('window.heard'); check('sounds are asked for', len(heard) > 0, ' '.join(sorted(set(heard)))); 
            check('and played after the first touch', any(s.endswith(' 1') for s in heard), f'{sum(s.endswith(" 1") for s in heard)} of {len(heard)}')
            pg.keyboard.press('Escape')
            for _ in range(40):
                if pg.evaluate('window.oodDone !== null'): break
                pg.wait_for_timeout(250)
            check('it ends when its window is closed', pg.evaluate('window.oodDone !== null && window.oodDone.rc == 0'), str(pg.evaluate('window.oodDone')))
            check('no error said', 'Error' not in text() and 'failed' not in text() and not errors, (text()[-500:] + str(errors)) if 'rror' in text() + str(errors) or 'failed' in text() else '')
        b.close()
finally: srv.terminate()
print('BROWSERTEST', bad, 'failed'); sys.exit(bad > 0)
