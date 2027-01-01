/* test_http.rex - HTTP server instances, CGI by RPG and REXX, and the web console, over real sockets of this machine.  Architecture: Tom Dyer.  Code: Claude (Opus 5.6). */
.local~checks = 0; .local~bad = 0; nl = "0A"x; here = filespec("location", .context~package~name)
root = SysTempFileName("/tmp/as400-test-??????"); s = .As400System~new(root); .local~s = s; j = s~newJob("H", "QSECOFR"); .local~j = j; net = s~network
call refuses "STRTCPSVR *HTTP HTTPSVR(APACHEDFT)", "ALC0021"; web = .As400Web~new(s, .Doorman~new); net~web = web; .local~web = web
say "instances"
call refuses "STRTCPSVR *HTTP NONE", "HTP8008"; f = s~library("QUSRSYS")~find("QATMHINSTC", "*FILE"); call check "QUSRSYS/QATMHINSTC has APACHEDFT", f~member("APACHEDFT")[1] == "-apache -d /www/apachedft -f conf/httpd.conf -AutoStartN"
do c over .array~of("CRTLIB WEB", "CHGCURLIB WEB", "CRTSRCPF QRPGLESRC", "CRTSRCPF QREXSRC", "CRTUSRPRF ANN", "CRTUSRPRF BOB", "CRTSRCPF QCLSRC"); call ok c; end
ignore = s~attachSource(j, here"../examples/WEB/STOCKWEB.rpgle", .As400Qualified~new("WEB/QRPGLESRC")); ignore = s~attachSource(j, here"../examples/WEB/HELLO.rexx", .As400Qualified~new("WEB/QREXSRC")); call ok "CRTBNDRPG STOCKWEB"
rx = s~library("WEB")~find("QREXSRC", "*FILE")
rx~put("MOVED", .array~of("say 'Location: /other'", "say ''")); rx~put("STATUS", .array~of("say 'Status: 404 Gone'", "say 'Content-Type: text/plain'", "say ''", "say 'no such thing'")); rx~put("NOHEAD", .array~of("say 'hello'")); rx~put("FAILS", .array~of("say 1 / 0")); rx~put("SPLIT", .array~of("say 'Content-Type: text/plain'", "say 'X-A: 1' || '0D'x || 'Set-Cookie: a=b'", "say ''"))
rx~put("ENV", .array~of("say 'Content-Type: text/plain'", "say ''", "say 'proxy['getenv('HTTP_PROXY')'] auth['getenv('HTTP_AUTHORIZATION')'] user['getenv('REMOTE_USER')'] info['getenv('PATH_INFO')'] script['getenv('SCRIPT_NAME')'] set['getenv('COLOUR')'] agent['getenv('HTTP_USER_AGENT')']'", "'RTVJOBA USER(&U)'", "say 'job' u"))
web~create(j, "SHOP", 0 + free()); p = s~streams; c = text("/www/shop/conf/httpd.conf")
c = c || "ScriptAlias /cgi-bin/ /QSYS.LIB/WEB.LIB/"nl"ScriptAlias /rexx/ /QSYS.LIB/WEB.LIB/QREXSRC.FILE/"nl"ScriptAlias /shut/ /QSYS.LIB/QGPL.LIB/"nl"Alias /papers/ /home/papers/"nl"SetEnv COLOUR blue"nl"<Directory /QSYS.LIB/WEB.LIB>"nl"Order allow,deny"nl"Allow from all"nl"</Directory>"nl"<Directory /home/papers>"nl"Options +Indexes"nl"Require all granted"nl"</Directory>"nl
c = c || "<Directory /www/shop/htdocs/staff>"nl"AuthType Basic"nl'AuthName "Staff only"'nl"PasswdFile %%SYSTEM%%"nl"UserID %%CLIENT%%"nl"Require user ann"nl"</Directory>"nl"<Directory /www/shop/htdocs/shut>"nl"Require all denied"nl"</Directory>"nl; call put "/www/shop/conf/httpd.conf", c
do d over .array~of("/home/papers", "/www/shop/htdocs/staff", "/www/shop/htdocs/shut", "/www/shop/htdocs/empty"); call ok "CRTDIR '"d"'"; end; call put "/home/papers/a & b.txt", "paper"nl; call put "/www/shop/htdocs/staff/index.html", "for the staff"; call put "/www/shop/htdocs/shut/x.txt", "secret"; call put "/www/shop/htdocs/mine.txt", "only mine"; s~streams~record(s~streams~find("/www/shop/htdocs/mine.txt", j), "QSECOFR", "0600"); call put "/www/shop/htdocs/style.css", "p{}"
call ok "STRTCPSVR *HTTP SHOP"; .local~port = net~server("*HTTP/SHOP")~portAt("127.0.0.1"); call refuses "STRTCPSVR *HTTP SHOP", "HTP8015"; call shows "WRKACTJOB", "QHTTPSVR   SHOP       QTMHHTTP"; call shows "WRKNET", "127.0.0.1:".port
say "files"
r = get("/"); call check "the first page", r["STATUS"] = 200 & r["BODY"]~pos("The HTTP server SHOP") > 0 & r["HEAD"]~pos("Content-Type: text/html") > 0, r["HEAD"]; when = between(r["HEAD"], "Last-Modified: ", "0D"x); call check "not again", get("/", "If-Modified-Since:" when)["STATUS"] = 304; call check "a date as RFC 9110 has it", when~length = 29 & when~right(4) == " GMT" & when~substr(4, 2) == ", ", when
call check "HEAD has no body", ask("HEAD /style.css HTTP/1.1")["BODY"] == "" & .last~pos("Content-Length: 3") > 0, .last; call check "its type", get("/style.css")["HEAD"]~pos("Content-Type: text/css") > 0
do x over .array~of("/none 404", "/staff 401", "/empty 301", "/papers 404", "/empty/ 403", "/shut/x.txt 403", "/mine.txt 403", "/papers/../../etc/passwd 400", "/%2e%2e/conf/httpd.conf 400", "/papers/%2e%2e/%2e%2e/conf 400", "/a%00b 400", "/style.css/x 404", "/papers/ 200", "/papers/a%20%26%20b.txt 200"); parse var x u c; call status u, c; end
r = get("/papers/"); call check "a directory as a list", r["BODY"]~pos('<a href="./a%20%26%20b.txt">a &amp; b.txt</a>') > 0, r["BODY"]; r = get("/papers/../style.css"); call check ".. within stays within", r["STATUS"] = 200 & r["BODY"] == "p{}"
r = get("/staff/"); call check "401 and the realm", r["STATUS"] = 401 & r["HEAD"]~pos('WWW-Authenticate: Basic realm="Staff only"') > 0, r["HEAD"]; call check "ANN comes in", get("/staff/", basic("ann", "SESAME"))["BODY"] == "for the staff"; call check "BOB does not", get("/staff/", basic("BOB", "SESAME"))["STATUS"] = 401; call check "nor ANN with another password", get("/staff/", basic("ANN", "X"))["STATUS"] = 401; call status "/style.css", 405, "POST"; call status "/style.css", 405, "DELETE"; call status "/style.css", 501, "PATCH"
say "the protocol"
do x over .array~of("GET / HTTP/2.0|505", "GET  / HTTP/1.1|400", "get / HTTP/1.1|400", "GET /|400", "GET x HTTP/1.1|400", "GET / HTTP/1.1"||"0D0A"x"Host: a"||"0D0A"x"Content-Length: 5"||"0D0A"x"Content-Length: 6|400", "GET / HTTP/1.1"||"0D0A"x"Host: a"||"0D0A"x"Transfer-Encoding: chunked|501", "GET / HTTP/1.1"||"0D0A"x"Host: a"||"0D0A"x"Content-Length: 9999999|413", "GET / HTTP/1.1"||"0D0A"x"Host: a"||"0D0A"x"Content-Length: +5|400", "GET / HTTP/1.1"||"0D0A"x" folded: x|400", "GET /" || copies("a", 9000) "HTTP/1.1"||"0D0A"x"Host: a|414", "GET / HTTP/1.1"||"0D0A"x"X: "copies("a", 17000)"|431")
  parse var x q "|" n; r = raw(q || "0D0A0D0A"x); call check q~left(40)~translate("..", "0D0A"x) "->" n, r~substr(10, 3) == n, r~left(60); end; r = raw("GET / HTTP/1.1"||"0D0A0D0A"x); call check "HTTP/1.1 without Host", r~substr(10, 3) == 400
r = raw("GET /style.css HTTP/1.1"||"0D0A"x"Host: a"||"0D0A0D0A"x || "GET /none HTTP/1.1"||"0D0A"x"Host: a"||"0D0A"x"Connection: close"||"0D0A0D0A"x); call check "two requests at once, two answers", r~countStr("HTTP/1.1 ") = 2 & r~pos("200 OK") > 0 & r~pos("404") > 0, r
k = .Client~new(.port); k~send("POST /rexx/HELLO.MBR HTTP/1.1"||"0D0A"x"Host: a"||"0D0A"x"Expect: 100-continue"||"0D0A"x"Content-Length: 5"||"0D0A0D0A"x); call check "100 Continue", k~read == "HTTP/1.1 100 Continue"||"0D0A0D0A"x; k~send("a"); ignore = k~turn; k~send("=bcd"); r = k~read; call check "  a body in two pieces", r~pos("The form is a=bcd") > 0, r; k~close
say "CGI"
r = get("/cgi-bin/STOCKWEB.PGM?hammer+1"); call check "RPG", r["STATUS"] = 200 & r["BODY"] == "<p>You asked for hammer+1</p>"nl, r["BODY"]; call check "%%EBCDIC%%: a hexadecimal value is one of EBCDIC", get("/cgi-bin/stockweb.pgm?a%41")["BODY"]~pos("a%C1") > 0
r = post("/rexx/HELLO.MBR?q=1", "name=Ann&x=%C3%A9"); call check "REXX", r["BODY"]~pos("method POST"nl"The query is q=1"nl"The form is name=Ann&x=%C3%A9") > 0, r["BODY"]
r = get("/rexx/ENV.MBR/a/b", "Proxy: evil:1", basic("ANN", "SESAME"), "User-Agent: test"); call check "the environment", r["BODY"] == "proxy[] auth[] user[] info[/a/b] script[/rexx/ENV.MBR] set[blue] agent[test]"nl"job QTMHHTP1"nl, r["BODY"]
r = get("/rexx/MOVED.MBR"); call check "Location alone is 302", r["STATUS"] = 302 & r["HEAD"]~pos("Location: /other") > 0, r["HEAD"]; r = get("/rexx/STATUS.MBR"); call check "Status", r["STATUS"] = 404 & r["BODY"] == "no such thing"nl; r = get("/rexx/SPLIT.MBR"); call check "no second header out of one", r["HEAD"]~pos("0A"x"Set-Cookie") = 0, r["HEAD"]
do x over .array~of("/rexx/NOHEAD.MBR 500", "/rexx/FAILS.MBR 500", "/rexx/NONE.MBR 404", "/cgi-bin/NONE.PGM 404", "/cgi-bin/QREXSRC.FILE 404", "/cgi-bin/A)X(.PGM 500", "/shut/X.PGM 403"); parse var x u c; call status u, c; end
call check "no job of a request stays", j~do("WRKACTJOB")~text~pos("QTMHHTP1") = 0; l = text("/www/shop/logs/error_log"); call check "the error log says why", l~pos("/rexx/FAILS.MBR: ") > 0 & l~pos("CPF7CFD") > 0 & l~pos("no empty line behind its headers") > 0, l~right(500); l = text("/www/shop/logs/access_log"); call check "the access log", l~pos('"GET /style.css HTTP/1.1" 200 3 ') > 0 & l~pos(" ann [") + l~pos(" ANN [") > 0, l~left(300)
say "QtmhCvtDb"
call ok "CRTSRCPF QDDSSRC"; s~library("WEB")~find("QDDSSRC", "*FILE")~put("ORDERF", .array~of("     A          R ORDERR", "     A            ITEM          10A", "     A            QTY            5S 0")); s~library("WEB")~find("QDDSSRC", "*FILE")~put("FORMF", .array~of("     A          R FORMR", "     A            ITEM           5A", "     A            PRICE          7P 2", "     A            CODE           9B 0")); call ok "CRTPF ORDERF SRCFILE(QDDSSRC)"; call ok "CRTPF FORMF SRCFILE(QDDSSRC)"; ignore = s~attachSource(j, here"../examples/WEB/ORDERWEB.rpgle", .As400Qualified~new("WEB/QRPGLESRC")); call ok "CRTBNDRPG ORDERWEB"
r = get("/cgi-bin/ORDERWEB.PGM?item=CLAW+%48AM&qty=3"); call check "a form as a record", r["BODY"] == "item CLAW HAM   qty 00003"nl, r["STATUS"] r["BODY"]; r = get("/cgi-bin/ORDERWEB.PGM?item=NAILS"); call check "  with a field missing", r["BODY"]~pos("qty 00000 not as") > 0, r["BODY"]
do x over .array~of("MIXED item=a%C3%89&price=-1.5&code=7|81714040400000150D00000007|0", "MIXED ?item=a&price=1&code=1|81404040400000100F00000001|0", "MIXED item=a|81404040400000000F00000000|-1", "MIXED item=a&price=1&code=1&x=2|81404040400000100F00000001|-2", "MIXED item=a&x=2|81404040400000000F00000000|-3", "MIXED item=a&price=one&code=1|81404040400000000F00000001|-4", "MIXED item=a&price=99999999&code=1|81404040400000000F00000001|-4", "MIXED item=abcdefg&item=b&price=&code=1||", "BINARY item=a||-6", "NONE item=a||-5"); parse var x m t "|" h "|" c; if h c = "" then iterate
  cg = .nil; if m \== "NONE" then cg = .FakeCgi~new(m); k = s~newJob("K", "QSECOFR"); k~cgi = cg; b = as400To037(t); a = .As400CgiApis~call(k, "QtmhCvtDb", .array~of(as400To037("FORMF     WEB       "), b, b~length~d2c(4), copies("00"x, 20), 20~d2c(4), "00000000"x, "00000000"x, "0000001000000000"x || copies("00"x, 8)))["PARAMETERS"]; if a[4] == .nil then a[4] = copies("00"x, 20); w = ""; if h \== "" then w = h~x2c; call check "QtmhCvtDb" m t, a[4] == w~left(20, "00"x) & a[7]~c2d(4) = c & a[6]~c2d = w~length, a[4]~c2x a[7]~c2d(4) a[6]~c2d; end
a = .As400CgiApis~call(k, "QtmhCvtDb", .array~of(as400To037("NOFILE    WEB       "), b, b~length~d2c(4), copies("00"x, 20), 20~d2c(4), "00000000"x, "00000000"x, "00000000"x)); call check "  no such file", a["ID"] == "CPF9801", a["ID"]
call ok "GRTOBJAUT STOCKWEB *PGM *PUBLIC *EXCLUDE"; call status "/cgi-bin/STOCKWEB.PGM", 403
call ok "ENDTCPSVR *HTTP SHOP"; call check "ended", \net~serving("*HTTP/SHOP") & j~do("WRKACTJOB")~text~pos("QHTTPSVR") = 0; call refuses "ENDTCPSVR *HTTP SHOP", "HTP8016"
say "a configuration that is not understood"
do x over .array~of("Listen 80"nl"Listen 81|second Listen", "DocumentRoot /x|no Listen", "Listen 80|no DocumentRoot", "Listen 99999|65535", "Listen 80"nl"Rubbish on|directive Rubbish", "Listen 80"nl"<Location /x>|not modelled", "<Directory /x>"nl"Listen 80|within <Directory>", "<Directory /x>|has no end", "</Directory>|without its begin", "<Directory /x>"nl"Require ip 10|Require takes", "<Directory /x>"nl"Allow from 10.0|no addresses", "<Directory /x>"nl"AuthType Digest|Basic", "Listen 80"nl"DocumentRoot /a/../b|with ..", "ScriptAlias /x|takes /url/", 'DirectoryIndex "a|quote', "CGIConvMode EBCDIC|takes")
  parse var x t "|" n; r = trial(t); call check "refused:" n, r~abbrev("HTP8010") & r~pos(n) > 0, r; end
q = .As400HttpConfig~new("/w", "Listen *:80"nl"DocumentRoot /d"nl"<Directory />"nl"Require all denied"nl"</Directory>"nl"<Directory /d>"nl"Order deny,allow"nl"Deny from all"nl"</Directory>"nl"<Directory /d/open>"nl"Require all granted"nl"</Directory>"); call check "the longer path counts, not the later line", \q~rulesFor("/d/x")["ALLOWED"] & q~rulesFor("/D/OPEN/x")["ALLOWED"] & \q~rulesFor("/d/opened")["ALLOWED"] & \q~rulesFor("/etc")["ALLOWED"]; q = .As400HttpConfig~new("/w", "Listen 80"nl"DocumentRoot /d"); call check "without a word nothing is open", \q~rulesFor("/d")["ALLOWED"]
say "the web console"
web~adminPort = free(); call ok "STRTCPSVR *HTTP *ADMIN"; .local~port = web~adminPort; .local~cookie = ""; r = get("/"); call check "first the sign on", r["STATUS"] = 303 & r["HEAD"]~pos("Location: /login") > 0; call check "  for each page", get("/Navigator/jobs")["STATUS"] = 303 & get("/HTTPAdmin/edit?n=SHOP")["STATUS"] = 303; call check "a wrong password", post("/login", "user=QSECOFR&password=NO")["BODY"]~pos("not right") > 0 & .last~pos("Set-Cookie") = 0
call signOn "QSECOFR"; call check "the cookie is for no script and no other site", .last~pos("HttpOnly; SameSite=Strict") > 0; r = get("/Navigator"); call check "the system", r["STATUS"] = 200 & r["BODY"]~pos("<h1>System</h1>") > 0 & r["HEAD"]~pos("default-src 'none'") > 0 & r["HEAD"]~pos("no-store") > 0, r["HEAD"]; .local~secret = between(r["BODY"], 'name="secret" value="', '"')
do x over .array~of("jobs|/QPADMIN", "output|Spooled|No spooled", "messages|CPF1107", "objects|>WEB</a>", "objects?lib=WEB|STOCKWEB", "users|QSECOFR", "files|>www/</a>", "files?path=/www/shop/conf/httpd.conf|ScriptAlias", "network|127.0.0.1", "sql|SYSTABLES", "command|CL command", "job?n=H|WRKNET"); parse var x u "|" w "|" v; r = get("/Navigator/"u); call check "/Navigator/"u, r["STATUS"] = 200 & (r["BODY"]~pos(w) > 0 | (v \== "" & r["BODY"]~pos(v) > 0)) & r["BODY"]~pos("ALC9999") = 0, r["BODY"]~right(600); end
call check "what is not there", get("/Navigator/none")["STATUS"] = 404 & get("/x")["STATUS"] = 404
r = change("/Navigator/command", "cmd=CRTUSRPRF+CAROL+TEXT('%3Cb%3E')"); call check "a command", r["BODY"]~pos("CAROL") > 0 & s~qsys~find("CAROL", "*USRPRF") \== .nil, r["BODY"]~right(300); call check "text is text", get("/Navigator/users")["BODY"]~pos("&lt;b&gt;") > 0 & get("/Navigator/users")["BODY"]~pos("<b>") = 0
r = post("/Navigator/command", "cmd=DLTUSRPRF+CAROL&secret=wrong"); call check "without the secret of the session nothing is changed", r["STATUS"] = 403 & s~qsys~find("CAROL", "*USRPRF") \== .nil; r = change("/Navigator/command", "cmd=DSPOBJD+NONE"); call check "a command that fails", r["BODY"]~pos('<pre class="bad">') > 0, r["BODY"]~right(300)
call ok "CRTPF WEB/T RCDLEN(10)"; r = change("/Navigator/sql", "sql=INSERT+INTO+WEB.T+VALUES('%3Ci%3E')"); call check "SQL changes", r["BODY"]~pos("Rows changed: 1") > 0, r["BODY"]~right(400); r = change("/Navigator/sql", "sql=SELECT+*+FROM+WEB.T"); call check "  and reads", r["BODY"]~pos("<td>&lt;i&gt;") > 0 & r["BODY"]~pos("1 row.") > 0, r["BODY"]~right(400); call check "  and says what is wrong", change("/Navigator/sql", "sql=SELECT+*+FROM+WEB.NONE")["BODY"]~pos('class="bad"') > 0, .last
ignore = s~library("QGPL")~find("QPRINT", "*OUTQ")~spool("LIST", j~string, .array~of("one <line>")); n = s~library("QGPL")~find("QPRINT", "*OUTQ"); r = get("/Navigator/output"); k = between(r["BODY"], "/Navigator/paper?q=QGPL/QPRINT&amp;n=", '"'); r = get("/Navigator/paper?q=QGPL/QPRINT&n="k); call check "a spooled file", r["BODY"]~pos("one &lt;line&gt;") > 0, r["BODY"]~right(300); r = get("/Navigator/paper.svg?q=QGPL/QPRINT&n="k); call check "  as paper", r["HEAD"]~pos("image/svg+xml") > 0 & r["BODY"]~left(4) == "<svg", r["HEAD"]
r = change("/Navigator/output", "q=QGPL/QPRINT&n="k); call check "  deleted", r["STATUS"] = 303 & get("/Navigator/output")["BODY"]~pos(">LIST</a>") = 0; call check "a name is no command", change("/Navigator/jobs", "job=H)+DLTLIB(WEB")["STATUS"] = 400; r = get("/Navigator/download?path=/home/papers/a%20%26%20b.txt"); call check "download", r["BODY"] == "paper"nl & r["HEAD"]~pos("attachment") > 0, r["HEAD"]
say "HTTP servers in the console"
n = free(); r = change("/HTTPAdmin", "do=CREATE&n=NEW&port="n); call check "created", web~names~hasItem("NEW"), get("/HTTPAdmin")["BODY"]~right(500); r = change("/HTTPAdmin", "do=START&n=NEW"); call check "started", net~serving("*HTTP/NEW"); k = .port; .local~port = n; call check "  and it serves", get("/")["BODY"]~pos("NEW of ALCHEMY4 works") > 0; .local~port = k
r = change("/HTTPAdmin/edit", "n=NEW&text=Listen+80%0D%0ARubbish+1"); call check "what would not start is not saved", r["BODY"]~pos("Nothing was saved") > 0 & text("/www/new/conf/httpd.conf")~pos("Rubbish") = 0, r["BODY"]~right(300); r = change("/HTTPAdmin/edit", "n=NEW&text=Listen+80%0D%0ADocumentRoot+/x"); call check "what would is", text("/www/new/conf/httpd.conf") == "Listen 80"nl"DocumentRoot /x"nl; r = change("/HTTPAdmin", "do=STOP&n=NEW"); call check "stopped", \net~serving("*HTTP/NEW")
say "who may"
old = .cookie; oldSecret = .secret; call signOn "ANN"; .local~secret = between(get("/Navigator")["BODY"], 'name="secret" value="', '"'); r = get("/HTTPAdmin"); call check "ANN sees the servers and no button", r["BODY"]~pos("needs the special authority") > 0 & r["BODY"]~pos(">Start<") = 0; r = change("/HTTPAdmin", "do=START&n=NEW"); call check "  nor does it help to send one", \net~serving("*HTTP/NEW"); r = change("/HTTPAdmin/edit", "n=NEW&text=Listen+1%0ADocumentRoot+/y"); call check "  nor to write one", text("/www/new/conf/httpd.conf")~pos("/y") = 0
r = change("/Navigator/command", "cmd=CRTUSRPRF+EVE+SPCAUT(*ALLOBJ)"); call check "  nor a command", s~qsys~find("EVE", "*USRPRF") == .nil; call check "a file of somebody else", get("/Navigator/files?path=/www/shop/htdocs/mine.txt")["BODY"]~pos("CPFA09C") > 0 & get("/Navigator/download?path=/www/shop/htdocs/mine.txt")["STATUS"] = 404; call check "the secret of another session", post("/Navigator/command", "cmd=DSPLIBL&secret="oldSecret)["STATUS"] = 403
r = change("/logout", ""); call check "signed off", r["STATUS"] = 303 & get("/Navigator")["STATUS"] = 303; .local~cookie = old; .local~secret = oldSecret; call check "QSECOFR is still there", get("/Navigator")["STATUS"] = 200
do 5; ignore = post("/login", "user=QSECOFR&password=GUESS"); end; r = post("/login", "user=QSECOFR&password=SESAME"); call check "five wrong passwords: nobody from there for a while", r["STATUS"] = 429, r["HEAD"]
call ok "ENDTCPSVR *HTTP *ADMIN"; call check "no job stays", j~do("WRKACTJOB")~text~pos("QPADMIN") = 0
say "programs without a server"; r = j~do("CALL STOCKWEB"); call check "QtmhWrStout writes for the person", r~text~pos("You asked for") > 0, r~text
s~powerDown; s = .As400System~new(root); .local~s = s; j = s~newJob("H", "QSECOFR"); .local~j = j; s~network~web = .As400Web~new(s, .Doorman~new); call check "after a restart the instances are there", s~network~web~names~hasItem("SHOP"); s~powerDown; address system "rm -rf '"root"'"
say; say .checks "checks," .bad "failed"; exit .bad > 0

free: procedure; do p = 24000 + random(0, 900) to 25999; s = .Socket~new; r = s~bind(.InetAddress~new("127.0.0.1", p)); s~close; if r = 0 then return p; end; return 0
text: procedure; i = .s~streams; h = i~find(arg(1), .j); if \h[2] then return ""; return i~bytesOf(h)
put: procedure; .web~file(.j, arg(1), arg(2)); return
basic: procedure; return "Authorization: Basic" (arg(1)":"arg(2))~encodeBase64
between: procedure; parse arg t, a, b; p = t~pos(a); if p = 0 then return ""; t = t~substr(p + a~length); e = t~pos(b); if e = 0 then return t; return t~left(e - 1)
trial: procedure; signal on syntax name no; c = .As400HttpConfig~new("/w", arg(1)); return "taken"; no: return as400Caught(condition("O"))~string
signOn: procedure; .local~cookie = ""; r = post("/login", "user="arg(1)"&password=SESAME"); .local~cookie = between(.last, "Set-Cookie: ", ";"); return
get: procedure; h = ""; do i = 2 to arg(); h = h || arg(i) || "0D0A"x; end; return ask("GET" arg(1) "HTTP/1.1", h)
post: procedure; return ask("POST" arg(1) "HTTP/1.1", "", arg(2))
change: procedure; t = arg(2); if t \== "" then t = t"&"; return post(arg(1), t"secret=".secret)
status: procedure; m = "GET"; if arg(3, "E") then m = arg(3); r = ask(m arg(1) "HTTP/1.1"); call check m arg(1) "->" arg(2), r["STATUS"] = arg(2), r["HEAD"]; return
ask: procedure                             /* one request -> .Directory STATUS HEAD BODY */
  use arg line, h = "", body = ""
  q = line || "0D0A"x || "Host: localhost"||"0D0A"x || "Connection: close"||"0D0A"x || h; if .local~hasIndex("COOKIE") then if .cookie \== "" then q = q"Cookie: ".cookie || "0D0A"x; if line~left(4) == "POST" then q = q"Content-Type: application/x-www-form-urlencoded"||"0D0A"x"Content-Length: "body~length || "0D0A"x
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
::requires "As400Http.cls"
::requires "As400Characters.cls"
::class FakeCgi
::attribute conversion
::method init
  self~conversion = arg(1)
::method value
  return "GET"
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
