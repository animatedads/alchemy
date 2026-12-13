/* Actual estate AuthenticationAssertion/Verifier with synthetic commissioned context. */
parse arg scratch
checks=0
body='draft reference: D17, revision 3'||'00'x
hash=.CryptoHash~hashString(body,'SHA256')~lower
fields=.array~of('issuer-A','ALICE','auth-7','MI-A','17','MU-A','22','UK-RESIDENT','SMTP.SUBMIT','IN.MAIL','SMTP.MAIL/1','req-42','SVC.REPLY.A','3',hash,'route-evidence-7')
statement=.QueueRecordCodec~encode('QFPRODUCER1',fields)
ring=.CryptoMacKeyRing~new
ignore=ring~addKey('fixture-only','000102030405060708090a0b0c0d0e0f')
principal=.AccessPrincipal~new('ALICE','fixture-only')~seal
identity=.CryptoHash~hashString(statement,'SHA256')~lower
assertion=.AuthenticationAssertion~issue(principal,ring,'QUEUE.PRODUCER/1',identity,fields[3])
proof=encodeProof(assertion)
wire=.QueueRecordCodec~encode('QFPROOF1',.array~of(statement,proof,body))
context=.FixtureContext~new(statement,principal)
verifier=.QueueProducerAssertionVerifier~new(.AuthenticationVerifier~new(ring),context)
gate=.QueueProducerProofGate~new(verifier,'SMTP.SUBMIT','IN.MAIL','SMTP.MAIL/1','worker')
transport=.QueueInProcessTransport~new
managerA=.ObjectQueueManager~new(scratch||'/a',.nil,'admin')
managerB=.ObjectQueueManager~new(scratch||'/b',.nil,'admin')
call ok managerA~createQueue('XMIT.B','PERMANENT','SMTP.MAIL/1',100,'admin'),'xmit'
call ok managerB~createQueue('IN.MAIL','PERMANENT','SMTP.MAIL/1',100,'admin'),'ingress'
call ok managerB~grant('IN.MAIL','wire',.QueueAccess~PUT,'admin'),'wire ACL'
call ok managerB~grant('IN.MAIL','worker',.QueueAccess~GET,'admin'),'worker ACL'
a=.QueueChannelFabric~new('QM.A',managerA,transport,'admin')
b=.QueueChannelFabric~new('QM.B',managerB,transport,'admin')
ignore=transport~registerEndpoint('QM.A',a)
ignore=transport~registerEndpoint('QM.B',b)
call ok a~defineSenderChannel('A.B','XMIT.B','QM.B','A.B','admin','wire',3,'PERMANENT','admin'),'sender'
call ok a~startSenderChannel('A.B','admin'),'sender start'
call ok b~defineReceiverChannel('A.B','QM.A','wire','PERMANENT','admin'),'receiver'
call ok b~startReceiverChannel('A.B','admin'),'receiver start'
call ok a~defineRemoteQueue('MAIL','IN.MAIL','QM.B','XMIT.B','A.B','SMTP.MAIL/1','PERMANENT','admin','admin'),'alias'
options=.table~new
options['persistent']=.true
options['correlationId']='req-42'
options['replyTo']='SVC.REPLY.A'
options['securityDomain']='SMTP.MAIL/1'
headers=.table~new
headers['principal']='MALLORY'
headers['verified']=.true
options['headers']=headers
call ok a~put('MAIL',wire,options,'admin'),'remote put'
call ok a~pump('A.B',1,'admin'),'pump'
call check managerA~depth('XMIT.B','admin')~value['ready']=0,'sender retired'
ready=managerB~browse('IN.MAIL','admin')~value
call check gate~verifyClaim(ready)~code=='PRODUCER_CLAIM_REQUIRED','unclaimed refused'
claimed=managerB~claim('IN.MAIL','worker')
call ok claimed,'claim'
p=claimed~value
v=gate~verifyClaim(p)
call ok v,'verified remote claim'
call check v~detail=='PRODUCER_ATTRIBUTION_ONLY','no release authority'
call check v~value['principal']=='ALICE','header ignored'
call check v~value['sourceMIIncarnation']=='17','source incarnation'
call check v~value['sourceMUIncarnation']=='22','MU incarnation'
call check v~value['zone']=='UK-RESIDENT','zone'
call check v~value['routeEvidence']=='route-evidence-7','route'
call check v~value['body']==body,'binary body'
call check v~value['payloadDigest']==hash,'digest'
key=v~value['idempotencyKey']
requestKey=v~value['requestKey']
/* Recovery of an inflight persistent message returns it to READY. */
managerB=.ObjectQueueManager~new(scratch||'/b',.nil,'admin')
claimed=managerB~claim('IN.MAIL','worker')
call ok claimed,'recovered claim'
p=claimed~value
v=gate~verifyClaim(p)
call ok v,'reverified after restart'
call check v~value['idempotencyKey']==key,'stable idempotency key'
call check v~value['requestKey']==requestKey,'stable request key'
context~allow(.false)
call check gate~verifyClaim(p)~code=='PRODUCER_PROOF_DENIED','revocation respected'
context~allow(.true)
context~fail(.true)
call check gate~verifyClaim(p)~code=='PRODUCER_VERIFIER_UNAVAILABLE','authority outage fails closed'
context~fail(.false)
call ok managerB~ack('IN.MAIL',p~packageId,p~claimToken,'worker'),'retire fixture'
/* Malformed and modified work uses real persistent PUT/CLAIM, not a fake package. */
call reject 'unproved body',options,'PRODUCER_PROOF_REQUIRED'
call reject .QueueRecordCodec~encode('QFPROOF1',.array~of(statement,proof,'changed')),options,'PRODUCER_DIGEST_MISMATCH'
call reject .QueueRecordCodec~encode('QFPROOF1',.array~of(statement,'wrong-signature',body)),options,'PRODUCER_PROOF_DENIED'
changed=fields~copy; changed[2]='MALLORY'
call reject .QueueRecordCodec~encode('QFPROOF1',.array~of(.QueueRecordCodec~encode('QFPRODUCER1',changed),proof,body)),options,'PRODUCER_PROOF_DENIED'
changed=fields~copy; changed[9]='OTHER.SERVICE'
call reject .QueueRecordCodec~encode('QFPROOF1',.array~of(.QueueRecordCodec~encode('QFPRODUCER1',changed),proof,body)),options,'PRODUCER_SCOPE_MISMATCH'
modified=options~copy; modified['replyTo']='SVC.OTHER'
call reject wire,modified,'PRODUCER_SCOPE_MISMATCH'
modified=options~copy; modified['correlationId']='req-43'
call reject wire,modified,'PRODUCER_SCOPE_MISMATCH'
modified=options~copy; modified['persistent']=.false
call reject wire,modified,'PRODUCER_SCOPE_MISMATCH'
call reject wire~lower,options,'PRODUCER_PROOF_REQUIRED'
call check gate~verifyClaim(.nil)~code=='PRODUCER_CLAIM_REQUIRED','non-package refused'
/* Real assertions with a valid MAC but the wrong purpose/identity are denied. */
bad=.AuthenticationAssertion~issue(principal,ring,'OTHER.PURPOSE',identity,fields[3])
call check \verifier~verifyProducerProof(statement,encodeProof(bad)),'wrong assertion purpose'
bad=.AuthenticationAssertion~issue(principal,ring,'QUEUE.PRODUCER/1','different-digest',fields[3])
call check \verifier~verifyProducerProof(statement,encodeProof(bad)),'wrong statement identity'
bad=.AuthenticationAssertion~issue(principal,ring,'QUEUE.PRODUCER/1',identity,'different-nonce')
call check \verifier~verifyProducerProof(statement,encodeProof(bad)),'wrong assertion id'
changed=fields~copy; changed[5]='18'
other=.QueueRecordCodec~encode('QFPRODUCER1',changed)
bad=.AuthenticationAssertion~issue(principal,ring,'QUEUE.PRODUCER/1',.CryptoHash~hashString(other,'SHA256')~lower,changed[3])
call check \verifier~verifyProducerProof(other,encodeProof(bad)),'valid MAC stale incarnation denied by live context'
changed=fields~copy; changed[8]='GLOBAL'
other=.QueueRecordCodec~encode('QFPRODUCER1',changed)
bad=.AuthenticationAssertion~issue(principal,ring,'QUEUE.PRODUCER/1',.CryptoHash~hashString(other,'SHA256')~lower,changed[3])
call check \verifier~verifyProducerProof(other,encodeProof(bad)),'valid MAC changed zone denied by live context'
changed=fields~copy; changed[1]='other-issuer'
other=.QueueRecordCodec~encode('QFPRODUCER1',changed)
bad=.AuthenticationAssertion~issue(principal,ring,'QUEUE.PRODUCER/1',.CryptoHash~hashString(other,'SHA256')~lower,changed[3])
call check \verifier~verifyProducerProof(other,encodeProof(bad)),'unknown issuer denied'
call check \verifier~verifyProducerProof(statement,proof~lower),'noncanonical proof denied'
say 'PASS estate assertion checks='checks
exit 0
encodeProof: procedure
  use strict arg assertion
  return .QueueRecordCodec~encode('QFAUTH1',.array~of(assertion~keyId,assertion~algorithm,assertion~issuedAt,assertion~nonce,assertion~tag))
reject: procedure expose managerB gate checks
  use strict arg payload, opts, expected
  call ok managerB~put('IN.MAIL',payload,opts,'admin'),'negative put'
  c=managerB~claim('IN.MAIL','worker')
  call ok c,'negative claim'
  p=c~value
  v=gate~verifyClaim(p)
  call check \v~ok & v~code==expected,'negative 'expected' got 'v~code
  call ok managerB~ack('IN.MAIL',p~packageId,p~claimToken,'worker'),'fixture cleanup'
  return
ok: procedure expose checks
  use strict arg outcome,label
  call check outcome~ok,label' 'outcome~code' 'outcome~detail
  return
check: procedure expose checks
  use strict arg yes,label
  if \yes then do; say 'FAIL' label; exit 1; end
  checks+=1
  return
::requires 'QueueProducerProofGate.cls'
::requires 'QueueProducerAssertionVerifier.cls'
::requires 'ObjectQueueChannels.cls'
::class FixtureContext
::method init
  expose expected principal allowed broken
  use strict arg expected,principal
  allowed=.true; broken=.false
::method allow
  expose allowed
  use strict arg allowed
::method fail
  expose broken
  use strict arg broken
::method resolveProducerPrincipal
  expose principal broken
  use strict arg issuer,subject,keyId
  if broken then raise syntax 88.900 array('fixture context unavailable')
  if issuer \== 'issuer-A' | subject \== principal~principalId | keyId \== principal~keyId then return .nil
  return principal
::method verifyProducerContext
  expose expected principal allowed broken
  use strict arg statement,assertion,subject
  if broken then raise syntax 88.900 array('fixture context unavailable')
  return allowed & (statement==expected) & (subject==principal)
