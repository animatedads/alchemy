/* Example application, in its own logical emulated MI. No socket address,
 * SMTP implementation, server object, signing key or caller principal field.
 * The reference names a pre-signed, pre-registered fixture draft. */
::class GridMailExampleClient public
::attribute done get
::attribute accepted get
::attribute delivered get
::method init
 expose grid context done accepted delivered
 use strict arg grid,context
 done=.false; accepted=.nil; delivered=.nil
::method start unguarded
 expose grid context done accepted delivered
 reply
 request=.directory~new
 request["type"]="SMTP.SUBMIT"; request["schema"]="smtp.submit.demo/1"
 request["requestId"]="demo-001"; request["draftId"]="D1"; request["revision"]="R1"
 request["label"]="ANY"
 if \grid~send(context["mi"],"SMTP.SUBMIT",request) then do; done=.true; return; end
 grid~say(context["mi"],context["zone"],"APP submitted signed draft D1/R1 to SMTP.SUBMIT")
 do 600
   msg=grid~recv(context["mi"])
   if msg<>.nil then do
     if msg["requestId"]=="demo-001" & msg["from"]=="SMTP1" then do
       if msg["type"]=="SMTP.ACCEPTED" then accepted=msg
       if msg["type"]=="SMTP.DELIVERED" then do; delivered=msg; leave; end
     end
   end
   call SysSleep 0.05
 end
 done=.true
