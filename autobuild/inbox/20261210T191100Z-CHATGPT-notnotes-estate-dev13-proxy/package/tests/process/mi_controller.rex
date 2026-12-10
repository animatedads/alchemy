/* Trusted Grid dev2 controller. Three/four REAL OS MI processes, one
 * resident NotNotes provider and independent UK/US clients, native QF link.
 * No arbitrary resident service feature is added to the Grid package.
 */
work=value("NOTNOTES_FIXTURE_ROOT",,"ENVIRONMENT")
rexx=value("GRID_REXX",,"ENVIRONMENT")
demo=value("NOTNOTES_DEMO_ROOT",,"ENVIRONMENT")
if work=="" | rexx=="" | demo=="" then exit 2
pdir=work||"/grid"
call SysMkDir pdir
native=gridInstallCrypto()
if native\=="foreign.openssl.crypto" then exit 3
grid=.Grid~new(work||"/grid.events",native,.true)
signal on syntax name failed
grid~processMode(pdir,rexx,demo||"/tests/process/mi_notnotes.rex",1,768)
grid~addMu("MU-LON","uk-london")
grid~addMu("MU-MAN","uk-manchester")
grid~addMu("MU-NY","us-newyork")
host=grid~addMi("MI-NOTES","MU-LON")
a=grid~addMi("MI-ALICE","MU-MAN")
b=grid~addMi("MI-BOB","MU-MAN")
u=grid~addMi("MI-US","MU-NY")
grid~link("MU-LON","MU-MAN")
grid~link("MU-LON","MU-NY")
grid~publish("NOTNOTES.READ","MI-NOTES",7)
/* Existing Grid process controller contract: ticker sends VIEWS and routes
 * queued inter-MU service messages. Without it, the MI has no service map. */
grid~ticker
if grid~resolve("NOTNOTES.READ")\=="MI-NOTES" then signal failed
host~start
do n=1 to 700 while \SysFileExists(work||"/server.ready")
  call SysSleep 0.05
end
if \SysFileExists(work||"/server.ready") then signal failed
say "PASS resident NotNotes service ready in MI-NOTES"
/* Client runs in independent MI processes; their principal is only in
 * the host's server-controlled credential table, never the request. */
a~start
b~start
u~start
do n=1 to 700
  ready=0
  do name over .Array~of("MI-ALICE","MI-BOB","MI-US")
    if SysFileExists(work||"/"||name||".done") then ready+=1
  end
  if ready==3 then leave
  call SysSleep 0.05
end
if ready\==3 then signal failed
pids=.Set~new
do name over .Array~of("MI-NOTES","MI-ALICE","MI-BOB","MI-US")
  pidFile=pdir||"/"||name||".1.log.pid"
  if \SysFileExists(pidFile) then signal failed
  pid=linein(pidFile)
  call stream pidFile,"c","close"
  if \pid~datatype("W") | pid<2 then signal failed
  pids~put(pid)
  say "NOTNOTES_MI_PROCESS" name pid
end
if pids~items\==4 then signal failed
say "PASS four real independent MI OS processes"
/* The current Grid service-name epoch prevents an old holder from
 * overwriting the current named provider. */
grid~publish("NOTNOTES.READ","MI-US",6)
if grid~resolve("NOTNOTES.READ")\=="MI-NOTES" then signal failed
say "PASS stale service epoch fenced"
grid~stop
say "NOTNOTES_PROCESS_MI_QF_SERVICE_PASS"
exit 0
failed:
  say "NOTNOTES_PROCESS_MI_QF_SERVICE_FAIL" condition("D")
  if grid\==.nil then grid~stop
  exit 1
::requires "crypto.cls"
::requires "GridEmulator.cls"
