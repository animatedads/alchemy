# origin_json_xi.py OUT : by/xi_COUNTRY files -> rules_xi-SCHEME.json. Marks are said in words; an alternative begins with a capital, so that it is not taken for the rest of the rule before it.
# Architecture: Tom Dyer. Code: Claude (Opus 5.6), 2027-01-02.
import json,glob,sys,re,collections
out=sys.argv[1]; S={}; M=collections.Counter()
def text(t):
    for m in re.findall(r'\{\{.*?\}\}',t): M[m]+=1
    t=t.replace('{{RELAX}}',' (For some goods the agreement has a relaxation or an origin quota: look in its text.)')
    t=re.sub(r'\n\s*\*\s+',' - ',t); t=re.sub(r'\s*(-\s*){3,}\s*',' ',t); t=re.sub(r'^\s*[-*]\s+','',t); t=re.sub(r'The exception concerning the (.{3,40}?) is applicable until 31\.12\.2002',r'The exception for the \1 ended on 31 December 2002',t); return t[:1].upper()+t[1:]
for f in sorted(glob.glob('by/xi_*.json')):
    R=json.load(open(f))
    for c,v in R['r'].items():
        for k in R['sch']:
            if k!='gsp': S.setdefault('xi-'+k,{})[c]=[[h,d,[[text(x[0]),None,None] for x in A]] for h,d,A in v.get(k,[]) if A]
for k,v in S.items():
    if not any(v.values()): print('no rules at all:',k); continue
    json.dump(v,open('%s/rules_%s.json'%(out,k),'w',encoding='utf-8'),ensure_ascii=False); print(k,len(v),'codes,',sum(not x for x in v.values()),'without a rule')
print(dict(M))
