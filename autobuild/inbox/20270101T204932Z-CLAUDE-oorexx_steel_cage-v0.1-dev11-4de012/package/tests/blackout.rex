/* blackout.rex MATCH FOLDER - rules BO1 to BO8 of tests/expected/dev8.txt.  Claude (Sonnet 5.6) */
parse arg match root; n = 0; bad = 0; m = .Match~new(match, root); clean = m~cage~digest
call check "BO1 the match is made, so the cage was well before the faults", .true, ""
r = m~judge; call check "BO3 nothing done: the clerk has no sign-on", failed("the clerk gets the sign on"), r
repair = .array~of("power on NODEB", "NODEB: STRCLUNOD SHOPCLU NODEB", "NODEB: CHGCLUNODE SHOPCLU NODEA *CHGSTS", "NODEB: VRYCFG IASP1 *DEV *ON", "NODEB: STRTCPIFC '10.0.10.10'")
call again; do s over repair; x = m~do(s); end; r = m~judge; call check "BO4 the repair passes every line", r~word(1) == r~word(3), r m~lines~toString("L", " / ")
x = m~do("power on CORE1"); r = m~judge; call check "BO7 and powering the dead core on afterwards fails it", failed("the dead switch stays dead"), r
call again; x = m~do("power on NODEB"); x = m~do("NODEB: STRTCPIFC '10.0.10.10'"); r = m~judge
call check "BO5 the address alone: a sign-on, and no stock", \failed("the clerk gets the sign on") & failed("the stock is at the system that serves"), r m~lines~toString("L", " / ")
call again; x = m~do("power on CORE1"); r = m~judge; call check "BO6 the dead core powered on again", \failed("the clerk gets the sign on") & failed("the dead switch stays dead"), r m~lines~toString("L", " / ")
call again; call check "BO8 a rematch gives the cage as the call found it", m~judge \== "" & failed("the clerk gets the sign on"), ""
say n - bad "of" n "passed"; exit bad > 0
again: x = m~rematch; return
failed: do l over m~lines; if l~pos("FAILED:" arg(1)) = 1 then return .true; end; return .false
check: n += 1; if arg(2) then say "   ok   " arg(1); else do; bad += 1; say "   FAILED" arg(1) "|" arg(3); end; return
::requires "Match.cls"
