#!/usr/bin/env python3
"""Transport only: fulfill V5V-predicted source rectangles with FFmpeg indexed seek.
Not a classifier, CV motion detector, new tracking engine, or SLAM admission.
No transformations to the original videos. PTS mapped by explicit frame index.
"""
import csv,hashlib,subprocess,io,os,sys
from pathlib import Path
from concurrent.futures import ThreadPoolExecutor,as_completed
from PIL import Image
ROOT=Path(os.environ.get('FERRY_ROOT','/mnt/data/ferry_v026'))
expected={name:(ROOT/name/'source.txt').read_text().split('SHA256=')[1].split()[0]
          for name in ('camera2','original')}
source_files={'camera2':Path(os.environ.get('FERRY_STREAM1','/mnt/data/stream1_20261101T011838Z.mkv')),
              'original':Path(os.environ.get('FERRY_STREAM2','/mnt/data/stream2_20261101T011838Z.mkv'))}

def lookup(task):
 scene,request,pts=task
 d=ROOT/scene
 target=int(request['target_frame']); origin=int(request['source_frame'])
 assert target==origin+1 and 0<=target<1800
 assert abs(float(request['target_timestamp_seconds'])-pts[target])<1.0e-5
 assert request['source_ref']=='sha256:'+expected[scene]
 assert request['evidence_state']=='OBSERVED_UNTESTED'
 l,t,r,b=[int(request[k]) for k in ('search_left','search_top','search_right','search_bottom')]
 assert 0<=l<=r<80 and 0<=t<=b<45
 assert (r-l+1)*(b-t+1)==int(request['search_area_cells'])
 # one V5V cell of context; both bounding boxes unambiguously source-pixel aligned
 cx1=max(0,l-1)*16; cy1=max(0,t-1)*16; cx2=min(80,r+2)*16;cy2=min(45,b+2)*16
 width=cx2-cx1;height=cy2-cy1
 cmd=['ffmpeg','-nostdin','-v','error','-ss',f'{target/30:.6f}', '-i',str(d/'indexed.mkv'), '-map','0:v:0','-frames:v','1','-vf',f'crop={width}:{height}:{cx1}:{cy1}', '-pix_fmt','rgb24','-f','rawvideo','-']
 raw=subprocess.run(cmd,stdout=subprocess.PIPE,stderr=subprocess.PIPE,check=True).stdout
 assert len(raw)==width*height*3,(scene,target,len(raw),width,height)
 img=Image.frombytes('RGB',(width,height),raw)
 tight=img.crop((l*16-cx1,t*16-cy1,(r+1)*16-cx1,(b+1)*16-cy1))
 tight_sha=hashlib.sha256(tight.tobytes()).hexdigest()
 context_sha=hashlib.sha256(raw).hexdigest()
 # PNG is visualization/review output; all SHA receipts bind exact raw decoded RGB.
 safe=f'{scene}_{target:04d}_{request["track_id"]}'
 png=d/'crops'/f'{safe}.png'
 img.save(png,optimize=False)
 return dict(camera=scene,request_id=f'{request["track_id"]}@{target}',trigger_gate=request['trigger_gate'],source_frame=origin,
  target_frame=target,target_timestamp_seconds=request['target_timestamp_seconds'],source_sha256=expected[scene],
  tight_x=l*16,tight_y=t*16,tight_width=(r-l+1)*16,tight_height=(b-t+1)*16,
  context_x=cx1,context_y=cy1,context_width=width,context_height=height,
  tight_RGB24_sha256=tight_sha,context_RGB24_sha256=context_sha,crop_file=png.name,
  evidence_state='OBSERVED_UNTESTED',lookup_state='FULFILLED_UNCLASSIFIED')

def main():
 tasks=[]
 for scene in expected:
  d=ROOT/scene;(d/'crops').mkdir(exist_ok=True)
  assert hashlib.sha256(source_files[scene].read_bytes()).hexdigest()==expected[scene]
  with (d/'frames.pts').open() as f: pts=[float(s.strip()) for s in f if s.strip()]
  assert len(pts)==1800
  with (d/'follow.psv').open() as f:
   for request in csv.DictReader(f,delimiter='|'):
    if request['event']=='LOCAL_SEARCH_REQUESTED':tasks.append((scene,request,pts))
 print('SOURCE_RECTANGLE_REQUESTS',len(tasks),flush=True)
 results=[]
 with ThreadPoolExecutor(max_workers=5) as executor:
  futures={executor.submit(lookup,t):t for t in tasks}
  for idx,future in enumerate(as_completed(futures),1):
   results.append(future.result())
   if idx%50==0: print('FULFILLED',idx,flush=True)
 results.sort(key=lambda d:(d['camera'],d['target_frame'],d['request_id']))
 with (ROOT/'highres_lookup_receipts.psv').open('w',newline='') as f:
  w=csv.DictWriter(f,fieldnames=list(results[0]),delimiter='|',lineterminator='\n');w.writeheader();w.writerows(results)
 print('LOOKUP_PASS',len(results),'PNG_BYTES',sum((ROOT/r['camera']/'crops'/r['crop_file']).stat().st_size for r in results),flush=True)
if __name__=='__main__':main()
