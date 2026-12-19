"""Actual TCP4 socket backpressure; peer accepts no application data."""
import socket,subprocess,time
from pathlib import Path
root=Path(__file__).resolve().parents[1]
with socket.socket() as t:
    t.bind(('127.0.0.1',0));port=t.getsockname()[1]
p=subprocess.Popen(['rexx',str(root/'qualification/tcp_write_probe.rex'),str(port)],
                   cwd=root,stdout=subprocess.PIPE,stderr=subprocess.STDOUT,text=True)
try:
    with socket.socket() as s:
        s.setsockopt(socket.SOL_SOCKET,socket.SO_RCVBUF,4096)
        s.settimeout(.2);end=time.monotonic()+8
        while True:
            try:s.connect(('127.0.0.1',port));break
            except OSError:
                if p.poll() is not None or time.monotonic()>end:raise
                time.sleep(.03)
        # Must finish without the peer reading any of its output.
        out,_=p.communicate(timeout=3)
        assert p.returncode==0,out
        line=next(r for r in out.splitlines() if r.startswith('WRITE-END'))
        print('PASS actual TCP4 backpressure deadline:',line)
finally:
    if p.poll() is None:p.kill();p.communicate()
