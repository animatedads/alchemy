import struct,sys
m=open(sys.argv[1],'rb').read(); w=lambda a:struct.unpack('>I',m[a:a+4])[0]&0xffffff
cvt=w(16); e=lambda b:''.join(c if c.isprintable() else '.' for c in b.decode('cp037'))
hits=[]
s='SYSDSN  '.encode('cp037'); q=m.find(s)
while q>=0:
    a=q-16
    if a%4==0:
        n,p,f,l=[w(a+4*i) for i in range(4)]
        if f and l and (w(n+4)==a or n==0) and f%4==0: hits.append(a)
    q=m.find(s,q+1)
for a in hits:
    b=a
    while w(b+4) and w(w(b+4))==b: b=w(b+4)
    refs=[i for i in range(0,0x40000,4) if w(i)==b]
    if not refs: continue
    print('SYSDSN major',hex(a),'first',hex(b),e(m[b+16:b+24]),'anchors',[hex(r) for r in refs],[hex(r-cvt) for r in refs if 0<=r-cvt<0x500])
    M=b
    while M:
        mi=w(M+8); k=0
        while mi:
            L=m[mi+16]; fl=m[mi+17]; q=w(mi+8); o=[]
            while q: o.append('%s%s asid %d tcb %x'%('S' if m[q+12]&0x80 else 'E','R' if m[q+12]&0x10 else '',struct.unpack('>H',m[q+14:q+16])[0],w(q+8))+(' LIST' if m[q+8]&0x80 or m[q+12]&0x20 else '')); q=w(q)
            print('  ',e(m[M+16:M+24]),'%02x'%fl,e(m[mi+20:mi+20+L]).strip()[:44],'|',o[:4]); mi=w(mi); k+=1
        M=w(M)
    break
