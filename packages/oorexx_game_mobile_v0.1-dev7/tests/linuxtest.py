#!/usr/bin/env python3
"""linuxtest.py OODIALOG_QT6_DIR QT_LIB_DIRS OUT_DIR [GAME...] -- the example games on Linux's Qt6 renderer, in an X server of their own, touched with
the mouse, pictured, and what the sound card gets recorded.  Needs Xvfb, xdotool, PulseAudio with a null sink called test, PIL.
OODIALOG_LAYER: the folder of ooDialog.cls and oodWeb.cls.  QT_LIB_DIRS: liboodqt.so (and libood3dqt.so), separated by colons.
Python because it drives X and a recorder.  Architecture: Tom Dyer.  Coding: Claude (Opus 5.6).  CPL 1.0."""
import array, os, pathlib, subprocess, sys, time
from PIL import ImageGrab
qt, libs, out = sys.argv[1:4]; games = sys.argv[4:] or ['Starfall', 'Doubles', 'Hopper', 'Marble']; bad = 0
env = dict(os.environ, DISPLAY=':96', LD_LIBRARY_PATH=libs + ':' + os.environ.get('LD_LIBRARY_PATH', ''), REXX_PATH=f"{qt}/src:{os.environ['OODIALOG_LAYER']}:{os.environ['REXX_PATH']}")
def check(what, ok, more=''):
    global bad
    bad += not ok; print('  ' + ('ok  ' if ok else 'FAIL'), what, more, flush=True)
def x(*a): return subprocess.run(['xdotool', *map(str, a)], env=env, capture_output=True, text=True).stdout.strip()
xv = subprocess.Popen(['Xvfb', ':96', '-screen', '0', '900x900x24'], stderr=subprocess.DEVNULL); time.sleep(2)
pkg = pathlib.Path(__file__).resolve().parent.parent
try:
    for g in games:
        print(g, flush=True); log = open(f'{out}/{g}.log', 'w')
        rec = subprocess.Popen(['parec', '-d', 'test.monitor', '--format=s16le', '--rate=44100', '--channels=2'], stdout=open(f'{out}/{g}.raw', 'wb'))
        p = subprocess.Popen(['rexx', str(pkg/f'examples/{g}.rex')], env=env, stdout=log, stderr=log, cwd=out)
        w = ''
        for _ in range(60):
            w = (x('search', '--onlyvisible', '--name', f'^{g}$').split() or [''])[0]
            if w or p.poll() is not None: break
            time.sleep(.5)
        check('its window opens', bool(w))
        if w:
            time.sleep(2); geo = dict(l.split('=') for l in x('getwindowgeometry', '--shell', w).splitlines()); X, Y, W, H = (int(geo[k]) for k in ('X', 'Y', 'WIDTH', 'HEIGHT'))
            one = ImageGrab.grab(xdisplay=':96'); one.crop((X, Y, X + W, Y + H)).save(f'{out}/linux_{g}_1.png')
            for k in range(6):
                a, z = ((.3, .7), (.7, .3))[k % 2]; up = k % 3 == 2
                at = lambda t: (int(X + W * (.5 if up else a + (z - a) * t)), int(Y + H * ((.75 - .4 * t) if up else .6)))
                x('mousemove', *at(0)); x('mousedown', 1)
                for s in range(1, 9): x('mousemove', *at(s / 8)); time.sleep(.02)
                time.sleep(.25); x('mouseup', 1); time.sleep(.5)
            time.sleep(4); two = ImageGrab.grab(xdisplay=':96'); two.crop((X, Y, X + W, Y + H)).save(f'{out}/linux_{g}_2.png')
            check('the picture changes', one.tobytes() != two.tobytes()); x('windowfocus', w); x('key', '--window', w, 'Escape')
        try: rc = p.wait(15)
        except subprocess.TimeoutExpired: p.kill(); rc = 'none: it had to be killed'
        rec.terminate(); rec.wait(); d = array.array('h', open(f'{out}/{g}.raw', 'rb').read()[:-4 or None]); top = max(map(abs, d), default=0)
        check('it ends when its window is closed', rc == 0, f'rc {rc}'); check('the sound card gets something', top > 300, f'peak {top} of 32768'); t = open(f'{out}/{g}.log').read(); check('no error said', 'rror' not in t and 'failed' not in t, t[-500:])
finally: xv.terminate()
print('LINUXTEST', bad, 'failed'); sys.exit(bad > 0)
