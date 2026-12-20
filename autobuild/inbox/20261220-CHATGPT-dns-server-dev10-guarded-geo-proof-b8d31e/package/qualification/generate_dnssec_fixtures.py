"""Independent test-only signer. Generates synthetic ECDSA P256 fixtures.
Private key generated ephemerally, never saved. No production signing role.
Uses Python cryptography as independent oracle, not as server dependency.
"""
import base64, hashlib, struct
from pathlib import Path
from cryptography.hazmat.primitives.asymmetric import ec
from cryptography.hazmat.primitives.asymmetric.utils import decode_dss_signature
from cryptography.hazmat.primitives import hashes
root=Path(__file__).resolve().parents[1]
out=root/'fixtures'
zone='example.test.'
def wire(name):
    return b''.join(bytes([len(x)])+x.encode('ascii').lower() for x in name.rstrip('.').split('.'))+b'\0'
def order(name):return tuple(x.lower().encode() for x in reversed(name.rstrip('.').split('.')))
def bitmap(ts):
    blocks={}
    for t in ts:
        w,bit=divmod(t,256);b=blocks.setdefault(w,bytearray(32));b[bit//8]|=0x80>>(bit%8)
    return b''.join(bytes([w,len(b.rstrip(b'\0'))])+b.rstrip(b'\0') for w,b in sorted(blocks.items()))
def rr(name,t,ttl,r):return wire(name)+struct.pack('!HHIH',t,1,ttl,len(r))+r
def make(mode):
    key=ec.generate_private_key(ec.SECP256R1())
    pk=key.public_key().public_numbers()
    dnskey=b'\x01\x01\x03\x0d'+pk.x.to_bytes(32,'big')+pk.y.to_bytes(32,'big')
    tag=sum(x<<(8 if i%2==0 else 0) for i,x in enumerate(dnskey));tag=(tag+(tag>>16))&65535
    sets={}
    def add(n,t,ttl,data):
        assert n.endswith(zone)
        k=(n,t)
        if k not in sets:sets[k]=(ttl,[])
        assert sets[k][0]==ttl
        sets[k][1].append(data)
    # Deliberately selected signed profile, not historical full typed registry.
    for line in (out/'lab.zone').read_text().splitlines()[1:14]:
        n,t,ttl,r=line.split()
        add(n,int(t),int(ttl),bytes.fromhex(r))
    add('mail.example.test.',28,300,bytes.fromhex('20010db8000000000000000000000025'))
    add(zone,15,300,b'\x00\x14'+wire('secondary.example.test.'))
    add(zone,48,300,dnskey)
    if mode=='NSEC3':add(zone,51,300,b'\x01\0\0\0\0')
    present={}
    for n,t in sets:present.setdefault(n,set()).update((t,46))
    owners=set(present)
    all_names=set(owners)
    for n in owners:
        while n!=zone:
            n=n.split('.',1)[1];all_names.add(n)
    if mode=='NSEC':
        names=sorted(owners,key=order)
        for i,n in enumerate(names):add(n,47,60,wire(names[(i+1)%len(names)])+bitmap(present[n]|{47}))
    else:
        hashed=sorted((hashlib.sha1(wire(n)).digest(),n) for n in all_names)
        for i,(h,n) in enumerate(hashed):
            hn=base64.b32hexencode(h).decode().lower()+'.'+zone
            nxt=hashed[(i+1)%len(hashed)][0]
            add(hn,50,60,b'\x01\0\0\0\0\x14'+nxt+bitmap(present.get(n,set())))
    lines=[zone]
    # Test validity spans fixed dates 2026-01-01 .. 2030-01-01; no production recommendation.
    inc=1767225600; exp=1893456000
    for (n,t),(ttl,rs) in sorted(sets.items(),key=lambda x:(order(x[0][0]),x[0][1])):
        head=struct.pack('!HBBIIIH',t,13,len(n.rstrip('.').split('.')),ttl,exp,inc,tag)+wire(zone)
        mat=head+b''.join(rr(n,t,ttl,r) for r in sorted(rs))
        r,s=decode_dss_signature(key.sign(mat,ec.ECDSA(hashes.SHA256())))
        sign=head+r.to_bytes(32,'big')+s.to_bytes(32,'big')
        for data in rs:lines.append(f'{n} {t} {ttl} {data.hex() or "-"}')
        lines.append(f'{n} 46 {ttl} {sign.hex()}')
    stem='signed-'+mode.lower()
    (out/(stem+'.zone')).write_text('\n'.join(lines)+'\n')
    (out/(stem+'.key')).write_text(dnskey.hex()+'\n')
    (out/(stem+'.trust')).write_text(f'{zone} 300 IN DNSKEY 257 3 13 {base64.b64encode(dnskey[4:]).decode()}\n')
    print(stem,len(sets),'RRsets',len(all_names),'original names')
for mode in ('NSEC','NSEC3'):make(mode)
