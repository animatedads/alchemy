/* Trusted local worker composition. Queue Fabric owns durable claim and
 * disposition. A notification is not release authority and not a message.
 * Queue retry cadence is owned by the host; one call handles one claim.
 * The relay dispatcher must hold the local spool fence. */
::class SmtpQueueFabricWorker public
::method init
  expose manager queueName principal dispatcher
  use strict arg manager,queueName,principal,dispatcher
  if manager==.nil | principal="" | dispatcher==.nil then raise syntax 88.900 array("Trusted queue/dispatcher required")
  if \dispatcher~fenced then raise syntax 88.900 array("Fenced SMTP dispatcher required")
  queue=manager~queue(queueName)
  if queue==.nil then raise syntax 88.900 array("SMTP request queue absent")
  if queue~securityDomain<>.SmtpQueueContract~SECURITY_DOMAIN | queue~lifecycle<>"PERMANENT" then
    raise syntax 88.900 array("Durable SMTP-domain queue required")
  if manager~durableStore==.nil then raise syntax 88.900 array("Durable queue manager required")
::method poll
  expose manager queueName principal dispatcher
  use strict arg now=(.DateTime~new)
  package=.nil
  signal on any name failed
  claim=manager~claim(queueName,principal)
  if \claim~ok then return .SmtpResult~failure(claim~code)
  package=claim~value
  id=package~packageId
  token=package~claimToken
  /* No object ID, principal ID, message, retry time or permission is
     accepted from notification data (even legacy v1 publishers). */
  request=package~payload
  if \package~persistent | package~securityDomain<>.SmtpQueueContract~SECURITY_DOMAIN then
    return self~ack(id,token,"INVALID_NOTIFICATION")
  if request~class<>.Directory then return self~ack(id,token,"INVALID_NOTIFICATION")
  if request["schema"]==.nil then return self~ack(id,token,"INVALID_NOTIFICATION")
  if request["schema"]~class<>.String then return self~ack(id,token,"INVALID_NOTIFICATION")
  if request["schema"]<>"smtp.relay.request/1" then return self~ack(id,token,"INVALID_NOTIFICATION")
  spoolId=request["spool_id"]
  if spoolId==.nil then return self~ack(id,token,"INVALID_NOTIFICATION")
  if spoolId~class<>.String then return self~ack(id,token,"INVALID_NOTIFICATION")
  if spoolId="" | spoolId~length>256 then return self~ack(id,token,"INVALID_NOTIFICATION")
  if verify(spoolId,"ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789:_-.")<>0 then return self~ack(id,token,"INVALID_NOTIFICATION")
  outcome=dispatcher~dispatch(spoolId,.true,now)
  /* Ledger retains all due/held/uncertain and terminal states; ACK only
     when no further work is required from this notification. Missing
     references are invalid (publisher commits spool first); record no
     customer payloads in the status. */
  code=outcome~code
  completed="DELIVERED DISPATCH_REPLAY_DELIVERED DEFERRED FAILED HELD UNCERTAIN NOT_DUE DISPATCH_RELEASE_DENIED SPOOL_NOT_FOUND"
  if wordpos(code,completed)>0 then return self~ack(id,token,code)
  /* Busy or infrastructure failures do not count as application backout.
     Leave scheduling/backoff to the host, not a tight local retry loop. */
  accepted=manager~release(queueName,id,token,principal,"smtp durable disposition pending")
  if \accepted~ok then return .SmtpResult~failure("QUEUE_RELEASE_FAILED",accepted~code)
  return .SmtpResult~failure(code)
failed:
  if package<>.nil then do
    /* Claim must survive if disposition is uncertain. Release only the
       exact token; a failed release leaves recovery to Queue Fabric. */
    ignore=self~safeRelease(package)
  end
  return .SmtpResult~failure("QUEUE_WORKER_INTERRUPTED")
::method ack private
  expose manager queueName principal
  use strict arg id,token,code
  r=manager~ack(queueName,id,token,principal)
  if \r~ok then return .SmtpResult~failure("QUEUE_ACK_FAILED",r~code)
  return .SmtpResult~success(code,"QUEUE_ACKED")
::method safeRelease private
  expose manager queueName principal
  use strict arg package
  signal on any name failed
  r=manager~release(queueName,package~packageId,package~claimToken,principal,"smtp worker interrupted")
  return r~ok
failed:
  return .false

::requires "SmtpOutboundDispatcher.cls"
::requires "SmtpQueueRexxDispatch.cls"
