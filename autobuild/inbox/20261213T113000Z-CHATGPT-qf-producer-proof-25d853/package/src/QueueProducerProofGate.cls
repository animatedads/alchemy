/* Architecture: Tom Dyer. Implementation: ChatGPT.
 * Consumer-side evidence boundary; never an issuer or an EMAIL_SEND authority.
 * The host injects its estate producer-attestation verifier, not a caller object.
 * Wire format uses the existing QueueRecordCodec and opaque persistent strings.
 */
::class QueueProducerProofGate public
::method init
  expose verifier audience queueName domain consumer maxPayloadBytes
  use strict arg verifier, audience, queueName, domain, consumer, maxPayloadBytes=1048576
  if verifier == .nil then raise syntax 88.900 array('Producer verifier required')
  if \verifier~hasMethod('VERIFYPRODUCERPROOF') then raise syntax 88.900 array('Producer verifier contract required')
  do value over .array~of(audience,queueName,domain,consumer)
    if \value~isA(.String) then raise syntax 88.900 array('Fixed host scope required')
    if value == '' | value~length > 4096 then raise syntax 88.900 array('Invalid host scope')
  end
  if \datatype(maxPayloadBytes,'W') | maxPayloadBytes < 1 | maxPayloadBytes > 8388608 then raise syntax 88.900 array('Invalid proof payload bound')
::method verifyClaim
  expose verifier audience queueName domain consumer maxPayloadBytes
  use strict arg package
  signal on syntax name denied
  if \package~isA(.QueueWorkPackage) then return .QueueOperationResult~failure('PRODUCER_CLAIM_REQUIRED')
  if package~state \== .QueuePackageState~INFLIGHT | package~claimedBy \== consumer | package~claimToken == '' then return .QueueOperationResult~failure('PRODUCER_CLAIM_REQUIRED')
  if package~persistent \== .true | package~currentQueue \== queueName | package~securityDomain \== domain then return .QueueOperationResult~failure('PRODUCER_SCOPE_MISMATCH')
  wire = package~payload
  if \wire~isA(.String) then return .QueueOperationResult~failure('PRODUCER_PROOF_REQUIRED')
  if wire~length > (maxPayloadBytes+65536)*2+100 then return .QueueOperationResult~failure('PRODUCER_PROOF_SIZE')
  envelope = .QueueRecordCodec~decode(wire)
  if envelope == .nil then return .QueueOperationResult~failure('PRODUCER_PROOF_INVALID')
  if envelope~items \= 4 | envelope[1] \== 'QFPROOF1' then return .QueueOperationResult~failure('PRODUCER_PROOF_REQUIRED')
  statement = envelope[2]; proof = envelope[3]; body = envelope[4]
  if statement~length > 32768 | proof~length > 32768 | proof == '' | body~length > maxPayloadBytes then return .QueueOperationResult~failure('PRODUCER_PROOF_SIZE')
  if .QueueRecordCodec~encode('QFPROOF1',.array~of(statement,proof,body)) \== wire then return .QueueOperationResult~failure('PRODUCER_PROOF_NONCANONICAL')
  row = .QueueRecordCodec~decode(statement)
  if row == .nil then return .QueueOperationResult~failure('PRODUCER_PROOF_INVALID')
  if row~items \= 17 | row[1] \== 'QFPRODUCER1' then return .QueueOperationResult~failure('PRODUCER_PROOF_INVALID')
  fields = .array~new
  do i=2 to row~items
    if row[i] == '' | row[i]~length > 4096 then return .QueueOperationResult~failure('PRODUCER_PROOF_INVALID')
    fields~append(row[i])
  end
  if .QueueRecordCodec~encode('QFPRODUCER1',fields) \== statement then return .QueueOperationResult~failure('PRODUCER_PROOF_NONCANONICAL')
  /* Fixed audience and actual queue metadata must match the signed statement. */
  if row[10] \== audience | row[11] \== queueName | row[12] \== domain | row[13] \== package~correlationId | row[14] \== package~replyTo then return .QueueOperationResult~failure('PRODUCER_SCOPE_MISMATCH')
  if row[16]~length \= 64 | verify(row[16],'0123456789abcdef') \= 0 then return .QueueOperationResult~failure('PRODUCER_DIGEST_INVALID')
  if .CryptoHash~hashString(body,'SHA256')~lower \== row[16] then return .QueueOperationResult~failure('PRODUCER_DIGEST_MISMATCH')
  /* This verifier must authenticate the issuer, assertion subject, source MI/MU
   * incarnations, zone, route evidence, validity and audience from trusted
   * estate state. It must not merely parse or trust the supplied fields. */
  if verifier~verifyProducerProof(statement,proof) \== .true then return .QueueOperationResult~failure('PRODUCER_PROOF_DENIED')
  evidence = .directory~new
  names = .array~of('issuer','principal','assertionId','sourceMI','sourceMIIncarnation','sourceMU','sourceMUIncarnation','zone','audience','queue','securityDomain','requestId','replyRoute','draftRevision','payloadDigest','routeEvidence')
  do i=1 to names~items
    evidence[names[i]] = row[i+1]
  end
  evidence['body'] = body
  evidence['requestKey'] = .QueueRecordCodec~encode('QFREQUEST1',.array~of(row[3],row[13]))
  evidence['idempotencyKey'] = .QueueRecordCodec~encode('QFIDEMPOTENCY1',.array~of(row[3],row[13],row[15],row[16]))
  return .QueueOperationResult~success(evidence,'PRODUCER_ATTRIBUTION_ONLY')
denied:
  return .QueueOperationResult~failure('PRODUCER_VERIFIER_UNAVAILABLE')
::requires 'ObjectQueueFabric.cls'
::requires 'crypto.cls'
