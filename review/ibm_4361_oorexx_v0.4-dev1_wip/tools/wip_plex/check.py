import re,sys
D=sys.argv[1]
ran={}; printed={}; 
for s in('TK5R','TK5S'):
    for l in open(f'{D}/{s}/said.log',encoding='latin1'):
        m=re.search(r'HASP373 (PLEX\d+)',l)
        if m: ran.setdefault(m[1],[]).append(s)
bad=0; lines={}
for s in('TK5R','TK5S'):
    try: t=open(f'{D}/{s}/prt00e.txt',encoding='latin1').read()
    except FileNotFoundError: t=''
    for m in re.finditer(r'JOB (PLEX\d+) LINE (\d\d) ([A-Z]+)',t):
        lines.setdefault(m[1],[]).append((m[2],m[3],s))
for k in range(1,41):
    j='PLEX%03d'%k; L=lines.get(j,[]); w=chr(ord('ABCDEFGHI'[k%9]))*40
    want=[('%02d'%q,w) for q in range(1,61)]; got=[(a,b) for a,b,c in L if len(b)==40]
    if got!=want or len(ran.get(j,[]))!=1: bad+=1; print('  WRONG',j,len(got),ran.get(j))
    if k>30 and ran.get(j)!=[('TK5R','TK5S')[k%2]]: print('  AFFINITY',j,ran.get(j)); bad+=1
cross=sum(1 for j in lines if ran.get(j) and lines[j][0][2]!=ran[j][0])
print(len(lines),'jobs printed,',sum(map(len,lines.values())),'lines,',bad,'wrong; ran on TK5R',sum(v==['TK5R'] for v in ran.values()),'TK5S',sum(v==['TK5S'] for v in ran.values()),'; printed by the other system than the one that ran it:',cross)
