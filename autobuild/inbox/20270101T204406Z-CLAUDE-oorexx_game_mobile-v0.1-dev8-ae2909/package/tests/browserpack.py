#!/usr/bin/env python3
"""browserpack.py OODIALOG_WASM_DIR GAME_CORE_DIR GAME_MUSIC_SRC PACK SECONDS OUT [QUIET] -- hearpack.sh's run in Chromium: OUT.raw and OUT.log for hearpack.py.
Needs PulseAudio with a null sink called test, node, and Playwright.  Architecture: Tom Dyer.  Coding: Claude (Opus 5.6).  CPL 1.0."""
import base64, pathlib, subprocess, sys, time
from playwright.sync_api import sync_playwright
wasm, core, music, pack = map(pathlib.Path, sys.argv[1:5]); seconds, out = int(sys.argv[5]), sys.argv[6]; quiet = ' '.join(sys.argv[7:]); pkg = pathlib.Path(__file__).resolve().parent.parent; PORT = 8034
srv = subprocess.Popen(['node', str(wasm/'site/serve.mjs'), str(wasm/'site'), '--port', str(PORT)], stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL); time.sleep(1.5)
try:
    with sync_playwright() as p:
        b = p.chromium.launch(ignore_default_args=['--mute-audio']); g = b.new_page(viewport={'width': 400, 'height': 760}); g.goto(f'http://localhost:{PORT}/harness.html')
        files = {'/home/rexx/' + f: (wasm/'dist'/f).read_text() for f in ('ooDialog.cls', 'oodWeb.cls', 'ooShapes.cls', 'oodPrint.cls', 'winsystm.cls', 'oodKdeIcons.txt')}
        for x in [*(pkg/'src').glob('*.cls'), *music.glob('*.cls'), pkg/'examples/Starfall.cls', core/'GameCore.cls', core/'Platform.cls']: files['/home/rexx/' + x.name] = x.read_text()
        files['/home/rexx/mg.rex'] = (pkg/'tests/musicgame.rex').read_text().replace('parse arg pack seconds log quiet', f'pack = "/home/rexx"; seconds = {seconds}; log = "/home/rexx/log.txt"; quiet = "{quiet}"').replace('out~close\n', 'out~close\ndo line over music~log\n  say "LOG" line\nend\n', 1)
        for x in pack.iterdir(): files['/home/rexx/' + x.name] = x.read_text() if x.suffix == '.txt' else {'b64': base64.b64encode(x.read_bytes()).decode()}
        zero = subprocess.Popen('exec pacat -d test --format=s16le --rate=44100 --channels=2 --latency-msec=50 < /dev/zero', shell=True); time.sleep(2)     # (keeps an idle sink awake)
        rec = subprocess.Popen(['parec', '--latency-msec=20', '-d', 'test.monitor', '--format=s16le', '--rate=44100', '--channels=2'], stdout=open(out + '.raw', 'wb'))
        g.evaluate('([a, f]) => window.oodRun(a, f)', ['mg.rex', files]); g.wait_for_selector('.ood-dlg', timeout=90000); g.locator('.ood-dlg').click()
        for _ in range((seconds + 30) * 2):
            if g.evaluate('window.oodDone !== null'): break
            g.wait_for_timeout(500)
        rec.terminate(); zero.terminate(); text = ''.join(g.evaluate('window.oodOut')); b.close()
finally: srv.terminate()
lines = text.splitlines(); open(out + '.log', 'w').write('\n'.join(l[4:] for l in lines if l.startswith('LOG ')) + '\n'); print('\n'.join(l for l in lines if not l.startswith('LOG ')))
