# oj_list.py pem|gsp PAGE.html OUT : a list rule table of the Official Journal -> the rows that can hold for each six-digit code.
# pem: Decision 1/2023 (OJ L 2024/390), the revised rules of the pan-Euro-Mediterranean convention -> rules_pem.json
# gsp: Annex 22-03 of Delegated Regulation 2015/2446, consolidated -> rules_gsp-ldc.json and rules_gsp-other.json
# A row with "ex" covers a part of its heading only, so the wider rows are kept beside it; a row without "ex" ends the search.
# Architecture: Tom Dyer. Code: Claude (Opus 5.6), 2027-01-02.
import re,json,sys,os
from lxml import html
sp=lambda s:re.sub(r'\s+',' ',re.sub(r'[►▼][A-Z]\d*|◄',' ',s)).replace(' ,',',').replace(' .','.').replace(' ;',';').strip()
def lines(c):                                # one entry for each paragraph; a dash and its text, nested tables too, are one
    o=[]
    def go(x):
        for k in x:
            if not isinstance(k.tag,str): continue
            if k.tag=='p' or (k.tag=='div' and 'list' in (k.get('class') or '') and not k.xpath('.//table')):
                s=sp(k.text_content())
                if s: o.append(s)
            elif k.tag=='tr' or (k.tag=='div' and 'grid-container' in (k.get('class') or '')):
                n=len(o); go(k); m=o[n:]
                if len(m)>1 and re.match(r'^(—|-|\(?[a-z]\)|\d+\.)$',m[0]): o[n:]=[m[0]+' '+m[1]]+m[2:]
            else: go(k)
    go(c)
    if not o and sp(c.text_content()): o=[sp(c.text_content())]
    return o
def rule(L,many):                            # lines of a rule cell -> alternatives, numbers of the footnotes
    foot=[]; alt=[[]]
    for s in L:
        if many:                             # one list with footnotes (1) (2) ... anywhere in the text
            foot+=re.findall(r' ?\((\d+)\)',s); s=sp(re.sub(r' ?\(\d+\)','',s))
        else:
            m=re.match(r'^((\(\d+( \d+)*\) ?)+)(.*)$',s)
            if m: foot+=re.findall(r'\((\d+)',m[1]); s=m[4].strip()
            m=re.search(r' ?((\(\d+( \d+)+\) ?)+)$',s)
            if m: foot+=re.findall(r'\((\d+)',m[1]); s=s[:m.start()].strip()
        if not s: continue
        if s.lower() in('or','or:'): alt.append([])
        else:
            m=re.match(r'^(.*),? or$',s); alt[-1].append(m[1].rstrip(', ') if m else s)
            if m: alt.append([])
    A=[]
    for a in (' '.join(a) for a in alt if a):  # a choice inside a list ("in which: - x, or - y") stays inside its rule
        if A and re.match(r'^(—|[a-z])',a): A[-1]+=' or '+a
        else: A.append(a)
    return A,sorted(set(foot),key=int)
def table(D,word):
    t=[x for x in D.iter('table') if any(sp(y.text_content())==word for y in x.xpath('(./*/tr|./tr)[position()<3]/td|(./*/tr|./tr)[position()<3]/th'))][0]
    return [r for b in t for r in(b if b.tag in('tbody','thead') else [b]) if r.tag=='tr']
def read(D,which):                           # [heading, description, rules, notes]
    out=[]; head=desc0=''
    for r in table(D,'Description of product'):
        c=[lines(k) for k in r if k.tag in('td','th')]
        if len(c)==1: continue
        if len(c)==2: c=[[]]+c               # the heading stands over several rows
        if c[1] in(['Description of product'],['(2)']): continue
        if len(c)==4:
            a,b=c[2:]; 
            if a or b: assert re.match(r'\(a\) ?(LDCs?|Least)',a[0]) and re.match(r'\(b\) ?Other beneficiary',b[0]),c; a,b=a[:],b[:]; a[0]=re.sub(r'^\(a\) ?(LDCs?|Least developed countries( \(here.*?\))?) ?','',a[0]); b[0]=re.sub(r'^\(b\) ?Other beneficiary countries ?','',b[0])
            c=c[:2]+[a if which=='gsp-ldc' else b]
        assert len(c)==3 and not any(re.match(r'\([ab]\) ?(LDC|Least|Other ben)',x) for x in c[2]),c
        if c[0]: head=' '.join(c[0]).replace(' ,',','); desc0=' '.join(c[1])
        A,f=rule(c[2],which!='pem'); d=' '.join(c[1]); n=len(re.findall('[-—]',re.match(r'^[-— ]*',d)[0])); w=re.sub(r'^[-— ]+','',d)
        if c[0]: sub=None
        else:
            d=desc0.rstrip(':;')+': '+((sub[1].rstrip(':;')+': ') if sub and n>sub[0] else '')+w
            if not A: sub=(n,w)
            elif sub and n<=sub[0]: sub=None
        out.append([head,re.sub(r' ?\(\d+\)','',d) if which!='pem' else d,A,f])
    return out
PEM={'3':'For the special conditions for "specific process(es)" see Introductory Notes 8.1 to 8.3 of the list.','4':'For special conditions for products made of a mixture of textile materials see Introductory Note 6 of the list.','5':'See Introductory Note 7 of the list (trimmings and accessories of textile made-up goods).','6':'See Introductory Note 9 of the list, which defines the specific processes.'}
def footnotes(D):                            # the footnotes of the annex, by their number
    o={}; t=sp(D.text_content()); i=t.index('(1) See Introductory Note 4.2'); u=t[i:i+2600]; p=[(m.start(),int(m[1])) for m in re.finditer(r'\((\d+)\) ',u)]; want=1; cut=[]
    for a,n in p:
        if n==want: cut.append(a); want+=1
    for k,a in enumerate(cut): o[str(k+1)]=u[a+len(str(k+1))+3:cut[k+1] if k+1<len(cut) else a+120].strip()
    o['12']='SEMII: Semiconductor Equipment and Materials Institute Incorporated.'; return o
def spans(h):                                  # [(from6,to6,ex,width)]
    h=re.sub(r'\bEx ','ex ',h)
    o=[]; m=re.match(r'^(ex )?Chapter (\d+)$',h)
    if m: c='%02d'%int(m[2]); return [(c+'0000',c+'9999',bool(m[1]),2)]
    for part in re.split(r'[,;] | and ',h):
        q=re.match(r'^(ex )?(\d{4})(?: ?(\d\d))?(?: to (ex )?(\d{4})(?: ?(\d\d))?)?$',part.strip()); assert q,(h,part)
        a=q[2]+(q[3] or ''); b=(q[5] or q[2])+((q[6] or '') if q[5] else (q[3] or '')); o.append((a.ljust(6,'0'),b.ljust(6,'9'),bool(q[1] or q[4]),len(a)))
    return o
if __name__=='__main__':
    kind,page,to=sys.argv[1:4]; D=html.fromstring(open(page,'rb').read()); F=PEM if kind=='pem' else footnotes(D); data=sys.argv[4]
    C=sorted({l.split('\t')[1][:6] for f in('','eu/') for l in open('%s/%scodes.tsv'%(data,f),encoding='utf-8').read().split('\n')[1:] if l and l.split('\t')[2]=='80' and l.split('\t')[1][2:4]!='00' and l.split('\t')[1][:2]<'98'})
    for which in(['pem'] if kind=='pem' else ['gsp-ldc','gsp-other']):
        R=read(D,which); S=[(s,n) for n,x in enumerate(R) if x[2] for s in spans(x[0])]
        def rows(c):
            o=[]
            for w in(6,4,2):
                hit=[(s,n) for s,n in S if s[3]==w and s[0]<=c<=s[1]]; o+=[n for _,n in hit]
                if hit and not all(s[2] for s,_ in hit): break
            return sorted(set(o))
        O={c:[[R[n][0],R[n][1],[[a,None,[F[x] for x in R[n][3]]] for a in R[n][2]]] for n in rows(c)] for c in C}
        json.dump(O,open('%s/rules_%s.json'%(to,which),'w',encoding='utf-8'),ensure_ascii=False); json.dump(R,open('%s/rows_%s.json'%(os.path.dirname(page) or '.',which),'w'),ensure_ascii=False)
        used={n for c in C for n in rows(c)}; print(which,len(R),'rows;',len(O),'codes;',sum(not v for v in O.values()),'without a row',[c for c in O if not O[c]][:9],'; rows never used',sorted({R[n][0] for n in range(len(R)) if R[n][2]}-{R[n][0] for n in used}))
