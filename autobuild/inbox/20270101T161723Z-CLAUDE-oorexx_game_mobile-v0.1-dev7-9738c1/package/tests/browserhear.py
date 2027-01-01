#!/usr/bin/env python3
"""browserhear.py OODIALOG_WASM_DIR SOUND.wav HEARD.wav -- a game in the browser plays SOUND on the left after a click; what the sound card gets is recorded.
With HEAR_PROGRAM=file.rex that program is run instead, and a raw recording of both sides is left in HEARD.wav.raw.
Needs PulseAudio with a null sink called test, and Playwright.  Architecture: Tom Dyer.  Coding: Claude (Opus 5.6).  CPL 1.0."""
import base64, pathlib, struct, subprocess, sys, time
from playwright.sync_api import sync_playwright
wasm, wav, heard = map(pathlib.Path, sys.argv[1:4]); pkg = pathlib.Path(__file__).resolve().parent.parent; PORT = 8033
PROG = """.GameWindow~new(.Hear~new, "Hear")~play
::requires "GameDialog.cls"
::class Hear subclass Game
::method init
  self~init:super(100, 100, "#203040")
::method setup
  expose n
  n = 0
  self~sound~add("IT", "it.wav")
::method tick
  expose n
  use strict arg seconds
  n = n + 1
  if n == 90 then self~sound~play("IT", 1, -1)
"""
srv = subprocess.Popen(['node', str(wasm/'site/serve.mjs'), str(wasm/'site'), '--port', str(PORT)], stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL); time.sleep(1.5)
try:
    with sync_playwright() as p:
        b = p.chromium.launch(ignore_default_args=['--mute-audio']); g = b.new_page(); g.goto(f'http://localhost:{PORT}/harness.html')
        files = {'/home/rexx/' + f: (wasm/'dist'/f).read_text() for f in ('ooDialog.cls', 'oodWeb.cls', 'ooShapes.cls', 'oodPrint.cls', 'winsystm.cls', 'oodKdeIcons.txt')}
        files.update({'/home/rexx/' + x.name: x.read_text() for x in (pkg/'src').glob('*.cls')})
        files['/home/rexx/hear.rex'] = PROG; files['/home/rexx/it.wav'] = {'b64': base64.b64encode(wav.read_bytes()).decode()}
        if __import__('os').environ.get('HEAR_PROGRAM'): files['/home/rexx/hear.rex'] = pathlib.Path(__import__('os').environ['HEAR_PROGRAM']).read_text()
        g.evaluate('([a, f]) => window.oodRun(a, f)', ['hear.rex', files]); g.wait_for_selector('.ood-dlg', timeout=60000)
        rec = subprocess.Popen(['parec', '-d', 'test.monitor', '--format=s16le', '--rate=44100', '--channels=2'], stdout=subprocess.PIPE)
        g.locator('.ood-dlg').click(); g.wait_for_timeout(8500); rec.terminate(); raw = rec.stdout.read(); print('console:', ''.join(g.evaluate('window.oodOut')) or '-'); b.close()
finally: srv.terminate()
raw = raw[:len(raw) // 4 * 4]; pathlib.Path(str(heard) + '.raw').write_bytes(raw); left = b''.join(raw[i:i + 2] for i in range(0, len(raw), 4)); right = max((abs(v[0]) for v in struct.iter_unpack('<h', b''.join(raw[i + 2:i + 4] for i in range(0, len(raw), 4)))), default=0)
heard.write_bytes(b'RIFF' + struct.pack('<I', 36 + len(left)) + b'WAVEfmt ' + struct.pack('<IHHIIHH', 16, 1, 1, 44100, 88200, 2, 16) + b'data' + struct.pack('<I', len(left)) + left)
print('left peak', max((abs(v[0]) for v in struct.iter_unpack('<h', left)), default=0), 'right peak', right, 'of 32768;', round(len(left) / 88200, 1), 's recorded')
