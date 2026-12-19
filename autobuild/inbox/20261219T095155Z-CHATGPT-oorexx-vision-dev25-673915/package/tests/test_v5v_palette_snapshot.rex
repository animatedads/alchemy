/* Palette mutation must not change recorded evidence. */
red=.array~of(0,255)
green=.array~of(0,100)
blue=.array~of(0,50)
model=.VisionColourModel~new(red,green,blue)
s=.VisionSurface~new(2,2,1,2,model)
encoder=.V5VTemporalCodec~new
decoder=.V5VTemporalCodec~new
r0=encoder~encodeSurface(s)
r1=encoder~encodeSurface(s)
if r1~recordType \== 'DELTA' then exit 1
red[2]=42
r2=encoder~encodeSurface(s)
if r2~recordType \== 'KEYFRAME' then exit 2
x=decoder~decodeRecord(r0)
rgb=x~valueModel~colour(1)
if rgb[1]<>255 then exit 3
x=decoder~decodeRecord(r1)
rgb=x~valueModel~colour(1)
if rgb[1]<>255 then exit 4
x=decoder~decodeRecord(r2)
red[2]=17
rgb=x~valueModel~colour(1)
if rgb[1]<>42 then exit 5
say 'PASS palette snapshots and keyframes'
exit 0
::requires '../src/V5VCodec.cls'
