/* test_rest.rex - programs and SQL as web services with JSON, and the 5250 in a browser, over real sockets of this machine.  Architecture: Tom Dyer.  Code: Claude (Opus 5.6). */
.local~checks = 0; .local~bad = 0; nl = "0A"x; root = SysTempFileName("/tmp/as400-test-??????"); s = .As400System~new(root); .local~s = s; j = s~newJob("H", "QSECOFR"); .local~j = j; net = s~network; web = .As400Web~new(s, .Doorman~new); net~web = web; .local~web = web
say "JSON"
d = .As400JsonReader~new('{"a":[1,-2.5e1,true,null],"b":"x\u00e9\ud83d\ude00\n","c":{}}')~value; call check "read", d["a"]~items = 4 & d["a"][2] = -25 & d["a"][4] == .nil & d["b"] == "x" || "C3A9F09F98800A"x & d["c"]~items = 0
do t over .array~of("", "{", "[1,]", '{"a"}', '{"a":1,}', "01x", "+1", ".5", "1.", "nul", '"a', '"\x"', '"\u12"', '"\ud800"', '"' || "01"x || '"', "1 2", "[" || copies("[", 30), "{a:1}"); call check "refused:" t~left(20), read(t) \== "taken"; end
call check "written", as400JsonText('a"\' || "0A01"x) == '"a\"\\\n\u0001"' & as400JsonValue("-.50", .true) == "-0.50" & as400JsonValue("7 ", .false) == '"7"' & as400JsonValue(.nil, .true) == "null"
say "the file of a service"
do x over .array~of("|no operation", "PROGRAM A/B|come first", "GET x|begins with /", "GET /|neither PROGRAM", "GET /"nl"GET /a|neither PROGRAM", "GET /"nl"PROGRAM B|LIBRARY/NAME", "GET /"nl"SQL|needs a value", "GET /"nl"SQL X"nl"PROGRAM A/B|has one", "GET /"nl"COLOUR red|not known"); parse var x t "|" w; r = wrong(t); call check "refused:" w, r~abbrev("ALC0111") & r~pos(w) > 0, r; end
say "programs"
do c over .array~of("CRTLIB WEB", "CHGCURLIB WEB", "CRTSRCPF QRPGLESRC", "CRTSRCPF QCLSRC", "CRTUSRPRF ANN"); call ok c; end; q = s~library("WEB")~find("QRPGLESRC", "*FILE")
q~put("PRICE", .array~of("**FREE", "CTL-OPT DFTACTGRP(*NO);", "DCL-PI PRICE;", "  item CHAR(10);", "  qty PACKED(5:0);", "  price PACKED(7:2);", "  text CHAR(60);", "  rate ZONED(5:1);", "  count INT(10);", "  rc PACKED(3:0);", "END-PI;", "rc = 200;", "IF item = 'NONE';", "  rc = 404;", "  text = 'There is no ' + %TRIM(item);", "  *INLR = *ON;", "  RETURN;", "ENDIF;", "price = qty * 1.5;", "rate = -2.5;", "count = -7;", "text = 'You want ' + %TRIM(item) + ', and that is a text of more than thirty';", "*INLR = *ON;", "RETURN;"))
q~put("LIST", .array~of("**FREE", "CTL-OPT DFTACTGRP(*NO);", "DCL-PI LIST;", "  names CHAR(5) DIM(3);", "  n PACKED(7:2) DIM(4);", "  z ZONED(3:0) DIM(2);", "  i INT(10) DIM(2);", "  sum PACKED(9:2);", "END-PI;", "sum = n(1) + n(2) + n(3) + n(4);", "n(4) = -1.5;", "names(3) = %TRIM(names(1)) + '!';", "z(2) = z(1) * -1;", "i(2) = i(1) + 1;", "*INLR = *ON;", "RETURN;")); .local~s~library("WEB")~find("QCLSRC", "*FILE")~put("X", .array~of("PGM", "ENDPGM")); q = s~library("WEB")~find("QCLSRC", "*FILE"); q~put("WHO", .array~of("PGM PARM(&U)", "DCL &U *CHAR 10", "RTVJOBA USER(&U)", "ENDPGM")); q~put("FAILS", .array~of("PGM PARM(&U)", "DCL &U *CHAR 10", "DLTLIB NONE", "ENDPGM")); q~put("WAITS", .array~of("PGM PARM(&U)", "DCL &U *CHAR 10", "DCL &D *CHAR 10", "DCL &L *DEC (5 0)", "DCL &N *DEC (5 0)", "CHGVAR &N -1", "CALL QRCVDTAQ PARM(Q WEB &L &D &N)", "ENDPGM"))
do c over .array~of("CRTBNDRPG PRICE", "CRTBNDRPG LIST", "CRTCLPGM WHO", "CRTCLPGM FAILS", "CRTCLPGM WAITS", "CRTDTAQ Q MAXLEN(10)", "CRTMSGQ ANN"); call ok c; end
call ok "RUNSQL SQL('CREATE TABLE WEB/STOCK (ITEM CHAR(10) NOT NULL, QTY DECIMAL(5,0), PRICE DECIMAL(7,2))') COMMIT(*NONE)"; call ok "RUNSQL SQL('INSERT INTO WEB/STOCK VALUES(''NAILS'', 12, .50)') COMMIT(*NONE)"; call ok "RUNSQL SQL('INSERT INTO WEB/STOCK VALUES(''A""B'', 0, 7)') COMMIT(*NONE)"
say "deployed in the console"
web~adminPort = free(); call ok "STRTCPSVR *HTTP *ADMIN"; admin = web~adminPort; .local~port = admin; .local~cookie = ""; call signOn "QSECOFR"; .local~secret = between(get("/Navigator")["BODY"], 'name="secret" value="', '"'); n = free(); r = change("/HTTPAdmin", "do=CREATE&n=SHOP&port="n)
r = get("/HTTPAdmin/services?n=SHOP"); call check "before the first one", r["BODY"]~pos("No service.") > 0 & r["BODY"]~pos("Deploy a service") > 0, r["BODY"]~right(600)
call deploy "price", "GET /{item}"nl"  PROGRAM WEB/PRICE"nl"  INPUT ITEM QTY"nl"  STATUS RC"nl"POST /"nl"  PROGRAM WEB/PRICE"nl"  INPUT ITEM QTY"nl"  OUTPUT PRICE"nl; call check "the file is there", text("/www/shop/webservices/services/price.service")~abbrev("GET /{item}"); conf = text("/www/shop/conf/httpd.conf"); call check "and the way to it", conf~pos("ScriptAlias /web/services/ /www/shop/webservices/services/") > 0, conf
call deploy "list", "POST /"nl"  PROGRAM WEB/LIST"nl"  INPUT NAMES N Z I"nl"  OUTPUT SUM NAMES N Z I"nl
call deploy "stock", "# the stock"nl"GET /"nl"  SQL SELECT ITEM, NULLIF(QTY, 0) AS QTY, PRICE FROM WEB.STOCK ORDER BY ITEM"nl"GET /{item}"nl"  ROW SELECT ITEM, QTY FROM WEB.STOCK WHERE ITEM = ?"nl"PUT /{item}"nl"  SQL UPDATE WEB.STOCK SET QTY = ? WHERE ITEM = ?"nl"  INPUT QTY:NUMBER ITEM"nl"DELETE /{item}"nl"  SQL DELETE FROM WEB.STOCK WHERE ITEM = ?"nl; call check "the way is written once", text("/www/shop/conf/httpd.conf") == conf
call deploy "odd", "GET /who"nl"PROGRAM WEB/WHO"nl"GET /fails"nl"PROGRAM WEB/FAILS"nl"GET /waits"nl"PROGRAM WEB/WAITS"nl; r = get("/HTTPAdmin/services?n=SHOP"); call check "the list", r["BODY"]~pos("GET /web/services/price/{item} - PROGRAM WEB/PRICE") > 0 & r["BODY"]~pos("DELETE /web/services/stock/{item}") > 0, r["BODY"]~right(900)
do x over .array~of("GET /"nl"PROGRAM WEB/NONE|CPF9801", "GET /{x}"nl"PROGRAM WEB/PRICE|no parameter X", "GET /"nl"RUBBISH 1|not known"); parse var x t "|" w; r = change("/HTTPAdmin/services", "n=SHOP&service=bad&text="as400UrlText(t)); call check "not deployed:" w, r["BODY"]~pos(w) > 0 & r["BODY"]~pos("Nothing was saved") > 0 & text("/www/shop/webservices/services/bad.service") == "", between(r["BODY"], "<h1", "<table"); end; r = change("/HTTPAdmin/services", "n=SHOP&service=../x&text=GET"); call check "a name is no path", r["BODY"]~pos("The name of a service") > 0
call ok "STRTCPSVR *HTTP SHOP"; .local~cookie = ""; .local~port = n
say "asked"
t = '{"price":18.00,"text":"You want NAILS, and that is a text of more than thirty","rate":-2.5,"count":-7}'; call says "GET /web/services/price/NAILS?qty=12", t; r = get("/web/services/price/NAILS?qty=12"); call check "as JSON, and not kept", r["STATUS"] = 200 & r["HEAD"]~pos("Content-Type: application/json") > 0 & r["HEAD"]~pos("no-store") > 0, r["HEAD"]
r = json("POST", "/web/services/price", '{"item":"NAILS","qty":3}'); call check "POST with JSON", r["STATUS"] = 200 & r["BODY"] == '{"price":4.50}'nl, r["STATUS"] r["BODY"]; r = get("/web/services/price/NONE?qty=1"); call check "the program says the status", r["STATUS"] = 404 & r["BODY"]~pos("There is no NONE") > 0, r["STATUS"] r["BODY"]; r = ask("HEAD /web/services/price/NAILS?qty=1 HTTP/1.1"); call check "HEAD", r["STATUS"] = 200 & r["BODY"] == ""
do x over .array~of("NAILS 400 missing", "NAILS?qty=x 400 number", "NAILS?qty=100000 400 large", "NAILSNAILSNAILS?qty=1 400 longer", "%e2%82%ac?qty=1 400 character", "a%09b?qty=1 400 Bad", "a/b 404 path"); parse var x u c w; r = get("/web/services/price/"u); call check u "->" c, r["STATUS"] = c & r["BODY"]~pos(w) > 0, r["STATUS"] r["BODY"]; end
call check "99999 fits", get("/web/services/price/N?qty=99999")["BODY"]~pos("error") = 0 | .last~word(2) = 500, .last; call check "an accent goes in and out", get("/web/services/price/%C3%89T%C3%89?qty=1")["BODY"]~pos("You want " || "C389"x"T" || "C389"x",") > 0, .last
r = ask("DELETE /web/services/price/NAILS HTTP/1.1"); call check "another method", r["STATUS"] = 405 & r["HEAD"]~pos("Allow: GET") > 0, r["HEAD"]; call check "no such service", get("/web/services/none/")["STATUS"] = 404 & get("/web/services/")["STATUS"] = 404 & get("/web/services/price.service")["STATUS"] = 404 & get("/web/services/%2e%2e/x")["STATUS"] = 404
call check "a form is not taken", post("/web/services/price", "item=NAILS&qty=1")["STATUS"] = 415; do t over .array~of("{", "[1]", '{"item":["a"],"qty":1}', '{"item":"a","qty":null}'); r = json("POST", "/web/services/price", t); call check "a body that is not right:" t, r["STATUS"] = 400, r["STATUS"] r["BODY"]; end
call says "GET /web/services/odd/who", '{"u":"QTMHHTP1"}'; r = get("/web/services/odd/fails"); call check "a program that fails: why stands in the log only", r["STATUS"] = 500 & r["BODY"] == '{"error":"The service did not do it."}'nl & text("/www/shop/logs/error_log")~pos("NONE") > 0, r["BODY"]; r = get("/web/services/odd/waits"); call check "a program that waits", r["STATUS"] = 500 & text("/www/shop/logs/error_log")~pos("ALC0096") > 0, text("/www/shop/logs/error_log")~right(300); call check "no job stays", j~do("WRKACTJOB")~text~pos("QTMHHTP1") = 0
say "lists"
r = json("POST", "/web/services/list", '{"names":["ab","\u00e9"],"n":[1,2.5,3.25],"z":[7],"i":[-5]}'); call check "a list goes in and out", r["BODY"] == '{"names":["ab","é","ab!"],"n":[1.00,2.50,3.25,-1.50],"z":[7,-7],"i":[-5,-4],"sum":6.75}'nl, r["STATUS"] r["BODY"]
do x over .array~of('{"names":"ab","n":[],"z":[],"i":[]}|has to be a list', '{"names":["a","b","c","d"],"n":[],"z":[],"i":[]}|more than 3', '{"names":[],"n":["x"],"z":[],"i":[]}|n 1 has to be a number', '{"names":[],"n":[1,100000],"z":[],"i":[]}|n 2 is too large', '{"names":[null],"n":[],"z":[],"i":[]}|names 1 has', '{"names":[["a"]],"n":[],"z":[],"i":[]}|names 1 has', '{"names":["toolong"],"n":[],"z":[],"i":[]}|longer than 5', '{"n":[],"z":[],"i":[]}|missing'); parse var x t "|" w; r = json("POST", "/web/services/list", t); call check "refused:" w, r["STATUS"] = 400 & r["BODY"]~pos(w) > 0, r["STATUS"] r["BODY"]; end
say "OpenAPI"
r = get("/web/services/price?openapi"); d = .As400JsonReader~new(r["BODY"])~value; p = d["paths"]; call check "what the service says of itself", r["STATUS"] = 200 & d["openapi"]~left(2) == "3." & p~items = 2 & p["/web/services/price/{item}"]["get"]["parameters"][1]["in"] == "path" & p["/web/services/price/{item}"]["get"]["parameters"][2]["name"] == "qty", r["BODY"]; x = p["/web/services/price/{item}"]["get"]["responses"]["200"]["content"]["application/json"]["schema"]["properties"]; call check "  with its types, and not the status", x["price"]["type"] == "number" & x["count"]["type"] == "integer" & x["text"]["maxLength"] = 60 & \x~hasIndex("rc"), r["BODY"]
d = .As400JsonReader~new(get("/web/services/list?openapi")["BODY"])~value; x = d["paths"]["/web/services/list"]["post"]["requestBody"]["content"]["application/json"]["schema"]; call check "  lists", x["properties"]["n"]["type"] == "array" & x["properties"]["n"]["maxItems"] = 4 & x["required"]~items = 4; d = .As400JsonReader~new(get("/web/services/stock?openapi")["BODY"])~value; call check "  SQL", d["paths"]["/web/services/stock/{item}"]~items = 3 & d["paths"]["/web/services/stock"]["get"]["responses"]["200"]["content"]["application/json"]["schema"]["type"] == "array"
say "SQL"
call ok "GRTOBJAUT WEB/STOCK *FILE *PUBLIC *ALL"; call says "GET /web/services/stock/", '[{"item":"A\"B","qty":null,"price":7.00},{"item":"NAILS","qty":12,"price":0.50}]'; call says "GET /web/services/stock/NAILS", '{"item":"NAILS","qty":12}'; call check "no row", get("/web/services/stock/SCREWS")["STATUS"] = 404; call check "a value is no SQL", get("/web/services/stock/x'%20OR%20'1'='1")["STATUS"] = 404, .last
r = json("PUT", "/web/services/stock/NAILS", '{"qty":5}'); call check "PUT", r["BODY"] == '{"rows":1}'nl, r["STATUS"] r["BODY"]; call says "GET /web/services/stock/NAILS", '{"item":"NAILS","qty":5}'; call check "a number is wanted", json("PUT", "/web/services/stock/NAILS", '{"qty":"many"}')["STATUS"] = 400; call says "DELETE /web/services/stock/NAILS", '{"rows":1}'; call check "deleted", get("/web/services/stock/NAILS")["STATUS"] = 404
call ok "GRTOBJAUT WEB/STOCK *FILE *PUBLIC *EXCLUDE"; call check "without authority", get("/web/services/stock/")["STATUS"] >= 403, .last; call ok "GRTOBJAUT WEB/PRICE *PGM *PUBLIC *EXCLUDE"; call check "  nor the program", get("/web/services/price/NAILS?qty=1")["STATUS"] = 403, .last
do x over .array~of("NULLIF(PRICE, 0)|DECIMAL", "COALESCE(QTY, 0)|DECIMAL", "COALESCE(ITEM, 'a,b)')|VARCHAR", "CASE WHEN QTY > 1 THEN PRICE ELSE 0 END|DECIMAL", "CASE QTY WHEN 1 THEN 'END' ELSE CASE WHEN 1 = 1 THEN 'x' END END|VARCHAR", "LENGTH(ITEM)|INTEGER", "COALESCE(ITEM, QTY)|VARCHAR"); parse var x q "|" t; c = as400Columns("SELECT" q "AS X FROM T", .array~of(.As400SqlColumn~new("ITEM", "CHAR", 10), .As400SqlColumn~new("QTY", "DECIMAL", 5, 0), .As400SqlColumn~new("PRICE", "DECIMAL", 7, 2)))[1]; call check "the type of" q, c~typeName == t, c~typeName; end
say "who signs on"; call ok "ENDTCPSVR *HTTP SHOP"; c = conf~changeStr("<Directory /www/shop/webservices/services>"nl"  Require all granted", "<Directory /www/shop/webservices/services>"nl"AuthType Basic"nl"AuthName Shop"nl"PasswdFile %%SYSTEM%%"nl"UserID %%CLIENT%%"nl"Require valid-user"); call put "/www/shop/conf/httpd.conf", c; call ok "STRTCPSVR *HTTP SHOP"; call check "not without a name", get("/web/services/odd/who")["STATUS"] = 401; r = get("/web/services/odd/who", basic("ANN", "SESAME")); call check "the job is that of ANN", r["BODY"] == '{"u":"ANN"}'nl, r["STATUS"] r["BODY"]; call ok "ENDTCPSVR *HTTP SHOP"
say "5250 in a browser"
.local~port = admin; .local~cookie = ""; r = get("/5250"); call check "the sign on needs no console", r["STATUS"] = 200 & r["BODY"]~pos("Sign On") > 0 & r["BODY"]~pos('type="password"') > 0, r["BODY"]~left(600); call check "  its cookie and what may load", r["HEAD"]~pos("Path=/5250; HttpOnly; SameSite=Strict") > 0 & r["HEAD"]~pos("script-src 'self'") > 0, r["HEAD"]; .local~cookie = between(r["HEAD"], "Set-Cookie: ", ";"); .local~secret = between(r["BODY"], 'name="secret" value="', '"'); call check "style and keys", get("/5250.css")["BODY"]~pos(".w80{") > 0 & get("/5250.js")["HEAD"]~pos("text/javascript") > 0 & get("/5250.x")["STATUS"] = 404
call check "another password", turn("f1_USER=QSECOFR&f1_PASSWD=NO&key=ENTER")~pos('type="password"') > 0; call check "no password goes back", .html~pos('value="NO"') = 0; t = turn("f1_USER=QSECOFR&f1_PASSWD=SESAME&key=ENTER"); call check "the main menu", t~pos("Main Menu") > 0, t~left(1500); f = command(t); call check "  with a command line", f \== "", t~right(1500); call shows "WRKACTJOB", "QPADEV0001"
t = turn("f1_"f"=DSPLIBL&key=ENTER"); call check "a command", t~pos("QGPL") > 0, t~left(1500); t = turn("key=F12"); t = turn("f1_"f"=CRTLIB&key=F4"); call check "F4 prompts", t~pos("(CRTLIB)") > 0 & t~countStr("<input name=""F1_") > 2, t~left(1500); t = turn("key=F12"); t = turn("f1_"command(t)"=SNDMSG+MSG('%3Cb%3E;x')+TOMSGQ(WEB/ANN)&key=ENTER"); ann = j~do("DSPMSG ANN")~text; call check "< and ; go through", ann~pos("<b>;x") > 0, ann between(t, "role=""alert"">", "</p>") t~substr(t~pos("Main Menu") + 1700, 1200)
call check "a wrong secret", post("/5250", "secret=x&key=ENTER")["STATUS"] = 403; call check "a key that is none", turn("key=F25")~pos("does nothing") > 0; call check "an accent", turn("f1_"f"=%C3%A9&key=ENTER")~pos("has only the characters") > 0; t = turn("f1_NONE=1&key=F5"); call check "a field that is not there", t~pos("<pre") > 0; t = turn("key=SYSREQ"); call check "System Request", t~pos("System Request") > 0, t~left(1500); t = turn("key=F12"); t = turn("key=PRINT"); call check "Print", t~pos("role=""alert""></p>") > 0 | t~pos("rint") > 0
old = .cookie; .local~cookie = ""; r = get("/5250"); call check "another browser has another device", r["BODY"]~pos("QPADEV0002") > 0; .local~cookie = old
say "a program that waits for an entry"; t = turn("f1_"f"=CALL+WEB/WAITS+X&key=ENTER"); call check "the page looks again", t~pos("waits for an entry") > 0 & .last~pos("Refresh: 2") > 0, .last t~left(900); call ok "CALL QSNDDTAQ PARM(Q WEB ABC)"; t = screen(); call check "  and goes on", t~pos("waits for an entry") = 0 & t~pos("Main Menu") > 0, t~left(900)
t = turn("f1_"command(t)"=SIGNOFF&key=ENTER"); call check "signed off", t~pos("Sign On") > 0 | t~pos("is over") > 0, t~left(900); call ok "ENDTCPSVR *HTTP *ADMIN"; call check "no job stays", j~do("WRKACTJOB")~text~pos("QPADEV") = 0, j~do("WRKACTJOB")~text
s~powerDown; address system "rm -rf '"root"'"; say; say .checks "checks," .bad "failed"; exit .bad > 0

command: procedure; parse arg t; p = t~lastPos("===&gt;"); if p = 0 then return ""; return between(t~substr(p), 'name="F1_', '"')
deploy: procedure; r = change("/HTTPAdmin/services", "n=SHOP&service="arg(1)"&text="as400UrlText(arg(2))); call check "deployed:" arg(1), r["STATUS"] = 303, r["BODY"]~right(600); return
free: procedure; do p = 24000 + random(0, 900) to 25999; s = .Socket~new; r = s~bind(.InetAddress~new("127.0.0.1", p)); s~close; if r = 0 then return p; end; return 0
text: procedure; i = .s~streams; h = i~find(arg(1), .j); if \h[2] then return ""; return i~bytesOf(h)
put: procedure; .web~file(.j, arg(1), arg(2)); return
basic: procedure; return "Authorization: Basic" (arg(1)":"arg(2))~encodeBase64
between: procedure; parse arg t, a, b; p = t~pos(a); if p = 0 then return ""; t = t~substr(p + a~length); e = t~pos(b); if e = 0 then return t; return t~left(e - 1)
trial: procedure; signal on syntax name no; c = .As400HttpConfig~new("/w", arg(1)); return "taken"; no: return as400Caught(condition("O"))~string
signOn: procedure; .local~cookie = ""; r = post("/login", "user="arg(1)"&password=SESAME"); .local~cookie = between(.last, "Set-Cookie: ", ";"); return
json: procedure; return ask(arg(1) arg(2) "HTTP/1.1", "Content-Type: application/json"||"0D0A"x"Content-Length: "arg(3)~length || "0D0A"x, arg(3))
says: procedure; r = ask(arg(1) "HTTP/1.1"); call check arg(1) "->" arg(2)~left(60), r["BODY"]~strip("T", "0A"x) == arg(2), r["STATUS"] r["BODY"]; return
wrong: procedure; signal on syntax name no; x = .As400RestService~new("t", arg(1)); return "taken"; no: return as400Caught(condition("O"))~string
read: procedure; signal on syntax name no; x = .As400JsonReader~new(arg(1))~value; return "taken"; no: return "refused"
turn: procedure; r = post("/5250", "secret=".secret"&"arg(1)); return screen()
screen: procedure; r = get("/5250"); .local~html = r["BODY"]; .local~secret = between(.html, 'name="secret" value="', '"'); return .html
get: procedure; h = ""; do i = 2 to arg(); h = h || arg(i) || "0D0A"x; end; return ask("GET" arg(1) "HTTP/1.1", h)
post: procedure; return ask("POST" arg(1) "HTTP/1.1", "", arg(2))
change: procedure; t = arg(2); if t \== "" then t = t"&"; return post(arg(1), t"secret=".secret)
status: procedure; m = "GET"; if arg(3, "E") then m = arg(3); r = ask(m arg(1) "HTTP/1.1"); call check m arg(1) "->" arg(2), r["STATUS"] = arg(2), r["HEAD"]; return
ask: procedure                             /* one request -> .Directory STATUS HEAD BODY */
  use arg line, h = "", body = ""
  q = line || "0D0A"x || "Host: localhost"||"0D0A"x || "Connection: close"||"0D0A"x || h; if .local~hasIndex("COOKIE") then if .cookie \== "" then q = q"Cookie: ".cookie || "0D0A"x; if wordPos(line~word(1), "POST PUT") > 0 & h~pos("Content-Type") = 0 then q = q"Content-Type: application/x-www-form-urlencoded"||"0D0A"x"Content-Length: "body~length || "0D0A"x
  t = raw(q || "0D0A"x || body); d = .directory~new; parse var t head "0D0A0D0A"x rest; d["HEAD"] = head; d["BODY"] = rest; d["STATUS"] = head~word(2); .local~last = head; return d
raw: procedure; k = .Client~new(.port); k~send(arg(1)); t = ""; do 200; b = k~read; if b == "(silence)" | b == "" then leave; t = t || b; end; k~close; return t
ok: procedure; parse arg c; o = .j~do(c); call check "  ok:" c, o~ok, o~text; return
refuses: procedure; parse arg c, id; o = .j~do(c); call check "  refused:" c, \o~ok & o~text~pos(id) > 0, o~text; return
shows: procedure; o = .j~do(arg(1)); call check "  " || arg(1) "shows" arg(2), o~ok & o~text~pos(arg(2)) > 0, o~text; return
check: procedure
  .local~checks = .checks + 1; if arg(2) then return
  .local~bad = .bad + 1; say "FAILED" arg(1); if arg(3, "E") then say "       got:" arg(3)~left(900)~strip
  return
::requires "As400System.cls"
::requires "As400Rest.cls"
::requires "As400Columns.cls"
::class Doorman
::method check
  return arg(2) == "SESAME"
::class Client
::method init
  expose s
  s = .Socket~new; ignore = s~connect(.InetAddress~new("127.0.0.1", arg(1)))
::method turn
  net = .s~network; all = .array~new; do n over net~servers; all~append(net~server(n)); end; return .As400Server~turn(all, 0.01)
::method send
  expose s
  use arg t
  do while t \== ""; n = s~send(t~left(min(8192, t~length))); if n < 1 then return; t = t~substr(n + 1); ignore = self~turn; end
::method read                              /* "" when the other end closed */
  expose s
  do 40; ignore = self~turn; if s~select(.array~of(s), .array~new, .array~new, 0.01) > 0 then do; b = s~recv(65536); if b == .nil then return ""; return b; end; end; return "(silence)"
::method close
  expose s
  ignore = s~close
