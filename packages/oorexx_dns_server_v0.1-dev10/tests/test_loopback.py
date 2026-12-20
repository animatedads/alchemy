"""Independent wire client; no Python in the server. Isolated localhost only."""
from pathlib import Path
import os, socket, struct, subprocess, time, sys

ROOT = Path(__file__).resolve().parents[1]
vectors=[]
for line in (ROOT/'fixtures/wire_vectors.tsv').read_text().splitlines():
    label, transport, query, reply = line.split()
    vectors.append((label, transport, bytes.fromhex(query), None if reply=='DROP' else bytes.fromhex(reply)))

def readexact(s,n):
    result=bytearray()
    while len(result)<n:
        chunk=s.recv(n-len(result))
        if not chunk: raise EOFError("short TCP reply")
        result.extend(chunk)
    return bytes(result)

def getport(family,host,mode):
    with socket.socket(family,socket.SOCK_DGRAM if mode=="UDP" else socket.SOCK_STREAM) as s:
        s.bind((host,0))
        return s.getsockname()[1]

count=0
families = [(socket.AF_INET,"127.0.0.1","dns_lab.rex")]
if os.environ.get("DNS_IPV6_TESTS")=="1":
    families.append((socket.AF_INET6,"::1","dns_lab6.rex"))
for family,host,runner in families:
  for mode in ['UDP','TCP']:
    port=getport(family,host,mode)
    proc=subprocess.Popen(['rexx',str(ROOT/'src'/runner),mode,str(port),str(ROOT/'fixtures/lab.zone')],
                          cwd=ROOT, stdout=subprocess.PIPE,stderr=subprocess.STDOUT,text=True)
    try:
        # TCP process startup may be slower with a newly launched rxapi.
        deadline=time.monotonic()+10
        if mode=='TCP':
            while True:
                try:
                    sock=socket.create_connection((host,port),timeout=.5)
                    break
                except OSError:
                    if proc.poll() is not None or time.monotonic()>deadline: raise
                    time.sleep(.1)
        else:
            sock=socket.socket(family,socket.SOCK_DGRAM)
            sock.connect((host,port))
            while True:
                try:
                    sock.settimeout(.5)
                    sock.send(vectors[0][2])
                    if sock.recv(65535)==vectors[0][3]: break
                    raise AssertionError("unexpected readiness reply")
                except (OSError,TimeoutError):
                    if proc.poll() is not None or time.monotonic()>deadline: raise
                    time.sleep(.1)
        with sock:
            sock.settimeout(1)
            for label,transport,q,want in vectors:
                if transport!=mode: continue
                if mode=='TCP':
                    sock.sendall(struct.pack('!H',len(q))+q)
                    got=readexact(sock,struct.unpack('!H',readexact(sock,2))[0])
                else:
                    sock.send(q)
                    try: got=sock.recv(65535)
                    except socket.timeout: got=None
                assert got==want,(mode,label,got,want)
                count+=1
        if mode=="UDP":
            with socket.socket(family,socket.SOCK_DGRAM) as second:
                second.settimeout(1)
                q=vectors[0][2]
                second.sendto(q,(host,port))
                got,addr=second.recvfrom(65535)
                assert got==vectors[0][3] and addr[0]==host
        print(f"PASS {mode}{6 if family==socket.AF_INET6 else 4} loopback")
    finally:
        proc.terminate()
        try: out=proc.communicate(timeout=3)[0]
        except subprocess.TimeoutExpired:
            proc.kill()
            out=proc.communicate()[0]
        if sys.exc_info()[0]: print(out,file=sys.stderr)
print(f"PASS {count} real-socket vectors")
