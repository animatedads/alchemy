/* Architecture Tom Dyer; IMAPS resident-service test controller ChatGPT.
   Trusted host only: uses accepted Grid launch/kill/routing, not a new emulator.
   No quorum; explicit test promotion is deliberately not an RTO2 assertion. */
numeric digits 20
work=value("IMAP_GRID_WORK",,"ENVIRONMENT")
scripts=value("IMAP_GRID_SCRIPTS",,"ENVIRONMENT")
exe=value("GRID_REXX",,"ENVIRONMENT")
if work=="" | scripts=="" | exe=="" then exit 2
if gridInstallCrypto()<>"foreign.openssl.crypto" then exit 2
ignore=gridSerializeResolver()
pdir=work||"/grid"; call SysMkDir pdir
grid=.Grid~new(work||"/grid.events","foreign.openssl.crypto",.false)
signal on any name failed
grid~processMode(pdir,exe,scripts||"/mi_service.rex",1,768)
grid~addMu("MU-LON","uk-london"); grid~addMu("MU-EDI","uk-edinburgh"); grid~addMu("MU-MAN","uk-manchester"); grid~addMu("MU-US","us-newyork")
handles=.directory~new
handles["MI-LON"]=grid~addMi("MI-LON","MU-LON")
handles["MI-EDI"]=grid~addMi("MI-EDI","MU-EDI")
handles["MI-MAN"]=grid~addMi("MI-MAN","MU-MAN")
handles["MI-US"]=grid~addMi("MI-US","MU-US")
grid~link("MU-LON","MU-EDI"); grid~link("MU-LON","MU-MAN"); grid~link("MU-EDI","MU-MAN")
grid~ticker
started=.set~new
current=""; epoch=0; last=time("T")
call writeFile work||"/controller.ready","READY"
do i=1 to 40
  req=work||"/ctl."||i||".request"; ack=work||"/ctl."||i||".reply"
  do until SysFileExists(req)
    if time("T")-last>90 then raise syntax 88.900 array("HOST_CONTROL_TIMEOUT")
    call SysSleep 0.025
  end
  line=linein(req); call stream req,"c","close"
  parse upper var line verb target .
  result="ERR"; done=.false
  select
    when verb=="START" then do
      if \handles~hasIndex(target) | started~hasItem(target) then signal failed
      if \grid~lawful("UK-RESIDENT",target) then result="REFUSED ZONE" target
      else do
        handles[target]~start; started~put(target)
        result="OK START" target
      end
    end
    when verb=="PROMOTE" then do
      if \started~hasItem(target) then signal failed
      if \grid~isUp(target) | \grid~lawful("UK-RESIDENT",target) then signal failed
      if current<>"" then do
        if grid~isAlive(current) then signal failed
      end
      if \SysFileExists(work||"/"||target||".boot") then signal failed
      epoch+=1
      grid~publish("IMAPS.LIVE",target,epoch)
      if grid~resolve("IMAPS.LIVE")<>target | grid~liveEpoch("IMAPS.LIVE")<>epoch then signal failed
      grid~say(target,grid~zone(target),"IMAPS TEST PROMOTION epoch" epoch)
      if current<>"" then do
        grid~publish("IMAPS.LIVE",current,epoch-1)
        if grid~resolve("IMAPS.LIVE")<>target | grid~liveEpoch("IMAPS.LIVE")<>epoch then signal failed
        grid~say(target,grid~zone(target),"STALE SERVICE PUBLICATION REFUSED")
      end
      current=target; result="OK PROMOTE" target epoch
    end
    when verb=="SAMEEPOCH" then do
      if current=="" | target==current | \started~hasItem(target) then signal failed
      refused=grid~publish("IMAPS.LIVE",target,epoch)
      if refused<>0 | grid~resolve("IMAPS.LIVE")<>current then signal failed
      result="OK SAMEEPOCH REFUSED" target
    end
    when verb=="SITELOSS" then do
      if current<>target | \started~hasItem(target) then signal failed
      site=grid~site(target)
      outcome=grid~command("IMAP-TEST","KILL SITE" site)
      if outcome<>"OK KILL SITE" site then signal failed
      result="OK SITELOSS" target
    end
    when verb=="RESOLVE" then result="OK RESOLVE" grid~resolve("IMAPS.LIVE") grid~liveEpoch("IMAPS.LIVE")
    when verb=="KILL" then do
      if \started~hasItem(target) then signal failed
      result=grid~command("IMAP-TEST","KILL" target)
      if result<>"OK KILL" target then signal failed
    end
    when verb=="STOP" then do; result="OK STOP"; done=.true; end
    otherwise signal failed
  end
  call writeFile ack,result
  if done then leave
  last=time("T")
end
grid~stop
say "IMAPS_GRID_CONTROLLER STOPPED"
exit 0
failed:
say "FAIL IMAPS grid controller" condition("D")
grid~stop
exit 1
writeFile: procedure
  use strict arg path,contents
  call lineout path||".tmp",contents; call stream path||".tmp","c","close"
  call SysFileMove path||".tmp",path
  return
::requires "GridEmulator.cls"
