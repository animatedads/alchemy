/* Provider-independent synthetic pixel ROI fixture using a mock RGB frame. */
frame=.MoonMockFrame~new(100,100)
do yy=43 to 47
  do xx=51 to 55
    frame~brightAt(xx,yy)
  end
end
out=.MoonsaultMoonDiskCentroid~measure(frame,44,38,20,18)
if out['STATUS']\='PROVISIONAL_LUNAR_CORE_IN_SELECTED_ROI' then -
  call fail 'expected selected Moon-like ROI'
if out['MATCHED_PIXELS']<>25 then call fail 'warm core pixel count'
if abs(out['CENTROID_X']-53)>0.001 then call fail 'centroid x'
if abs(out['CENTROID_Y']-45)>0.001 then call fail 'centroid y'
if out['ASTROMETRIC_CENTROID_CALIBRATED'] then call fail 'false astrometric claim'
negative=.MoonsaultMoonDiskCentroid~measure(frame,5,5,20,18)
if negative['STATUS']\='INSUFFICIENT_WARM_DISK_EVIDENCE' then -
  call fail 'blank negative ROI'
say 'MOON DISK ROI SYNTHETIC PASS'
exit 0
fail: procedure
  parse arg msg
  say 'FAIL' msg
  exit 2
::class MoonMockFrame
::attribute width get
::attribute height get
::method init
  expose width height pixels
  use strict arg width,height
  pixels=.directory~new
::method brightAt
  expose pixels
  use strict arg x,y
  pixels[x||'/'||y]=.array~of(255,250,229)
::method pixelAt
  expose pixels
  use strict arg x,y
  k=x||'/'||y
  if pixels~hasIndex(k) then return pixels[k]
  return .array~of(167,192,235)
::requires 'MoonsaultMoonDiskCentroid.cls'
