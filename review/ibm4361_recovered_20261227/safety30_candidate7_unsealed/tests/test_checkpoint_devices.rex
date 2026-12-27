/* Safety30 candidate7 checkpoint: device state + active CKD program round trip. */
path='/tmp/ibm4361-checkpoint-devices.state'
m=.IBM4361Machine~new(1048576)
m~powerOn

media=.CheckpointFakeMedia~new(.array~of(.IBM370CKDRecord~new(0,0,1,'C1C2','1122')),'JAY-FAKE-350','digest-350')
dasd=.IBM3330Device~new(x2d('0350'),media)
m~attachDevice(dasd)

c3215=.IBM3215Device~new(x2d('001F'),1)
c3215~queueInputHex('C8C9')
c3215~pressRequest
m~storage~storeHex(x2d('0200'),'C1C2C3')
ignored=c3215~executeCCW(.IBM370CCW0~new('0100020000000003'),m~storage)
m~attachDevice(c3215)

c3270=.IBM3270Device~new(x2d('00C0'),1)
c3270~queueEnter('4040')
m~storage~storeHex(x2d('0300'),'F1F2')
ignored=c3270~executeCCW(.IBM370CCW0~new('0100030000000002'),m~storage)
m~attachDevice(c3270)

prt=.IBM1403Device~new(x2d('001E'))
m~storage~storeHex(x2d('0400'),'D7D9E3')
ignored=prt~executeCCW(.IBM370CCW0~new('0100040000000003'),m~storage)
m~attachDevice(prt)

/* Preserve a real CKD-channel seam that IBM4361State/2 deliberately omitted. */
p=.IBM370ChannelProgram~new(x2d('0350'),x2d('0100'),'SIO')
p~setFileMask(x2d('58'))
p~setIndexMark(1)
pd=p~state
pd['steps']=17; pd['lastCCWAddress']=x2d('00F8'); pd['lastCommand']=x2d('29')
pd['residual']=3; pd['unitStatus']=x2d('0C'); pd['channelStatus']=0
p~restoreState(pd)
m~channels~restoreActiveProgram(p)

cp=.IBM4361Checkpoint~new
f=cp~freeze(m)
f~save(path)
resolver=.directory~new; resolver[media~mediaId]=media
r=cp~load(path,resolver)

call eq r~channels~device(x2d('0350'))~mediaId,media~mediaId,'3330 media id'
call eq r~channels~device(x2d('001F'))~pendingInputCount,1,'3215 input queue'
call eq r~channels~device(x2d('001F'))~attentionPending,1,'3215 request attention'
call eq r~channels~device(x2d('001F'))~requestCount,1,'3215 request count'
call eq r~channels~device(x2d('001F'))~outputRecordHex(0),'C1C2C3','3215 output'
call eq r~channels~device(x2d('00C0'))~pendingInputCount,1,'3270 input queue'
call eq r~channels~device(x2d('00C0'))~outputRecordHex(0),'F1F2','3270 output'
call eq r~channels~device(x2d('001E'))~outputRecordHex(0),'D7D9E3','1403 output'
rp=r~channels~activeProgram(x2d('0350'))
call eq rp~fileMask,x2d('58'),'channel file mask'
call eq rp~indexMark,1,'channel index mark'
call eq rp~steps,17,'channel steps'
call eq cp~freeze(r)~encoded,f~encoded,'byte-identical checkpoint replay'
call sysFileDelete path
say 'PASS test_checkpoint_devices'
exit 0

eq: procedure
  parse arg got,want,label
  if got \== want then do
    say 'FAIL' label 'expected=' || want || ' actual=' || got
    exit 1
  end
  return

::class CheckpointFakeMedia public subclass IBM370CCKDMedia
::method init
  expose recs id digest
  use strict arg a,mediaIdentity,mediaDigest
  recs=a; id=mediaIdentity; digest=mediaDigest
::method mediaId; expose id; return id
::method mediaDigest; expose digest; return digest
::method heads; return 19
::method cylinders; return 404
::method records
  expose recs
  use strict arg cyl,head
  return recs
::method recordByNumber
  expose recs
  use strict arg cyl,head,n
  do rr over recs
    if rr~record=n then return rr
  end
  return .nil

::requires 'IBM4361Checkpoint.cls'
