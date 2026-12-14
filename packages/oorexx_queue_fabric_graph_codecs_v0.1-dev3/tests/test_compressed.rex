/* Architecture Tom Dyer; qualification ChatGPT.
 * Actual accepted ooRexx Compress provider; no external compression tool. */
checks=0
provider=.Compress~new
call check provider~provider=='native-oorexx','accepted pure ooRexx provider'
z=.QueueGraphCompressedCodec~new(.nil,provider)
legacy=.QueueGraphPayloadCodec~new
b=.QueueGraphBinaryCodec~new
allbytes=xrange('00'x,'ff'x)
do v over .array~of('',.nil,'a',allbytes,allbytes~copies(32),'abcd'~copies(2000))
  packed=z~encode(v)
  call check packed~left(8)=='QGRAPH1Z','explicit format'
  call check z~decode(packed)==v,'scalar roundtrip'
  call check z~unpack(packed)==legacy~encode(v),'exact legacy'
  say 'QGRAPH1Z bytes='||packed~length 'QGRAPH2 bytes='||b~encode(v)~length 'QGRAPH1 bytes='||legacy~encode(v)~length
end
root=.directory~new
list=.array~of(root,allbytes,.nil,'')
root['SELF']=root; root['LIST']=list; root['SAME']=list
map=.table~new; map['a|=,'||'00'x]=allbytes; root['MAP']=map
text=legacy~encode(root); packed=z~pack(text)
call check z~unpack(packed)==text,'exact graph text'
rest=z~decode(packed)
call check rest['SELF']==rest,'cycle'
call check rest['LIST']==rest['SAME'],'alias'
call check rest['LIST'][1]==rest,'back reference'
call check rest['MAP']['a|=,'||'00'x]==allbytes,'binary key'
call check rest['LIST'][2]==allbytes,'binary bytes'
call check rest['LIST'][3]==.nil,'nil'
call check rest['LIST'][4]=='','empty string'
ignore=z~typeRegistry~register('fixture/1',.FixtureFactory~new)
obj=.FixturePayload~new; obj~setValue(list)
rest=z~decode(z~encode(.array~of(obj,obj)))
call check rest[1]==rest[2],'persistent alias'
call check rest[1]~value[1]['LIST']==rest[1]~value,'persistent state cycle'
call check rest[1]~value[2]==allbytes,'persistent binary'
call check reject(z,packed~left(8)||'ffffffff'x||packed~substr(13)),'expansion upper bound'
n=c2d(packed~substr(9,4))
call check reject(z,packed~left(8)||d2c(n-1,4)||packed~substr(13)),'live expansion bound'
call check reject(z,packed~left(8)||d2c(n+1,4)||packed~substr(13)),'length mismatch'
call check reject(z,packed~left(12)||bitxor(packed~substr(13,4),'01000000'x)||packed~substr(17)),'CRC mismatch'
call check reject(z,packed~left(16)),'truncation'
call check reject(z,text),'no legacy fallback'
call check reject(z,b~encode(root)),'no binary fallback'
call check z~encode('abc'~copies(2000))~length < b~encode('abc'~copies(2000))~length,'compression benefit'
say 'PASS QGRAPH1Z checks='checks
exit 0
reject: procedure
  use strict arg codec,bytes
  signal on syntax name denied
  ignore=codec~decode(bytes)
  return .false
denied:
  return .true
check: procedure expose checks
  use strict arg yes,label
  if \yes then do; say 'FAIL' label; exit 1; end
  checks+=1
  return
::requires 'QueueGraphCompressedCodec.cls'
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
