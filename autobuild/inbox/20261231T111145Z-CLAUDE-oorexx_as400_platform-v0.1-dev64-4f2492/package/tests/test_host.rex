/* test_host.rex - the host servers.  What IBM's driver sent is in jt400-messages.txt; here the same messages come again, without Java.  Architecture: Tom Dyer.  Code: Claude (Opus 5.6). */
if SysSearchPath("REXX_PATH", "CryptoAuth.cls") == "" then do; say "NOT RUN: oorexx_crypto_auth is not in REXX_PATH.  0 checks of the host servers."; exit 0; end
.local~checks = 0; .local~bad = 0; .local~turn = .Wheel~new; .local~servers = .identityTable~new; here = filespec("location", .context~package~name); root = SysTempFileName("/tmp/as400-test-??????"); s = .As400System~new(root); .local~s = s; .local~j = s~newJob("H", "QSECOFR"); ignore = s~attach(.j, here"../examples/SHOP"); call ok "CHGCURLIB SHOP"; call ok "CALL STOCKRUN"; call ok "CRTUSRPRF ANN"
say "the proof of a password"
v = .As400SignonServer~new(s, .Doorman~new); p = peer(v); r = send(p, "7003"x, "", lp("1101", "00000001"x) || lp("1102", "000A"x) || lp("1103", "0102030405060708"x)); call check "attributes", r~substr(19, 2)~c2x == "F003" & r~substr(21, 4)~c2d = 0 & r~length = r~left(4)~c2d, r~c2x; m = .As400HostMessage~new(r); seed = m~parameter("1103", 25); call check "a seed, password level 2", seed~length = 8 & m~parameter("1119", 25) == "02"x
call check "the wrong password", rc(send(p, "7004"x, "01"x, proof("QSECOFR", "WRONG", seed))) == "0003000B"; call check "a name that is not there gets the same", rc(send(p, "7004"x, "01"x, proof("NOBODY", "SESAME", seed))) == "0003000B"; call check "the right one", rc(send(p, "7004"x, "01"x, proof("QSECOFR", "SESAME", seed))) == "00000000" & p~job~userName == "QSECOFR"
q = peer(v); r = send(q, "7003"x, "", lp("1103", "0102030405060708"x)); call check "each connection has its own seed", .As400HostMessage~new(r)~parameter("1103", 25) \== seed; call check "  so an old proof is worth nothing", rc(send(q, "7004"x, "01"x, proof("QSECOFR", "SESAME", seed))) == "0003000B"; do 6; if v~peers~hasItem(q) then r = send(q, "7004"x, "01"x, proof("QSECOFR", "X", seed)); end; call check "five wrong ones end it", \v~peers~hasItem(q)
q = peer(v); ignore = send(q, "1F80"x, copies("00"x, 20), ""); call check "nothing before the sign on", \v~peers~hasItem(q); q = peer(v); q~socket~in = "GET / HTTP/1.1" || "0D0A0D0A"x || copies("x", 20); v~hear(q, q~socket); call check "something else", \v~peers~hasItem(q)
w = .As400SignonServer~new(s, .Asker~new); q = peer(w); r = send(q, "7003"x, "", lp("1103", "0102030405060708"x)); call check "a door that knows no passwords", rc(send(q, "7004"x, "01"x, proof("QSECOFR", "SESAME", .As400HostMessage~new(r)~parameter("1103", 25)))) == "0003000B"; call shows "DSPMSG QSYSOPR", "it needs the password itself"
call ok "CHGUSRPRF ANN STATUS(*DISABLED)"; q = peer(v); r = send(q, "7003"x, "", lp("1103", "0102030405060708"x)); call check "a disabled profile", rc(send(q, "7004"x, "01"x, proof("ANN", "SESAME", .As400HostMessage~new(r)~parameter("1103", 25)))) == "0003000B"
say "what IBM's driver sent"
v = .As400DatabaseServer~new(s, .Doorman~new); p = peer(v); r = send(p, "7001"x, "1112131415161718"x, ""); call check "seeds", r~substr(19, 2)~c2x == "F001" & r~subChar(6) == "02"x; r = send(p, "7002"x, "0201"x, proof("QSECOFR", "SESAME", r~substr(25, 8), "1112131415161718"x)); call check "signed on", rc(r) == "00000000" & p~session \== .nil; .local~p = p
f = .stream~new(here"jt400-messages.txt"); f~open("read"); ignore = f~lineIn; tape = .array~new; do while f~lines > 0; t = f~lineIn~strip; if t \== "" then tape~append(t~x2c); end; f~close; answers = .array~new; do t over tape; p~socket~out = ""; p~socket~in = t; v~hear(p, p~socket); answers~append(p~socket~out); end
call check "all of them", tape~items = 42 & v~peers~hasItem(p); wrong = ""; do i = 1 to tape~items; a = answers[i]; want = tape[i]~substr(21, 4)~c2d >= 2147483648; if want \== (a \== "") then wrong = wrong i; else if want then if a~left(4)~c2d \= a~length | a~substr(9, 8) \== tape[i]~substr(9, 8) then wrong = wrong i; end; call check "an answer where one is wanted, whole, with the number of its question", wrong == "", wrong
c = ""; do i = 1 to tape~items; if answers[i] == "" then c = c "-"; else c = c || " " || class(answers[i]) || "/" || code(answers[i]); end; call check "good and refused", c == " 0/0 - 0/0 0/0 1/100 - 0/0 - 0/0 - 0/0 0/0 0/0 0/0 1/100 - 1/-204 0/0 - 0/0 - 0/0 - 0/0 - - 0/0 - 0/0 0/0 0/0 1/100 - - 0/0 - 7/-201 0/0 1/-7008 0/0 0/0 0/0", c
m = .As400HostMessage~new(answers[4]); d = m~parameter("380E"); call check "the rows of STOCK", d~substr(5, 4)~c2d = 4 & d~substr(9, 2)~c2d = 4 & d~pos("WIDGET  ") > 0 & d~pos("01250F"x) > 0, d~c2x; m = .As400HostMessage~new(answers[3]); d = m~parameter("3812"); call check "their description", d~substr(5, 4)~c2d = 4 & d~pos(dspfToEbcdic("WAREHOUSE")) > 0, d~c2x
m = .As400HostMessage~new(answers[14]); d = m~parameter("380E"); call check "what a prepared INSERT and its batch wrote", d~substr(5, 4)~c2d = 3 & d~pos("O'Brien  two") > 0 & d~pos("FFFFFFFF"x) > 0 & d~pos("001250D"~x2c) + d~pos("0000001250"x) + d~pos("1250D"~right(6, "0")~x2c) > 0 & d~pos("C5BD6C75C5A520F09F9880"x) > 0, d~c2x
call shows "DSPMSG QSYSOPR", "from Java, with love"; m = .As400HostMessage~new(answers[31]); d = m~parameter("380E"); call check "SQLTABLES", d~pos("STOCK") > 0 & d~pos("TABLE") > 0, d~c2x; e = .As400HostMessage~new(answers[18])~parameter("3807"); call check "an SQLCA", e~length = 136 & e~substr(13, 4)~c2d(4) = -204 & e~right(5) == dspfToEbcdic("42704"), e~c2x; call check "the job", p~job~name == "QZDASOINIT"
say "broken messages"
do i = 1 to 200; q = tape[random(1, 42)]; do random(1, 4); q = q~overlay(random(0, 255)~d2c, random(5, q~length)); end; p~socket~out = ""; p~socket~in = q; v~hear(p, p~socket); if \v~peers~hasItem(p) then p = signed(v); end; call check "200 damaged ones, and it goes on", v~peers~items >= 1; p = signed(v); p~socket~in = "7FFFFFFF"x || copies("00"x, 30); v~hear(p, p~socket); call check "a length that cannot be", \v~peers~hasItem(p); p = signed(v); z = tape[22]; at = z~pos("3832"x); p~socket~in = z~overlay("7FFFFFFF"x, at + 2); v~hear(p, p~socket); call check "packed values that claim too much", class(p~socket~out) = 1 | \v~peers~hasItem(p), p~socket~out~c2x
do x over .array~of("rows 01580000", "rows 7FFFFFFF", "size 00000000", "size 7FFFFFFF", "long 7FFFFFFF", "count 7FFFFFFF"); parse var x what hex; p = signed(v)
  do i = 1 to 12; q = tape[i]; at = q~pos("381F"x) + 2; form = q~pos("381E"x) + 2
    if i = 12 & what == "rows" then q = q~overlay(hex~x2c, at + 4); if i = 12 & what == "size" then q = q~overlay(hex~x2c, at + 16); if form > 2 & what == "long" then q = q~overlay(hex~x2c, form + 19); if form > 2 & what == "count" then q = q~overlay(hex~x2c, form + 4)
    p~socket~out = ""; p~socket~in = q; call time "R"; v~hear(p, p~socket); end
  a = p~socket~out; call check "a batch that lies about its" what hex "is refused at once", a \== "" & time("E") < 5 & class(a) = 1, time("E") a~c2x~left(300); end
n = s~jobs~items; p = signed(v); v~drop(p, "test"); call check "the job goes with the connection", s~jobs~items = n
s~powerDown; address system "rm -rf '"root"'"
say "over the line of the laboratory"
root = SysTempFileName("/tmp/as400-test-??????"); s = .As400System~new(root); .local~s = s; .local~j = s~newJob("H", "QSECOFR"); lab = .As400Lab~new(s, root); .local~lab = lab; me = "10.0.10.10"; call ok "CRTLINETH ETHLINE"; call ok "ADDTCPIFC '10.0.10.10' ETHLINE"; call ok "VRYCFG ETHLINE *LIN *ON"; do t over .array~of("configure terminal", "vlan 10", "exit", "interface range Gi0/1-3", "switchport access vlan 10", "end"); ignore = lab~do("switch" t); end; ignore = lab~do("plug ETHLINE 1"); pc = .As400Station~new("PC1", "0200.0000.00A2", "10.0.10.5"); ignore = s~network~cable("PC1")~connect(pc, lab~switch~port(2), "copper")
call ok "STRTCPSVR *ALL"; call check "*ALL of TCP/IP does not start them", \s~network~serving("*DATABASE"); k = pc~call(me, 449); call check "nobody there", k~isA(.String), k; call ok "STRHOSTSVR *SVRMAP"; call check "a service that is not started", map("as-database") == "-00000000", map("as-database"); call ok "STRHOSTSVR *ALL"; call check "the sign on server", map("as-signon") == "+0000211C", map("as-signon"); call check "the database", map("as-database") == "+00002117", map("as-database"); call check "one that we have not", map("as-file") == "-00000000", map("as-file")
k = pc~call(me, 8471); ignore = k~send(message("7001"x, "1112131415161718"x, "")); r = hear(k); r = r~substr(25, 8); ignore = k~send(message("7002"x, "0201"x, proof("QSECOFR", lab~door~text, r, "1112131415161718"x))); r = hear(k); call check "a session", rc(r) == "00000000", r~c2x; call shows "WRKACTJOB", "QZDASOINIT"; call shows "NETSTAT *CNN", "10.0.10.5"
call ok "VRYCFG ETHLINE *LIN *OFF"; do 5; .turn~turn; end; call check "the line goes, and with it the job", .j~do("WRKACTJOB")~text~pos("QZDASOINIT") = 0; call check "nobody answers", pc~call(me, 449)~isA(.String); call ok "VRYCFG ETHLINE *LIN *ON"; call check "and they listen again", map("as-database") == "+00002117"; call ok "ENDHOSTSVR *ALL"; call check "ended", pc~call(me, 8471)~isA(.String)
lab~powerDown; s~powerDown; address system "rm -rf '"root"'"
say; say .checks "checks," .bad "failed"; exit .bad > 0
map: procedure expose pc me; k = pc~call(me, 449); if k~isA(.String) then return k; ignore = k~send(arg(1)); r = hear(k); ignore = k~close; return r~left(1) || r~substr(2)~c2x
hear: procedure; use arg k; r = ""; do 12; .turn~turn; b = k~recv(65536); if b == "" then leave; if b \== .nil then do; r = r || b; if r~left(1) \== "00"x | r~length >= r~left(4)~c2d then leave; end; end; return r
peer: procedure; use arg v; p = .As400HostPeer~new(.Pipe~new, "127.0.0.1", "192.0.2.7"); v~peers~append(p); .servers[p] = v; return p
message: procedure; use arg function, template, parameters; b = "0000E0090000000000000007"x || template~length~d2c(2) || function || template || parameters; return (b~length + 4)~d2c(4) || b
send: procedure; use arg p, function, template, parameters; p~socket~out = ""; p~socket~in = message(function, template, parameters); .servers[p]~hear(p, p~socket); return p~socket~out
signed: procedure; use arg v; p = peer(v); r = send(p, "7001"x, "1112131415161718"x, ""); r = send(p, "7002"x, "0201"x, proof("QSECOFR", "SESAME", r~substr(25, 8), "1112131415161718"x)); p~socket~out = ""; return p
proof: procedure; use arg user, password, seed, mine = "0102030405060708"x; n = wide(user~left(10)); token = .SHA1~new(n || wide(password))~digest~x2c; return lp("1105", .SHA1~new(token || seed || mine || n || "0000000000000001"x)~digest~x2c) || lp("1104", dspfToEbcdic(user~left(10)))
rc: return arg(1)~substr(21, 4)~c2x
class: if arg(1) == "" then return -1; return arg(1)~substr(35, 2)~c2d
code: return arg(1)~substr(37, 4)~c2d(4)
shows: o = .j~do(arg(1)); call check arg(1) "->" arg(2), o~text~pos(arg(2)) > 0, o~text; return
ok: o = .j~do(arg(1)); call check arg(1), o~ok, o~text; return
check: procedure
  .local~checks = .checks + 1; if arg(2) then return
  .local~bad = .bad + 1; say "FAILED" arg(1); if arg(3, "E") then say "       got:" arg(3)~left(600)
  return
::options digits 20
::class Doorman
::method string; return "the test"
::method secretOf; return "SESAME"
::method check; use arg u, p; return p == "SESAME"
::class Asker
::method string; return "a directory"
::method check; return .false
::class Pipe                               /* a socket without a network */
::attribute in
::attribute out
::method init; self~in = ""; self~out = ""
::method select; return 1
::method recv; b = self~in; self~in = ""; return b
::method send; use arg b; self~out = self~out || b; return b~length
::method close; return 0
::class Wheel
::method turn
  ignore = .lab~turn(0.001)
::requires "As400System.cls"
::requires "As400Host.cls"
::requires "As400HostDatabase.cls"
::requires "wire_clients.cls"
