/* unit_route.rex -- MU to MU routing (rexxos_grid_emulator v0.1-dev11; asked by the Queue Fabric chat,
   REQ-00010093).  Architecture: Tom Dyer.  Coding: Claude (Opus 5.5), grid chat.
   Residency at intermediate MUs, rerouting round a cut link and a bulldozed relay, order kept through a relay. */
provider=gridInstallCrypto()
g=.Grid~new("", provider, 1)
fails=0
g~addMu("MU-A", "uk-london"); g~addMu("MU-B", "uk-manchester"); g~addMu("MU-R1", "uk-cardiff")
g~addMu("MU-R2", "uk-bristol"); g~addMu("MU-US", "us-newyork")
g~addClient("A", "MU-A"); g~addClient("B", "MU-B")
g~link("MU-A", "MU-US"); g~link("MU-US", "MU-B")             /* the only path at first: through the US */
call check g~route("MU-A", "MU-B", "UK-RESIDENT")==.nil, "UK-RESIDENT has no route through a US MU"
call check g~route("MU-A", "MU-B", "ANY")~makeString("L", " ")=="MU-A MU-US MU-B", "ANY may pass through the US MU"
call check send("uk-1", "UK-RESIDENT")=0, "a UK-RESIDENT frame with no lawful route is refused at the sender"
g~link("MU-A", "MU-R1"); g~link("MU-R1", "MU-B"); g~link("MU-A", "MU-R2"); g~link("MU-R2", "MU-B")
call check g~route("MU-A", "MU-B", "UK-RESIDENT")~makeString("L", " ")=="MU-A MU-R1 MU-B", "UK-RESIDENT goes through MU-R1, never MU-US"
do i=1 to 20; call check send("uk-"i, "UK-RESIDENT")=1, "frame" i "admitted", 0; end
got=drain(); call check got==seq(1, 20), "20 frames through a relay arrive once each, in order"
ignore=g~command("test", "CUT MU-R1 MU-B")
call check g~route("MU-A", "MU-B", "UK-RESIDENT")~makeString("L", " ")=="MU-A MU-R2 MU-B", "a cut link: the route goes round it, through MU-R2"
do i=21 to 30; ignore=send("uk-"i, "UK-RESIDENT"); end
got=drain(); call check got==seq(21, 30), "frames after the cut arrive once each, in order"
ignore=g~command("test", "HEAL MU-R1 MU-B")
ignore=g~command("test", "DELAY MU-R1 MU-B 500")               /* so frames wait at the relay */
do i=31 to 40; ignore=send("uk-"i, "UK-RESIDENT"); end
g~tick                                                         /* through MU-R1, waiting on MU-R1 -> MU-B */
ignore=g~command("test", "KILL SITE uk-cardiff")               /* MU-R1 bulldozed with them on its link */
do i=41 to 50; ignore=send("uk-"i, "UK-RESIDENT"); end
got=drain(); call check got==seq(41, 50), "after the relay is bulldozed: its frames are lost with it, new ones go through MU-R2"
call check g~route("MU-A", "MU-B", "UK-RESIDENT")~makeString("L", " ")=="MU-A MU-R2 MU-B", "the route avoids the bulldozed MU"
ignore=g~command("test", "CUT MU-R2 MU-B")
call check g~route("MU-A", "MU-B", "UK-RESIDENT")==.nil, "no lawful route left: none, rather than through the US"
rl=g~relayed; usUk=0; if rl~hasIndex("MU-US") then if rl["MU-US"]~hasIndex("UK-RESIDENT") then usUk=rl["MU-US"]["UK-RESIDENT"]
call check usUk=0, "no UK-RESIDENT frame was relayed by MU-US"
g~stop
if fails>0 then do; say "FAIL unit_route" fails; exit 1; end
say "PASS unit_route"
exit 0
send: procedure expose g
  use arg id, label
  m=.directory~new; m["type"]="T"; m["part"]="X"; m["id"]=id; m["label"]=label
  return g~send("A", "B", m)
drain: procedure expose g
  out=""
  do 200
    g~tick
    do forever; m=g~recv("B"); if m==.nil then leave; out=out m["id"]~substr(4); end
    call SysSleep 0.005
  end
  return out~strip
seq: procedure
  use arg a, b
  out=""; do i=a to b; out=out i; end
  return out~strip
check: procedure expose fails
  use arg ok, what, loud=1
  if ok then do; if loud then say "PASS" what; end
  else do; say "FAIL" what; fails+=1; end
  return
::requires "GridEmulator.cls"
