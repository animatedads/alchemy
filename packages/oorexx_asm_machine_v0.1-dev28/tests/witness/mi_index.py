# mi_index.py - the same work as mi_index.rex, with Python's lists and an own reading of IBM's text (FNDINXEN, INSINXEN, RMVINXEN, EDIT).
# Architecture: Tom Dyer.  Code: Claude (Opus 5.6).
import sys
lines=open(sys.argv[1]).read().split('\n')
n=bad=0; entries=[]; att=key=0
def edit(d,sign,mask,size):
    eos=0xAE; i=0; out=[]; k=0; first=None; fl=(b'',b''); fill=0x40; neg=sign=='-'; digits_seen=0; hard=False; any_soft=False
    if mask[0]<0x40: eos=mask[0]; i=1
    def text():
        nonlocal i
        j=i
        while j<len(mask) and mask[j]!=eos: j+=1
        if j>=len(mask): raise ValueError('EDIT_MASK')
        t=mask[i:j]; i=j+1; return t
    while i<len(mask):
        c=mask[i]; i+=1
        if c in (0xB0,0xB1,0xB2) and hard: raise ValueError('EDIT_MASK')
        if c==0xAF:
            a=text(); b=text(); out+= b if neg else a
        elif c==0xB1:
            if any_soft: raise ValueError('EDIT_MASK')
            any_soft=True; fill=mask[i]; i+=1; a=text(); b=text(); fl=(a,b); w=max(len(a),len(b))
            for q in range(w):
                if i>=len(mask) or mask[i]!=0xB2: raise ValueError('LENGTH_CONFORMANCE')
                i+=1; out.append(fill)
        elif c==0xB0:
            any_soft=True; t=text(); out+= [fill]*len(t) if first is None else t
        elif c==0xB3:
            hard=True; t=text()
            if first is None: first=len(out)
            out+=t
        elif c==0xB2 or 0xAA<=c<=0xAD:
            if k>=len(d): raise ValueError('EDIT_DIGITS')
            z=int(d[k]); k+=1
            if c==0xB2:
                any_soft=True
                if first is None and z==0: out.append(fill); continue
                zone=0xF0
            else:
                hard=True; zone=0xF0 if c==0xAA or not neg else 0xD0
            if first is None: first=len(out)
            out.append(zone+z)
        else: raise ValueError('EDIT_MASK')
    if k<len(d): raise ValueError('EDIT_DIGITS')
    if len(out)!=size: raise ValueError('LENGTH_CONFORMANCE')
    if first is not None:
        t=fl[1] if neg else fl[0]; out[first-len(t):first]=t
    return bytes(out).hex().upper()
for l in lines:
    w=l.split()
    if not w: continue
    if w[0]=='INDEX': att=int(w[1],16); key=int(w[2]); entries=[]; continue
    n+=1
    if w[0]=='EDIT':
        _,ty,dg,v,m,size,got=w; s='-' if v[0]=='-' and int(v)!=0 else '+'
        try: want=edit(v.lstrip('-').zfill(int(dg)),s,bytes.fromhex(m),int(size))
        except ValueError as e: want=str(e)
    elif w[0]=='FAULT': want='no fault'; got=l
    else:
        what,rule,length,count,a,said=w[0],int(w[1]),int(w[2]),int(w[3]),bytes.fromhex(w[4]),w[5]; got=' '.join(w[5:])
        if what=='I':
            e=a[:length]; same=[x for x in entries if (x[:key]==e[:key] if key else x==e)]
            if same and rule!=2: want='1801 -1'
            else:
                for x in same: entries.remove(x)
                entries.append(e); want='- 1'
        else:
            p=a[:length]; q=a[8:8+length]
            up=sorted(entries); down=up[::-1]
            pick={1:lambda:[x for x in up if x[:length]==p],2:lambda:[x for x in up if x[:length]>p],3:lambda:[x for x in down if x[:length]<p],4:lambda:[x for x in up if x[:length]>=p],
                  5:lambda:[x for x in down if x[:length]<=p],6:lambda:up,7:lambda:down,8:lambda:[x for x in up if x[:length]>=p and x[:length]<=q]}[rule]()[:count]
            want=' '.join(['-',str(len(pick))]+[x.hex().upper() for x in pick])
            if what=='R': entries=[x for x in entries if x not in pick]
    if want!=got:
        bad+=1
        if bad<9: print('differs:',l[:200]); print('   want',want[:200])
print(n,'pieces of work,',bad,'differ')
sys.exit(bad>0)
