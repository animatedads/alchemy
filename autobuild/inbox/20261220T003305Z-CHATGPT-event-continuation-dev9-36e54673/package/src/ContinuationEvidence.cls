/* Optional SHA-256 publisher adapter. Requires oorexx_crypto_v0.8.7.
   The transport must authenticate the target and deduplicate by event ID.
   It returns a stable mailbox reference, or the empty string on retryable failure. */
::class ContinuationEvidencePublisher public
::method init
  expose transport
  use strict arg transport
  if transport==.nil then raise syntax 93.900 array('A trusted result transport is required')

::method publish
  expose transport
  use strict arg event
  bytes=event~evidenceBytes
  digest=.SHA256~new(bytes)~digest
  if digest~length<>64 | digest~verify('0123456789abcdef')<>0 then -
    raise syntax 93.900 array('Invalid SHA-256 digest')
  result=.directory~new
  result['schema']='alchemy.event.evidence/1'
  result['watchId']=event~watchId
  result['eventId']=event~eventId
  result['target']=event~target
  result['facts']=event~message
  result['occurredAt']=event~occurredAt
  result['clock']='ContinuationClock/1'
  result['canonicalHex']=c2x(bytes)~lower
  result['sha256']=digest
  return transport~publish(result)

::requires 'ContinuationCore.cls'
::requires 'crypto.cls'
