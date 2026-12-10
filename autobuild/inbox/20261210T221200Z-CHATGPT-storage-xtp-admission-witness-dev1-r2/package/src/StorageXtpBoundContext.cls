/* Trusted host composition, architecture Tom Dyer, coding ChatGPT.
 * Wrap only a session returned by the native listener. Never hand this
 * object, the policy, or the native session to an untrusted job.
 * StorageNamedInboundGuard still owns service/peer/secured ingress checks.
 */
::requires 'StorageXtpPeerPolicy.cls'
::requires 'XtpSession.cls'
::class StorageXtpBoundContext public
::method init
  expose session policy
  use strict arg session,policy
  if \session~isA(.XtpSession) | \policy~isA(.StorageXtpPeerPolicy) then raise syntax 88.900 array('XTP_STORAGE_NATIVE_CONTEXT_REQUIRED')
::method serviceName
  expose policy
  return policy~service
::method authenticatedPeerId
  expose session policy
  numeric digits 30
  signal on syntax name denied
  evidence=session~evidence
  /* DateTime ticks are seconds. Include the fractional second, while
   * libxtp evidence and lease boundaries are Unix milliseconds. */
  now=.DateTime~new
  peer=policy~peerFor(evidence,'acceptor',now~ticks*1000+now~microseconds%1000)
  if peer==.nil then return ''
  return peer
denied:
  return ''
::method serviceAdmitted
  return self~authenticatedPeerId\==''
