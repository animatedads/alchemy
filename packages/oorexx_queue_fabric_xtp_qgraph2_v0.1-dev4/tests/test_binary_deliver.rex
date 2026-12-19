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
/* String subclasses carry class identity and must never be silently flattened. */
fancy=.FancyString~new('hello')
call check fancy~isA(.String)
call check \c~canEncode(fancy)
call check .QueueBinaryDeliver~encodeEnvelope(c,fancy)==.nil
call check .QueueBinaryDeliver~encodeEnvelope(c,.array~of('ok',fancy))==.nil
good=.QueueBinaryDeliver~encodeEnvelope(c,'hello')
call check c~decode(.QueueBinaryDeliver~unpack(good))=='hello'
do n over .array~of(1048551,1048552)
  data='x'~copies(n)
  p=.QueueBinaryDeliver~encodeEnvelope(c,data)
  if n==1048551 then call check p\==.nil
  else call check p==.nil
end
say 'PASS binary deliver checks='||checks
exit 0
check: procedure expose checks
  use strict arg ok
  if \ok then do; say 'FAIL check' checks+1; exit 1; end
  checks+=1
  return
::requires 'QueueGraphBinaryCodec.cls'
::requires 'QueueBinaryDeliver.cls'

::class FancyString subclass String
::method marker
  return 'marker'
