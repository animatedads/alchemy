/* test_limits.rex - what never ends is ended, by limits that nobody inside can change.  Architecture: Tom Dyer.  Code: Claude (Opus 5.6). */
.local~checks = 0; .local~bad = 0; root = SysTempFileName("/tmp/as400-test-??????"); src = root".src"; call SysMkDir src; s = .As400System~new(root); j = s~newJob("L", "QSECOFR"); .local~j = j
gap = copies(" ", 19)
call put "LOOP.rpgle", .array~of("     C"gap"DOW       1 = 1", "     C"gap"ENDDO", "     C"gap"EVAL      *INLR = *ON"); call put "GOOD.rpgle", .array~of("     C"gap"EVAL      *INLR = *ON")
call put "DRIVER.clp", .array~of("             PGM", "             CALL LOOP", "             MONMSG CPF0000", "             ENDPGM"); ignore = s~attach(j, src, "L"); call do "CHGCURLIB L"
s~callSteps = 5000; o = j~do("CALL LOOP"); call check "ended after so many instructions", o~message~id == "ALC0003" & o~text~pos("LOOP was ended after 5000 instructions") > 0, o~text
call check "the job goes on", j~do("CALL GOOD")~ok; o = j~do("CALL DRIVER"); call check "a CL program over it is ended too: MONMSG does not catch the clock", \o~ok, o~text
s~callSteps = 5000000; s~callSeconds = 1; call time "R"; o = j~do("CALL LOOP"); t = time("E"); call check "ended after a second", o~text~pos("after 1 seconds") > 0 & t < 8, t o~text
call check "no system value for it", j~do("CHGSYSVAL CALLSECONDS 0")~ok = 0; s~powerDown; address system "rm -rf '"root"' '"src"'"
say; say .checks "checks," .bad "failed"; exit .bad > 0
do: ignore = .j~do(arg(1)); return
put: procedure expose src; t = .stream~new(src"/"arg(1)); t~open("write replace"); do l over arg(2); t~lineOut(l); end; t~close; return
check: procedure
  .local~checks = .checks + 1; if arg(2) then return
  .local~bad = .bad + 1; say "FAILED" arg(1); if arg(3, "E") then say "       got:" arg(3)
  return
::requires "As400System.cls"
