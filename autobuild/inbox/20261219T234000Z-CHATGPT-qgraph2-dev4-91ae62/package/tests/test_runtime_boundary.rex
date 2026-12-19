/* QGRAPH2 mixed-runtime boundary qualification. */
checks=0
legacy=.QueueGraphPayloadCodec~new
binary=.QueueGraphBinaryCodec~new(legacy~typeRegistry)
root=.directory~new
items=.array~of(root,'C2A3'x,'00ff'x,'')
root['ITEMS']=items
root['ALIAS']=items
root['SELF']=root
old=legacy~encode(root)
wire=binary~encode(root)
call check wire~left(7)=='QGRAPH2','binary format marker'
call check old\==wire,'distinct wire formats'
call check binary~unpack(wire)==old,'lossless compatibility conversion'
call check binary~pack(old)==wire,'same binary representation'
do restored over .array~of(legacy~decode(old),binary~decode(wire))
  call check restored['SELF']==restored,'self cycle'
  call check restored['ITEMS']==restored['ALIAS'],'alias'
  call check restored['ITEMS'][1]==restored,'back reference'
  call check restored['ITEMS'][2]=='C2A3'x,'UTF-8 bytes'
  call check restored['ITEMS'][3]=='00ff'x,'arbitrary bytes'
  call check restored['ITEMS'][4]=='','empty string'
end
call check rejected(binary,old),'binary rejects legacy'
call check rejected(legacy,wire),'legacy rejects binary'
call check .QueueBinaryDeliver~pack(old)==.nil,'carrier rejects legacy'
frame=.QueueBinaryDeliver~pack(wire)
call check frame~left(5)=='QFD2!','carrier marker'
call check .QueueBinaryDeliver~unpack(frame)==wire,'carrier roundtrip'
call check .QueueBinaryDeliver~unpack(old)==.nil,'carrier rejects legacy frame'
call check .QueueBinaryDeliver~unpack(frame||'x')==.nil,'carrier rejects trailing bytes'
say 'PASS QGRAPH2 runtime boundary checks='checks
exit 0
rejected: procedure
  use strict arg codec,bytes
  signal on syntax name denied
  ignore=codec~decode(bytes)
  return .false
denied:
  return .true
check: procedure expose checks
  use strict arg condition,label
  if \condition then do; say 'FAIL' label; exit 1; end
  checks+=1
  return
::requires 'QueueGraphBinaryCodec.cls'
::requires 'QueueBinaryDeliver.cls'
