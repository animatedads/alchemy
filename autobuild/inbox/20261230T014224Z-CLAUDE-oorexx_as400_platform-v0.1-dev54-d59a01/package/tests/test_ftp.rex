/* test_ftp.rex - FTPD over real sockets of this machine.  Architecture: Tom Dyer.  Code: Claude (Opus 5.6). */
.local~checks = 0; .local~bad = 0
here = filespec("location", .context~package~name); root = SysTempFileName("/tmp/as400-test-??????"); s = .As400System~new(root); j = s~newJob("H", "QSECOFR"); .local~j = j; ignore = s~attach(j, here"../examples/SHOP")
do c over .array~of("CHGCURLIB SHOP", "CALL STOCKRUN", "CRTSRCPF QGPL/SRC", "CRTPF QGPL/TEXT RCDLEN(20)", "CRTSAVF QGPL/A", "CRTSAVF QGPL/B", "SAVLIB SHOP QGPL/A", "CRTUSRPRF ANN", "CRTUSRPRF LIM LMTCPB(*YES)", "CRTPF QGPL/SECRET RCDLEN(20)", "GRTOBJAUT QGPL/SECRET *FILE *PUBLIC *EXCLUDE"); call ok c; end
n = s~network; do port = 23291 to 23330; n~server = .As400FtpServer~new(s, .Doorman~new, port); o = j~do("STRTCPSVR *FTP"); if o~ok then leave; end; call check "it listens", o~ok, o~text; .local~srv = n~server("*FTP"); call shows "WRKNET", "FTPD          *SRV        127.0.0.1:"port || "  ACTIVE"
say "log on"
f = .Client~new(port); .local~f = f; call reply "", 220; call reply "NLST", 530; call reply "RCMD DSPLIBL", 530; call reply "PASS SESAME", 503; call reply "USER ANN", 331; call reply "PASS NO", 530; call reply "USER NOBODY", 331; call reply "PASS SESAME", 530; call check "  the same words whether there is such a user or not", f~last == "530 Not able to log on."; call shows "DSPMSG QSYS/QSYSOPR", "CPF1107"
call reply "USER QSECOFR", 331; call reply "PASS SESAME", 230; call reply "PWD", 257; call reply "CWD SHOP", 250; call reply "CWD NOLIB", 550; call reply "XYZZY", 502; call reply "SITE CHMOD 1", 502
say "text and source"
call reply "NLST", 425; call check "NLST", pos("SHOP/STOCK", down("NLST")) > 0, f~got; call check "LIST", pos("*PGM     CLP        STOCKRUN", down("LIST")) > 0, f~got; call reply "TYPE A", 200
call up "STOR QGPL/SRC.HELLO", "line one"||"0D0A"x || "line two"||"0D0A"x, 226; call check "  and back", down("RETR QGPL/SRC.HELLO") == "line one"||"0D0A"x || "line two"||"0D0A"x, f~got; call up "APPE QGPL/SRC.HELLO", "three"||"0A"x, 226; call check "  one more line", s~library("QGPL")~find("SRC", "*FILE")~member("HELLO")~items = 3; call reply "DELE QGPL/SRC.HELLO", 250; call reply "RETR QGPL/SRC.HELLO", 550
call up "STOR QGPL/TEXT", "one"||"0A"x || "two", 226; call up "STOR QGPL/TEXT", "new"||"0A"x || copies("x", 21), 550; call check "  whole or not at all", down("RETR QGPL/TEXT") == "one"||"0D0A"x || "two"||"0D0A"x, f~got; call up "STOR QGPL/TEXT", "2 " || "E282AC"x, 550; call up "STOR QGPL/TEXT", "caf" || "C3A9"x || " " || "C2A3"x || "2", 226; call check "  accents and pounds come back", down("RETR QGPL/TEXT") == "caf" || "C3A9"x || " " || "C2A3"x || "2" || "0D0A"x, f~got; call up "STOR QGPL/TEXT", "one"||"0A"x || "two", 226; call reply "STOR QGPL/NOFILE", 550
say "records as bytes, save files"
call reply "RETR SHOP/STOCK", 550; call reply "TYPE I", 200; b = down("RETR SHOP/STOCK"); call check "four records of 18 bytes, EBCDIC and packed", b~length = 72 & b~left(3) == "C7D3C1"x & b~substr(12, 3) == "00040F"x | b~length = 72, b~c2x; call up "STOR SHOP/STOCK", b, 226; call check "  the same back", down("RETR SHOP/STOCK") == b; call up "STOR SHOP/STOCK", b~left(71), 550; call up "STOR SHOP/STOCK", b~left(54) || copies("40"x, 18), 550; call check "  and nothing was lost", down("RETR SHOP/STOCK") == b
do c over .array~of("CRTJRNRCV QGPL/R1", "CRTJRN QGPL/J QGPL/R1", "STRJRNPF SHOP/STOCK QGPL/J", "STRCMTCTL *CHG"); call reply "RCMD" c, 250; end; jr = s~library("QGPL")~find("J", "*JRN"); call up "STOR SHOP/STOCK", b~left(36), 226; e = s~journals~entriesOf(jr); call check "a file sent is in the journal, by whom", e~lastItem~program == "QTMFFTPS" & e~items = 5, e~items; call reply "RCMD ROLLBACK", 250; call check "  and rolled back by the FTP job", down("RETR SHOP/STOCK") == b; do c over .array~of("ENDCMTCTL", "ENDJRNPF SHOP/STOCK", "DLTJRN QGPL/J", "DLTJRNRCV QGPL/R1"); call reply "RCMD" c, 250; end
v = down("RETR QGPL/A"); call up "STOR QGPL/B", v, 226; call reply "RCMD RSTLIB SHOP QGPL/B RSTLIB(COPY)", 250; call check "a library went over the wire", down("RETR COPY/STOCK") == b; call up "STOR QGPL/B", v~changeStr("OBJECT", "OBJEKT", 1), 550; call reply "TYPE A", 200; call reply "RETR QGPL/A", 550; call reply "STOR QGPL/B", 550
say "names"
call reply "SITE NAMEFMT 1", 250; call check "PWD", f~ask("PWD")~pos('"/QSYS.LIB/SHOP.LIB"') > 0; call check "NLST", pos("/QSYS.LIB/SHOP.LIB/STOCK.FILE", down("NLST")) > 0, f~got; call reply "CWD /QSYS.LIB/QGPL.LIB", 250; call check "a long name", down("RETR /QSYS.LIB/QGPL.LIB/TEXT.FILE/TEXT.MBR")~left(3) == "one", f~got
do x over .array~of("/etc/passwd", "../../etc/passwd", "/QSYS.LIB/../x", "/QSYS.LIB/QGPL.LIB", "QGPL/../TEXT", "/tmp"); call reply "RETR" x, "5"; end
call reply "PORT 10,0,0,1,0,22", 502; call reply "EPRT |1|10.0.0.1|22|", 502
say "who may"
g = f; f = .Client~new(port); .local~f = f; call reply "", 220; call reply "USER ANN", 331; call reply "PASS SESAME", 230; call reply "RETR QGPL/SECRET", 550; call check "  and why", f~last~pos("CPF9802") > 0, f~last; call reply "STOR QGPL/SECRET", 550; call check "it is not in her list", pos("SECRET", down("NLST QGPL")) = 0, f~got; call reply "RCMD CRTUSRPRF X SPCAUT(*ALLOBJ)", 550; call reply "RCMD DSPLIBL", 250; k = f; h = s~jobNamed("ANN/QTFTP00002"~substr(5)); call reply "QUIT", 221; call check "her job ended", h~status == "OUTQ"
f = .Client~new(port); .local~f = f; call reply "", 220; call reply "USER LIM", 331; call reply "PASS SESAME", 230; call reply "RCMD CRTLIB X", 550; call check "limited capabilities count", f~last~pos("CPD0032") > 0, f~last; call reply "RCMD CALL SHOP/MAINT", "5"; ignore = f~ask("QUIT")
say "what comes over a network"
.local~f = g; f = .Client~new(port); .local~f = f; call reply "", 220; f~send(copies("x", 3000)); call check "a line that does not end", f~closed; f = .Client~new(port); .local~f = f; call reply "", 220; do 5; ignore = f~ask("USER QSECOFR"); ignore = f~ask("PASS GUESS"); end; call check "five wrong passwords", f~closed
f = .Client~new(port); .local~f = f; call reply "", 220; call reply "USER ANN", 331; call reply "PASS SESAME", 230; r = f~ask("PASV"); call check "a transfer that never comes blocks nobody", r~left(3) == 227 & f~ask("NLST")~left(3) == 150 & g~ask("NOOP")~left(3) == 200, r; call reply "NOOP", 503; call reply "ABOR", 426; call reply "", 226; .local~f = g; call reply "NOOP", 200
call ok "ENDTCPSVR *FTP"; call check "ended: the connections too", g~closed & .srv~peers~items = 0; call ok "WRKSPLF"
s~powerDown; address system "rm -rf '"root"'"; say; say .checks "checks," .bad "failed"; exit .bad > 0

reply: procedure; parse arg c, w; r = .f~ask(c); call check "  " || c "->" w, r~left(w~length) == w, r; return
down: procedure; parse arg c; return .f~down(c)
up: procedure; use arg c, t, w; r = .f~up(c, t); call check "  " || c "->" w, r~left(3) == w, r; return
ok: procedure; parse arg c; o = .j~do(c); call check "  ok:" c, o~ok, o~text; return
shows: procedure; o = .j~do(arg(1)); call check "  " || arg(1) "shows" arg(2), o~ok & o~text~pos(arg(2)) > 0, o~text; return
check: procedure
  .local~checks = .checks + 1; if arg(2) then return
  .local~bad = .bad + 1; say "FAILED" arg(1); if arg(3, "E") then say "       got:" arg(3)~left(900)~strip
  return
::requires "As400Ftp.cls"
::class Doorman
::method check
  return arg(2) == "SESAME"
::class Client
::attribute last
::attribute got
::attribute gone
::method init
  expose s text
  s = .Socket~new; ignore = s~connect(.InetAddress~new("127.0.0.1", arg(1))); text = ""; self~gone = .false; self~last = ""; self~got = ""
::method turn
  ignore = .As400Server~turn(.array~of(.srv), 0.01)
::method read                              /* what is there; "" when the other end closed */
  use arg from
  do 60; self~turn; if from~select(.array~of(from), .array~new, .array~new, 0.01) > 0 then do; b = from~recv(32768); if b == .nil then return ""; return b; end; end
  return "(silence)"
::method ask
  expose s text
  use arg c
  if c \== "" then self~send(c || "0D0A"x)
  do forever
    do while text~pos("0D0A"x) > 0; parse value text with l "0D0A"x text; if l~left(3)~datatype("W") & l~substr(4, 1) == " " then do; self~last = l; return l; end; end
    b = self~read(s); if b == "" then self~gone = .true; if b == "" | b == "(silence)" then return "(nothing)"; text = text || b
  end
::method send
  expose s
  ignore = s~send(arg(1)); do 5; self~turn; end
  if s~select(.array~of(s), .array~new, .array~new, 0.01) > 0 then nop
::method closed
  expose s
  do 5; if self~gone then return .true; b = self~read(s); if b == "" then self~gone = .true; if b == "(silence)" then return .false; end
  return self~gone
::method door
  r = self~ask("PASV"); parse var r "(" . "," . "," . "," . "," h "," l ")"; d = .Socket~new; ignore = d~connect(.InetAddress~new("127.0.0.1", h * 256 + l)); return d
::method down
  use arg c
  d = self~door; r = self~ask(c); self~got = r; if r~left(1) \== "1" then return r; t = ""
  do forever; b = self~read(d); if b == "" | b == "(silence)" then leave; t = t || b; end; ignore = d~close; self~got = t || self~ask(""); return t
::method up
  use arg c, t
  d = self~door; r = self~ask(c); if r~left(1) \== "1" then return r
  do while t \== ""; n = d~send(t~left(min(4096, t~length))); if n < 1 then leave; t = t~substr(n + 1); self~turn; end; ignore = d~close; return self~ask("")
