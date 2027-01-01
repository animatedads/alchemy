from PIL import Image,ImageDraw
from pathlib import Path
ROOT=Path('/mnt/data/ferry_v026')
# Coordinates on source video resized to 640x360 for hand-authored conservative water exclusion.
# Never modify pixel evidence; restrict motion admission only.
polygons={
 'camera2': [
  [(0,218),(90,213),(185,212),(265,215),(330,220),(380,222),(465,220),(560,225),(640,230),
   (640,250),(560,250),(515,247),(470,248),(438,251),(409,249),(376,259),(361,277),
   (346,299),(329,324),(303,339),(265,359),(0,359)],
 ],
 'original': [
  [(0,251),(36,250),(90,246),(145,248),(210,244),(280,241),(330,243),(364,244),
   (381,253),(375,270),(370,286),(356,318),(342,357),(149,357),(142,340),
   (122,333),(75,325),(0,319)],
  [(420,247),(445,243),(464,248),(471,257),(464,267),(438,265),(423,261)]
 ]
}
# Fixed camera overlay exclusion. Conservative padding includes changing letters and clock.
overlays={'camera2':[(12,300,276,347)],'original':[(0,329,250,359),(0,304,64,333)]}
lines={
 'camera2': [('WEST_CHANNEL',100,231,100,282,1.7),('CENTRAL_CHANNEL',290,235,290,289,1.7),('EAST_CHANNEL',515,229,515,242,1.7)],
 'original': [('WEST_CHANNEL',110,258,110,290,1.7),('CENTRAL_CHANNEL',267,259,267,301,1.7),('EAST_CHANNEL',352,258,352,284,1.7)]
}
for name in ('camera2','original'):
 im=Image.new('L',(640,360));d=ImageDraw.Draw(im)
 for poly in polygons[name]: d.polygon(poly,fill=255)
 for aoi in overlays[name]:d.rectangle(aoi,fill=0)
 im=im.resize((80,45),Image.Resampling.BOX)
 bit=[1 if im.getpixel((x,y))>=250 else 0 for y in range(45) for x in range(80)]
 out=ROOT/name;out.mkdir(parents=True,exist_ok=True)
 with open(out/'water_mask.psv','w') as f:
  f.write('row|bits80|authority\n')
  for y in range(45): f.write(f'{y}|'+''.join(str(bit[y*80+x]) for x in range(80))+'|PROVISIONAL_WATER_MOVEMENT_ONLY\n')
 with open(out/'gates.psv','w') as f:
  f.write('gate_id|x1|y1|x2|y2|radius|authority\n')
  for gid,x1,y1,x2,y2,r in lines[name]:
   f.write(f'{gid}|{x1/8:.3f}|{y1/8:.3f}|{x2/8:.3f}|{y2/8:.3f}|{r}|PROVISIONAL_NOT_USER_TRACED\n')
 src=Image.open(ROOT/('cam1_5.jpg' if name=='camera2' else 'cam2_5.jpg')).convert('RGBA')
 layer=Image.new('RGBA',src.size);g=ImageDraw.Draw(layer)
 for y in range(45):
  for x in range(80):
   if bit[y*80+x]:g.rectangle((x*8,y*8,x*8+7,y*8+7),fill=(0,180,235,85))
 for gid,x1,y1,x2,y2,r in lines[name]:g.line((x1,y1,x2,y2),fill=(255,255,0,255),width=3)
 Image.alpha_composite(src,layer).convert('RGB').save(out/'mask_preview.png')
 print(name,'admitted',sum(bit),'gates',len(lines[name]))
