/* The lab without an S/370: PCs, the three switches and the desk switch.  rexx test_lab.rex   Architecture: Tom Dyer. Code: Claude (Opus 5.6). */
numeric digits 20
bad=0; lab=.CursedLab~new; lab~place("PC1","SW3",2); lab~place("PC2","SW1",2); a=lab~station(.CursedPC~new("PC1","020000000001"x,"10.43.61.50")); b=lab~station(.CursedPC~new("PC2","020000000002"x,"10.43.61.2"))
say "healthy:" try(5); call check good=5,"five pings over two switches"
lab~cable("SW3-SW1")~injectFault("link-down",""); say "cable cut:" try(5); call check good=5,"the ring heals itself"
lab~cable("SW3-SW1")~clearFault(""); say "mended:" try(5); call check good=5,"and back"
if bad then exit 1; say "PASS"; exit 0
try: good=0; lab~clear; do i=1 to arg(1); if a~knows("10.43.61.2")==.nil then do; a~who("10.43.61.2"); lab~pump; end; a~replies~empty; a~ping("10.43.61.2",i); lab~pump; if a~replies[i]\==.nil then good=good+1; end; return good "of" arg(1) "storms" lab~storm "|" lab~reasons
check: use arg ok,what; if \ok then do; say "FAIL:" what; bad=1; end; return
::options digits 20
::requires "CursedLab.cls"
