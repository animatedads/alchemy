/* Native SHA-256 vector and journal recovery for the evidence adapter. */
/* Dev10: asserts raise. EXIT inside a ::routine returns from the routine
   in ooRexx and does not terminate the program, so the previous raise syntax 93.900 array('assert failed: '||reason)
   made every assert non-fatal and hid real failures behind PASS lines. */
signal on syntax name onSyntax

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
/* Dev10 RESULT-clobber regression: every envelope field survives publish. */
call assert envelope~items=9, 'envelope retains all nine fields'
call assert envelope['schema']=='alchemy.event.evidence/1', 'envelope schema'
call assert envelope['watchId']=='WATCH', 'envelope watch id'
call assert envelope['eventId']==e~eventId, 'envelope event id'
call assert envelope['target']=='ops', 'envelope target'
call assert envelope['facts']=='disk|90%', 'envelope facts exact'
call assert envelope['occurredAt']=101, 'envelope time'
call assert envelope['clock']=='ContinuationClock/1', 'envelope clock'
/* Dev11: journal and envelope digests both come from the crypto class. */
call assert .ContinuationDigest~sha256Hex(e~evidenceBytes)==envelope['sha256'], 'journal digest matches envelope digest'
call assert envelope['sha256']==.SHA256~new(e~evidenceBytes)~digest, 'envelope digest is crypto class digest'
/* Envelope verification fails closed on tampering or missing fields. */
call assert .ContinuationEvidencePublisher~verify(envelope), 'envelope verifies'
tampered=envelope~copy
tampered['sha256']='0ed5a978e2dbbe1056ca7e82cc26bd0c983a6779fc77178ff49a90a5312e5a4e'
call assert \.ContinuationEvidencePublisher~verify(tampered), 'tampered digest rejected'
tampered=envelope~copy
tampered['canonicalHex']='00'||tampered['canonicalHex']~substr(3)
call assert \.ContinuationEvidencePublisher~verify(tampered), 'tampered canonical bytes rejected'
tampered=envelope~copy
tampered~remove('sha256')
call assert \.ContinuationEvidencePublisher~verify(tampered), 'missing digest rejected'
call assert \.ContinuationEvidencePublisher~verify(.nil), 'nil envelope rejected'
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
say 'PASS test_evidence: SHA-256 vector, envelope fields, verify, crypto-class digest agreement, replay, fresh lease receipt'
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

::class TestEvidenceTransport
::attribute saved get
::method publish
  expose saved
  use strict arg saved
  return 'test:1'

::requires 'ContinuationEvidence.cls'
