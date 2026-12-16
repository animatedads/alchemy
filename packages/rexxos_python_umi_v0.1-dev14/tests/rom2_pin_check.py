#!/usr/bin/env python3
"""Offline prelaunch receipt: trusted manifest rejects a mismatched payload or core."""
import pathlib, shutil, subprocess, sys, tempfile
q,b,g,x,c=map(pathlib.Path,sys.argv[1:])
runner=pathlib.Path(__file__).with_name("python_timer_bios3_check.py")
def run(guest, source, needle):
    r=subprocess.run([sys.executable,str(runner),str(q),str(b),str(guest),"--rom2-dir",str(source),"--one"],capture_output=True,text=True)
    assert r.returncode!=0 and needle in r.stderr and "QEMU " not in r.stdout,(r.returncode,r.stdout,r.stderr)
    print("PASS prelaunch refusal:",needle)
run(c,x,"ROM2 exact core pin mismatch")
with tempfile.TemporaryDirectory() as td:
    p=pathlib.Path(td)/"profile";shutil.copytree(x,p)
    for name in ("text.bin","const.bin","state.bin"):
        f=p/name;orig=f.read_bytes()
        f.write_bytes(bytes([orig[0]^1])+orig[1:])
        run(g,p,"ROM2 segment pin mismatch: "+name)
        f.write_bytes(orig)
