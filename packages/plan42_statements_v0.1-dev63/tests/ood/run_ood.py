#!/usr/bin/env python3
"""run_ood.py -- the derived ooDialog screens, drawn and worked in a browser.

    python3 tests/ood/run_ood.py OODIALOG_WASM APPFOLDER [WORKFOLDER]

OODIALOG_WASM is the folder oodialog-wasm of animatedads/oorexx, used unchanged;
APPFOLDER holds app.rex, derived from examples/guarded_shop.p42 in ooRexx.
Architecture: Tom Dyer.  Coding: Claude (Opus 5.6), 1 Jan 2027."""
import os, shutil, subprocess, sys, tempfile
here = os.path.dirname(os.path.abspath(__file__))
wasm, app = map(os.path.abspath, sys.argv[1:3])
work = os.path.abspath(sys.argv[3]) if len(sys.argv) > 3 else tempfile.mkdtemp()
tree = os.path.join(work, 'tree')
shutil.rmtree(tree, ignore_errors=True)
shutil.copytree(app, tree)
shutil.copy(os.path.join(here, 'seed.cls'), tree)
tests = [os.path.join(here, n) for n in ('shop_phone.rex', 'shop_desk.rex')]
r = subprocess.run([sys.executable, os.path.join(wasm, 'tools', 'oodtest.py'), '--tree', tree] + tests, cwd=wasm, text=True, capture_output=True)
print(r.stdout[-6000:], r.stderr[-1500:])
sys.exit(r.returncode)
