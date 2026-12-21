/* Dev10: unread-result escalation. Published results without a mailbox-read
   acknowledgement escalate exactly once past the threshold. All times are
   injected ContinuationClock/1 seconds; no wall clock is consulted. */
/* Dev10: asserts raise. EXIT inside a ::routine returns from the routine
   in ooRexx and does not terminate the program, so the previous exit 2
   made every assert non-fatal and hid real failures behind PASS lines. */
signal on syntax name onSyntax
parse arg root
if root='' then root=directory()
flag=root||'/input/escalation.flag'
otherFlag=root||'/input/escalation-other.flag'
log=root||'/state/escalation-test.journal'
legacy=root||'/state/escalation-legacy.journal'
do p over .array~of(flag,otherFlag,log,legacy)
  if stream(p,'C','QUERY EXISTS')<>'' then call SysFileDelete p
end

c=.ContinuationCoordinator~new(log,.nil,.nil,.ContinuationDemoResultSink~new,60)
call assert c~escalationThreshold=60, 'threshold configured'
c~addWatch(.ContinuationWatch~new('UNREAD','FILE_EXISTS',flag,'ops','unread facts'))
c~addWatch(.ContinuationWatch~new('READ','FILE_EXISTS',otherFlag,'ops','read facts'))
call lineout flag,'present'
call stream flag,'C','CLOSE'
call lineout otherFlag,'present'
call stream otherFlag,'C','CLOSE'
events=c~tick(1000)
call assert events~items=2, 'both events fired and published'
unreadId=events[1]~eventId
readId=events[2]~eventId
call assert events[1]~publishedAt=1000, 'publication time recorded'
call assert c~escalatedEvents~items=0, 'nothing escalated at publication'

/* Boundary: age threshold-1 does not escalate; age threshold does. The READ
   event is read before the boundary and must never escalate. */
call assert c~claim(readId,'A',1000,300), 'claim read event'
call assert c~receive(readId,'A',1001), 'receive read event'
call assert c~markRead(readId,'A',1001), 'mailbox read before threshold'
call assert c~escalateUnread(1059)~items=0, 'age 59 does not escalate'
escalatedNow=c~escalateUnread(1060)
call assert escalatedNow~items=1, 'age 60 escalates exactly the unread result'
call assert escalatedNow[1]~eventId==unreadId, 'escalated event identity'
call assert escalatedNow[1]~escalatedAt=1060, 'escalation time recorded'
call assert c~escalateUnread(5000)~items=0, 'escalation recorded once only'
call assert c~escalatedEvents~items=1, 'escalated list holds one event'
call assert c~store~eventById(readId)~escalatedAt=0, 'read result never escalates'

/* Completion after escalation does not create a second escalation, and a
   completed result is not escalated again. */
call assert c~complete(readId,'A',1002), 'complete read event'
call assert c~claim(unreadId,'B',5000,300), 'claim escalated event'
call assert c~receive(unreadId,'B',5000), 'receive escalated event'
call assert c~markRead(unreadId,'B',5000), 'read escalated event'
call assert c~complete(unreadId,'B',5000), 'complete escalated event'
call assert c~escalateUnread(9000)~items=0, 'completed results do not escalate'

/* Escalation survives restart through the X journal record. */
replayed=.ContinuationCoordinator~new(log,.nil,.nil,.ContinuationDemoResultSink~new,60)
call assert replayed~escalatedEvents~items=1, 'escalation survives replay'
call assert replayed~store~eventById(unreadId)~escalatedAt=1060, 'escalation time survives replay'
call assert replayed~escalateUnread(9999)~items=0, 'no re-escalation after replay'

/* Tick-driven escalation uses the coordinator threshold. */
tickLog=root||'/state/escalation-tick.journal'
if stream(tickLog,'C','QUERY EXISTS')<>'' then call SysFileDelete tickLog
t=.ContinuationCoordinator~new(tickLog,.nil,.nil,.ContinuationDemoResultSink~new,30)
t~addWatch(.ContinuationWatch~new('TICK','FILE_EXISTS',flag,'ops','tick facts'))
call assert t~tick(5000)~items=1, 'tick event fired'
call assert t~tick(5029)~items=0, 'tick before threshold'
call assert t~escalatedEvents~items=0, 'tick age 29 does not escalate'
call assert t~tick(5030)~items=0, 'tick at threshold fires nothing new'
call assert t~escalatedEvents~items=1, 'tick age 30 escalates'

/* Unpublished results do not escalate: no sink, no publication receipt. */
bareLog=root||'/state/escalation-bare.journal'
if stream(bareLog,'C','QUERY EXISTS')<>'' then call SysFileDelete bareLog
bare=.ContinuationCoordinator~new(bareLog)
bare~addWatch(.ContinuationWatch~new('BARE','FILE_EXISTS',flag,'ops','bare facts'))
call assert bare~tick(100)~items=1, 'unpublished event fired'
call assert bare~escalateUnread(100000,60)~items=0, 'unpublished result does not escalate'

/* Dead-lettered results do not escalate. */
deadLog=root||'/state/escalation-dead.journal'
if stream(deadLog,'C','QUERY EXISTS')<>'' then call SysFileDelete deadLog
d=.ContinuationCoordinator~new(deadLog,.nil,.nil,.ContinuationDemoResultSink~new,60)
d~addWatch(.ContinuationWatch~new('DEAD','FILE_EXISTS',flag,'ops','dead facts'))
deadEvents=d~tick(100)
deadId=deadEvents[1]~eventId
call assert d~claim(deadId,'w1',100,1), 'dead lease 1'
call assert d~claim(deadId,'w2',102,1), 'dead lease 2'
call assert d~claim(deadId,'w3',104,1), 'dead lease 3'
call assert d~next(106)==.nil, 'retry budget exhausted to dead letter'
call assert d~store~eventById(deadId)~dead, 'event dead-lettered'
call assert d~escalateUnread(100000)~items=0, 'dead result does not escalate'

/* Legacy publication with unknown time never escalates on age alone. */
call lineout legacy,'W3|OLD|'||c2x('FILE_EXISTS')||'|'||c2x(flag)||'|'||c2x('ops')||'|'||c2x('old facts')||'|0|0|0|NOTIFY'
call lineout legacy,'E3|EV-00000007|'||c2x('OLD')||'|'||c2x('ops')||'|'||c2x('old facts')||'|50'
call lineout legacy,'P|EV-00000007|'||c2x('demo:EV-00000007')
call stream legacy,'C','CLOSE'
old=.ContinuationCoordinator~new(legacy,.nil,.nil,.ContinuationDemoResultSink~new,60)
call assert old~escalateUnread(1000000)~items=0, 'unknown publication time does not escalate'

/* Invalid thresholds fail closed. */
call assert thresholdRejected(c), 'zero escalation threshold rejected'
call assert coordinatorRejected(log), 'zero coordinator threshold rejected'

call SysFileDelete flag
call SysFileDelete otherFlag
say 'PASS test_escalation: threshold boundary, once only, read/completed/dead/unpublished/legacy excluded, replay and tick'
exit 0

onSyntax:
  say 'FAIL line' sigl':' condition('C') condition('D')
  additional=condition('A')
  if additional<>.nil then do item over additional
    say ' 'item
  end
  exit 2

::routine assert
  use strict arg ok,reason
  if \ok then do
    say 'FAIL: '||reason
    raise syntax 93.900 array('assert failed: '||reason)
  end

::routine thresholdRejected
  use strict arg coordinator
  signal on syntax name caught
  ignored=coordinator~escalateUnread(100,0)
  return .false
  caught:
  return .true

::routine coordinatorRejected
  use strict arg path
  signal on syntax name caught
  bad=.ContinuationCoordinator~new(path,.nil,.nil,.nil,0)
  return .false
  caught:
  return .true

::requires 'ContinuationCore.cls'
