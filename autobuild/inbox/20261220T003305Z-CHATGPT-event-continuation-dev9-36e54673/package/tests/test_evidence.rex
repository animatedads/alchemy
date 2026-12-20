/* Native SHA-256 vector and journal recovery for the evidence adapter. */
parse arg root
if root='' then root=directory()
flag=root||'/input/evidence.flag'
log=root||'/state/evidence-test.journal'
do p over .array~of(flag,log)
  if stream(p,'C','QUERY EXISTS')<>'' then call SysFileDelete p
end
c=.ContinuationCoordinator~new(log)
c~addWatch(.ContinuationWatch~new('WATCH','FILE_EXISTS',flag,'ops','disk|90%'))
call lineout flag,'present'
call stream flag,'C','CLOSE'
events=c~tick(101)
e=events[1]
call assert e~occurredAt=101, 'event time recorded'
/* Fixed independent Python SHA-256 test vector for this exact event. */
t=.TestEvidenceTransport~new
publisher=.ContinuationEvidencePublisher~new(t)
call assert publisher~publish(e)=='test:1', 'transport reference'
envelope=t~saved
call assert envelope['sha256']=='0ed5a978e2dbbe1056ca7e82cc26bd0c983a6779fc77178ff49a90a5312e5a4d', 'known SHA-256 vector'
call assert envelope['canonicalHex']==c2x(e~evidenceBytes)~lower, 'canonical bytes included'
replay=.ContinuationCoordinator~new(log)
e2=replay~store~eventById(e~eventId)
call assert e2~occurredAt=101, 'event time survives restart'
call assert e2~evidenceBytes==e~evidenceBytes, 'canonical bytes survive restart'
call assert publisher~publish(e2)=='test:1', 'replayed result same reference'
call assert t~saved['sha256']==envelope['sha256'], 'replayed digest stable'
call assert c~store~publishResult(e~eventId,'test:1'), 'publish receipt'
call assert c~claim(e~eventId,'A',101,1), 'first lease'
call assert c~receive(e~eventId,'A',101), 'first receipt'
call assert c~claim(e~eventId,'A',102,2), 'same owner obtains fresh lease'
call assert \e~received & e~receiptOwner=='', 'old receipt cleared on new lease'
call assert \c~markRead(e~eventId,'A',102,'test:1'), 'fresh lease requires receipt'
call assert c~receive(e~eventId,'A',102), 'fresh receipt'
call SysFileDelete flag
say 'PASS test_evidence: SHA-256 vector, replay, fresh lease receipt'
exit 0

::routine assert
  use strict arg ok,reason
  if \ok then do
    say 'FAIL: '||reason
    exit 2
  end

::class TestEvidenceTransport
::attribute saved get
::method publish
  expose saved
  use strict arg saved
  return 'test:1'

::requires 'ContinuationEvidence.cls'
