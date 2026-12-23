/* Real durable Queue Fabric manager, ACL/claim token and replay. The fixture
 * transport records calls instead of transmitting outside the test. */
tmp=value("SMTP_TEST_TMP",,"ENVIRONMENT")
if tmp="" then exit 2
call SysMkDir tmp||"/spool"
call SysMkDir tmp||"/queue"
cat=.StorageCatalogue~new
store=.StorageFabricSmtpStore~new(tmp||"/spool",cat,"smtp-test","smtp-domain",tmp||"/spool/catalogue.tsv")
delivery=.StorageFabricSmtpDeliveryProvider~new(store,.array~of("example.test"),.FailedWakeup~new)
svc=.SmtpService~new(.nil,.nil,.Permit~new,.Allow~new,.nil,.Signed~new,delivery)
session=.SmtpSession~new("fixture","127.0.0.1","alice@example.test",.true,.true)
env=.SmtpEnvelope~new("<alice@example.test>"); env~addRecipient("<a@outside.test>")
msg=.SmtpMessage~new(env,"From: alice@example.test"||"0d0a0d0a"x||"body"||"0d0a"x)
r=svc~relayOutbound(session,msg)
call check r~ok & r~code="SPOOLED_DURABLE_WAKEUP_PENDING","durable submission acknowledged despite thrown queue wakeup error"
id=r~value
call check store~spoolIds~items=1,"only one committed spool"
queue="SMTP.RELAY.REQUEST"; principal="smtp-worker"
manager=.ObjectQueueManager~new(tmp||"/queue",.nil,principal)
call check manager~createQueue(queue,"PERMANENT",.SmtpQueueContract~SECURITY_DOMAIN,0,principal)~ok,"real durable SMTP queue"
options=.table~new; options["persistent"]=.true
options["securityDomain"]=.SmtpQueueContract~SECURITY_DOMAIN
request=.directory~new; request["schema"]="smtp.relay.request/1"; request["spool_id"]=id
request["principal_id"]="FORGED"; request["object_id"]="FORGED"
call check manager~put(queue,request,options,principal)~ok,"first wakeup"
call check manager~put(queue,request,options,principal)~ok,"duplicate wakeup"
transport=.ControlledTransport~new
fence=.SmtpLocalSpoolFence~new(store~dispatchFenceRoot,"bridge")
other=.SmtpLocalSpoolFence~new(store~dispatchFenceRoot,"bridge")
d=.SmtpOutboundDispatcher~new(svc,store,.StaticSmtpNextHopResolver~new(.SmtpNextHop~new("fixture.test")),transport,.nil,fence)
worker=.SmtpQueueFabricWorker~new(manager,queue,principal,d)
hold=other~acquire
call check hold~ok,"first owner holds actual directory fence"
r=worker~poll
call check r~code="DISPATCH_FENCE_BUSY" & transport~calls=0,"competing claim cannot send while fence held"
call check manager~queue(queue)~readyDepth=2,"busy claim released without removal"
call check hold~value~release,"fence released"
r=worker~poll
call check r~ok & r~value="DELIVERED" & transport~calls=1,"claimed wakeup delivers from authoritative local spool"
r=worker~poll
call check r~ok & r~value="DISPATCH_REPLAY_DELIVERED" & transport~calls=1,"duplicate claim ACK without retransmit"
call check manager~queue(queue)~totalDepth=0,"both queue notifications ACKed"
bad=request~copy; bad["spool_id"]="../../etc/passwd"
call check manager~put(queue,bad,options,principal)~ok,"malformed notification queued"
r=worker~poll
call check r~ok & r~value="INVALID_NOTIFICATION" & transport~calls=1,"invalid queue notification discarded without spool access"
env2=.SmtpEnvelope~new("<alice@example.test>"); env2~addRecipient("<b@outside.test>")
msg2=.SmtpMessage~new(env2,"From: alice@example.test"||"0d0a0d0a"x||"two"||"0d0a"x)
r=svc~relayOutbound(session,msg2); call check r~ok,"second durable spool"
id2=r~value
request["spool_id"]=id2
call check manager~put(queue,request,options,principal)~ok,"second spool wakeup"
transport~mode="DEFER"
now=.DateTime~new
r=worker~poll(now)
call check r~ok & r~value="DEFERRED" & transport~calls=2,"deferred ledger outcome ACKed; durable retry remains"
call check manager~put(queue,request,options,principal)~ok,"duplicate early wakeup"
r=worker~poll(now)
call check r~ok & r~value="NOT_DUE" & transport~calls=2,"early duplicate ACKed without network"
call check manager~put(queue,request,options,principal)~ok,"due wakeup"
transport~mode="DELIVER"
r=worker~poll(now+.TimeSpan~fromSeconds(1801))
call check r~ok & r~value="DELIVERED" & transport~calls=3,"due retry delivered once"
env3=.SmtpEnvelope~new("<alice@example.test>"); env3~addRecipient("<c@outside.test>")
msg3=.SmtpMessage~new(env3,"From: alice@example.test"||"0d0a0d0a"x||"three"||"0d0a"x)
r=svc~relayOutbound(session,msg3); call check r~ok,"third durable spool"
id3=r~value; request["spool_id"]=id3
call check manager~put(queue,request,options,principal)~ok,"third wakeup"
claim=manager~claim(queue,principal); call check claim~ok,"simulate crash after real queue CLAIM"
call check store~transitionRecipient(id3,env3~recipients[1],"DISPATCHING",1)~ok,"persist possible handoff"
call check store~transitionSpool(id3,"DISPATCHING",1)~ok,"persist interrupted owner"
manager2=.ObjectQueueManager~new(tmp||"/queue",.nil,principal)
call check manager2~queue(queue)~readyDepth=1,"persistent INFLIGHT work recovers as READY"
worker2=.SmtpQueueFabricWorker~new(manager2,queue,principal,d)
r=worker2~poll
call check r~ok & r~value="UNCERTAIN" & transport~calls=3,"recovered claim has no duplicate remote transmission"
call check manager2~queue(queue)~totalDepth=0,"uncertain spool reconciled and notification ACKed"
call check store~loadSpool(id3)~value~state="UNCERTAIN","uncertain journal durable"
fence~close; other~close
say "test_queue_worker: PASS"
exit 0
check:
 use strict arg ok,label
 if \ok then do; say "FAIL:" label; exit 1; end
 say "PASS" label
 return
::class FailedWakeup
::method publish
 raise syntax 88.900 array("simulated queue outage")
::class Permit subclass SmtpAccessAuthority
::method authorize
 return .SmtpResult~success
::class Allow subclass SmtpPolicyInspector
::method inspect
 use strict arg direction,session,message,context=.nil
 return .SmtpInspection~new(direction,"allow")
::class Signed subclass SmtpMessageSignatureVerifier
::method inspect
 use strict arg message,expected=""
 return .SmtpResult~success(.SmtpMessageSignatureEvidence~new(.true,.true,expected,"cert","fixture","fixture"))
::class ControlledTransport subclass SmtpRelayTransport
::attribute mode
::attribute calls get
::method init
 expose mode calls
 mode="DELIVER"; calls=0
::method deliver
 expose mode calls
 use strict arg hop,message,recipients
 calls+=1
 /* Verify the spool principal and body actually came from Storage Fabric. */
 if message~envelope~mailFrom<>"<alice@example.test>" then raise syntax 88.900 array("bad envelope")
 attempt=.SmtpRelayAttempt~new(hop~host)
 do recipient over recipients
   if mode="DEFER" then attempt~setRecipient(recipient,"DEFERRED","451","fixture defer")
   else attempt~setRecipient(recipient,"DELIVERED","250","fixture accept")
 end
 return .SmtpResult~success(attempt)
::requires "SmtpQueueFabricWorker.cls"
::requires "SmtpLocalSpoolFence.cls"
::requires "ObjectQueueFabric.cls"
