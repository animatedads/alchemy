"""read CKD_C370 images: tracks, data sets, members, texts. Code: Claude (Opus 5.6)"""
import struct,zlib,sys,os
D=os.environ.get('DASD','/tmp/guide.kvC9/work/volumes')
class Vol:
    def __init__(s,p):
        s.f=open(p,'rb').read(); f=s.f; s.heads,=struct.unpack_from('<I',f,8); s.cyls,=struct.unpack_from('<I',f,552); n,=struct.unpack_from('<I',f,516); s.l1=struct.unpack_from('<%dI'%n,f,1024); s.n=s.heads*s.cyls
    def raw(s,n):
        a=s.l1[n//256] if n//256<len(s.l1) else 0
        if a in(0,0xffffffff): return b''
        p,l=struct.unpack_from('<IH',s.f,a+(n%256)*8)
        if p==0 or l<6: return b''
        d=s.f[p:p+l]; return d if d[0]==0 else b'\0'+d[1:5]+zlib.decompress(d[5:])
    def recs(s,n):
        d=s.raw(n); p=5; o=[]
        while p+8<=len(d) and d[p:p+8]!=b'\xff'*8:
            k=d[p+5]; l=d[p+6]<<8|d[p+7]; o.append((d[p+4],d[p+8:p+8+k],d[p+8+k:p+8+k+l])); p+=8+k+l
        return o
    def dsns(s):
        o={}; f3={}
        for c in range(s.n):
            r=s.recs(c)
            for x in r:
                if len(x[1])==44 and len(x[2])==96 and x[2][0]==0xF1:
                    e=[]
                    for i in range(3):
                        y=x[2][61+10*i:71+10*i]
                        if y[0]: a=struct.unpack('>4H',y[2:]); e.append((a[0]*s.heads+a[1],a[2]*s.heads+a[3]))
                    o[x[1].decode('cp037').strip()]=(e,x[2])
            if o and c>5000//1 : break
            if o and c>o.get('_',([(0,0)],))[0][0][0]+400: break
        return o
if __name__=='__main__':
    if sys.argv[1]=='ds':
        for v in sys.argv[2:]:
            for k,(e,x) in sorted(Vol(D+'/'+v).dsns().items()): print(v,k,e)
    if sys.argv[1]=='find':
        t=sys.argv[2].encode('cp037')
        for v in sys.argv[3:]:
            V=Vol(D+'/'+v); ds=V.dsns()
            for c in range(V.n):
                for r in V.recs(c):
                    q=r[2].find(t)
                    while q>=0:
                        n=[k for k,(e,x) in ds.items() if any(a<=c<=b for a,b in e)]
                        print(v,n,c,r[0],q,''.join(ch if ch.isprintable() else '.' for ch in r[2][max(0,q-30):q+90].decode('cp037'))); q=r[2].find(t,q+1)
