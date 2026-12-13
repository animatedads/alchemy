/* Architecture: Tom Dyer. Implementation: ChatGPT.
 * Reuse the estate AuthenticationVerifier; never mint identity or authorize mail.
 * Host-owned context supplies commissioned principals and current route evidence. */
::class QueueProducerAssertionVerifier public
::method init
  expose authentication context
  use strict arg authentication, context
  if \authentication~isA(.AuthenticationVerifier) then raise syntax 88.900 array('Estate AuthenticationVerifier required')
  if context == .nil then raise syntax 88.900 array('Producer context authority required')
  if \context~hasMethod('RESOLVEPRODUCERPRINCIPAL') | \context~hasMethod('VERIFYPRODUCERCONTEXT') then raise syntax 88.900 array('Producer context contract required')
::method verifyProducerProof
  expose authentication context
  use strict arg statement, proof
  if \statement~isA(.String) | \proof~isA(.String) then return .false
  if statement~length > 32768 | proof~length > 32768 then return .false
  row = .QueueRecordCodec~decode(statement)
  if row == .nil then return .false
  if row~items \= 17 | row[1] \== 'QFPRODUCER1' then return .false
  fields = .array~new
  do i=2 to row~items
    if row[i] == '' | row[i]~length > 4096 then return .false
    fields~append(row[i])
  end
  if .QueueRecordCodec~encode('QFPRODUCER1',fields) \== statement then return .false
  p = .QueueRecordCodec~decode(proof)
  if p == .nil then return .false
  if p~items \= 6 | p[1] \== 'QFAUTH1' then return .false
  parts = .array~new
  do i=2 to p~items
    if p[i] == '' | p[i]~length > 4096 then return .false
    parts~append(p[i])
  end
  if .QueueRecordCodec~encode('QFAUTH1',parts) \== proof then return .false
  /* The assertion nonce is the statement's authenticated assertion ID. */
  if p[5] \== row[4] then return .false
  principal = context~resolveProducerPrincipal(row[2],row[3],p[2])
  if principal == .nil then return .false
  if \principal~isA(.AccessPrincipal) then return .false
  if \principal~sealed then return .false
  if principal~principalId \== row[3] | principal~keyId \== p[2] | principal~algorithm \== p[3] then return .false
  identity = .CryptoHash~hashString(statement,'SHA256')~lower
  assertion = .AuthenticationAssertion~new(row[3],p[2],p[3],'QUEUE.PRODUCER/1',identity,p[4],p[5],p[6])
  checked = authentication~verify(assertion,principal,'QUEUE.PRODUCER/1',identity)
  if \checked~ok then return .false
  /* Required live check: freshness/revocation, issuer, MI/MU incarnations,
     destination, label and route evidence. The MAC alone is not permission. */
  return context~verifyProducerContext(statement,assertion,principal) == .true
::requires 'AccessPermissions.cls'
::requires 'ObjectQueueFabric.cls'
::requires 'crypto.cls'
