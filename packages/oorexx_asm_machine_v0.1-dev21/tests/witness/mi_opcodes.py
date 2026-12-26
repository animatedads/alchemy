#!/usr/bin/env python3
"""mi_opcodes.py MANUAL.txt ISA - every operation code and optional form of isa/ibm-mi.isa against the tables of IBM's manual
"Machine Interface Instructions" (iSeries V5R4, mi.pdf), which the user supplies:  pdftotext -layout mi.pdf MANUAL.txt
Architecture: Tom Dyer.  Code: Claude (Fable 5.2)."""
import re,sys
M=open(sys.argv[1],errors='replace').read().replace('\x0c','').split('\n'); tab={}; plain={}
for i,l in enumerate(M):
    m=re.match(r'^\s*([A-Z][A-Z0-9]{1,9}) ([0-9A-F]{4})\s',l)
    if m: tab.setdefault(m.group(1),set()).add(m.group(2))
    m=re.match(r'^\s*([A-Z][A-Z0-9]{1,9})\s{2,}\S',l)               # a row broken in two: the name, and the code on the next line
    if m and i+1<len(M) and re.match(r'^\s*[0-9A-F]{4}\s*$',M[i+1]): tab.setdefault(m.group(1),set()).add(M[i+1].strip())
    m=re.match(r'^[A-Z].* \(([A-Z0-9]+)\)\s*$',l)
    if m and i>1000:                                   # a chapter; an instruction without forms has its code alone below the heading
        for s in M[i+1:i+16]:
            c=re.match(r'^\s*([0-9A-F]{4})(\s|$)',s)
            if c: plain.setdefault(m.group(1),set()).add(c.group(1)); break
MISPRINT={'MULTS':'104B'}                              # the manual prints 104B twice; every other short form has 01 more in the high byte
cur=None; bad=n=0; more=[]
for l in open(sys.argv[2]).read().split('\n'):
    if l.startswith('= '): cur=l[2:].split('|')[0].strip(); continue
    if not cur or '|' not in l or l.startswith(('#','!')): continue
    forms,ops,code=[x.strip() for x in l.split('|')]; f=forms.split()[0]; base=int(code,16); allowed=set(f) if f!='-' else set(); combos=['']
    for c in 'BIRS':
        if c in allowed: combos+=[x+c for x in combos]
    for c in combos:
        if 'B' in c and 'I' in c: continue
        w='%04X'%(base+(0x100 if 'S' in c else 0)+(0x200 if 'R' in c else 0)+(0xC00 if 'B' in c else 0)+(0x800 if 'I' in c else 0))
        name=cur+''.join(x for x in 'BIS' if x in c)+('R' if 'R' in c else ''); n+=1
        got=tab.get(name) or (plain.get(cur) if c=='' else None)
        if c=='' and cur not in tab and cur+'B' in tab: n-=1; continue      # these exist only with B or I
        if got=={w} or (MISPRINT.get(name) and got=={MISPRINT[name]}): continue
        bad+=1; print('DIFFER',name,'here',w,'manual',got)
    for k in tab:
        if k.startswith(cur) and k!=cur and re.fullmatch('[BIRS]*',k[len(cur):]) and not set(k[len(cur):])<=allowed: more.append(k)
    cur=None
print(n,'operation codes with their optional forms against IBM\'s tables,',bad,'differ;',len(more),'forms of the manual are not here',' '.join(more))
sys.exit(bad>0 or len(more)>0)
