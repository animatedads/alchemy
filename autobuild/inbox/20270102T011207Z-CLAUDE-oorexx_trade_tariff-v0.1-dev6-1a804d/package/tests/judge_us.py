# judge_us.py -- python3 -I tests/judge_us.py HTS.json N SEED DAY : the US rates of this package against the schedule itself, read in another way: by going
# back from the line of the code to the nearest line above it, less indented, that has a rate. Architecture: Tom Dyer. Code: Claude (Opus 5.6), 2027-01-01.
import sys,json,re,random,subprocess
H=json.load(open(sys.argv[1])); random.seed(int(sys.argv[3])); D=lambda s: re.sub(r'\D','',s or ''); sq=lambda s: re.sub(r'\s+','',s or '')
L=[i for i,x in enumerate(H) if len(D(x['htsno']))==10 and x['htsno'][:2]<'98']; ask=random.sample(L,int(sys.argv[2])); land=['CN','RU','AU','KR','JP','IN','MX','CU']
Q=[(i,random.choice(land)) for i in ask]
def up(i,k):
    d=int(H[i]['indent'])
    while True:
        if sq(H[i][k]): return sq(H[i][k])
        i-=1
        while i>=0 and int(H[i]['indent'])>=d: i-=1
        if i<0 or d==0: return ''
        d=int(H[i]['indent'])
own={'AU':['AU'],'KR':['KR'],'JP':['JP'],'MX':['S','S+']}
R=subprocess.run(['rexx','tests/ours.rex','US',sys.argv[4]],input=''.join('%s %s\n'%(D(H[i]['htsno']),c) for i,c in Q),capture_output=True,text=True).stdout.strip().split('\n'); ok=bad=0
for (i,c),l in zip(Q,R):
    m=[x.split(':',4) for x in l.split('|',1)[1].split(';') if x]; want=up(i,'other' if c in('RU','CU') else 'general'); got=[x[4] for x in m if x[1] in('103','106')]
    sp=up(i,'special'); free=any(set(own[c]) & set(g.split(',')) for g in re.findall(r'\(([^()]*)\)',sp)) if c in own else False; has=any(x[1]=='142' and x[2] in(c,'USMCA') for x in m)
    good=(got==([want] if want else [])) and free==has
    ok+=good; bad+=not good
    if not good: print('DIFFERS',H[i]['htsno'],c,want,got,free,has)
print('JUDGE US',len(Q),'same',ok,'differ',bad)
