from PIL import Image,ImageDraw,ImageFont
import csv
from pathlib import Path
root=Path('/mnt/data/ferry_v026')
receipts=list(csv.DictReader(open(root/'highres_lookup_receipts.psv'),delimiter='|'))
for scene in ('camera2','original'):
 scores={r['request_id']:r for r in csv.DictReader(open(root/scene/'score.psv'),delimiter='|')}
 rs=[r for r in receipts if r['camera']==scene]
 # 12 held-out search boxes with actual change, plus 8 negative-control/quiet examples
 with_hits=[r for r in rs if int(scores[r['request_id']]['centroid_hits'])>0]
 without=[r for r in rs if int(scores[r['request_id']]['centroid_hits'])==0]
 chosen=[]
 for candidates,m in ((with_hits,12),(without,8)):
  if candidates:
   step=max(1,len(candidates)//m)
   chosen+=candidates[::step][:m]
 W=1080;cellw=270;cellh=245
 out=Image.new('RGB',(W,((len(chosen)+3)//4)*cellh),(239,242,243));d=ImageDraw.Draw(out)
 for i,r in enumerate(chosen):
  img=Image.open(root/scene/'crops'/r['crop_file']).convert('RGB')
  img.thumbnail((cellw-12,cellh-53),Image.Resampling.LANCZOS)
  x=(i%4)*cellw; y=(i//4)*cellh
  px=x+(cellw-img.width)//2;py=y+36+(cellh-54-img.height)//2
  out.paste(img,(px,py));d.rectangle((px-1,py-1,px+img.width,py+img.height),outline='#77818c',width=1)
  label=f"{scene}  frame {r['target_frame']}  {r['trigger_gate']}";d.text((x+6,y+6),label,fill=(20,35,53))
  d.text((x+6,y+22),f"V5V next-frame changes: {scores[r['request_id']]['centroid_hits']} regions",fill=(20,77,106))
  d.line((x,y+cellh-1,x+cellw,y+cellh-1),fill=(201,210,218),width=1)
 out.save(root/f'{scene}_highres_review.png')
 print(scene,'frames',len(chosen),'with_hits',len(with_hits),'without',len(without))
