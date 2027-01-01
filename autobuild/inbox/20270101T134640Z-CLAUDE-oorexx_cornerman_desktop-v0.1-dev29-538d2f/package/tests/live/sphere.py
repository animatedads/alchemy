#!/usr/bin/env python3
"""sphere.py -- the next version of the sphere cornerman-teach, with a published version of the desktop described in it.
python3 tests/live/sphere.py OLD_SPHERE_FOLDER RECEIPT_SUFFIX TEXT_FILE [FILE_OF_THE_PACKAGE ...]
such as: python3 tests/live/sphere.py /home/claude/work/sphere_v0.35 123b0a /home/claude/work/lab/dev26.txt src/DeskCases.cls QUALIFICATION.md
RECEIPT_SUFFIX: the last part of the submission id (not of the run). TEXT_FILE: what is new, two to five plain sentences. The run of the receipt is written by this program. It refuses when the receipt is not a PASS.
Each file named is written down with its SHA-256 as it is on main. Architecture: Tom Dyer. Code: Claude (Opus 5.6), 31 Dec 2026."""
import json,hashlib,glob,sys,os,shutil,datetime
if len(sys.argv)<4: sys.exit(__doc__)
old,suffix,text=sys.argv[1].rstrip('/'),sys.argv[2],open(sys.argv[3]).read().strip(); files=sys.argv[4:] or ['QUALIFICATION.md']
R=os.environ.get('ALCHEMY_REPO_ROOT','/home/claude/alchemy')
found=glob.glob(R+'/autobuild/receipts/*'+suffix+'*.json')
if len(found)!=1: sys.exit('%d receipts end with %s. First: bash tests/live/lab.sh update'%(len(found),suffix))
rec=json.load(open(found[0])); name=os.path.basename(found[0])
if rec['status']!='PASS': sys.exit('the receipt says '+rec['status'])
ver=name.split('oorexx_cornerman_desktop-v')[1].rsplit('-',1)[0]; pkg='packages/oorexx_cornerman_desktop_v'+ver
sha=lambda p: hashlib.sha256(open(R+'/'+p,'rb').read()).hexdigest()
prov=[{'artifact':p,'sha256':sha(p)} for p in ['autobuild/receipts/'+name]+[pkg+'/'+f for f in files]]
was=old.split('_v')[-1]; now='0.%d'%(int(was.split('.')[1])+1); new=old.rsplit('_v',1)[0]+'_v'+now
if os.path.exists(new): sys.exit(new+' is there already')
shutil.copytree(old,new); os.chdir(new)
ld=lambda p: json.load(open(p))
def sv(p,d): open(p,'w').write(json.dumps(d,indent=1,ensure_ascii=False)+'\n')
A='packs/cornerman-teach/articles/'
for f in glob.glob(A+'*.json')+['packs/cornerman-teach/00-sphere.json','profiles/cornerman-teach.json','SOURCE_MANIFEST.json']:
    d=ld(f)
    if d.get('version')==was: d['version']=now
    sv(f,d)
f=A+'ct.desktopdecisions.json'; d=ld(f); d['summary']+=' v'+ver+' (PASS run '+rec['run_id']+'): '+text; d['provenance']+=prov; sv(f,d)
m=ld('SOURCE_MANIFEST.json')
for q in prov: m['sources']['v'+now[2:]+'_'+hashlib.sha256(q['artifact'].encode()).hexdigest()[:6]+'_'+q['artifact'].split('/')[-1].replace('.','_').replace('-','_').lower()]=q
sv('SOURCE_MANIFEST.json',m)
i=ld('integration.json'); i['package']['version']=now; i['publish']['tree']['path']='spheres/oorexx_cornerman_teach_gopher_sphere_v'+now; sv('integration.json',i)
t=open('README.md').read().replace('sphere v'+was,'sphere v'+now,1); open('README.md','w').write(t)
open('CHANGELOG.md','a').write('\n## %s (%s, %s; architecture Tom Dyer)\n\nct.desktopdecisions: desktop %s.\n'%(now,datetime.date.today(),os.environ.get('SIGNED','Claude'),ver))
print('made',new,'\nnow: bash tests/live/lab.sh submit',new)
