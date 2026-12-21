/* dev8 native tests: result publication and independent mailbox read receipt.
   No real mailbox or network authority is used by this deterministic test. */
/* Dev10: asserts raise. EXIT inside a ::routine returns from the routine
   in ooRexx and does not terminate the program, so the previous raise syntax 93.900 array('assert failed: '||message)
   made every assert non-fatal and hid real failures behind PASS lines. */
signal on syntax name onSyntax

parse arg root
if root='' then root=directory()
flag=root||'/input/publication.flag'
log=root||'/state/publication-test.journal'
do path over .array~of(flag,log)
  if stream(path,'C','QUERY EXISTS')<>'' then call SysFileDelete path
end

/* Without a result sink a registered watch can fire, but cannot be nudged. */
c=.ContinuationCoordinator~new(log)
c~addWatch(.ContinuationWatch~new('PUB','FILE_EXISTS',flag,'rasen-falcon','Evidence|facts'))
call lineout flag,'present'
call stream flag,'C','CLOSE'
a=c~tick(100)
call assert a~items=1, 'record event independent of sink'
ev=a[1]
id=ev~eventId
call assert c~next(100)==.nil, 'no browser nudge before publication'
call assert \c~claim(id,'browser-1',100,10), 'direct claim before publication refused'
call assert c~store~unpublished~items=1, 'unpublished durable result visible'

/* Restart with an explicitly-injected LOCAL mock publisher. */
c2=.ContinuationCoordinator~new(log,.nil,.nil,.ContinuationDemoResultSink~new)
call assert c2~store~unpublished~items=1, 'unpublished result reconstructed'
call assert c2~flushResults=1, 'one result publication receipt recorded'
call assert c2~flushResults=0, 'published result is not published again'
e2=c2~next(100)
call assert e2<>.nil & e2~eventId=id, 'nudge permitted after publication only'
ref=e2~publicationRef
call assert ref=='demo:'||id, 'explicit mock ref not a real mailbox ref'
call assert c2~store~publishResult(id,ref), 'duplicate same ref idempotent'
call assert \c2~store~publishResult(id,'other:ref'), 'conflicting publication rejected'
call assert \c2~store~publishResult('EV-UNKNOWN',ref), 'unknown result rejected'
call assert c2~store~unpublished~items=0, 'outbox drained'
call assert c2~claim(id,'browser-1',100,10), 'nudge lease after publication'
call assert \c2~markRead(id,'browser-1',101), 'no read proof before nudge receipt'
call assert c2~receive(id,'browser-1',101), 'nudge receipt recorded'
call assert \c2~complete(id,'browser-1',101), 'nudge receipt is not mailbox-read completion'
call assert \c2~markRead(id,'intruder',101), 'foreign owner cannot claim mailbox read'
call assert \c2~markRead(id,'browser-1',101,'other:ref'), 'different mailbox ref rejected'
call assert c2~markRead(id,'browser-1',101,ref), 'correct mailbox-read ref accepted'
call assert c2~markRead(id,'browser-1',101,ref), 'same mailbox read idempotent'
call assert \c2~markRead(id,'intruder',101,ref), 'owner cannot steal completed mailbox-read proof'

/* Crash/restart between mailbox read and completion. */
c3=.ContinuationCoordinator~new(log)
e3=c3~store~eventById(id)
call assert e3~publicationRef==ref, 'result receipt survives journal replay'
call assert e3~mailboxRead, 'mailbox-read record survives replay'
call assert e3~receiptOwner=='browser-1', 'nudge receipt owner survives replay'
call assert c3~complete(id,'browser-1',102), 'read receipt permits completion after restart'
call assert c3~next(200)==.nil, 'completed event cannot be renudged'

call SysFileDelete flag
say 'PASS test_publication: unpublished gate, sink receipt, read authority, restart, no duplicate'
exit 0

onSyntax:
  say 'FAIL line' sigl':' condition('C') condition('D')
  additional=condition('A')
  if additional<>.nil then do item over additional
    say ' 'item
  end
  exit 2

::routine assert
  use strict arg ok, message
  if \ok then do
    say 'FAIL: '||message
    raise syntax 93.900 array('assert failed: '||message)
  end

::requires 'ContinuationCore.cls'
