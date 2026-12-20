/* A rejected delta must leave decoder state and sequence unchanged. */
m=.VisionColourModel~new(.array~of(0,255),.array~of(0,255),.array~of(0,255))
a=.VisionSurface~new(2,2,1,2,m)
b=.VisionSurface~new(2,2,1,2,m)
b~put(1,1,1)
enc=.V5VTemporalCodec~new
k=enc~encodeSurface(a)
d=enc~encodeSurface(b)
wrong=.VisionSurface~new(2,2,2,2,m)
wrongDelta=.VisionSurfaceDelta~new(wrong,wrong)
bad=.V5VFrameRecord~new(1,0,'DELTA',wrongDelta)
dec=.V5VTemporalCodec~new
ignored=dec~decodeRecord(k)
if \reject(dec,bad) then exit 1
result=dec~decodeRecord(d)
if result~at(1,1)<>1 then exit 2
other=.VisionColourModel~new(.array~of(0,42),.array~of(0,255),.array~of(0,255))
wrong=.VisionSurface~new(2,2,1,2,other)
wrongDelta=.VisionSurfaceDelta~new(wrong,wrong)
dec~reset
ignored=dec~decodeRecord(k)
if \reject(dec,.V5VFrameRecord~new(1,0,'DELTA',wrongDelta)) then exit 3
ignored=dec~decodeRecord(d)
say 'PASS delta base contract and rejection atomicity'
exit 0
::routine reject
 use strict arg decoder,record
 signal on syntax name rejected
 ignored=decoder~decodeRecord(record)
 return .false
rejected:
 return .true
::requires '../src/V5VCodec.cls'
