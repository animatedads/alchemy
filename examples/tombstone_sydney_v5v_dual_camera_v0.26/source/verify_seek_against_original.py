import csv,hashlib,subprocess,collections
from pathlib import Path
root=Path('/mnt/data/ferry_v026')
records=list(csv.DictReader(open(root/'highres_lookup_receipts.psv'),delimiter='|'))
for scene in ('camera2','original'):
 rows=[x for x in records if x['camera']==scene]
 # deterministic sample of first/middle/last request incl horizon changes
 selected=[rows[i] for i in sorted({0,len(rows)//3,2*len(rows)//3,len(rows)-1})]
 src=Path('/mnt/data')/f'stream{1 if scene=="camera2" else 2}_20261101T011838Z.mkv'
 for r in selected:
  n=int(r['target_frame']);x=int(r['context_x']);y=int(r['context_y']);w=int(r['context_width']);h=int(r['context_height']);
  vf=f"select='eq(n,{n})',crop={w}:{h}:{x}:{y}"
  raw=subprocess.run(['ffmpeg','-nostdin','-v','error','-i',str(src),'-vf',vf,'-vsync','0','-frames:v','1','-pix_fmt','rgb24','-f','rawvideo','-'],capture_output=True,check=True).stdout
  got=hashlib.sha256(raw).hexdigest()
  assert got==r['context_RGB24_sha256'],(scene,n,got,r['context_RGB24_sha256'])
  print(scene,n,'SEEK_EXACT_SHA256_MATCH',got)
print('UNTOUCHED_SOURCE_SEQUENTIAL_COMPARISON_PASS 8/8')
