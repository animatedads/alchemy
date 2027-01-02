# origin_json.py uk OUT : by/COUNTRY files -> rules_SCHEME.json, one for each scheme, letters as they are
import json,glob,sys,os
p,out=sys.argv[1:3]; S={}
for f in sorted(glob.glob('by/%s_*.json'%p)):
    R=json.load(open(f))
    for c,v in R['r'].items():
        for k in R['sch']: S.setdefault(k,{})[c]=v.get(k,[])
for k,v in S.items():
    if any(v.values()): json.dump(v,open('%s/rules_%s.json'%(out,k),'w',encoding='utf-8'),ensure_ascii=False)
    else: print('no rules at all:',k)
print(len(S),'schemes')
