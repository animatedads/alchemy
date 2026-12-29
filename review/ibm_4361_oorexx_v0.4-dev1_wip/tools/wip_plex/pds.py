"""members of a card library, straight from an image: python3 pds.py VOLUME DATASET MEMBER..."""
import sys,struct,ckd
def member(vol,ds,name):
    V=ckd.Vol(ckd.D+'/'+vol); e,x=V.dsns()[ds]; tr=[c for a,b in e for c in range(a,b+1)]; loc=None
    for c in tr:
        rs=V.recs(c); d=[r for r in rs if len(r[1])==8 and len(r[2])==256]
        for r in d:
            b=r[2]; n=struct.unpack('>H',b[:2])[0]; p=2
            while p<n and b[p:p+8]!=b'\xff'*8:
                if b[p:p+8].decode('cp037').strip()==name: loc=(tr[(b[p+8]<<8)|b[p+9]],b[p+10])
                p+=12+2*(b[p+11]&31)
        if loc or not rs: break
    if not loc: return None
    out=b''; j=tr.index(loc[0])
    while j<len(tr):
        for r in V.recs(tr[j]):
            if r[0]==0 or (tr[j]==loc[0] and r[0]<loc[1]): continue
            if len(r[2])==0: return out
            out+=r[2]
        j+=1
    return out
if __name__=='__main__':
    for m in sys.argv[3:]:
        d=member(sys.argv[1],sys.argv[2],m); print('=====',m)
        if d: d=d.decode('cp037'); print('\n'.join(d[i:i+72].rstrip() for i in range(0,len(d),80)))
