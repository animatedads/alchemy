/* Dev1 emulator mailbox service fixture, not a production remote ingress.
 * Trusted harness binds one emulated producer endpoint and incarnation to
 * an actual SessionDispatcher ingress. No payload principal accepted.
 * Server lives in the driver thread; the application runs in a separate
 * ooRexx thread. The named mailbox link is the published Grid's XTP model. */
::class GridMailDemoHost public
::attribute spoolId get
::attribute outcome get
::attribute replay get
::attribute refused get
::method init
 expose grid context producer incarnation ingress manager worker store queue principal spoolId outcome replay refused
 use strict arg grid,context,producer,incarnation,ingress,manager,worker,store,queue,principal
 spoolId=""; outcome=""; replay=""; refused=0
::method poll
 expose grid context producer incarnation ingress manager worker store queue principal spoolId outcome replay refused
 msg=grid~recv(context["mi"])
 if msg==.nil then return .false
 /* Grid dev1 stamps from, but is not a cryptographic producer proof. */
 if msg["from"]<>producer | grid~incarnation(producer)<>incarnation | msg["label"]<>"ANY" | msg["schema"]<>"smtp.submit.demo/1" | msg["type"]<>"SMTP.SUBMIT" | msg~hasIndex("principal") then do
   refused+=1
   grid~say(context["mi"],context["zone"],"SUBMISSION_REFUSED unbound emulated origin")
   return .true
 end
 if spoolId<>"" then raise syntax 88.900 array("Demo accepts one request only; remote idempotency not implemented")
 detail=.table~new; detail["draftId"]=msg["draftId"]; detail["revision"]=msg["revision"]
 admission=ingress~invoke("SEND",detail)
 if \admission~ok then raise syntax 88.900 array("Protected submission refused" admission~code)
 if \admission~value["ok"] then raise syntax 88.900 array("Mail admission refused" admission~value["code"])
 spoolId=admission~value["spoolId"]
 if \store~loadSpool(spoolId)~ok then raise syntax 88.900 array("Spool not durable")
 grid~say(context["mi"],context["zone"],"SMTP durable admission" spoolId)
 self~replyTo(producer,msg["requestId"],"SMTP.ACCEPTED",admission~value["code"])
 /* Genuine permanent Queue Fabric, and the accepted SMTP claim/ACK worker.
    Deliberately enqueue a second wakeup, not a duplicate SEND. */
 options=.table~new; options["persistent"]=.true; options["securityDomain"]=.SmtpQueueContract~SECURITY_DOMAIN
 req=.directory~new; req["schema"]="smtp.relay.request/1"; req["spool_id"]=spoolId
 do 2
   put=manager~put(queue,req~copy,options,principal)
   if \put~ok then raise syntax 88.900 array("Queue notification failed" put~code)
 end
 r=worker~poll
 if \r~ok then raise syntax 88.900 array("Queue worker failed" r~code)
 outcome=r~value
 if outcome<>"DELIVERED" then raise syntax 88.900 array("External SMTP outcome" outcome)
 r=worker~poll
 if \r~ok then raise syntax 88.900 array("Queue replay failed" r~code)
 replay=r~value
 if replay<>"DISPATCH_REPLAY_DELIVERED" then raise syntax 88.900 array("Unexpected duplicate wakeup result" replay)
 if manager~queue(queue)~totalDepth<>0 then raise syntax 88.900 array("Queue disposition incomplete")
 grid~say(context["mi"],context["zone"],"SMTP DELIVERED" spoolId "duplicate wakeup" replay)
 self~replyTo(producer,msg["requestId"],"SMTP.DELIVERED",outcome)
 return .true
::method replyTo private
 expose grid context spoolId
 use strict arg destination,requestId,kind,code
 msg=.directory~new
 msg["type"]=kind; msg["label"]="ANY"; msg["requestId"]=requestId
 msg["spoolId"]=spoolId; msg["code"]=code
 if \grid~send(context["mi"],destination,msg) then raise syntax 88.900 array("Demo result route unavailable")
::requires "SmtpQueueFabricWorker.cls"
