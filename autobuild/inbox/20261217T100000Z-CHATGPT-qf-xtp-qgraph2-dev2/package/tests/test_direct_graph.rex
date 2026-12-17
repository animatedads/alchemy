/* Architecture Tom Dyer; qualification ChatGPT. */
checks=0
legacy=.QueueGraphPayloadCodec~new
codec=.QueueGraphBinaryCodec~new
allbytes=xrange('00'x,'ff'x)
do v over .array~of('',.nil,'a',allbytes,allbytes~copies(128))
  packed=codec~encode(v)
  call check codec~decode(packed)==v,'scalar roundtrip'
  call check packed==codec~pack(legacy~encode(v)),'exact old scalar wire'
  call check codec~unpack(packed)==legacy~encode(v),'exact legacy scalar'
end
root=.directory~new
list=.array~new; list~append(root); list~append(allbytes); list~append(.nil); list~append('')
root['LIST']=list; root['SAME']=list; root['SELF']=root
map=.table~new; map['|=,'||'0a'x]=allbytes; root['MAP']=map
idmap=.identitytable~new; idmap[list]=root; root['IDENTITY']=idmap
text=legacy~encode(root); packed=codec~pack(text)
call check codec~unpack(packed)==text,'exact graph representation'
call check codec~encode(root)==packed,'exact old cyclic graph wire'
restored=codec~decode(packed)
call check restored['SELF']==restored,'self cycle'
call check restored['LIST']==restored['SAME'],'alias'
call check restored['LIST'][1]==restored,'back reference'
call check restored['LIST'][2]==allbytes,'binary value'
call check restored['LIST'][3]==.nil,'nil'
call check restored['LIST'][4]=='','empty string'
call check restored['MAP']['|=,'||'0a'x]==allbytes,'binary map key'
call check restored['IDENTITY'][restored['LIST']]==restored,'identity map'
factory=.FixtureFactory~new
ignore=codec~typeRegistry~register('fixture/1',factory)
obj=.FixturePayload~new
obj~setValue(list)
wrapped=.array~of(obj,obj)
call check codec~encode(wrapped)==codec~pack(legacy~encode(wrapped)),'exact old persistent wire'
rest=codec~decode(codec~encode(wrapped))
call check rest[1]==rest[2],'persistent alias'
call check rest[1]~value[1]['LIST']==rest[1]~value,'persistent restored state cycle'
call check rest[1]~value[2]==allbytes,'persistent restored binary'
call check reject(codec,packed||'x'),'trailing byte'
call check reject(codec,packed~left(packed~length-1)),'truncated graph'
call check reject(codec,'QGRAPH2'||'ffffffff'x||'N'),'node count bound'
call check reject(codec,'QGRAPH2'||'00000000'x||'S'||'ffffffff'x),'string length bound'
call check reject(codec,'QGRAPH2'||'00000000'x||'R'||'00000001'x),'missing ref'
call check reject(codec,'QGRAPH2'||'00000000'x||'?'),'unknown token'
call check reject(codec,text),'no format fallback'
do n over .array~of(1000,8000,32000,48000)
  v='x'~copies(n); packed=codec~encode(v)
  call check packed~length=n+16,'fixed string overhead'
  say 'payload='n 'QGRAPH1='legacy~encode(v)~length 'QGRAPH2='packed~length
end
/* Timings are observations, not a speed threshold. */
do n over .array~of(131072,1048576)
  v=allbytes~copies(n%256)
  t=time('E'); old=codec~pack(legacy~encode(v)); oldEncode=time('E')-t
  t=time('E'); direct=codec~encode(v); newEncode=time('E')-t
  call check direct==old,'large exact wire'
  t=time('E'); restored=legacy~decode(codec~unpack(old)); oldDecode=time('E')-t
  t=time('E'); actual=codec~decode(direct); newDecode=time('E')-t
  call check actual==restored & actual==v,'large exact decode'
  say 'BENCH' n 'old encode' oldEncode 'direct encode' newEncode 'old decode' oldDecode 'direct decode' newDecode
end
say 'PASS QGRAPH2 checks='checks
exit 0
reject: procedure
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
::class FixtureFactory
::method newBlank
  return .FixturePayload~new
::class FixturePayload
::attribute value get
::method setValue
  expose value
  use strict arg value
::method queuePersistentType
  return 'fixture/1'
::method queuePersistentState
  expose value
  return value
::method queueRestoreState
  expose value
  use strict arg value
  return self
