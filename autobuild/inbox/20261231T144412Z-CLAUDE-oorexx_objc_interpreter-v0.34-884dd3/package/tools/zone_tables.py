#!/usr/bin/env python3
"""zone_tables.py NAMES -- OcZones.cls from the time zone database (public domain, /usr/share/zoneinfo).
Architecture: Tom Dyer. Code: Claude (Opus 5.6). NAMES: the English names, one zone a line, tab-separated:
zone, short and long name in winter, short and long name in summer, as ICU gives them.
A zone is: its first offset, then changes from 1900 to the last one its rule does not give, then the rule (POSIX TZ)."""
import struct,sys,zoneinfo,re
def read(n):
    b=open('/usr/share/zoneinfo/'+n,'rb').read()
    def head(o): return struct.unpack('>6I',b[o+20:o+44])
    h=head(0); o=44+h[3]*4+h[3]+h[4]*6+h[5]+h[2]*8+h[1]+h[0]; h=head(o); o+=44
    isut,isstd,leap,tn,ty,ch=h
    t=list(struct.unpack('>%dq'%tn,b[o:o+8*tn])); o+=8*tn; ix=list(b[o:o+tn]); o+=tn
    tt=[struct.unpack('>lbB',b[o+6*i:o+6*i+6]) for i in range(ty)]; o+=6*ty+ch+leap*12+isstd+isut
    return t,ix,tt,b[o:].strip(b'\n').decode()
def rule(foot):
    m=re.fullmatch(r'(<[^>]+>|[A-Za-z]+)([-+\d:]+)(?:(<[^>]+>|[A-Za-z]+)([-+\d:]*),(.*),(.*))?',foot)
    def hm(s):
        g=-1 if s.startswith('-') else 1; p=[int(x) for x in s.strip('+-').split(':')]+[0,0]; return g*(p[0]*3600+p[1]*60+p[2])
    std=-hm(m.group(2))
    if not m.group(3): return std,None
    dst=-hm(m.group(4)) if m.group(4) else std+3600
    def r(x):
        a,_,t=x.partition('/'); return a,(hm(t) if t else 7200)
    return std,(dst,r(m.group(5)),r(m.group(6)))
import datetime
def when(y,r,off):
    a,t=r
    if a[0]=='M':
        mo,w,d=map(int,a[1:].split('.')); f=datetime.date(y,mo,1); k=(d-(f.weekday()+1)%7)%7; day=1+k+7*(w-1)
        nx=datetime.date(y+mo//12,mo%12+1,1); 
        while day>(nx-f).days: day-=7
        n=(f-datetime.date(1970,1,1)).days+day-1
    elif a[0]=='J': n=(datetime.date(y,1,1)-datetime.date(1970,1,1)).days+int(a[1:])-1+(1 if (y%4==0 and (y%100 or y%400==0)) and int(a[1:])>=60 else 0)
    else: n=(datetime.date(y,1,1)-datetime.date(1970,1,1)).days+int(a)
    return n*86400+t-off
D='0123456789abcdefghijklmnopqrstuvwxyz'
def b36(n):
    s='-' if n<0 else ''; n=abs(n); r=''
    while True:
        r=D[n%36]+r; n//=36
        if not n: return s+r
def ms(n):                              # seconds as minutes, and the seconds that are left behind a '
    m,s=divmod(n,60); return b36(m)+("'"+b36(s) if s else '')
def forms(a,off):                      # a change at a, seen on the clock before it: the ways to say its day
    l=a+off; q,m=divmod(l,86400); d=datetime.date(1970,1,1)+datetime.timedelta(q); w=(d.weekday()+1)%7
    f={(d.month,(d.day-1)//7+1,w,m//60)}
    if (d+datetime.timedelta(7)).month!=d.month: f.add((d.month,5,w,m//60))
    return d.year,f
RULES={}
def number(std,dst,f,g):
    k='%s %s %d.%d.%d %d %d.%d.%d %d'%((b36(std//60),b36(dst//60))+f[:3]+f[3:]+g[:3]+g[3:]); return RULES.setdefault(k,len(RULES)+1)
def pick(x): return sorted(x,key=lambda q:(q[1]!=5,q))[0]
def enc(n):
    t,ix,tt,foot=read(n); std,ru=rule(foot); L=[]; first=tt[0]
    for a,i in zip(t,ix):
        if a<=-2208988800: first=tt[i]
        elif a<2145916800: L.append((a,tt[i][0],tt[i][1]))
    # what the rule gives after the last change is dropped, then runs of years with one rule are said once
    out=ms(first[0])+('*' if first[1] else ''); before=first[0]; k=0; p=0
    if ru:                               # the rule for good, as a run without an end
        def ev(y): return [(when(y,ru[1],std),ru[0],1),(when(y,ru[2],ru[0]),std,0)]
        good={e for y in range(1969,2039) for e in ev(y)}
        last=None
        q=sorted(good); q=dict(zip(q[1:],q))
        while L and L[-1] in good and (last is None or q[last]==L[-1]): last=L.pop()
        tail='|'+b36(std//60)+' '+b36(ru[0]//60)+' %s %d %s %d'%(ru[1][0],ru[1][1]//60,ru[2][0],ru[2][1]//60)
        L2=[e for e in sorted(good) if e[0]>(L[-1][0] if L else 0)]
        tail+=' '+b36((last or L2[0])[0]//60)
    else: tail='|'+b36(std//60)
    while k<len(L):
        run=0
        if k+1<len(L) and L[k][2]!=L[k+1][2]:
            o0=before; A=L[k]; B=L[k+1]; y,f=forms(A[0],o0); y2,g=forms(B[0],A[1])
            if o0==B[1] and not (o0%60 or A[1]%60 or A[0]%60 or B[0]%60):
                run=1
                while k+2*run+1<len(L):
                    A2,B2=L[k+2*run],L[k+2*run+1]; z,f2=forms(A2[0],B2[1]); z2,g2=forms(B2[0],A2[1])
                    if A2[1:]!=A[1:] or B2[1:]!=B[1:] or z!=y+run or z2!=y2+run or not f&f2 or not g&g2: break
                    f&=f2; g&=g2; run+=1
        if run>1:
            out+=' =%d.%d.%d%s'%(y-1900,run,number(o0,A[1],pick(f),pick(g)),'' if A[2] else '-'); k+=2*run; p=L[k-1][0]
        else:
            a,o,d=L[k]; out+=' %s:%s%s'%(ms(a-p),ms(o),'*' if d else ''); p=a; before=o; k+=1
        before=L[k-1][1]
    return out+tail
if __name__=='__main__':
    N={}; longs={}
    def lg(x,sh):
        if x in('-','') or x.startswith('GMT'): return ''
        return b36(longs.setdefault(x,len(longs)+1))
    for l in open(sys.argv[1],encoding='utf-8'):
        n,a,b,c,d=l.rstrip('\n').split('\t')
        if n in('UTC','Zulu','UCT'): a,b='UTC','Coordinated Universal Time'
        sh=lambda x:'' if x=='-' or x.startswith('GMT') else x
        N[n]='%s.%s.%s.%s'%(sh(a),lg(b,a),sh(c),lg(d,c))
    Z={}
    for n in sorted(N): Z.setdefault((enc(n),N[n]),[]).append(n)
    lines=['%s@%s@%s'%(','.join(v),k[1],k[0]) for k,v in Z.items()]
    o=open('OcZones.cls','w',encoding='utf-8')
    o.write("""/* OcZones.cls -- the time zones of the world, 1900 on, made by tools/zone_tables.py from the
 *  time zone database (public domain, version %s) and the English names of ICU.
 *  Architecture: Tom Dyer (Rexxmas).  Code: Claude (Opus 5.6), 2026-12-26. */
::class OcZones public
::constant module_version "0.15"
::constant module_lastChanged "2026-12-26"
"""%(open('/usr/share/zoneinfo/tzdata.zi').readline().split()[-1] if __import__('os').path.exists('/usr/share/zoneinfo/tzdata.zi') else 'of the machine it was made on'))
    o.write('/* a rule: offset in winter and summer, the change to summer and back: month.week.weekday and minute; numbers of base 36 */\n')
    o.write('::constant rules "%s"\n::constant names "%s"\n'%(';'.join(sorted(RULES,key=RULES.get)),';'.join(sorted(longs,key=longs.get))))
    part=[]; size=0; parts=[]
    for l in lines:
        if size+len(l)>6000: parts.append(part); part=[]; size=0
        part.append(l); size+=len(l)+1
    parts.append(part)
    o.write('::constant parts %d\n'%len(parts))
    for i,p in enumerate(parts): o.write('::constant part%d "%s"\n'%(i+1,';'.join(p)))
    o.write(open('tools/zone_code.rex',encoding='utf-8').read())
    print(len(lines),'lines',len(RULES),'rules',len(longs),'names',len(parts),'parts')
