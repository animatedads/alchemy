import re,collections,sys
sup=set(open('/tmp/sup').read().split())
c=collections.Counter();first={};name={};n=0;ec=None;dat=None;waits=[]
for l in open('/home/claude/witness/trace.log',errors='replace'):
    m=re.search(r'PSW=([0-9A-F]{8})([0-9A-F]{8}) INST=([0-9A-F]+)\s+(\S+)',l)
    if not m: continue
    n+=1;p,a,i,mn=m.groups();op=i[:2]
    k=i[:4] if op=='B2' else op
    c[k]+=1;first.setdefault(k,(n,a));name.setdefault(k,mn)
    b=int(p[2:4],16)&0x08   # bit 12
    if b and ec is None: ec=(n,p+a)
    if b and int(p[:2],16)&4 and dat is None: dat=(n,p+a)
print('traced',n,'distinct',len(c),'first EC',ec,'first DAT on',dat)
miss=[k for k in c if (k not in sup and k[:2]!='B2') or k[:2]=='B2']
for k in sorted(miss,key=lambda k:first[k]): print(k,name[k],'count',c[k],'first at',first[k])
