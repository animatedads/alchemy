"""Deterministic UDP DNS fixture; no external resolver or mail is contacted."""
import socket, struct, sys
ready=sys.argv[1]
sock=socket.socket(socket.AF_INET,socket.SOCK_DGRAM)
sock.bind(("127.0.0.1",0))
with open(ready,"w") as f: f.write(str(sock.getsockname()[1]))
def name(s):
    if s==".": return b"\x00"
    return b"".join(bytes([len(x)])+x.encode("ascii") for x in s.split("."))+b"\x00"
while True:
    req,peer=sock.recvfrom(4096)
    p=12; labels=[]
    while req[p]:
        size=req[p]; p+=1; labels.append(req[p:p+size].decode("ascii")); p+=size
    p+=5
    q=".".join(labels).lower()
    code=3 if q=="nxdomain.test" else 2 if q=="servfail.test" else 0
    recs=[]
    if q=="mx.test":
        recs=[(20,"mx2.example.test"),(10,"mx1.example.test")]
    elif q=="null.test":
        recs=[(0,".")]
    ans=b""
    def rr(owner, typ, rdata):
        return owner+struct.pack("!HHIH",typ,1,60,len(rdata))+rdata
    if q=="alias.test":
        ans=rr(b"\xc0\x0c",5,name("canonical.test"))+rr(name("canonical.test"),15,struct.pack("!H",10)+name("mx1.example.test"))
    elif q=="alias-only.test":
        ans=rr(b"\xc0\x0c",5,name("canonical.test"))
    elif q=="unrelated.test":
        ans=rr(name("other.test"),15,struct.pack("!H",10)+name("wrong.test"))
    elif q=="malformed.test":
        ans=rr(b"\xc0\x0c",15,b"\x00\x0a")
    elif q=="mixed-null.test":
        recs=[(0,"."),(10,"mx1.example.test")]
    for pref,host in recs:
        rd=struct.pack("!H",pref)+name(host)
        ans+=b"\xc0\x0c"+struct.pack("!HHIH",15,1,60,len(rd))+rd
    count=len(recs)
    if q=="alias.test": count=2
    elif q in {"alias-only.test","unrelated.test","malformed.test"}: count=1
    reply=req[:2]+struct.pack("!HHHHH",0x8180|code,1,count,0,0)+req[12:p]+ans
    sock.sendto(reply,peer)
