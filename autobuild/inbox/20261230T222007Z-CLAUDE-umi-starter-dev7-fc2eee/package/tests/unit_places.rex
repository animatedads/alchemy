/* unit_places.rex WORK -- dev5: the PLACE lines of an MI.  Architecture: Tom Dyer.  Coding: Claude (Opus 5.6), 26 Dec 2026. */
parse arg w; call SysMkDir w; .local~bad=0; .local~n=0; nl="0a"x
s=.stream~new(w"/k"); ignore=s~open("write replace"); s~charout(copies("a", 64)); s~close; address system "chmod 600" w"/k"
x="PLACE name=M zones=UKEU me=MI-BENCH xtp=umi.run.mi-bench mac=02:52:53:01:00:03 nic=eth1 key="w"/k"
call no x~changeStr("mac=02:", "mac=03:"), "mac is not", "a group address"
call no x~changeStr(":03 nic", ":3 nic"), "mac is not", "a short address"
call no x~changeStr("eth1", "eth/1"), "nic is not", "a bad interface"
call no x~changeStr("umi.run.mi-bench", "umi/run"), "xtp is not", "a bad service"
call no x~changeStr(w"/k", w"/none"), "no key file", "no key file"
call no x "listen=127.0.0.1:1", "no field", "the two forms mixed"
call no x~changeStr("nic=eth1 ", ""), "is missing", "a field is missing"
say "RESULT" .n-.bad "PASS" .bad "FAIL"
exit .bad>0
no: procedure
  use arg text, want, what
  .local~n=.n+1; signal on syntax; p=umiPlacesFrom(text); got="taken"; signal said
syntax: got=condition("O")~message
said: if got~pos(want)>0 then say "PASS refused:" what; else do; .local~bad=.bad+1; say "FAIL" what":" got; end
  return
::requires "UmiFabric.cls"
