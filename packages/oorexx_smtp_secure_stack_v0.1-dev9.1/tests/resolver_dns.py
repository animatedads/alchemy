# A DNS server on 127.0.0.1:53 for resolver_smoke.sh.  Coding: Claude (Opus 5.6), 23 Dec 2026.
import socket,struct,threading
def n(s): return b''.join(bytes([len(p)])+p.encode() for p in s.split('.') if p)+b'\0'
Z={('good.test',15):[(15,struct.pack('>H',20)+n('mx2.good.test')),(15,struct.pack('>H',10)+b'\x03mx1\xc0\x0c')],('mx1.good.test',1):[(5,n('real.good.test')),(1,bytes([198,41,0,4]))],
   ('null.test',15):[(15,b'\0\0\0')],('big.test',15):[(15,struct.pack('>H',i)+n('mail-server-number-%d.big.test'%i)) for i in range(60)],('none.test',1):[(1,b'\x7f\0\0\1')]}
def reply(q,udp):
    i=12; L=[]
    while q[i]: L.append(q[i+1:i+1+q[i]].decode()); i+=q[i]+1
    t=struct.unpack('>H',q[i+1:i+3])[0]; name='.'.join(L).lower(); q0=q[12:i+5]
    if name=='fail.test': return q[:2]+b'\x81\x82'+b'\0\1\0\0\0\0\0\0'+q0
    if name=='silent.test': return None
    known=any(k[0]==name for k in Z); R=Z.get((name,t),[])
    a=b''.join(b'\xc0\x0c'+struct.pack('>HHIH',k,1,60,len(d))+d for k,d in R)
    if udp and len(a)>400: return q[:2]+b'\x83\x80'+b'\0\1\0\0\0\0\0\0'+q0
    return q[:2]+(b'\x81\x80' if known else b'\x81\x83')+struct.pack('>HHHH',1,len(R),0,0)+q0+a
u=socket.socket(socket.AF_INET,socket.SOCK_DGRAM); u.bind(('127.0.0.1',53)); s=socket.socket(); s.setsockopt(1,2,1); s.bind(('127.0.0.1',53)); s.listen(5)
def tcp():
    while True:
        c,_=s.accept(); l=struct.unpack('>H',c.recv(2))[0]; r=reply(c.recv(l),False); c.sendall(struct.pack('>H',len(r))+r); c.close()
threading.Thread(target=tcp,daemon=True).start()
while True:
    q,a=u.recvfrom(4096); r=reply(q,True)
    if r: u.sendto(r,a)
