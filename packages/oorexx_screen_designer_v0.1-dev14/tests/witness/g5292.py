"""g5292.py -- a second reader of 5292 Model 2 graphic blocks, with none of
Graphics5292.cls in it.  Reads lines 'B hexblock' and 'P row' (288 rows, bottom
first) for each picture; says where a pel differs.  Same author: a misreading
of IBM's text could be in both.  Architecture: Tom Dyer. Code: Claude (Opus 5.6)."""
import sys
from fractions import Fraction as F
from math import ceil, floor
W, H = 480, 288
class T:
    def __init__(s):
        s.g=[[0]*W for _ in range(H)]; s.c=7; s.st=[15,0,15,0]; s.of=None; s.mix=3; s.mk=0; s.w=0; s.f=(0,0,0); s.sh=[]; s.o=None; s.d=[]
    def set(s,x,y):
        if 0<=x<W and 0<=y<H:
            r=s.g[y]; r[x]= r[x]|s.c if s.mix==1 else r[x]^s.c if s.mix==2 else s.c
    def vis(s,n):
        if s.of:
            a,l=s.of
            if n>=0:
                if n<l: return a%2==0
                n-=l
                for i in range(a+1,4):
                    if n<s.st[i]: return i%2==0
                    n-=s.st[i]
            # to the left of the start only whole turns
        t=sum(s.st)
        if t==0: return False
        n%=t
        for i in range(4):
            if n<s.st[i]: return i%2==0
            n-=s.st[i]
    def line(s,p,styled):
        x,y=p[0]; px=[(x,y,None)]; turns=set(); was=None; first=None
        for tx,ty in p[1:]:
            if (tx,ty)==(x,y): continue
            way=0 if tx==x else 1 if ty==y else None       # upright, level, or neither
            if len(px)==1: first=way
            elif None not in (was,way) and was!=way: turns.add(len(px)-1)
            was=way
            dx,dy=abs(tx-x),abs(ty-y); sx=(tx>x)-(tx<x); sy=(ty>y)-(ty<y); e=dx-dy
            while (x,y)!=(tx,ty):
                q=2*e
                if q>=-dy: e-=dy; x+=sx
                if q<=dx: e+=dx; y+=sy
                px.append((x,y,dy>dx))
        if len(px)>1: px[0]=(px[0][0],px[0][1],px[1][2])
        if len(px)>1 and p[0]==(x,y) and None not in (was,first) and was!=first: turns|={0,len(px)-1}
        out=set()
        for i,(a,b,st) in enumerate(px):
            if styled and not s.vis(i): continue
            out.add((a,b))
            if s.w: out.add((a+1,b) if st else (a,b+1))
            if s.w and i in turns: out|={(a+1,b),(a,b+1),(a+1,b+1)}   # the Terminal Machine's rule since candidate27; not in IBM's text as we know it
        for a,b in out: s.set(a,b)
    def ins(s,p,y):
        c=[]
        for (x1,y1),(x2,y2) in zip(p,p[1:]+p[:1]):
            if y1!=y2 and min(y1,y2)<=y<max(y1,y2): c.append(x1+F((y-y1)*(x2-x1),y2-y1))
        c.sort(); r=set()
        for a,b in zip(c[::2],c[1::2]): r|=set(range(ceil(a),floor(b)+1))
        return r
    def do(s):
        o,d=s.o,s.d; s.o,s.d=None,[]
        pt=lambda v:[(v[i]*64+v[i+1],v[i+2]*64+v[i+3]) for i in range(0,len(v),4)]
        if o==0xB0: s.c=d[0]
        elif o==0xB1: s.st=d; s.of=None
        elif o==0xB2: s.of=(d[0]>>4,d[0]&15)
        elif o==0xB3: s.mix=d[0]
        elif o==0xB5: s.mk=d[0]
        elif o==0xB6: s.w=d[0]
        elif o==0xB7: s.f=(d[0]>>2,d[0]&3,d[1])
        elif o==0xA3:
            c=s.c; s.c=d[0]
            for x in range(W):
                if s.vis(x):
                    for y in range(H): s.set(x,y)
            s.c=c
        elif o==0xA0: s.line(pt(d),True)
        elif o==0xA6: s.sh.append(pt(d))
        elif o==0xA1:
            x,y=pt(d[:4])[0]
            for v in d[4:]:
                for k in range(5,-1,-1):
                    if v>>k&1: s.set(x,y)
                    x+=1
        elif o==0xA4:
            M=["#####"]*5,["###"]*3,["#####","#...#","#...#","#...#","#####"],["..#..","..#..","#####","..#..","..#.."],["#...#",".#.#.","..#..",".#.#.","#...#"],["..#..",".###.","#####",".###.","..#.."],["..#..",".#.#.","#...#",".#.#.","..#.."],["#.#.#",".###.","..#..",".###.","#.#.#"],["#.#.#",".###.","#####",".###.","#.#.#"]
            m=M[s.mk]; h=len(m)//2
            for x,y in pt(d):
                if x<h or y<h or x+h>=W or y+h>=H: continue
                for i,r in enumerate(m):
                    for j,ch in enumerate(r):
                        if ch=='#': s.set(x-h+j,y+h-i)
        elif o==0xA5:
            p=pt(d); ln,how,sf=s.f
            if how in(0,2):
                for y in range(H):
                    r=s.ins(p,y)
                    for q in s.sh: pass
                    odd={}
                    for q in s.sh:
                        for x in s.ins(q,y): odd[x]=odd.get(x,0)+1
                    r={x for x in r if odd.get(x,0)%2==0}
                    if not r: continue
                    lo=min(r)
                    for x in r:
                        if s.vis({0:x+sf,1:x-lo+sf,2:x-y+sf,3:x+y+sf}[ln]): s.set(x,y)
            if how!=2: s.line(p+p[:1],how==3)
            s.sh=[]
    def block(s,b):
        i=1 if b[0]==255 else 0
        for v in b[i:]:
            if 64<=v<128:
                s.d.append(v-64)
                if len(s.d)=={0xB1:4,0xB7:2,0xA3:1,0xB0:1,0xB2:1,0xB3:1,0xB5:1,0xB6:1}.get(s.o): s.do()
            elif v==0x92: s.do()
            elif v in(0x90,0x91,0x95): return
            elif v>=0xA0: s.o=v; s.d=[]
t=T(); n=bad=rows=0; got=[]
for l in sys.stdin:
    k,_,v=l.strip().partition(' ')
    if k=='B': t.block(bytes.fromhex(v))
    elif k=='P': got.append(v)
    if len(got)==H:
        n+=1
        w=[''.join(map(str,r)) for r in t.g]
        d=[(y,[x for x in range(W) if w[y][x]!=got[y][x]][:3]) for y in range(H) if w[y]!=got[y]]
        if d: bad+=1; print('picture',n,'differs in',len(d),'lines, first',d[0])
        t=T(); got=[]
want=int(sys.argv[1])
print('g5292:',n,'of',want,'pictures,',bad,'different'); sys.exit(bad>0 or n!=want)
