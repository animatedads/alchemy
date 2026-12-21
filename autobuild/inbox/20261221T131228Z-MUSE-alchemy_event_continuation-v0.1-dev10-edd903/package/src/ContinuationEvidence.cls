/* Optional SHA-256 publisher adapter. Requires oorexx_crypto_v0.8.7.
   The transport must authenticate the target and deduplicate by event ID.
   It returns a stable mailbox reference, or the empty string on retryable failure.
   Dev10 (Muse): the envelope variable must not be named RESULT. ooRexx
   uppercases names, so result IS RESULT, and a message-send statement such
   as result['schema']='...' assigns its (absent) return value to RESULT,
   dropping the variable. That clobber failed dev9 autobuild at line 19
   with Error 97.1: Object "RESULT" does not understand message "[]=". */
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
  envelope=.directory~new
  envelope['schema']='alchemy.event.evidence/1'
  envelope['watchId']=event~watchId
  envelope['eventId']=event~eventId
  envelope['target']=event~target
  envelope['facts']=event~message
  envelope['occurredAt']=event~occurredAt
  envelope['clock']='ContinuationClock/1'
  envelope['canonicalHex']=c2x(bytes)~lower
  envelope['sha256']=digest
  return transport~publish(envelope)

/* Verify an envelope's digest against its canonical bytes. Fails closed:
   any missing field, malformed hex or digest mismatch returns .false.
   A matching digest detects change; it authenticates no sender. */
::method verify class
  use strict arg envelope
  if envelope==.nil then return .false
  if \envelope~hasIndex('canonicalHex') | \envelope~hasIndex('sha256') then return .false
  canonicalHex=envelope['canonicalHex']
  digest=envelope['sha256']
  if canonicalHex~length//2<>0 | canonicalHex~verify('0123456789abcdef')<>0 then return .false
  if digest~length<>64 | digest~verify('0123456789abcdef')<>0 then return .false
  return .SHA256~new(x2c(canonicalHex))~digest==digest

::requires 'ContinuationCore.cls'
::requires 'crypto.cls'
