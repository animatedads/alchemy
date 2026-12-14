/* Binary inner record qualification. Architecture Tom Dyer. */
c=.QueueGraphBinaryCodec~new
checks=0
do n over .array~of(0,1,256,49152,131072)
  data=xrange('00'x,'ff'x)~copies((n+255)%256)~left(n)
  g=c~encode(data)
  p=.QueueBinaryDeliver~pack(g)
  call check p\==.nil
  call check p~length=g~length+9
  call check .QueueBinaryDeliver~unpack(p)==g
  call check c~decode(.QueueBinaryDeliver~unpack(p))==data
  call check .QueueBinaryDeliver~unpack(p||'00'x)==.nil
  call check .QueueBinaryDeliver~unpack(p~left(p~length-1))==.nil
end
call check .QueueBinaryDeliver~pack('QGRAPH1|S61')==.nil
call check .QueueBinaryDeliver~unpack('QFD2!'||'ffffffff'x||'QGRAPH2')==.nil
say 'PASS binary deliver checks='||checks
exit 0
check: procedure expose checks
  use strict arg ok
  if \ok then do; say 'FAIL check' checks+1; exit 1; end
  checks+=1
  return
::requires 'QueueGraphBinaryCodec.cls'
::requires 'QueueBinaryDeliver.cls'
