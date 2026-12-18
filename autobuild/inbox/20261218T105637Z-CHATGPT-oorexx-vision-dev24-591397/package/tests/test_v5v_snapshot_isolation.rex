/* Mutating the producer buffer after admission must not rewrite history. */
s=.VisionSurface~new(2,2,5,26)
s~put(0,0,4)
e=.V5VTemporalCodec~new
a=e~encodeSurface(s)
s~put(0,0,9)
if a~payload~at(0,0)<>4 then do
  say 'FAIL keyframe alias'; exit 1
end
b=e~encodeSurface(s)
if b~changedCount<>1 then do
  say 'FAIL temporal base alias'; exit 1
end
d=.V5VTemporalCodec~new
r=d~decodeRecord(a)
r~put(0,0,12)
r2=d~decodeRecord(b)
if r2~at(0,0)<>9 then do
  say 'FAIL decoder base alias'; exit 1
end
say 'PASS V5V mutable surface isolation'
::requires '../src/V5VCodec.cls'
