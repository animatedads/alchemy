#!/usr/bin/env python3
"""mi_numbers.py FILE - the same calculations with Python's decimal module and byte layouts written anew.
Architecture: Tom Dyer.  Code: Claude (Opus 5.6)."""
import sys,re
from decimal import *
getcontext().prec=200
def coded(t,v,r):
    if t.startswith('BIN'):
        n=int(t[4]); u='UNS' in t; w=v.quantize(Decimal(1),ROUND_HALF_UP if r else ROUND_DOWN); w=int(w); lo,hi=(0,256**n-1) if u else (-256**n//2,256**n//2-1)
        return None if w<lo or w>hi else (w.to_bytes(n,'big',signed=not u).hex().upper(),Decimal(w))
    k,d,f=re.match(r'(\w+)\((\d+),(\d+)\)',t).groups(); d=int(d); f=int(f); w=v.quantize(Decimal(1).scaleb(-f),ROUND_HALF_UP if r else ROUND_DOWN); s=str(int(abs(w).scaleb(f)))
    if len(s)>d and s!='0': return None
    s=s.zfill(d); g='D' if w<0 else 'F'
    h=(s+g).zfill(2*(d//2+1)) if k=='PKD' else ''.join('F'+c for c in s[:-1])+g+s[-1]
    return h,w
def scaled(t,a,k):
    """IBM's text for SCALE: a shift of digits in a field like the source; base 2 for binary, 10 for decimal."""
    if t.startswith('BIN'):
        n=int(t[4]); u='UNS' in t; most=8*n-(1 if u else 2)
        if abs(k)>most: return 'SCALAR_VALUE'
        w=int(a)
        if k>=0: w=w<<k
        else:
            if w<0 and w%(1<<-k): return 'NOT_MODELLED'
            w=w>>-k
        lo,hi=(0,256**n-1) if u else (-256**n//2,256**n//2-1)
        return 'SIZE' if w<lo or w>hi else Decimal(w)
    if abs(k)>31: return 'SCALAR_VALUE'
    d,f=map(int,re.match(r'\w+\((\d+),(\d+)\)',t).groups()); digits=str(int(abs(a).scaleb(f))).zfill(d)
    if k>=0:
        digits=digits+'0'*k
        if digits[:len(digits)-d].strip('0'): return 'SIZE'
        digits=digits[-d:]
    else: digits=('0'*-k+digits)[:d]
    w=Decimal(int(digits)).scaleb(-f)
    return -w if a<0 else w
def too_wide(ta,a,tb,b):
    """IBM's text on aligning decimal operands: no more than 31 digits once both have the longer fraction."""
    f=[int(re.match(r'\w+\(\d+,(\d+)\)',t).group(1)) for t in (ta,tb) if not t.startswith('BIN')]
    return bool(f) and any(len(str(int(abs(x).scaleb(max(f)))))>31 for x in (a,b))
n=bad=0; kinds={}
for l in open(sys.argv[1]):
    op,forms,ta,a,tb,b,tr,res,cond=l.split(); a=Decimal(a); b=Decimal(b); n+=1; two=op in('DIV','REM')
    if two and b==0: want='DIVIDE_BY_ZERO -'
    elif op=='CMPNV': want='- %d'%((a>b)*0+0) if False else None
    if op=='CMPNV': g=(a>b)-(a<b); want='- '+{1:'X',-1:'Y',0:'Z'}[g]
    elif op=='SCALE':
        v=scaled(ta,a,int(b))
        if isinstance(v,str): want=v+' -'
        else:
            c=coded(tr,v,False); want='SIZE -' if c is None else c[0]+' '+('X' if c[1]>0 else 'Y' if c[1]<0 else 'Z')
    elif not(two and b==0):
        v={'CPYNV':lambda:a,'ADDN':lambda:a+b,'SUBN':lambda:a-b,'MULT':lambda:a*b,'DIV':lambda:a/b,'REM':lambda:a%b,'NEG':lambda:-a,'EXTRMAG':lambda:abs(a)}[op]()
        c=coded(tr,v,'R' in forms)
        want='SIZE -' if c is None else c[0]+' '+('X' if c[1]>0 else 'Y' if c[1]<0 else 'Z')
    if op in('ADDN','SUBN','CMPNV') and too_wide(ta,a,tb,b): want='DECIMAL_POINT_ALIGNMENT -'
    got=res+' '+cond
    if cond!='-':
        i={'X':1,'Y':2,'Z':3}[want[-1]] if want[-1] in 'XYZ' else 0; size=int(cond)
        # the four RTX follow each other, 4 bytes each, behind the first instruction
        cs=2 if op=='EXTRMAG' else 3; ops=2 if op in('CPYNV','NEG','EXTRMAG','CMPNV') else 3; got=res+' '+{1:'X',2:'Y',3:'Z',0:'none'}[(size-2*(2+ops+cs))//4]
    kind=want.split()[0] if want.endswith(' -') else 'numbers'; kinds[kind]=kinds.get(kind,0)+1
    if got!=want: bad+=1; print(l.strip(),'| Python:',want) if bad<15 else None
print(n,'calculations against Python,',bad,'differ;',kinds); sys.exit(bad>0)
