/* Test-only observer barrier. The real store and dispatcher own every
 * mutation. No synthesized spool states or altered delivery outcomes.
 * Architecture Tom Dyer; coding ChatGPT. */
::class SmtpCrashStore subclass StorageFabricSmtpStore public
::method init
 expose phase incarnation
 use strict arg root,cat,provider,domain,path,zone,phase,incarnation
 self~init:super(root,cat,provider,domain,path,zone)
::method transitionRecipient
 expose phase incarnation
 use strict arg spoolId,recipient,state,attempts,code="",detail="",next=""
 /* The dispatcher reached DELIVERED only after receiving a definitive
    remote 2xx; the real recipient journal is still DISPATCHING here. */
 if incarnation=1 & phase=="REMOTE_ACCEPTED" & state=="DELIVERED" then do
   if code~left(1)<>"2" then raise syntax 88.900 array("Missing peer final 2xx")
   .SmtpCrashBarrier~pause(phase,spoolId)
 end
 return self~transitionRecipient:super(spoolId,recipient,state,attempts,code,detail,next)
::method transitionSpool
 expose phase incarnation
 use strict arg spoolId,state,attempts,code="",detail="",next=""
 recorded=self~transitionSpool:super(spoolId,state,attempts,code,detail,next)
 /* The local aggregate and recipient journals are durable. Worker ACK
    cannot happen until this actual transition returns. */
 if incarnation=1 & phase=="LOCAL_COMMIT" & state=="DELIVERED" & recorded~ok then .SmtpCrashBarrier~pause(phase,spoolId)
 return recorded
::class SmtpCrashBarrier public
::method pause class
 use strict arg phase,spoolId
 work=value("SMTP_FIXTURE_ROOT",,"ENVIRONMENT")
 if work=="" then raise syntax 88.900 array("No fixture root")
 f=work||"/crash.barrier"
 call lineout f||".tmp",phase spoolId
 call lineout f||".tmp"
 call SysFileMove f||".tmp",f
 if result<>0 then raise syntax 88.900 array("Barrier not published")
 say "ACTUAL_SMTP_CRASH_BARRIER" phase spoolId
 do forever
   call SysSleep 60
 end
::requires "SmtpDurableDelivery.cls"
