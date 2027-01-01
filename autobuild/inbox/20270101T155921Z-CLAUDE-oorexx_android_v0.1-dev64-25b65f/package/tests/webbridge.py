#!/usr/bin/env python3
"""webbridge.py -- a browser page standing in for the Android app's web view.
Architecture: Tom Dyer.  Coding: Claude (Fable 5.2).
Copyright (c) 2026 Tom Dyer, Rasen Falcon, Alchemy project.  Common Public License v1.0.

usage: webbridge.py --port PORT --cdp PORT --page FILE [--viewport WxH]
Loads FILE (assets/web/ood.html) in headless Chromium and serves tests/hosttest over TCP
on 127.0.0.1:PORT, one line a request, one line an answer:
  E <hex of a script>   the script's value as hex ("!" first: the page raised an error)
  N <milliseconds>      one event record of the page as hex, or an empty line when none came
  R                     load the page afresh (between tests)
The browser also listens for the Chrome DevTools Protocol on --cdp, so a test can press and
type in the same page.  Python is used because this tool drives a browser (Playwright), as
ooDialog/WASM's tools/oodtest.py does.  Each request is logged with --verbose."""
import argparse, socket, sys, time, pathlib
from playwright.sync_api import sync_playwright

def log(*a): print('webbridge:', *a, flush=True)

def main():
    ap = argparse.ArgumentParser()
    ap.add_argument('--port', type=int, required=True)
    ap.add_argument('--cdp', type=int, required=True)
    ap.add_argument('--page', required=True)
    ap.add_argument('--viewport', default='1000x700')
    ap.add_argument('--verbose', action='store_true')
    a = ap.parse_args()
    w, h = (int(n) for n in a.viewport.split('x'))
    url = pathlib.Path(a.page).resolve().as_uri()
    with sync_playwright() as p:
        b = p.chromium.launch(args=['--remote-debugging-port=%d' % a.cdp])
        pg = b.new_page(viewport={'width': w, 'height': h})
        pg.on('pageerror', lambda e: log('PAGEERROR', e))
        pg.on('console', lambda m: log('console', m.text) if m.type == 'error' else None)
        pg.goto(url)
        srv = socket.socket(socket.AF_INET, socket.SOCK_STREAM)
        srv.setsockopt(socket.SOL_SOCKET, socket.SO_REUSEADDR, 1)
        srv.bind(('127.0.0.1', a.port)); srv.listen(4)
        log('ready on', a.port, 'cdp', a.cdp, 'viewport', a.viewport, 'chromium', b.version)
        calls = 0
        while True:
            conn, _ = srv.accept()
            f = conn.makefile('rwb')
            for raw in f:
                line = raw.decode('ascii', 'replace').rstrip('\n')
                verb, _, rest = line.partition(' ')
                out = ''
                try:
                    if verb == 'E':
                        script = bytes.fromhex(rest).decode('utf-8', 'replace')
                        calls += 1
                        if a.verbose: log('E', script[:160])
                        value = pg.evaluate(script)
                        out = ('' if value is None else str(value)).encode('utf-8').hex()
                    elif verb == 'N':
                        end = time.time() + int(rest) / 1000.0
                        while True:
                            record = pg.evaluate('window.__oodAndroid ? __oodAndroid.take() : null')
                            if record is not None or time.time() >= end: break
                            time.sleep(0.01)
                        out = '' if record is None else record.encode('utf-8').hex()
                        if a.verbose and record is not None: log('N', record.replace('\x1f', ' | ')[:160])
                    elif verb == 'R':
                        w2, _, h2 = rest.partition('x')
                        if h2: pg.set_viewport_size({'width': int(w2), 'height': int(h2)})
                        pg.goto(url); out = '31'
                    elif verb == 'Q':
                        f.write(b'31\n'); f.flush(); conn.close(); b.close(); log('calls served:', calls); return 0
                    else:
                        out = '!' + ('unknown request ' + verb).encode().hex()
                except Exception as e:
                    out = '!' + str(e).splitlines()[0].encode('utf-8').hex()
                f.write(out.encode('ascii') + b'\n'); f.flush()
            conn.close()

sys.exit(main())
