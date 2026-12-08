"""Run the four independent lab listeners concurrently on one numeric port.
Use the same complete zone snapshot and query both address families for BOTH
address RR types. No private or production network access.
"""
import os,socket,struct,subprocess,time,sys
from pathlib import Path
root=Path(__file__).resolve().parents[1]
vectors={}
for line in (root/'fixtures/wire_vectors.tsv').read_text().splitlines():
    label,mode,request,response=line.split()
    if label in ('A_mixed_case','AAAA','MX','TXT','EDNS_large'):
        vectors[label]=(bytes.fromhex(request),bytes.fromhex(response))
assert len(vectors)==5
with socket.socket(socket.AF_INET,socket.SOCK_STREAM) as tmp:
    tmp.bind(('127.0.0.1',0));port=tmp.getsockname()[1]
config=[(socket.AF_INET,'127.0.0.1','dns_lab.rex','UDP'),
        (socket.AF_INET,'127.0.0.1','dns_lab.rex','TCP'),
        (socket.AF_INET6,'::1','dns_lab6.rex','UDP'),
        (socket.AF_INET6,'::1','dns_lab6.rex','TCP')]
ps=[]
def read_exact(sock,count):
    out=b''
    while len(out)<count:
        nextpart=sock.recv(count-len(out))
        if not nextpart:raise EOFError("short reply")
        out+=nextpart
    return out
def ask(family,host,mode,q):
    kind=socket.SOCK_DGRAM if mode=='UDP' else socket.SOCK_STREAM
    with socket.socket(family,kind) as s:
        s.settimeout(.8);s.connect((host,port))
        if mode=='UDP':
            s.send(q);return s.recv(65535)
        s.sendall(struct.pack('!H',len(q))+q)
        return read_exact(s,struct.unpack('!H',read_exact(s,2))[0])
try:
    for family,host,runner,mode in config:
        ps.append(subprocess.Popen(['rexx',str(root/'src'/runner),mode,str(port),str(root/'fixtures/lab.zone')],
                                   cwd=root,stdout=subprocess.PIPE,stderr=subprocess.STDOUT,text=True))
    count=0
    for family,host,runner,mode in config:
        deadline=time.monotonic()+10
        q,a=vectors['A_mixed_case']
        while True:
            try:
                assert ask(family,host,mode,q)==a
                break
            except (OSError,EOFError):
                if any(p.poll() is not None for p in ps) or time.monotonic()>deadline:raise
                time.sleep(.05)
        for label,(q,a) in vectors.items():
            assert ask(family,host,mode,q)==a,(family,mode,label)
            count+=1
    print(f"PASS {count} simultaneous UDP4/TCP4/UDP6/TCP6 queries on one port")
finally:
    for p in ps:p.terminate()
    for p in ps:
        try:output=p.communicate(timeout=3)[0]
        except subprocess.TimeoutExpired:p.kill();output=p.communicate()[0]
        if sys.exc_info()[0]:print(output,file=sys.stderr)
