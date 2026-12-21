/* dev7: budget/expiry admission, replay, and bypass-proof event claiming. */
/* Dev10: asserts raise. EXIT inside a ::routine returns from the routine
   in ooRexx and does not terminate the program, so the previous raise syntax 93.900 array('assert failed: '||reason)
   made every assert non-fatal and hid real failures behind PASS lines. */
signal on syntax name onSyntax

parse arg root
if root='' then root=directory()
flag=root||'/input/policy.flag'
expiredFlag=root||'/input/expiry.flag'
log=root||'/state/policy-test.journal'
do p over .array~of(flag,expiredFlag,log)
  if stream(p,'C','QUERY EXISTS')<>'' then call SysFileDelete p
end
c=.ContinuationCoordinator~new(log,.nil,.nil,.ContinuationDemoResultSink~new)
c~addWatch(.ContinuationWatch~new('LIMIT','FILE_EXISTS',flag,'operations','Limited',0,2,0,'notify'))
c~addWatch(.ContinuationWatch~new('EXPIRE','FILE_EXISTS',expiredFlag,'general','Expiry',0,0,102,'NOTIFY'))
call assert c~hasWatch('LIMIT'), 'limited watch registered'
call assert c~store~fireCount('LIMIT')=0, 'initial firing count zero'
call assert c~tick(100)~items=0, 'no file yet'
call lineout flag,'created'
call stream flag,'C','CLOSE'
call assert c~tick(101)~items=1, 'first event allowed'
a=c~next(101)
call assert a~watchId='LIMIT', 'first event identity'
call assert c~store~fireCount('LIMIT')=1, 'first firing persisted'
call assert c~claim(a~eventId,'owner-A',101,2), 'first lease'
call assert c~claim(a~eventId,'owner-A',102,300), 'same-owner claim idempotent'
call assert a~attempts=1, 'idempotent claim does not increment attempts'
call assert a~leaseUntil=103, 'idempotent claim cannot prolong lease'
call assert \c~claim(a~eventId,'owner-B',102,2), 'other owner excluded'
call SysFileDelete flag
call assert c~tick(101)~items=0, 're-arm with budget available'
call lineout flag,'second'
call stream flag,'C','CLOSE'
call assert c~tick(101)~items=1, 'second event allowed'
call assert c~store~fireCount('LIMIT')=2, 'second firing persisted'
call SysFileDelete flag
call assert c~tick(101)~items=0, 'inactive after budget exhausted'
call lineout flag,'third'
call stream flag,'C','CLOSE'
call assert c~tick(101)~items=0, 'third event suppressed by budget'
replayed=.ContinuationCoordinator~new(log,.nil,.nil,.ContinuationDemoResultSink~new)
call assert replayed~store~fireCount('LIMIT')=2, 'budget count reconstructed from journal'
call assert replayed~tick(101)~items=0, 'restart does not permit third event'
watches=replayed~store~registeredWatches
call assert watches[1]~fireBudget=2, 'watch budget survives W3 replay'
call assert watches[2]~expiresAt=102, 'expiry survives W3 replay'
call lineout expiredFlag,'present'
call stream expiredFlag,'C','CLOSE'
call assert replayed~tick(102)~items=0, 'expiry inclusive, no event at limit'
call assert replayed~tick(103)~items=0, 'expired event remains suppressed'
call assert replayed~store~fireCount('EXPIRE')=0, 'expired watch never fires'
/* Claim bypass: direct event ID after three expired leases must fail, even if
   caller never invokes coordinator~next, and duplicate claim does not count. */
call assert replayed~claim(a~eventId,'owner-B',103,1), 'second lease after expiry'
call assert replayed~claim(a~eventId,'owner-B',103,300), 'duplicate second lease'
call assert a~attempts=1, 'unreplayed first object unchanged'
b=replayed~store~eventById(a~eventId)
call assert b~attempts=2, 'replayed event has two actual attempts'
call assert replayed~claim(a~eventId,'owner-C',104,1), 'third lease after expiry'
call assert b~attempts=3, 'third lease counts exactly three'
call assert \replayed~claim(a~eventId,'owner-D',105,1), 'direct claim cannot bypass exhausted retry budget'
call assert b~dead, 'direct bypass attempt dead-letters event durably'
recovered=.ContinuationCoordinator~new(log,.nil,.nil,.ContinuationDemoResultSink~new)
call assert recovered~store~eventById(a~eventId)~dead, 'dead letter survives restart'
call assert recovered~store~fireCount('LIMIT')=2, 'firing budget survives repeated restart'
call SysFileDelete flag
call SysFileDelete expiredFlag
say 'PASS test_policy: durable W3 fire budget/expiry, idempotent lease, bounded direct claims'
exit 0

onSyntax:
  say 'FAIL line' sigl':' condition('C') condition('D')
  additional=condition('A')
  if additional<>.nil then do item over additional
    say ' 'item
  end
  exit 2

::routine assert
  use strict arg yes,reason
  if \yes then do
    say 'FAIL: '||reason
    raise syntax 93.900 array('assert failed: '||reason)
  end

::requires 'ContinuationCore.cls'
