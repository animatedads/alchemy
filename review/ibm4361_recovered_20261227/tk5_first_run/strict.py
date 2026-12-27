# strict comparison after collapsing TIO wait loops; Claude (Opus 5.6)
import re
def wit():
    for l in open('/home/claude/witness/trace.log',errors='replace'):
        m=re.search(r'PSW=[0-9A-F]{8}..([0-9A-F]{6}) INST=([0-9A-F]+)\s+(\S+)',l)
        if m: yield (m.group(1),m.group(2)[:4])
def ours():
    for l in open('b.trace'):
        if len(l)==12: yield tuple(l.split())
def collapse(it):
    out=[]
    for x in it:
        out.append(x)
        for p in (2,3,4):
            if len(out)>=2*p and out[-p:]==out[-2*p:-p] and any(o[1][:2]=='9D' for o in out[-p:]): del out[-p:]; break
    return out
a=collapse(ours()); b=collapse(wit())
n=min(len(a),len(b)); i=next((k for k in range(n) if a[k]!=b[k]),n)
print('ours',len(a),'witness',len(b),'identical for',i)
if i<n:
    for k in range(i-6,i+8): print(k,a[k],b[k],'' if a[k]==b[k] else '<<<')
