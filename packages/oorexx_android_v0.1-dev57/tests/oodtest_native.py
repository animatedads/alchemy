#!/usr/bin/env python3
"""oodtest_native.py -- run ooDialog/WASM's test programs with native ooRexx behind a browser page.
Architecture: Tom Dyer.  Coding: Claude (Fable 5.2).
Copyright (c) 2026 Tom Dyer, Rasen Falcon, Alchemy project.  Common Public License v1.0.

usage: oodtest_native.py --host HOSTTEST --home DIR --page ood.html [--libs DIR] [--tree DIR] test.rex ...
The tests, their .steps and their .expect files are ooDialog/WASM's own, unchanged
(animatedads/oorexx, oodialog-wasm/tests).  They expect the program's directory to be
/home/rexx, the home of the ooRexx/WASM file system, so --work defaults to that (it is
emptied before each test: do not point it at anything you keep).  There they run on ooRexx/WASM inside the page;
here the program runs in tests/hosttest (the Android app's host, without Java) and reaches
the page through tests/webbridge.py, which stands in for the app's web view.  The step
verbs and their meaning are those of ooDialog/WASM's tools/oodtest.py (Claude (Fable 5.2)),
whose player this one follows; a step it does not have is a failure, not a pass.
Each step is logged."""
import argparse, os, pathlib, shutil, socket, subprocess, sys, time
from playwright.sync_api import sync_playwright
HERE = pathlib.Path(__file__).resolve().parent
def log(*a): print('oodtest:', *a, flush=True)

def ask(port, line):
    s = socket.create_connection(('127.0.0.1', port)); f = s.makefile('rwb')
    f.write(line.encode() + b'\n'); f.flush(); out = f.readline(); s.close(); return out

def program_output(path):
    """What the program said (SAY, trace and error lines), from hosttest's marked lines."""
    lines = [l[4:] for l in path.read_text(errors='replace').splitlines() if l.startswith('OUT|') or l.startswith('TRC|')]
    return '\n'.join(lines).replace('\x07', '')

def play(pg, line, shots):
    verb, _, rest = line.partition(' ')
    if verb == 'wait': pg.wait_for_selector(rest, timeout=30000)
    elif verb == 'click': pg.click(rest, timeout=15000)
    elif verb == 'fill':
        sel, _, text = rest.partition(' => '); pg.fill(sel, text, timeout=15000)
    elif verb == 'select':
        sel, _, text = rest.partition(' => '); pg.select_option(sel, label=text, timeout=15000)
    elif verb == 'press': pg.keyboard.press(rest)
    elif verb == 'type': pg.keyboard.type(rest)
    elif verb == 'mouse':
        what, _, where = rest.partition(' ')
        sel, _, offs = where.rpartition(' @ ')
        if offs.startswith('='): offs = str(pg.evaluate(offs[1:]))
        nums = [float(n) for n in offs.split()]
        box = None
        for _ in range(30):
            box = pg.locator(sel).first.bounding_box(timeout=15000)
            if box is not None: break
            pg.wait_for_timeout(100)
        if box is None: raise RuntimeError('no box for ' + sel)
        x = box['x'] + nums[0] + (box['width'] if offs.split()[0][0] in '-+' else 0)
        y = box['y'] + nums[1] + (box['height'] if offs.split()[1][0] in '-+' else 0)
        if what == 'glide':
            x0, y0 = getattr(pg, '_ood_xy', (x, y))
            n = max(1, int(max(abs(x - x0), abs(y - y0)) // 4))
            for i in range(1, n + 1):
                pg.mouse.move(x0 + (x - x0) * i / n, y0 + (y - y0) * i / n); pg.wait_for_timeout(40)
        elif what == 'move': pg.mouse.move(x, y, steps=6)
        elif what == 'down': pg.mouse.move(x, y); pg.mouse.down()
        elif what == 'up': pg.mouse.move(x, y, steps=6); pg.mouse.up()
        elif what == 'wheel': pg.mouse.move(x, y); pg.mouse.wheel(0, nums[2])
        elif what == 'click': pg.mouse.click(x, y)
        elif what == 'rclick': pg.mouse.click(x, y, button='right')
        elif what == 'dblclick': pg.mouse.dblclick(x, y)
        else: raise Exception('unknown mouse step: ' + what)
        pg._ood_xy = (x, y)
    elif verb == 'sleep': time.sleep(int(rest) / 1000)
    elif verb == 'eval': log('  eval ->', pg.evaluate(rest))
    elif verb == 'expect':
        js, _, want = rest.rpartition(' ==> ')
        got = str(pg.evaluate(js))
        if got != want: raise Exception(f'expected {want!r}, got {got!r}')
    elif verb == 'viewport':
        vw, vh = rest.split(); pg.set_viewport_size({'width': int(vw), 'height': int(vh)})
    elif verb == 'shot':
        if shots: pg.screenshot(path=str(pathlib.Path(shots) / (rest + '.png')))
    else: raise Exception('unknown step: ' + verb)

def main():
    ap = argparse.ArgumentParser()
    ap.add_argument('--host', required=True); ap.add_argument('--home', required=True)
    ap.add_argument('--page', required=True); ap.add_argument('--libs', default='')
    ap.add_argument('--port', type=int, default=9411); ap.add_argument('--cdp', type=int, default=9412)
    ap.add_argument('--viewport', default='1000x700'); ap.add_argument('--shots', default='')
    ap.add_argument('--tree', default='')
    ap.add_argument('--work', default='/home/rexx'); ap.add_argument('tests', nargs='+')
    a = ap.parse_args()
    bridge = subprocess.Popen([sys.executable, str(HERE / 'webbridge.py'), '--port', str(a.port), '--cdp', str(a.cdp),
                               '--page', a.page, '--viewport', a.viewport], stdout=open(a.work + '.bridge.log', 'w'), stderr=subprocess.STDOUT)
    for _ in range(100):
        try: socket.create_connection(('127.0.0.1', a.port)).close(); break
        except OSError: time.sleep(0.1)
    failed = []
    env = dict(os.environ, ORXWEB_BRIDGE=str(a.port))
    if a.libs: env['LD_LIBRARY_PATH'] = a.libs
    try:
        with sync_playwright() as p:
            b = p.chromium.connect_over_cdp('http://127.0.0.1:%d' % a.cdp)
            pg = b.contexts[0].pages[0]
            for t in a.tests:
                tp = pathlib.Path(t)
                work = pathlib.Path(a.work); shutil.rmtree(work, ignore_errors=True); work.mkdir(parents=True)
                if a.tree:                                     # a whole directory the test's program expects beside it (upstream's examples):
                    shutil.copytree(a.tree, work, dirs_exist_ok=True)   # copied, since Windows names are added inside it
                for f in pathlib.Path(a.home).iterdir():      # the interpreter's home: image, class files, the ooDialog layer
                    if f.is_file() and not (work / f.name).exists(): os.symlink(f, work / f.name)
                extra = tp.parent / (tp.stem + '.files')
                if extra.is_dir(): shutil.copytree(extra, work, dirs_exist_ok=True)
                if (work / tp.name).is_symlink(): (work / tp.name).unlink()
                shutil.copy(tp, work / tp.name)
                # Windows file names, as ooDialog/WASM's harness page adds them before a run (winnames.cls is its rule in ooRexx)
                named = subprocess.run([a.host, str(work), 'winnames.rex'], env=env, cwd='/', capture_output=True, text=True, timeout=120)
                for l in named.stdout.splitlines():
                    if l.startswith('OUT|winnames:') or l.startswith('TRC|'): log(' ', l[4:][:160])
                ask(a.port, 'R ' + a.viewport)
                log('RUN', tp.name)
                out_path = work / '_out.txt'
                proc = subprocess.Popen([a.host, str(work), tp.name], env=env, cwd='/', stdout=open(out_path, 'w'), stderr=subprocess.STDOUT)
                ok = True
                steps = tp.with_suffix('.steps')
                if steps.exists():
                    for line in steps.read_text().splitlines():
                        line = line.strip()
                        if not line or line.startswith('#'): continue
                        try:
                            if 'oodOut' in line:              # the harness page keeps the program's output in window.oodOut: give the page the same
                                pg.evaluate('o => { window.oodOut = o; }', [program_output(out_path) + '\n'])
                            play(pg, line, a.shots); log('  step', line[:90])
                        except Exception as e:
                            log('  STEP FAILED', line, '::', ' | '.join(str(e).splitlines()[:6])[:500]); ok = False; break
                try: proc.wait(timeout=30 if ok else 3)
                except subprocess.TimeoutExpired:
                    log('  program did not end'); ok = False; proc.kill(); proc.wait()
                    if a.shots: pg.screenshot(path=str(pathlib.Path(a.shots) / (tp.stem + '_stuck.png')))
                rc = None
                for l in out_path.read_text(errors='replace').splitlines():
                    if l.startswith('RC|'): rc = int(l[3:])
                out = program_output(out_path)
                exp = tp.with_suffix('.expect')
                if exp.exists() and out.strip() != exp.read_text().strip():
                    ok = False; log('  OUTPUT DIFFERS from', exp.name)
                if not ok or not exp.exists():
                    for l in out.splitlines()[:40]: log('  |', l[:200])
                if rc not in (0, None) and not exp.exists(): ok = False
                log('PASS' if ok else 'FAIL', tp.name, 'rc', rc)
                if not ok: failed.append(tp.name)
    finally:
        try: ask(a.port, 'Q')
        except OSError: pass
        try: bridge.wait(timeout=10)
        except subprocess.TimeoutExpired: bridge.kill()
    log('summary:', len(a.tests) - len(failed), 'passed,', len(failed), 'failed, of', len(a.tests))
    if failed: log('failed:', ' '.join(failed))
    return 1 if failed else 0
sys.exit(main())
