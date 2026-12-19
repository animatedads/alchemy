"""Bounded independent loopback comparison, not DNS-OARC dnsperf.
Reports actual offered and count during timed interval, then drains for 0.5 sec.
Verifies every returned byte including unique transaction IDs. Linux per-socket
drops from /proc/net/udp. A single connected generator cannot qualify peak QPS.
"""
import csv,socket,time,subprocess,sys,select,random,struct
from pathlib import Path
root=Path(__file__).resolve().parents[1]
query,answer=next((bytes.fromhex(q),bytes.fromhex(a)) for label,mode,q,a in
    (line.split() for line in (root/'fixtures/wire_vectors.tsv').read_text().splitlines())
    if label=='A_mixed_case')
def drops(port):
    addr=f'0100007F:{port:04X}'
    for line in Path('/proc/net/udp').read_text().splitlines()[1:]:
        cols=line.split()
        if cols[1]==addr:return int(cols[-1])
    raise RuntimeError('listener not found in /proc/net/udp')
def stage(mode,buf,rate,duration):
    with socket.socket(socket.AF_INET,socket.SOCK_DGRAM) as h:
        h.bind(('127.0.0.1',0));port=h.getsockname()[1]
    p=subprocess.Popen(['rexx',str(root/'qualification/udp4_probe.rex'),str(port),
                        str(root/'fixtures/lab.zone'),mode,str(buf)],cwd=root,
                        stdout=subprocess.PIPE,stderr=subprocess.STDOUT,text=True)
    try:
        with socket.socket(socket.AF_INET,socket.SOCK_DGRAM) as s:
            s.setsockopt(socket.SOL_SOCKET,socket.SO_RCVBUF,1048576)
            s.settimeout(.15);s.connect(('127.0.0.1',port))
            until=time.monotonic()+8
            while True:
                try:
                    s.send(query);assert s.recv(65535)==answer;break
                except OSError:
                    if p.poll() is not None or time.monotonic()>until:raise
            s.setblocking(False)
            base=drops(port)
            tx=0;seen=set();timed=0;bad=0;dupes=0;blocked=0
            def drain():
                nonlocal bad,dupes,timed
                while True:
                    try:r=s.recv(65535)
                    except BlockingIOError:break
                    i=int.from_bytes(r[:2],'big')
                    if i>=tx or r[2:]!=answer[2:]:
                        bad+=1;continue
                    if i in seen:dupes+=1;continue
                    seen.add(i)
                    if time.monotonic()<end:timed+=1
            t=time.monotonic();end=t+duration
            # Pace by elapsed time, limit bursts to 16 and do not catch up after end.
            while time.monotonic()<end:
                want=min(int((time.monotonic()-t)*rate),tx+16)
                while tx<want and time.monotonic()<end:
                    try:
                        s.send(struct.pack('!H',tx)+query[2:]);tx+=1
                    except BlockingIOError:blocked+=1;break
                drain()
                nexttime=t+(tx+1)/rate
                pause=min(.0008,max(0,nexttime-time.monotonic()),max(0,end-time.monotonic()))
                if pause:select.select([s],[],[],pause)
            grace=time.monotonic()+.5
            while time.monotonic()<grace:
                select.select([s],[],[],.01);drain()
            kernel=drops(port)-base
        if p.poll() is not None:raise RuntimeError('probe exited')
    finally:
        p.terminate()
        try:out=p.communicate(timeout=3)[0]
        except subprocess.TimeoutExpired:p.kill();out=p.communicate()[0]
        if sys.exc_info()[0]:print(out,file=sys.stderr)
    line=next(x for x in out.splitlines() if x.startswith('LAB '))
    actual=int(line.split()[-1])
    assert not bad and not dupes,(bad,dupes)
    return [mode,buf,actual,rate,duration,tx,timed,len(seen),tx-len(seen),
            kernel,blocked,round(timed/duration,1),round(100*(tx-len(seen))/max(1,tx),3)]
def main():
    w=csv.writer(sys.stdout)
    w.writerow(['path','requested_rcvbuf','actual_rcvbuf','target_qps','seconds',
                'sent','received_in_window','received_with_drain','missing','kernel_drops',
                'client_send_blocked','completed_qps_window','loss_pct_after_drain'])
    for rate in (5000,10000):
        for rep in range(2):
            combinations=[(m,b) for m in ('PROVIDER','DIRECT') for b in (0,1048576)]
            random.Random(rate+rep).shuffle(combinations)
            for mode,buf in combinations:
                w.writerow(stage(mode,buf,rate,2.0))
                sys.stdout.flush()
if __name__=='__main__':main()
