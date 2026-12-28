/* test_journal.rex - journals, commitment control, and a system whose power goes.  Architecture: Tom Dyer.  Code: Claude (Opus 5.6). */
.local~checks = 0; .local~bad = 0
here = filespec("location", .context~package~name); tmp = SysTempFileName("/tmp/as400-test-??????"); call SysMkDir tmp; root = tmp"/one"; s = .As400System~new(root); .local~s = s; a = s~newJob("ONE", "QSECOFR"); b = s~newJob("TWO", "QSECOFR"); .local~j = a; ignore = s~attach(a, here"../examples/SHOP")
do c over .array~of("CHGCURLIB SHOP", "CALL STOCKRUN", "CRTJRNRCV SHOP/RCV0001", "CRTJRN SHOP/JRN SHOP/RCV0001", "RUNSQL SQL('CREATE TABLE PLAIN (N DECIMAL(5,0))')"); call ok c; end; first = value()
say "a journal"
call refuses "CRTJRN SHOP/J2 SHOP/RCV0001", "ALC0045", "a receiver has one journal"; call refuses "COMMIT", "CPF8350", "no definition"; call refuses "ROLLBACK", "CPF8350", "nor to go back"; call refuses "ENDCMTCTL", "CPF8350", "nor to end"
call ok "STRJRNPF STOCK JRN"; call refuses "STRJRNPF STOCK JRN", "ALC0045", "twice"; call refuses "DLTJRN JRN", "ALC0045", "in use"; call refuses "DLTJRNRCV RCV0001", "ALC0045", "attached"; call refuses "RNMOBJ JRN *JRN JRX", "CPF2193", "keeps its name"
call ok "RUNSQL SQL('UPDATE STOCK SET ONHAND = 7 WHERE ITEM = ''BOLT''')"; call entries "R:UB R:UP", "an update has two"; call ok "RUNSQL SQL('DELETE FROM STOCK WHERE ITEM = ''BOLT''')"; call entries "R:DL", "a deletion"; x = s~library("SHOP")~find("STOCK", "*FILE")
call check "without commitment control there is no cycle", s~journals~entriesOf(jrn())~lastItem~cycle == ""; call shows "DSPJRN JRN", "DL  SHOP/STOCK"; call shows "DSPJRN JRN ENTTYP(DL)", "SHOP/STOCK"; n = s~journals~entriesOf(jrn())~lastItem~sequence; call shows "DSPJRN JRN FROMENT("n") TOENT("n")", "'BOLT"
ignore = s~attach(a, here"../examples/SHOP"); call check "attaching does not touch the records", pos("BOLT", value()) = 0
say "commit and rollback"
call ok "STRCMTCTL *CHG"; call refuses "STRCMTCTL *CHG", "CPF8351", "twice"; first = value(); mark = count()
call ok "RUNSQL SQL('UPDATE STOCK SET ONHAND = 1')"; call ok "RUNSQL SQL('DELETE FROM STOCK WHERE ITEM = ''WASHER''')"; call ok "RUNSQL SQL('INSERT INTO STOCK VALUES (" || row("ZINC") || ")')"; changed = value(); call check "seen at once by everybody", changed \== first
.local~j = b; call ok "CHGCURLIB SHOP"; call refuses "RUNSQL SQL('UPDATE STOCK SET ONHAND = 2')", "CPF5027", "another job may not change them"; call check "  and nothing of it stays", value() == changed, value(); call refuses "DLTF STOCK", "CPF3202", "nor delete the file"; call refuses "CLRPFM STOCK", "CPF3202", "nor clear it"; .local~j = a
call refuses "DLTF STOCK", "CPF3202", "not even the job itself"; call refuses "ENDJRNPF STOCK", "CPF3202", "nor end the journaling"; call shows "WRKCMTDFN", "SHOP/STOCK"; call shows "DSPJOB", "not final"; call shows "DSPRCDLCK STOCK", "ONE"
call ok "ROLLBACK"; call check "all is as it was, in the same order", value() == first, value(); call check "the last entry is RB", s~journals~entriesOf(jrn())~lastItem~type == "RB"; call check "nothing is locked", s~locks~recordsOf(x)~items = 0 & s~locks~of(x)~items = 0
call ok "RUNSQL SQL('UPDATE STOCK SET ONHAND = 5 WHERE ITEM = ''WASHER''')"; call ok "COMMIT 'week 52'"; call check "CM says why", s~journals~entriesOf(jrn())~lastItem~type s~journals~entriesOf(jrn())~lastItem~program == "CM week 52"; second = value(); call ok "ROLLBACK"; call check "what is committed stays", value() == second & second \== first
call ok "RUNSQL SQL('INSERT INTO PLAIN VALUES (1)')"; call shows "DSPJOBLOG", "not journaled"; call ok "ROLLBACK"; call shows "DSPPFM PLAIN", "1 records"
call ok "CLRPFM STOCK"; call check "empty", value() == ""; call ok "ROLLBACK"; call check "even CLRPFM is taken back", value() == second, value()
call ok "CRTDUPOBJ STOCK SHOP *FILE SHOP STOCK2 *YES"; call check "a duplicate has the records and no journal", s~library("SHOP")~find("STOCK2", "*FILE")~journal == "" & value("STOCK2") == second; call ok "CPYF STOCK2 STOCK *REPLACE"; call check "copied over: the same records, in the order of the key", value()~makeArray(" ")~sort~toString("L", " ") == second~makeArray(" ")~sort~toString("L", " "); call ok "ROLLBACK"; call check "and back", value() == second
say "programs"
/* a program changes, asks, and decides */
do n over .array~of("KEEPS COMMIT", "DROPS ROLLBACK", "TELLS -")
  parse var n name verb; t = .array~of("     FSTOCK     UF A E           K DISK", rpg("READ", "STOCK", 90), rpg("EVAL", "ONHAND = 77"), rpg("UPDATE", "STOCKR"))
  if verb \== "-" then do; t~append(rpg("EVAL", "CMD = '"verb"'")); t~append(rpg("EVAL", "LEN = 80")); t~append(rpg("CALL", "'QCMDEXC'")); t~append(rpg("PARM", "") || "CMD"); t~append(rpg("PARM", "") || "LEN"); t~append(rpg("READ", "STOCK", 90)); t~append(rpg("EVAL", "ONHAND = 78")); t~append(rpg("UPDATE", "STOCKR")); end
  t~append(rpg("EVAL", "*INLR = *ON")); if verb \== "-" then do; t~insert("     D CMD             S             80A", 1); t~insert("     D LEN             S             15P 5", 2); end
  f = .stream~new(tmp"/"name".rpgle"); do l over t; f~lineOut(l); end; f~close; say "  " s~attach(a, tmp"/"name".rpgle", "SHOP")~toString
end
call ok "CALL TELLS"; call check "its change is in the cycle", pos("|77", value()) > 0 & a~commitment~pending~items = 2, value(); call ok "ROLLBACK"; call check "  and comes back", value() == second
call ok "CALL KEEPS"; call check "commit in the middle", pos("|77", value()) > 0 & pos("|78", value()) > 0, value(); call ok "ROLLBACK"; call check "  only what came after it goes", pos("|77", value()) > 0 & pos("|78", value()) = 0, value(); third = value()
call ok "RUNSQL SQL('UPDATE STOCK SET ONHAND = 3')"; call ok "COMMIT"; third = value(); call ok "CALL DROPS"; call check "rollback in the middle", pos("|77", value()) = 0 & pos("|78", value()) > 0, value(); call ok "ROLLBACK"; call check "  and all of it", value() == third, value()
f = .stream~new(tmp"/BOTH.clp"); do l over .array~of("PGM", "RUNSQL SQL('UPDATE STOCK SET ONHAND = 4')", "MONMSG CPF9999", "RUNSQL SQL('UPDATE NOWHERE SET X = 4')", "MONMSG CPF0000 EXEC(ROLLBACK)", "ENDPGM"); f~lineOut("             "l); end; f~close; say "  " s~attach(a, tmp"/BOTH.clp", "SHOP")~toString
m = count(); o = a~do("CALL BOTH"); call check "a CL program", value() == third & count() > m + 4, o~text count() - m value()
say "with MQ"
call ok "STRMQM"; call ok "CRTMQMQ ORDERS"; call ok "PUTMQMSG ORDERS 'one' SYNCPOINT(*YES)"; call ok "RUNSQL SQL('UPDATE STOCK SET ONHAND = 9')"; call ok "ROLLBACK"; call check "the message is gone too", depth("ORDERS") = 0 & value() == third, depth("ORDERS")
call ok "PUTMQMSG ORDERS 'two' SYNCPOINT(*YES)"; call ok "RUNSQL SQL('UPDATE STOCK SET ONHAND = 9')"; call ok "COMMIT"; call check "both are final", depth("ORDERS") = 1 & value() \== third, depth("ORDERS")
third = value()
say "receivers"
call ok "CHGJRN JRN"; call check "the next number", jrn()~receivers == "SHOP/RCV0001 SHOP/RCV0002", jrn()~receivers; n = 0; good = .true; do e over s~journals~entriesOf(jrn()); good = good & e~sequence = n + 1; n = e~sequence; end; call check "numbers without a gap over both", good
call ok "RUNSQL SQL('UPDATE STOCK SET ONHAND = 6')"; call ok "CHGJRN JRN"; call refuses "DLTJRNRCV RCV0002", "ALC0045", "it has what is not final"; call ok "DLTJRNRCV RCV0001"; call refuses "DSPJRN JRN FILE(SHOP/NONE)", "CPF9801", "no file"; call ok "ROLLBACK"; call check "over two receivers", value() == third, value()
say "ends"
call ok "RUNSQL SQL('UPDATE STOCK SET ONHAND = 6')"; call ok "ENDCMTCTL"; call check "ended without commit", value() == third; .local~j = b; call ok "STRCMTCTL *CHG"; call ok "RUNSQL SQL('UPDATE STOCK SET ONHAND = 6')"; b~end; .local~j = a; call check "a job that ends", value() == third, value()
call refuses "STRCMTCTL *ALL", "ALC0046", "honest about lock levels"
say "the power goes"
call ok "STRCMTCTL *CHG"; call ok "RUNSQL SQL('UPDATE STOCK SET ONHAND = 6')"; call ok "RUNSQL SQL('DELETE FROM STOCK WHERE ITEM = ''WASHER''')"; call again "with an open cycle"
call check "  is rolled back at the start", value() == third, value(); call check "  and the history says so", s~history~toString~pos("were rolled back") > 0; m = s~journals~entriesOf(jrn())~items; call again "once more"; call check "  only once", s~journals~entriesOf(jrn())~items = m
/* by hand, step by step: the file INFLIGHT as each moment leaves it */
f = s~library("SHOP")~find("STOCK", "*FILE"); t = s~journals~begin(.j, .array~of(f)); call check "INFLIGHT is there", SysIsFile(root"/INFLIGHT"); f~library~database~run("DELETE FROM STOCK"); call again "between the database and the journal"; call check "  the records are put back", value() == third, value(); call check "  no entry", s~journals~entriesOf(jrn())~items = m; call check "  INFLIGHT is gone", \SysIsFile(root"/INFLIGHT")
f = s~library("SHOP")~find("STOCK", "*FILE"); t = s~journals~begin(.j, .array~of(f)); i = .stream~new(root"/INFLIGHT"); l = i~arrayIn; i~close; f~library~database~run("DELETE FROM STOCK"); s~journals~finish(t); path = root"/SHOP.LIB/RCV0003.RCV"; r = .stream~new(path); all = r~arrayIn; r~close; k = all~items
r = .stream~new(path); r~open("write replace"); do q = 1 to m; if all[q] \== .nil then r~lineOut(all[q]); end; r~close
was = s~journals~entriesOf(jrn())~items; new = .array~new; do q = 1 to k; e = .As400JournalEntry~read(all[q]); if e~type == "DL" & e~object == "SHOP/STOCK" & e~cycle == "" then new~append(all[q]); end
r = .stream~new(path); r~open("write replace"); do q = 1 to k - new~items; r~lineOut(all[q]); end; r~charOut(all[k]~left(20)); r~close       /* the entries did not get there, but for a torn piece */
i = .stream~new(root"/INFLIGHT"); i~open("write replace"); do q over l; i~lineOut(q); end; do q over new; i~lineOut("ENTRY SHOP/JRN" q); end; i~lineOut("DONE"); i~close
call again "between the two halves of the journal"; call check "  the change stays, as it was done", value() == "", value(); call check "  and its entries are added", s~journals~entriesOf(jrn())~items = was, s~journals~entriesOf(jrn())~items was
i = .stream~new(root"/INFLIGHT"); i~open("write replace"); i~lineOut("FILE SHOP STOCK"); i~close; call again "before anything was changed"; call check "  nothing happens", value() == "" & \SysIsFile(root"/INFLIGHT")
s~powerDown; address system "rm -rf '"tmp"'"; say; say .checks "checks," .bad "failed"; exit .bad > 0

/* the system is not shut down: it is thrown away, and another one starts from the folder */
again: procedure; parse arg what; say "  " what; .s~checkpoint; .local~s = .As400System~new(.s~root); .local~j = .s~newJob("ONE", "QSECOFR"); call ok "CHGCURLIB SHOP"; return
row: procedure; t = ""; q = "27"x; do f over .s~library("SHOP")~find("STOCK", "*FILE")~definition~fields; v = 1; if f~type == "A" then v = q || q"X"q || q; if f~name == "ITEM" then v = q || q || arg(1) || q || q; t = t"," v; end; return t~substr(3)
jrn: procedure; return .s~library("SHOP")~find("JRN", "*JRN")
count: procedure; return .s~journals~entriesOf(jrn())~items
entries: procedure; e = .s~journals~entriesOf(jrn()); t = ""; do i = e~items - words(arg(1)) + 1 to e~items; t = t e[i]~code":"e[i]~type; end; call check "  " || arg(2), t~strip == arg(1), t; return
depth: procedure; c = .j~mqConnect; h = c~open(arg(1), "INPUT"); if \h~ok then return h~string; d = c~depth(h~value); if d~ok then return d~value; return d~string
value: procedure; f = "STOCK"; if arg(1, "E") then f = arg(1); t = ""; do r over .s~library("SHOP")~find(f, "*FILE")~rows; t = t r~toString("L", "|"); end; return t~strip
rpg: procedure; l = "     C"~left(25) || arg(1)~left(10) || arg(2); if arg(1) == "PARM" then l = "     C"~left(25) || "PARM"~left(24); if arg(3, "E") then l = l~left(74) || arg(3); return l
ok: procedure; parse arg c; o = .j~do(c); call check "  ok:" c, o~ok, o~text; return
refuses: procedure; c = arg(1); o = .j~do(c); m = "nothing"; if o~message \== .nil then m = o~message~id; call check "  " || arg(2) || ":" arg(3), m == arg(2), c "->" o~text; return
shows: procedure; o = .j~do(arg(1)); call check "  " || arg(1) "shows" arg(2), o~ok & o~text~pos(arg(2)) > 0, o~text; return
check: procedure
  .local~checks = .checks + 1; if arg(2) then return
  .local~bad = .bad + 1; say "FAILED" arg(1); if arg(3, "E") then say "       got:" arg(3)~left(700)~strip
  return
::requires "As400Session.cls"
