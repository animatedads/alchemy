/* Existing dev2 MI process supervisor, deterministic actual journal
 * boundaries, SIGKILL and independently checked PID death.
 * Process loss only, storage intentionally survives. */
.SmtpCryptoProfile~install
work=value("SMTP_FIXTURE_ROOT",,"ENVIRONMENT")
demo=value("DEMO_ROOT",,"ENVIRONMENT")
rexx=value("GRID_REXX",,"ENVIRONMENT")
phase=value("SMTP_CRASH_PHASE",,"ENVIRONMENT")
if work=="" | demo=="" | rexx=="" then exit 2
pdir=work||"/grid"; call SysMkDir pdir
grid=.Grid~new(work||"/grid.events","foreign.openssl.crypto",.false)
signal on syntax name failed
grid~processMode(pdir,rexx,demo||"/tests/mi_crash.rex",1,768)
grid~addMu("MU-APP","uk-london"); grid~addMu("MU-MAIL","uk-manchester")
app=grid~addMi("MI-APP","MU-APP"); smtp=grid~addMi("MI-SMTP","MU-MAIL")
grid~link("MU-APP","MU-MAIL"); grid~publish("SMTP.SUBMIT","MI-SMTP",1)
smtp~start
call awaitFile work||"/smtp.ready",20
app~start
call awaitFile work||"/MI-APP.done",25
call awaitFile work||"/crash.barrier",25
appPid=pidOf(pdir||"/MI-APP.1.log.pid")
oldPid=pidOf(pdir||"/MI-SMTP.1.log.pid")
call must appPid<>oldPid & \dead(appPid) & \dead(oldPid),"two live independent MI processes at exact fault barrier"
appSpool=linein(work||"/app.receipt"); call stream work||"/app.receipt","c","close"
barrier=linein(work||"/crash.barrier"); call stream work||"/crash.barrier","c","close"
call must barrier==(phase appSpool),"fault is after real acknowledged admission"
if phase=="PENDING" then call must \SysFileExists(work||"/capture.eml.receipts"),"no peer acceptance before kill"
else call must receiptCount(work||"/capture.eml.receipts")==1,"independent peer accepted exactly once before kill"
call must grid~command("scenario","KILL MI-SMTP")=="OK KILL MI-SMTP","emulator SIGKILL at" phase
do 100 while \dead(oldPid); call SysSleep 0.05; end
call must dead(oldPid) & \dead(appPid),"original SMTP PID dead, original application alive"
call must grid~command("scenario","REVIVE MI-SMTP")=="OK REVIVE MI-SMTP incarnation 2","new emulator incarnation"
call must grid~incarnation("MI-SMTP")==2,"new incarnation distinct from old"
grid~publish("SMTP.SUBMIT","MI-SMTP",2)
call awaitFile work||"/MI-SMTP.done",30
newPid=pidOf(pdir||"/MI-SMTP.2.log.pid")
call must newPid<>oldPid & newPid<>appPid & \dead(newPid) & \dead(appPid) & dead(oldPid),"recovery process new, application PID unchanged"
call must receiptCount(work||"/capture.eml.receipts")==1,"independent peer acceptance count exactly one after recovery"
say "SMTP_CRASH_PIDS" phase "app" appPid "old" oldPid "new" newPid
grid~stop
say "SMTP_MI_CRASH_CONTROLLER PASS" phase
exit 0
failed:
say "FAIL crash supervisor" phase condition("D")
grid~stop
exit 1
must: procedure
 use strict arg ok,label
 if \ok then raise syntax 88.900 array(label)
 say "PASS" label
 return
awaitFile: procedure
 use strict arg path,seconds
 do seconds*20
   if SysFileExists(path) then return
   call SysSleep 0.05
 end
 raise syntax 88.900 array("Timeout waiting for" path)
pidOf: procedure
 use strict arg path
 p=linein(path); call stream path,"c","close"
 if \p~datatype("W") | p<2 then raise syntax 88.900 array("Invalid owned PID")
 return p
receiptCount: procedure
 use strict arg path
 if \SysFileExists(path) then return 0
 n=0
 do while lines(path)>0
   if linein(path)<>"ACCEPTED" then raise syntax 88.900 array("Invalid independent receipt")
   n+=1
 end
 call stream path,"c","close"
 return n
dead: procedure
  use strict arg pid
  if \datatype(pid,'W') | pid<2 then raise syntax 88.900 array('invalid test PID')
  f='/proc/'||pid||'/stat'
  if \SysFileExists(f) then return .true
  signal on syntax name gone
  s=linein(f); call stream f,'c','close'
  state=word(substr(s,lastpos(')',s)+1),1)
  return state=='Z' | state=='X'
gone:
  return \SysFileExists(f)

::requires "GridEmulator.cls"
::requires "SmtpCryptoProfile.cls"
