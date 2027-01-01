# judge_origin.py SCHEME COUNTRY N SEED -- the product rules here against HMRC's answer, for random six-digit codes that were not asked when the lists
# were made (how is "~"). Network; not run by Autobuild. Code: Claude (Opus 5.6), 2027-01-01.
import sys,random,time,os; here=os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0,here+'/../tools'); from origin_api import get
k,c,n,seed=sys.argv[1],sys.argv[2],int(sys.argv[3]),int(sys.argv[4]); T=lambda f:[l.split('\t') for l in open(here+'/../data/'+f,encoding='utf-8').read().split('\n')[1:] if l]
S={r[0]:(r[1],len([x for x in r[3].split('|') if x])) for r in T('origin_sets.tsv')}; C=[r for r in T('origin_codes.tsv') if r[0]==k and r[2]=='~']
random.seed(seed); L=random.sample(C,min(n,len(C))); same=0
for r in L:
    d=get(r[1],c); time.sleep(.15); I={(i['type'],i['id']):i for i in d.get('included',[])}
    theirs=sorted((' '.join(I[('rules_of_origin_rule_set',x['id'])]['attributes']['heading'].split()),sum(1+('. A maximum' in I[('rules_of_origin_v2_rule',y['id'])]['attributes']['rule']) for y in I[('rules_of_origin_rule_set',x['id'])]['relationships']['rules']['data'])) for s in d.get('data',[]) if s['attributes']['scheme_code']==k for x in s['relationships']['rule_sets']['data'])
    ours=sorted(S[x] for x in r[3].split()); same+=ours==theirs
    if ours!=theirs: print(r[1],'here',ours,'HMRC',theirs)
print(k,same,'of',len(L),'the same')
