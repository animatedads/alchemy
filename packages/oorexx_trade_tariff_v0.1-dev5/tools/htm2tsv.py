# htm2tsv.py FOLDER OUT -- the pages of the Australian Working Tariff (tools/fetch_au.sh) as plain rows, for build_au.rex. It reads tables; it decides nothing.
#  rows.tsv: page, then the cells of each row. notes.tsv: chapter, its notes, with \n. foot.tsv: page, the text under the table.
#  Code: Claude (Opus 5.6), 2027-01-01.
import re,sys,glob,os
from html.parser import HTMLParser
def abc(n): return '(%s)'%chr(96+n) if n<27 else '(%d)'%n
def rom(n): return '(%s)'%['','i','ii','iii','iv','v','vi','vii','viii','ix','x','xi','xii','xiii','xiv','xv','xvi','xvii','xviii','xix','xx'][n] if n<21 else '(%d)'%n
class P(HTMLParser):
    def __init__(s): super().__init__(); s.rows=[]; s.r=None; s.c=None; s.skip=0; s.out=[]; s.l=[]; s.div=0; s.notes=[]; s.nd=None
    def put(s,x):
        if s.c is not None: s.c.append(x)
        else:
            s.out.append(x)
        if s.nd is not None: s.notes.append(x)
    def handle_starttag(s,t,a):
        a=dict(a)
        if t in('script','style'): s.skip+=1
        if t=='div':
            s.div+=1
            if 'PlaceHolderMain_rNotes__Control' in (a.get('id') or ''): s.nd=s.div
        if t=='tr': s.r=[]; s.rows.append(s.r)
        elif t in('td','th') and s.r is not None: s.c=[]; s.r.append(s.c)
        elif t in('ol','ul'): s.l.append([t,0,a.get('type') or '',a.get('style') or '',int(a['start'])-1 if (a.get('start') or '').isdigit() else 0]); s.l[-1][1]=s.l[-1][4]
        elif t=='li':
            s.put('\n')
            if s.l:
                k=s.l[-1]; k[1]+=1; y=(k[2]+k[3]).lower()
                if k[0]=='ul': s.put('- ')
                elif k[2]=='a' or 'alpha' in y: s.put(abc(k[1])+' ')
                elif k[2]=='i' or 'roman' in y: s.put(rom(k[1])+' ')
                else: s.put('%d. '%k[1])
        elif t in('br','p','div','h1','h2','h3','h4'): s.put('\n')
    def handle_endtag(s,t):
        if t in('script','style'): s.skip-=1
        if t=='div':
            if s.nd==s.div: s.nd=None
            s.div-=1
        if t in('ol','ul') and s.l: s.l.pop(); s.put('\n')
        elif t in('td','th'): s.c=None
        elif t=='tr': s.r=None
    def handle_data(s,x):
        if not s.skip: s.put(x)
def flat(c): return re.sub(r'\s+',' ',''.join(c).replace('\u200b','').replace('\u2011','-').replace('\ufeff','')).strip()
def text(c): return re.sub(r'(\d\.|\([a-z]+\)) *\n+ *',r'\1 ',re.sub(r'\n{2,}','\n',re.sub(r' *\n *','\n',re.sub(r'[^\S\n]+',' ',re.sub(r'(?<=[^\n])\n(?=[^\n])','\n',''.join(c).replace('\u200b','').replace('\u2011','-')))))).strip()
src,out=sys.argv[1:3]; R=open(out+'/rows.tsv','w',encoding='utf-8'); N=open(out+'/notes.tsv','w',encoding='utf-8'); F=open(out+'/foot.tsv','w',encoding='utf-8')
def key(f):
    b=os.path.basename(f)[:-5]; m=re.match(r'ch-chapter-(\d+)$',b); return (0,int(m[1]),'%02d'%int(m[1])) if m else (1,0,b)
for f in sorted(glob.glob(src+'/ch-*.html')+glob.glob(src+'/sch-*.html'),key=key):
    k=key(f)[2]; p=P(); p.feed(open(f,encoding='utf-8',errors='strict').read())
    for r in p.rows:
        c=[flat(x) for x in r]
        if any(c): R.write('\t'.join([k]+c)+'\n')
    if len(k)==2: N.write(k+'\t'+text(p.notes).replace('\\','\\\\').replace('\n','\\n')+'\n')
    o=flat(p.out); i=o.find('# Unless otherwise'); e=o.find('pop-up content',i); F.write(k+'\t'+(o[i:e].strip() if i>=0 else '')+'\n')
    u=re.search(r'Last updated: ([\d/]+)',o); F.write('updated '+k+'\t'+(u[1] if u else '')+'\n')
