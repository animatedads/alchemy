/* Safety30 candidate7: completed-but-unharvested TIO status survives checkpoint. */
numeric digits 30
path='/tmp/ibm4361-checkpoint-completed-status.state'
m=.IBM4361Machine~new(65536)
m~powerOn
con=.IBM3215Device~new(x2d('001F'))
m~attachDevice(con)

/* Complete a real NOP channel program but deliberately do not execute TIO. */
m~storage~storeHex(x2d('48'),'00000100')
m~storage~storeHex(x2d('100'),'0300000000000000')
call eq m~channels~startIO(x2d('001F'),m~storage),0,'SIO starts NOP'
m~channels~stepProgram(x2d('001F'),m~storage)
call eq m~channels~hasActiveProgram(x2d('001F')),0,'NOP no longer active'
call eq m~channels~completedStatusCount,1,'completion pending before freeze'

before=m~channels~completedStatus(x2d('001F'))
cp=.IBM4361Checkpoint~new
f=cp~freeze(m)
call contains f~encoded,'IBM4361_CHECKPOINT 2','v2 header'
call contains f~encoded,'COMPLETION 001F ','completion record present'
f~save(path)
r=cp~load(path)
call eq r~channels~completedStatusCount,1,'completion pending after load'
after=r~channels~completedStatus(x2d('001F'))
do name over .array~of('ccwAddress','unitStatus','channelStatus','residual')
  call eq after[name],before[name],'restored completion 'name
end
call eq cp~freeze(r)~encoded,f~encoded,'byte-identical completion checkpoint replay'

/* Guest TIO must see exactly the preserved status and consume it once. */
call eq r~channels~testIO(x2d('001F'),r~storage),1,'TIO presents restored completion'
call eq r~channels~completedStatusCount,0,'TIO consumes restored completion'
call eq r~storage~fetchHex(x2d('40'),8),'000001080C000000','restored CSW bytes'
call eq r~channels~testIO(x2d('001F'),r~storage),0,'second TIO sees available device'
call sysFileDelete path
say 'PASS test_checkpoint_completed_status'
exit 0

eq: procedure
  parse arg got,want,label
  if got \== want then do
    say 'FAIL' label 'expected='want 'actual='got
    exit 1
  end
  return
contains: procedure
  parse arg haystack,needle,label
  if haystack~pos(needle)=0 then do
    say 'FAIL' label 'missing='needle
    exit 1
  end
  return

::requires 'IBM4361Checkpoint.cls'
