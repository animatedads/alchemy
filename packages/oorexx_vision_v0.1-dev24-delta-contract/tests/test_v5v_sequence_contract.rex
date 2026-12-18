/* Exact reconstruction across contract changes and rejected sequence gaps. */
a=.VisionSurface~new(2,2,5,26)
b=.VisionSurface~new(2,2,5,26)
b~generation=42
b~timestamp=7
c=.VisionSurface~new(3,2,5,26)
e=.V5VTemporalCodec~new
r0=e~encodeSurface(a)
r1=e~encodeSurface(b)
r2=e~encodeSurface(c)
if r1~recordType \== 'DELTA' then exit 1
if r2~recordType \== 'KEYFRAME' then exit 2
d=.V5VTemporalCodec~new
x=d~decodeRecord(r0)
if \reject(d,r2) then exit 3
y=d~decodeRecord(r1)
if y~generation<>42 | y~timestamp<>7 then exit 4
if \reject(d,r1) then exit 5
z=d~decodeRecord(r2)
if z~width<>3 then exit 6
d~reset
if \reject(d,r1) then exit 7
x=d~decodeRecord(r0)
say 'PASS sequence, contract change, metadata and reset'
exit 0
::routine reject
  use strict arg decoder,record
  signal on syntax name rejected
  ignored=decoder~decodeRecord(record)
  return .false
rejected:
  return .true
::requires '../src/V5VCodec.cls'
