/* Every curse without an S/370: a PC stands in for it, so that Autobuild can run it.  rexx test_curses.rex [ID]
   Architecture: Tom Dyer. Code: Claude (Opus 5.6). */
numeric digits 20
parse arg only .; bad=0; want=.directory~new
do x over .array~of("cut-cable works works","bad-patch SICK works","allowed-vlan DEAD works","native-vlan DEAD DEAD works","duplex SICK works","small-mtu SICK works","port-security DEAD DEAD works","twin-address LIES DEAD works","twin-card DEAD DEAD works","desk-loop DEAD DEAD works","desk-loop-guarded DEAD DEAD works","old-switch DEAD DEAD works"); parse var x id rest; want[id]=rest; end
do c over .Curse~all; if only\=="" & only\==c~id then iterate
  lab=.CursedLab~new; lab~place("PC1","SW3",2); lab~place("MVS","SW1",2); lab~station(.CursedPC~new("PC1","020000000001"x,"10.43.61.50")); lab~station(.CursedPC~new("MVS","02000611BB01"x,"10.43.61.2"))
  o=.CursedTrial~new(lab,.CursedNobody~new(lab))~run(c,.output2~new); v=""; do r over o; v=v .CursedTrial~verdict(r); end
  if v~strip\==("works" want[c~id])~strip then do; say "FAIL:" c~id "gave" v~strip", not works" want[c~id]; bad=1; end
end
if bad then exit 1; say "PASS"; exit 0
::options digits 20
::class output2
::method line; use arg s; say s
::requires "CursedTrial.cls"
