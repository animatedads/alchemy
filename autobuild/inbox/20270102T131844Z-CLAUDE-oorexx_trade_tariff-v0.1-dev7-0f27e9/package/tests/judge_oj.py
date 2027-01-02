# judge_oj.py PAGE ROWS_JSON RULES_JSON [3|4] : a list of the Official Journal read a second time, from the bare text by other code: every heading's words, in order, and the rows
# that hold for a code, worked out again. Code: Claude (Opus 5.6), 2027-01-02.
import re,json,sys,html
t=open(sys.argv[1],encoding='utf-8').read(); col=int((sys.argv+['3'])[4]); i=t.index('Qualifying operation (Working') if 'Qualifying operation (Working' in t else t.index('Description of product'); i=t.rindex('<tr',0,i); 
d=0; j=t.rindex('<table',0,i); k=j
for m in re.finditer(r'<(/?)table',t[j:]):
    d+=-1 if m[1] else 1
    if d==0: k=j+m.end(); break
b=t[j:k]
# the rows of the outer table only
P=[]; d=0; st=0
for m in re.finditer(r'<(/?)(table|tr|td)\b[^>]*>',b):
    if m[2]=='table': d+=-1 if m[1] else 1; continue
    if d!=1: continue
    if m[2]=='tr' and not m[1]: P.append([])
    elif m[2]=='td' and not m[1]: st=m.end()
    elif m[2]=='td': P[-1].append(b[st:m.start()])
W=lambda s:re.sub(r'[^a-z0-9%]','',re.sub(r'\( ?(\d+ ?)+\)','',re.sub(r'\s+',' ',html.unescape(re.sub(r'<[^>]+>',' ',s)))).lower())
H={}; order=[]; h=None
for r in P:
    if len(r)>=3 and W(r[0]) not in('','heading','hs2022code') and W(r[1]) not in('2','descriptionofproduct') and re.sub(r'<[^>]+>|\s','',r[0]): h=re.sub(r'\s+',' ',html.unescape(re.sub(r'<[^>]+>',' ',r[0]))).strip().replace(' ,',','); order.append(h)
    if len(r)<2 or W(r[1])=='descriptionofproduct' or re.sub(r'<[^>]+>|\s','',r[1])=='(2)' : continue
    w=re.sub(r'^(a(ldcs?|leastdevelopedcountrieshereinafterldcs)|botherbeneficiarycountries)','',W(r[col-1] if len(r)==4 else r[-1]))
    if w: H.setdefault(h,[]).append(w)
mine=json.load(open(sys.argv[2])); M={}
for a,_,A,f in mine:
    if A: M.setdefault(a,[]).append(W('or'.join(A)))
norm=lambda w:w.replace('or','')               # the word "or" between alternatives is the structure itself
bad=[h for h in H if [norm(x) for x in H[h]]!=[norm(x) for x in M.get(h,[])]]; print(len(H),'headings,',len(H)-len(bad),'with the same words'); 
for h in bad[:5]: print(h,H[h][:2],M.get(h,[])[:2])
ors=sum(x.count('or') for v in H.values() for x in v),sum(x.count('or') for v in M.values() for x in v); print('"or" in all',ors)
def covers(h,c):                               # None, or (width, ex)
    best=None
    for p in re.findall(r'(?:[Ee]x )?(?:Chapter )?\d+(?: \d\d)?(?: to (?:ex )?\d+(?: \d\d)?)?',h):
        n=[x.replace(' ','') for x in re.findall(r'\d[\d ]*',p)]; 
        if 'Chapter' in p: n=['%02d'%int(n[0])]
        w=len(n[0]); lo,hi=n[0],n[-1]
        if lo<=c[:len(lo)] and c[:len(hi)]<=hi: best=(w,'ex' in p.lower())
    return best
J=json.load(open(sys.argv[3])); ok=0; wrong=[]
for c,v in J.items():
    hit=[(covers(h,c),h) for h in H]; hit=[(x[0],x[1],h) for x,h in hit if x]; use=set()
    for w in(6,4,2):
        q=[x for x in hit if x[0]==w]; use|={x[2] for x in q}
        if q and any(not x[1] for x in q): break
    if use=={x[0] for x in v}: ok+=1
    else: wrong.append((c,use,{x[0] for x in v}))
print(ok,'of',len(J),'codes with the same rows'); print(wrong[:5])
