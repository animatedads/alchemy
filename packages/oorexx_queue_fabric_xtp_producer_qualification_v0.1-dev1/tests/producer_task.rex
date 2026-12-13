/* Architecture: Tom Dyer. Qualification: ChatGPT.
 * Adapted from Claude's dev22 xtpqf_task.rex; synthetic local fixture only.
 * Real native XTP/UDP carrier, real Queue Fabric journal, real authentication
 * assertions. The commissioned context is deliberately synthetic. */
parse arg me other key run .
checks=0
bridge=value('QF_CRYPTO_FOREIGN_BRIDGE',,'ENVIRONMENT')
if bridge=='' then exit 2
installed=.CryptoForeignRuntimeInstaller~install(bridge)
digest=.CryptoHash~hashString('abc','SHA256')
e=installed['broker']~lastEvidence
call check digest~lower=='ba7816bf8f01cfea414140de5dae2223b00361a396177a9cb410ff61f20015ad','SHA256'
call check e~outcomeCode=='COMPLETED' & e~providerId=='foreign.openssl.crypto','native crypto'
call value 'XTP_ROUTE_FILE',run'/routes.tsv','ENVIRONMENT'
/* Distinct, public test-only attribution key, never the carrier key. */
ring=.CryptoMacKeyRing~new
ignore=ring~addKey('fixture-only','000102030405060708090a0b0c0d0e0f')
principal=.AccessPrincipal~new('PRODUCER.'me,'fixture-only')~seal
expectedPrincipal=.AccessPrincipal~new('PRODUCER.'other,'fixture-only')~seal
expected=.table~new
count=5
do i=1 to count
  statement=makeStatement(other,me,i)
  expected[statement]=.true
end
context=.FixtureContext~new(expectedPrincipal,expected)
verifier=.QueueProducerAssertionVerifier~new(.AuthenticationVerifier~new(ring),context)
gate=.QueueProducerProofGate~new(verifier,'SMTP.SUBMIT','INBOX','GRID','worker')
codec=.QueueGraphPayloadCodec~new
mgr=.ObjectQueueManager~new(run'/'me'.in',codec,'admin')
call ok mgr~createQueue('INBOX','PERMANENT','GRID',1000,'admin'),'inbox'
call ok mgr~grant('INBOX','grid-peer',.QueueAccess~PUT,'admin'),'ingress ACL'
call ok mgr~grant('INBOX','worker',.QueueAccess~GET,'admin'),'worker ACL'
fab=.QueueChannelFabric~new('GRID.'me,mgr,.QueueInProcessTransport~new,'admin')
call ok fab~defineReceiverChannel('IN.'other,'GRID.'other,'grid-peer','TEMPORARY','admin'),'receiver'
call ok fab~startReceiverChannel('IN.'other,'admin'),'receiver start'
lis=.QueueXtpListener~new('GRID.'me,'127.0.0.1',0,fab)
ignore=lis~trustPeer('GRID.'other,'grid-peer','k1',key,.array~of('127.0.0.1'))
call check lis~start,'XTP listener'
call lineout run'/'me'.port',lis~port; call lineout run'/'me'.port'
srv=.FixtureServer~new(lis); srv~go
do 400 until SysFileExists(run'/'other'.port'); call SysSleep 0.05; end
call check SysFileExists(run'/'other'.port'),'peer route present'
op=linein(run'/'other'.port'); call lineout run'/'other'.port'
smgr=.ObjectQueueManager~new(run'/'me'.out',codec,'admin')
call ok smgr~createQueue('XMIT','PERMANENT','GRID',64,'admin'),'xmit'
tr=.QueueXTPClientTransport~new('queue.transport','admin',.nil,.nil,'none')
ignore=tr~registerEndpoint('GRID.'other,.QueueXtpListener~routeName('GRID.'other,op),run'/routes.tsv','grid-peer','k1',key,3000,3)
sf=.QueueChannelFabric~new('GRID.'me,smgr,tr,'admin')
call ok sf~defineSenderChannel('LINK','XMIT','GRID.'other,'IN.'me,'admin','grid-peer',3,'TEMPORARY','admin'),'sender'
call ok sf~startSenderChannel('LINK','admin'),'sender start'
call ok sf~defineRemoteQueue('REMOTE','INBOX','GRID.'other,'XMIT','LINK','GRID','TEMPORARY','admin','admin'),'alias'
call ok sf~grantRemotePut('REMOTE','producer','admin'),'remote ACL'
do i=1 to count
  statement=makeStatement(me,other,i)
  identity=.CryptoHash~hashString(statement,'SHA256')~lower
  assertion=.AuthenticationAssertion~issue(principal,ring,'QUEUE.PRODUCER/1',identity,'auth-'me'-'i)
  proof=.QueueRecordCodec~encode('QFAUTH1',.array~of(assertion~keyId,assertion~algorithm,assertion~issuedAt,assertion~nonce,assertion~tag))
  body=makeBody(me,i)
  if i=count then body=body||'changed'
  wire=.QueueRecordCodec~encode('QFPROOF1',.array~of(statement,proof,body))
  o=.table~new; o['securityDomain']='GRID'; o['persistent']=.true
  o['correlationId']='req-'me'-'i; o['replyTo']='SVC.REPLY.'me
  h=.table~new; h['principal']='MALLORY'; h['verified']=.true; o['headers']=h
  call ok sf~put('REMOTE',wire,o,'producer'),'persistent put' i
  call ok sf~pump('LINK',1,'admin'),'native XTP pump' i
end
call check smgr~depth('XMIT','admin')~value['ready']=0,'sender retired after matching receipts'
do 400 until mgr~depth('INBOX','admin')~value['ready']=count; call SysSleep 0.05; end
call check mgr~depth('INBOX','admin')~value['ready']=count,'all receiver deliveries'
/* All senders have observed their receipts before either listener stops. */
call lineout run'/'me'.sent','done'; call lineout run'/'me'.sent'
do 400 until SysFileExists(run'/'other'.sent'); call SysSleep 0.05; end
call check SysFileExists(run'/'other'.sent'),'peer receipts observed'
srv~stop; srv~awaitStopped
ignore=lis~stop
call check mgr~transferReceiptCount=count,'durable receiver receipts'
c=mgr~claim('INBOX','worker'); call ok c,'claim before restart'
v=gate~verifyClaim(c~value); call ok v,'producer before restart'
firstKey=v~value['idempotencyKey']
/* Discard receiver-side objects and reopen journal with real persistent work. */
srv=.nil; lis=.nil; fab=.nil; c=.nil; mgr=.nil
mgr=.ObjectQueueManager~new(run'/'me'.in',.QueueGraphPayloadCodec~new,'admin')
call check mgr~transferReceiptCount=count,'receipts recovered'
do i=1 to count
  c=mgr~claim('INBOX','worker'); call ok c,'recovered claim' i
  p=c~value
  call check p~correlationId=='req-'other'-'i,'ordered recovered request'
  v=gate~verifyClaim(p)
  if i=count then call check v~code=='PRODUCER_DIGEST_MISMATCH','carrier accepted; modified producer body refused'
  else do
    call ok v,'recovered producer attribution'
    call check v~detail=='PRODUCER_ATTRIBUTION_ONLY','no release authority'
    call check v~value['principal']=='PRODUCER.'other,'forged header ignored'
    call check v~value['body']==makeBody(other,i),'exact recovered body'
    if i=1 then call check v~value['idempotencyKey']==firstKey,'stable recovered identity'
  end
  /* Test cleanup only, not mail admission or release. */
  call ok mgr~ack('INBOX',p~packageId,p~claimToken,'worker'),'retire fixture' i
end
call check mgr~depth('INBOX','admin')~value['ready']=0,'fixture drained'
say 'PASS XTP producer proof' me 'checks='checks
exit 0
makeBody: procedure
  use strict arg producer,i
  return 'draft-'producer'-'i||'00'x
makeStatement: procedure
  use strict arg producer,destination,i
  hash=.CryptoHash~hashString(makeBody(producer,i),'SHA256')~lower
  return .QueueRecordCodec~encode('QFPRODUCER1',.array~of('fixture-issuer','PRODUCER.'producer,'auth-'producer'-'i,'MI-'producer,'1','MU-'producer,'1','UK-RESIDENT','SMTP.SUBMIT','INBOX','GRID','req-'producer'-'i,'SVC.REPLY.'producer,'1',hash,'fixture-route-'destination))
ok: procedure expose checks
  use strict arg outcome,label
  call check outcome~ok,label' 'outcome~code' 'outcome~detail
  return
check: procedure expose checks
  use strict arg yes,label
  if \yes then do; say 'FAIL' label; exit 1; end
  checks+=1
  return
::requires 'QueueXtpListener.cls'
::requires 'QueueProducerProofGate.cls'
::requires 'QueueProducerAssertionVerifier.cls'
::requires 'CryptoForeignRuntimeProvider.cls'
::class FixtureContext
::method init
  expose principal expected
  use strict arg principal,expected
::method resolveProducerPrincipal
  expose principal
  use strict arg issuer,subject,keyId
  if issuer \== 'fixture-issuer' | subject \== principal~principalId | keyId \== principal~keyId then return .nil
  return principal
::method verifyProducerContext
  expose expected principal
  use strict arg statement,assertion,subject
  return expected~hasIndex(statement) & (subject==principal)
::class FixtureServer
::method init
  expose lis on done
  use strict arg lis
  on=.true; done=.false
::method go
  expose lis on done
  reply
  do while on; ignore=lis~serveOne; end
  done=.true
::method stop unguarded
  expose on
  on=.false
::method awaitStopped
  expose done
  guard on when done
