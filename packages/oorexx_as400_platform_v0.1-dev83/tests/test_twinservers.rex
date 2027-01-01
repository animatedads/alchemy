/* test_twinservers.rex - the host servers of a second node: a program on a PC speaks to the takeover address, whoever has it.
 * Architecture: Tom Dyer.  Code: Claude (Opus 5.6).  Asked for by Claude (Fable 5.2), lane steel-cage-machines, who has an ODBC client there. */
if SysSearchPath("REXX_PATH", "CryptoAuth.cls") == "" then do; say "NOT RUN: oorexx_crypto_auth is not in REXX_PATH.  0 checks of the servers of a second node."; exit 0; end
.local~checks = 0; .local~bad = 0; .local~turn = .Wheel~new; root = SysTempFileName("/tmp/as400-test-??????"); s = .As400System~new(root); .local~s = s; .local~j = s~newJob("H", "QSECOFR")
do c over .array~of("CRTDEVASP IASP1", "VRYCFG IASP1 *DEV *ON", "CRTLIB PAYLIB ASPDEV(IASP1)", "RUNSQL SQL('CREATE TABLE PAYLIB/WAGES (NAME CHAR(10), AMOUNT DEC(7, 2))')", "RUNSQL SQL('INSERT INTO PAYLIB/WAGES VALUES (''SMITH'', 10)')", "CRTLINETH ETHLINE", "ADDTCPIFC '10.0.10.10' ETHLINE", "ADDTCPIFC '10.0.10.50' ETHLINE ALIASNAME(PAYIP) AUTOSTART(*NO)"); call ok c; end
lab = .As400Lab~new(s, root); .local~lab = lab; ignore = lab~do("plug ETHLINE 1"); call ok "VRYCFG ETHLINE *LIN *ON"; call ok "STRTCPIFC '10.0.10.10'"
call check "NODEB is on", lab~do("twin NODEB 10.0.10.20 2")~toString~pos("is on") > 0; pc = .As400Station~new("PC", "0200.0000.0077", "10.0.10.90"); .local~pc = pc; ignore = s~network~cable("PC")~connect(pc, lab~switch~port(5), "copper"); .local~word = lab~door~text
say "its own servers"
call check "nobody there before it is asked", pc~call("10.0.10.20", 8471)~isA(.String); call bok "STRHOSTSVR *ALL"; call check "the port mapper of NODEB", map("10.0.10.20") == "+00002117", map("10.0.10.20")
call check "the first system has not started any", pc~call("10.0.10.10", 8471)~isA(.String); call bok "RUNSQL SQL('CREATE TABLE QGPL/HERE (WHO CHAR(5))')"; call bok "RUNSQL SQL('INSERT INTO QGPL/HERE VALUES (''NODEB'')')"
r = query("10.0.10.20", "SELECT WHO FROM QGPL/HERE"); call check "a query at NODEB reads NODEB", r~pos("NODEB") > 0, r~c2x~right(200); call check "  with a wrong password it does not", query("10.0.10.20", "SELECT WHO FROM QGPL/HERE", "WRONG") == "refused"
call bok "STRTCPSVR *TELNET"; call check "a terminal can sign on there too", \pc~call("10.0.10.20", 23)~isA(.String)
say "a cluster: the takeover address"
call bok "CHGNETA ALWADDCLU(*ANY)"; call bok "CRTDEVASP IASP1"; call bok "ADDTCPIFC '10.0.10.50' LNNODEB ALIASNAME(PAYIP) AUTOSTART(*NO)"; a = s~name
do c over .array~of("CRTCLU PAY NODE(("a "'10.0.10.10') (NODEB '10.0.10.20'))", "ADDDEVDMNE PAY PAYDMN" a, "ADDDEVDMNE PAY PAYDMN NODEB", "CRTCRG PAY PAYCRG *DEV *NONE QSECOFR RCYDMN(("a "*PRIMARY *LAST SITE1) (NODEB *BACKUP 1 SITE2))", "ADDCRGDEVE PAY PAYCRG CFGOBJ((IASP1 *DEVD *ONLINE '10.0.10.50'))", "CFGGEOMIR IASP1 *CREATE SSN(PAYSSN)", "STRHOSTSVR *ALL", "STRCRG PAY PAYCRG"); call ok c; end
wages = "SELECT NAME FROM PAYLIB/WAGES"; two = "10.0.10.50"; r = query(two, wages); call check "the PC reads through it", r~pos("SMITH") > 0, r~c2x~right(200); call check "  and writes", query(two, "INSERT INTO PAYLIB/WAGES VALUES ('JONES', 5)") \== "refused"
k = open(two); call check "a connection stands open", \k~isA(.String); call ok "CHGCRGPRI PAY PAYCRG"; call check "after the switchover the old one is over", dead(k)
r = query(two, wages); call check "the same address, now NODEB: both rows", r~pos("SMITH") > 0 & r~pos("JONES") > 0, r~c2x~right(300); ignore = query(two, "INSERT INTO PAYLIB/WAGES VALUES ('BROWN', 7)"); o = lab~twins["NODEB"]~do("RUNSQL SQL('SELECT COUNT(*) FROM PAYLIB/WAGES')"); call check "what the PC wrote is at NODEB", o~text~pos("3") > 0, o~text
ignore = lab~do("twin NODEB off"); r = query(two, wages); call check "NODEB goes: the first system answers, with all three", r~pos("SMITH") > 0 & r~pos("BROWN") > 0, r~c2x~right(300); call check "  and at its own address nobody", pc~call("10.0.10.20", 8471)~isA(.String)
ignore = lab~do("twin NODEB on"); call check "on again, its servers wait to be started", pc~call("10.0.10.20", 8471)~isA(.String); call bok "STRHOSTSVR *ALL"; call check "  and then answer", map("10.0.10.20") == "+00002117"
call ok "STRCLUNOD PAY NODEB"; call ok "CHGASPSSN PAYSSN *RESUME"; call ok "CHGCRGPRI PAY PAYCRG"; k = open(two); ignore = lab~do("twin NODEB crash"); call check "the current fails: the PC is told nothing, and nobody answers", query(two, wages) \== "" & pc~call(two, 8471)~isA(.String); ignore = lab~turn(0.001)
call ok "CHGCLUNODE PAY NODEB *CHGSTS"; call ok "VRYCFG IASP1 *DEV *ON"; call ok "STRTCPIFC '10.0.10.50'"; r = query(two, wages); call check "an operator says so, and the first system serves", r~pos("BROWN") > 0, r~c2x~right(300)
lab~powerDown; s~powerDown; address system "rm -rf '"root"'"
say; say .checks "checks," .bad "failed"; exit .bad > 0
map: k = .pc~call(arg(1), 449); if k~isA(.String) then return k; ignore = k~send("as-database"); r = hear(k); ignore = k~close; return r~left(1) || r~substr(2)~c2x
hear: procedure; use arg k; r = ""; do 12; .turn~turn; b = k~recv(65536); if b == "" then leave; if b \== .nil then do; r = r || b; if r~left(1) \== "00"x | r~length >= r~left(4)~c2d then leave; end; end; return r
dead: procedure; use arg k; do 12; .turn~turn; b = k~recv(100); if b == "" then return .true; end; k~send(message("1803"x, copies("00"x, 20), "")); return hear(k) == ""
open: procedure; use arg address, password = (.word)
  k = .pc~call(address, 8471); if k~isA(.String) then return k; ignore = k~send(message("7001"x, "1112131415161718"x, "")); r = hear(k); if r == "" then return "nothing came"; r = r~substr(25, 8)
  ignore = k~send(message("7002"x, "0201"x, proof("QSECOFR", password, r, "1112131415161718"x))); r = hear(k); if r~substr(21, 4) \== "00000000"x then do; ignore = k~close; return "refused"; end; return k
query: procedure; use arg address, text, password = (.word)          /* one statement through one connection: what came back for it, as it came */
  k = open(address, password); if k~isA(.String) then return k; w = wide(text); select1 = text~abbrev("SELECT")
  ignore = k~send("0000004C0000E004000000000000000200141D00000400000000000000010001000000010000000200000012380600250008E2E3D4E3F0F0F0F100000012380B00250008C3D9E2D9F0F0F0F1"x);
  about = lp("3831", "34B0"x || w~length~d2c(4) || w) || lp("3812", "0002"x) || lp("3808", "00"x)
  if select1 then do; head = "8A040000000000000001000100000001"x || "00000003"x; r = say1(k, "1803", head, about); if class(r) \= 0 then do; ignore = k~close; return "refused" code(r); end; r = say1(k, "180E", "8604800000000000000100010000000100000004"x~left(20), lp("3809", "80"x) || lp("380C", "0000071C"x) || lp("380D", "0000"x) || lp("3830", "E8"x)); end
  else r = say1(k, "1806", "80040000000000000001000100000001"x || "00000001"x, lp("3831", "34B0"x || w~length~d2c(4) || w))
  ignore = k~close; do 3; .turn~turn; end; if r == "" then return "nothing came"; if class(r) \= 0 & class(r) \= 1 then return "refused" code(r); return r
say1: procedure; use arg k, function, template, parameters; ignore = k~send(message(function~x2c, template, parameters)); return hear(k)
class: return arg(1)~substr(35, 2)~c2d
code: return arg(1)~substr(37, 4)~c2d(4)
message: procedure; use arg function, template, parameters; b = "0000E0090000000000000007"x || template~length~d2c(2) || function || template || parameters; return (b~length + 4)~d2c(4) || b
proof: procedure; use arg user, password, seed, mine = "0102030405060708"x; n = wide(user~left(10)); token = .SHA1~new(n || wide(password))~digest~x2c; return lp("1105", .SHA1~new(token || seed || mine || n || "0000000000000001"x)~digest~x2c) || lp("1104", dspfToEbcdic(user~left(10)))
bok: o = .lab~twins["NODEB"]~do(arg(1)); call check "NODEB:" arg(1), o~ok, "line" sigl":" o~text; return
ok: o = .j~do(arg(1)); call check arg(1), o~ok, "line" sigl":" o~text; return
check: procedure
  .local~checks = .checks + 1; if arg(2) then return
  .local~bad = .bad + 1; say "FAILED" arg(1); if arg(3, "E") then say "       got:" arg(3)~left(600)
  return
::options digits 20
::class Wheel
::method turn
  ignore = .lab~turn(0.001)
::requires "As400System.cls"
::requires "As400Host.cls"
::requires "As400HostDatabase.cls"
::requires "wire_clients.cls"
