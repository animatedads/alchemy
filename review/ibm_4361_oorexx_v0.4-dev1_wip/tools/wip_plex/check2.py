import re,sys
from collections import Counter
D=sys.argv[1]; ran=Counter(); L={}; who=Counter(); mv=0; first={}
for s in('TK5R','TK5S'):
    for l in open(f'{D}/{s}/said.log',encoding='latin1'):
        m=re.search(r'HASP373 (PLEX\d+)',l)
        if m: ran[m[1]]+=1; who[s]+=1; mv+= (int(m[1][4:])<=60)!=(s=='TK5R')
    for m in re.finditer(r'JOB (PLEX\d+) LINE (\d\d) ([A-Z]+)',open(f'{D}/{s}/prt00e.txt',encoding='latin1').read()):
        if len(m[3])==40: L.setdefault(m[1],[]).append((m[2],m[3]))
bad=[]
for k in range(1,121):
    j='PLEX%03d'%k
    if L.get(j)!=[('%02d'%q,'ABCDEFGHI'[k%9]*40) for q in range(1,21)] or ran[j]!=1: bad.append((j,ran[j],len(L.get(j,[]))))
print(D,'ran',dict(who),'on the other system than read in:',mv,'| wrong:',len(bad),bad[:6])
