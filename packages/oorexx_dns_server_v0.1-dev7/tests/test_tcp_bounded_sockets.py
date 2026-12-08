"""Independent loopback witness; no public listener. Requires lab stream bridge."""
import socket,struct,subprocess,time,sys
from pathlib import Path
root=Path(__file__).resolve().parents[1]
vectors={label:(bytes.fromhex(q),bytes.fromhex(a)) for label,mode,q,a in
    (line.split() for line in (root/'fixtures/wire_vectors.tsv').read_text().splitlines()) if label in ('A_mixed_case','AAAA','MX','TCP_full')}
def framed(payload):return struct.pack('!H',len(payload))+payload
q,a=vectors['A_mixed_case']
frame=framed(q)
answer=framed(a)
def exact(s,n):
    out=b''
    while len(out)<n:
        b=s.recv(n-len(out))
        if not b:raise EOFError("short response")
        out+=b
    return out
def closed(s):
    try: assert s.recv(1)==b''
    except ConnectionResetError: pass
def run(family,host,num):
    with socket.socket(family) as s:
        s.bind((host,0));port=s.getsockname()[1]
    p=subprocess.Popen(['rexx',str(root/'qualification/tcp_bounded.rex'),num,str(port),
                        str(root/'fixtures/lab.zone'),'400','1000','3'],cwd=root,
                        stdout=subprocess.PIPE,stderr=subprocess.STDOUT,text=True)
    def connect():
        s=socket.socket(family);s.settimeout(2)
        try:s.connect((host,port));return s
        except BaseException:s.close();raise
    try:
        end=time.monotonic()+8
        while True:
            try:
                with connect() as s:
                    s.sendall(frame);assert exact(s,len(answer))==answer
                break
            except OSError:
                if p.poll() is not None or time.monotonic()>end:raise
                time.sleep(.03)
        # Fragments and pipeline; exactly three complete frames.
        with connect() as s:
            s.sendall(frame[:1]);time.sleep(.02);s.sendall(frame[1:]+frame+frame)
            assert exact(s,len(answer)*3)==answer*3
            closed(s)
        # Mixed-family address RR and complete large TXT, through bounded framing.
        mixed=[vectors[k] for k in ('AAAA','MX','TCP_full')]
        expected=b''.join(framed(a) for q,a in mixed)
        with connect() as s:
            s.sendall(b''.join(framed(q) for q,a in mixed))
            assert exact(s,len(expected))==expected
            closed(s)
        for fragment in (b'',frame[:1],frame[:6]):
            with connect() as s:
                if fragment:s.sendall(fragment)
                start=time.monotonic()
                closed(s)
                elapsed=time.monotonic()-start
                assert .25<elapsed<1.5,elapsed
            # The waiting connection is served after the stalled peer is closed.
            with connect() as s:
                s.sendall(frame);assert exact(s,len(answer))==answer
        with connect() as s:
            s.sendall(b'\x00\x0b');closed(s)
        with connect() as s:
            s.sendall(frame);assert exact(s,len(answer))==answer
        print(f'PASS TCP{num} bounded pipeline, AAAA/MX/full TXT, query cap, idle/prefix/body deadline, malformed frame, recovery')
    finally:
        p.terminate()
        try:out=p.communicate(timeout=3)[0]
        except subprocess.TimeoutExpired:p.kill();out=p.communicate()[0]
        if sys.exc_info()[0]:print(out,file=sys.stderr)
run(socket.AF_INET,'127.0.0.1','4')
if '--ipv6' in sys.argv:run(socket.AF_INET6,'::1','6')
