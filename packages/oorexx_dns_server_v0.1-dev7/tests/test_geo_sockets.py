"""Actual socket sources, synthetic UK/US/blocked. No live DNS."""
import socket, struct, subprocess, time, sys
from pathlib import Path
root=Path(__file__).resolve().parents[1]
query=bytes.fromhex('12340100000100000000000003777777076578616d706c6504746573740000010001')
def read_exact(s,n):
    data=b''
    while len(data)<n:
        b=s.recv(n-len(data))
        if not b: raise EOFError('short response')
        data+=b
    return data
def ask(family,method,port,source):
    with socket.socket(family,socket.SOCK_DGRAM if method=='UDP' else socket.SOCK_STREAM) as s:
        s.settimeout(1)
        s.bind((source,0))
        s.connect(('127.0.0.1' if family==socket.AF_INET else '::1',port))
        if method=='UDP':
            s.send(query)
            return s.recv(65535)
        s.sendall(struct.pack('!H',len(query))+query)
        return read_exact(s,struct.unpack('!H',read_exact(s,2))[0])
count=0
for family,num in [(socket.AF_INET,'4'),(socket.AF_INET6,'6')]:
    for method in ['UDP','TCP']:
        with socket.socket(family,socket.SOCK_DGRAM if method=='UDP' else socket.SOCK_STREAM) as tmp:
            tmp.bind(('127.0.0.1' if num=='4' else '::1',0));port=tmp.getsockname()[1]
        p=subprocess.Popen(['rexx',str(root/'qualification/dns_geo_lab.rex'),num,method,str(port)],cwd=root,stdout=subprocess.PIPE,stderr=subprocess.STDOUT,text=True)
        try:
            cases=[('127.0.0.2','192.0.2.10'),('127.0.0.3','198.51.100.10'),('127.0.0.4',None),('127.0.0.1','192.0.2.10')] if num=='4' else [('::1','198.51.100.10')]
            deadline=time.monotonic()+10
            for source,want in cases:
                while True:
                    try:
                        r=ask(family,method,port,source)
                        break
                    except (OSError,EOFError):
                        if p.poll() is not None or time.monotonic()>deadline: raise
                        time.sleep(.05)
                if want is None:
                    assert r[3]&15==5 and r[6:8]==b'\0\0',(source,r.hex())
                else:
                    assert r[3]&15==0 and r[-4:]==socket.inet_aton(want),(source,r.hex())
                count+=1
        finally:
            p.terminate()
            try: out=p.communicate(timeout=3)[0]
            except subprocess.TimeoutExpired: p.kill();out=p.communicate()[0]
            if sys.exc_info()[0]: print(out,file=sys.stderr)
print(f'PASS {count} actual source-selected UDP4/TCP4/UDP6/TCP6 replies')
