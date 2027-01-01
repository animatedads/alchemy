#!/usr/bin/env python3
"""can_length.py FILE - the same frames built bit by bit from ISO 11898-1, by other code.  Architecture: Tom Dyer.  Code: Claude (Opus 5.6)."""
import sys
n=bad=0
for l in open(sys.argv[1]):
    t,bits,back=l.split(); i,d=t.split('#'); r=d.startswith('R'); data=b'' if r else bytes.fromhex(d); dlc=int(d[1:]) if r else len(data); v=int(i,16)
    f=lambda x,w:[x>>k&1 for k in range(w-1,-1,-1)]
    s=[0]+(f(v,11)+[int(r),0,0] if len(i)==3 else f(v>>18,11)+[1,1]+f(v&0x3FFFF,18)+[int(r),0,0])+f(dlc,4)
    for b in data: s+=f(b,8)
    reg=0
    for b in s: reg=((reg<<1)^(0x4599 if (reg>>14&1)^b else 0))&0x7FFF
    s+=f(reg,15); out=[]
    for b in s:
        out.append(b)
        if len(out)>4 and len(set(out[-5:]))==1: out.append(1-b)
    n+=1; bad+=(len(out)+10!=int(bits)) or back!=t
print(n,'CAN frames,',bad,'of another length or changed on the way'); sys.exit(bad>0)
