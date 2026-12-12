/* Trusted test controller for the accepted Grid processMode/MI launcher. */
.SmtpCryptoProfile~install
work=value("SMTP_FIXTURE_ROOT",,"ENVIRONMENT")
demo=value("DEMO_ROOT",,"ENVIRONMENT")
rexx=value("GRID_REXX",,"ENVIRONMENT")
if work=="" | demo=="" | rexx=="" then exit 2
pdir=work||"/grid"; call SysMkDir pdir
grid=.Grid~new(work||"/grid.events","foreign.openssl.crypto",.false)
signal on syntax name failed
grid~processMode(pdir,rexx,demo||"/tests/mi_mail.rex",1,768)
grid~addMu("MU-APP","uk-london"); grid~addMu("MU-MAIL","uk-manchester"); grid~addMu("MU-US","us-newyork")
app=grid~addMi("MI-APP","MU-APP"); smtp=grid~addMi("MI-SMTP","MU-MAIL"); bad=grid~addMi("MI-BOB","MU-US")
grid~link("MU-APP","MU-MAIL"); grid~link("MU-US","MU-MAIL")
grid~publish("SMTP.SUBMIT","MI-SMTP",1)
if grid~resolve("SMTP.SUBMIT")<>"MI-SMTP" then signal failed
smtp~start
do 400 while \SysFileExists(work||"/smtp.ready"); call SysSleep 0.05; end
if \SysFileExists(work||"/smtp.ready") then signal failed
bad~start
do 500 while \SysFileExists(work||"/MI-BOB.done"); call SysSleep 0.05; end
if \SysFileExists(work||"/MI-BOB.done") then signal failed
app~start
do 900 while \SysFileExists(work||"/MI-APP.done") | \SysFileExists(work||"/MI-SMTP.done"); call SysSleep 0.05; end
if \SysFileExists(work||"/MI-APP.done") | \SysFileExists(work||"/MI-SMTP.done") then signal failed
pids=.set~new
do name over .array~of("MI-SMTP","MI-APP","MI-BOB")
  f=pdir||"/"||name||".1.log.pid"; pid=linein(f); call stream f,"c","close"
  if \pid~datatype("W") | pid<=1 then signal failed
  pids~put(pid)
  say "MI_PROCESS" name "PID" pid
end
if pids~items<>3 then signal failed
say "PASS three separate emulator MI processes"
grid~stop
say "SMTP_XTP_MI_CONTROLLER PASS"
exit 0
failed:
say "FAIL emulator process controller" condition("D")
grid~stop
exit 1
::requires "GridEmulator.cls"
::requires "SmtpCryptoProfile.cls"
