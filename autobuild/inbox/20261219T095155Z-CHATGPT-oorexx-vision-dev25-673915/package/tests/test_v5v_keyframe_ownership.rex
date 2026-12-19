/* Returned observations must not mutate archived keyframes. */
s=.VisionSurface~new(2,2,5,26)
s~put(0,0,4)
e=.V5VTemporalCodec~new
a=e~encodeSurface(s)
d=.V5VTemporalCodec~new
r=d~decodeRecord(a)
r~put(0,0,12)
if a~payload~at(0,0)<>4 then exit 1
d~reset
r=d~decodeRecord(a)
if r~at(0,0)<>4 then exit 2
say 'PASS archived keyframe ownership'
::requires '../src/V5VCodec.cls'
