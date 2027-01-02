/* web.rex MODEL FOLDER - the administration server of an AS/400 in a cage, over the switch: rules WE1 to WE8 of tests/expected/dev9.txt.  Claude (Opus 5.6) */
parse arg model root; n = 0; bad = 0; .local~c = .SteelCage~fromFile(model, root); crlf = "0D0A"x; A = "10.0.10.10"; .local~jar = ""
r = get("/"); call check "WE1 WE2 port 2001 answers through the switch, without a word from anybody", r~pos(" 303 ") > 0 & r~pos("/login") > 0, r
r = get("/login"); call check "WE2 the page to sign on has a field for the password", r~pos(" 200 ") > 0 & r~pos('type="password"') > 0, r
net = .c~do("PROD: NETSTAT *CNN"); s = .InetAddress~new("127.0.0.1", 2001); k = .Socket~new; e = k~connect(s); call check "WE3 nothing of it is at the host", e \= 0, e; x = k~close
r = login("WRONG"); call check "WE4 a wrong password: no session", r~lower~pos("set-cookie") = 0, r
r = login("SESAME"); parse caseless var r "set-cookie:" cookie ";" .; .local~jar = cookie~strip; r = get("/Navigator"); call check "WE4 the right one: the console names the system", .jar \== "" & r~pos(" 200 ") > 0 & r~pos("<strong>PROD</strong>") > 0, r
old = .jar; x = .c~do("PROD: ENDTCPSVR SERVER(*HTTP) HTTPSVR(*ADMIN)"); r = get("/"); call check "WE5 ended: refused", r~pos("refused") > 0, x r; x = .c~do("PROD: STRTCPSVR SERVER(*HTTP) HTTPSVR(*ADMIN)"); r = get("/login"); call check "WE5 started again", r~pos(" 200 ") > 0, x r
x = .c~do("cut PROD"); r = get("/login"); call check "WE6 a cut cable: no answer", r~pos("HTTP/1.1") = 0, r; x = .c~do("mend PROD"); r = get("/login"); call check "WE6 mended", r~pos(" 200 ") > 0, r
x = .c~do("power off PROD"); r = get("/login"); call check "WE7 no power, no answer", r~pos("HTTP/1.1") = 0, r; x = .c~do("power on PROD"); r = get("/login"); call check "WE7 it comes back by itself", r~pos(" 200 ") > 0, r; .local~jar = old; r = get("/Navigator"); call check "WE7 the old session is not good any more", r~pos(" 200 ") = 0, r
steps = .c~steps~items; .local~jar = ""; r = login("SESAME"); parse caseless var r "set-cookie:" cookie ";" .; .local~jar = cookie~strip; r = get("/HTTPAdmin"); parse var r 'name="secret" value="' secret '"'; if secret == "" then parse var r 'type="hidden" name="' name '" value="' secret '"'; else name = "secret"
r = send("POST", 2001, "/HTTPAdmin", name"="secret"&do=CREATE&n=SHOP&port=8080"); x = .c~do("PROD: STRTCPSVR SERVER(*HTTP) HTTPSVR(SHOP)"); r = send("GET", 8080, "/", ""); call check "WE8 a server of one's own, made on the page, answers at 8080", r~pos("<h1>SHOP</h1>") > 0, x r
x = .c~rematch; r = send("GET", 8080, "/", ""); call check "WE8 after rematch it is not there", r~pos("<h1>SHOP</h1>") = 0, r
x = .c~do("PROD: RUNSQL SQL('create table qgpl/wea (id int)')") .c~do("PROD: RUNSQL SQL('insert into qgpl/wea values(7)')"); r = .c~do("PROD: RUNSQL SQL('select id from qgpl/wea where id in (select id from qgpl/wea)')"); call check "WE11 a subquery in small letters finds its row", r~pos("7") > 0 & r~pos("1 records") > 0, x r
.local~jar = ""; r = login("WRONG"); call check "WE11 a wrong password gives no session", r~lower~pos("set-cookie") = 0, r
x = .c~do("PROD: RUNSQL SQL('create table qgpl/wec (t varchar(9))')") .c~do("PROD: RUNSQL SQL('insert into qgpl/wec values(''ab'')')") .c~do("PROD: RUNSQL SQL('insert into qgpl/wec values(''ab '')')"); r = .c~do("PROD: RUNSQL SQL('select t, count(*) from qgpl/wec group by t')"); call check "WE13 ab and ab with a blank are one group", r~pos("1 records") > 0, x r
say n - bad "of" n "passed"; exit bad > 0
check: n += 1; if arg(2) then say "   ok   " arg(1); else do; bad += 1; say "   FAILED" arg(1) "|" arg(3)~left(400); end; return
::routine get; return send("GET", 2001, arg(1), "")
::routine login; return send("POST", 2001, "/login", "user=QSECOFR&password="arg(1))
::routine send                             /* one request by the station of the terminal GREEN -> the whole answer, or why there is none */
  use strict arg how, port, path, body; s = .c~thing("GREEN")~nic~call("10.0.10.10", port); if \s~isA(.As400WireSocket) then return s
  crlf = "0D0A"x; q = how path "HTTP/1.1"crlf"Host: 10.0.10.10:"port || crlf"Connection: close"crlf; if .jar \== "" then q = q"Cookie:" .jar || crlf; if how == "POST" then q = q"Content-Type: application/x-www-form-urlencoded"crlf"Content-Length:" body~length || crlf; q = q || crlf || body
  do while q \== ""; k = s~send(q); if k < 1 then return "the line is gone"; q = q~substr(k + 1); end; b = ""; idle = 0
  do while idle < 40; x = .c~turn; r = s~recv(65536); if r == .nil then do; idle += 1; iterate; end; if r == "" then leave; idle = 0; b = b || r; end; x = s~close; return b
::requires "SteelCage.cls"
::requires "socket.cls"
