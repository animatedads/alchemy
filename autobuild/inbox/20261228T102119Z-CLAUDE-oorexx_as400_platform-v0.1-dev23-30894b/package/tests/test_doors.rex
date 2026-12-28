/* test_doors.rex - who comes in: service accounts, jobs for another user, passwords that a directory checks.  Architecture: Tom Dyer.  Code: Claude (Opus 5.6). */
.local~checks = 0; .local~bad = 0
here = filespec("location", .context~package~name); root = SysTempFileName("/tmp/as400-test-??????"); src = root".src"; call SysMkDir src; s = .As400System~new(root); .local~s = s; .local~j = s~newJob("H", "QSECOFR")
say "a service account"
call ok "CRTLIB APP"; call ok "CRTJOBD QGPL/SVCJOB INLLIBL(APP QGPL)"
call ok "CRTUSRPRF USRPRF(SVC) PASSWORD(*NONE) INLPGM(*NONE) INLMNU(*SIGNOFF) LMTCPB(*YES) USRCLS(*USER) SPCAUT(*NONE) JOBD(QGPL/SVCJOB) TEXT('Batch, no interactive sign-on')"; call shows "DSPOBJD QSYS/SVC *USRPRF", "nobody signs on with it"; call ok "CRTUSRPRF ANN"; u = s~user("SVC"); call check "nothing special, no first program", u~special == "" & u~initialProgram == "" & u~limited & \u~signsOn
w = .As400Session~new(s); .local~w = w; call turn "USER=SVC", "CPF1118"; ear = .Ear~new; w~authenticator = ear; call turn "USER=SVC; PASSWD=guessed", "CPF1118"; call check "  the directory is not even asked", ear~heard == ""; call ok "CHGUSRPRF ANN STATUS(*DISABLED)"; call turn "USER=ANN; PASSWD=yes", "CPF1394"; call check "  nor for a disabled one", ear~heard == ""; call ok "CHGUSRPRF ANN STATUS(*ENABLED)"; call turn "USER=ANN; PASSWD=no", "CPF1107"; call turn "USER=ANN; PASSWD=yes", "Main Menu"; call check "  now it is", ear~heard == "ANN"; call turn "F3", "Sign On"
call ok "CHGUSRPRF ANN PASSWORD(*NONE)"; call turn "USER=ANN; PASSWD=yes", "CPF1118"; call ok "CHGUSRPRF ANN PASSWORD(*HOST)"; call turn "USER=ANN; PASSWD=yes", "Main Menu"; call turn "F3", "Sign On"; call refuses "CHGUSRPRF QSECOFR PASSWORD(*NONE)", "CPF2215", "QSECOFR can always come in"
say "passwords are not taken, and not kept"
do c over .array~of("CRTUSRPRF KIM PASSWORD(tulip77)", "CRTUSRPRF KIM tulip77", "CHGUSRPRF ANN PASSWORD('tulip77 x')", "CRTUSRPRF KIM PWDEXPITV(*NOMAX)", "CHGUSRPRF ANN PWDEXP(*YES)"); call refuses c, "ALC0083", c; end; call check "it is not in the job log", .j~do("DSPJOBLOG")~text~upper~pos("TULIP") = 0
w~authenticator = .nil; call turn "USER=QSECOFR", "Main Menu"; call turn "CMDLINE=CHGUSRPRF ANN PASSWORD(tulip77)", "keeps no passwords"; call turn "F9", "(not kept)"; call check "nor on the screen, in the log or in the history", w~text~pos("tulip") = 0 & w~job~do("DSPJOBLOG")~text~pos("tulip") = 0; call turn "CMDLINE=SIGNOFF", "Sign On"
say "a job for another user"
call write "WHO.clp", "  PGM", "  DCL VAR(&U) TYPE(*CHAR) LEN(10)", "  RTVJOBA CURUSER(&U)", "  CHGDTAARA DTAARA(APP/WHO) VALUE(&U)", "  ENDPGM"; call attach "WHO.clp"; call ok "CRTDTAARA APP/WHO *CHAR 10"; b = s~newJob("B", "ANN")
o = b~do("SBMJOB CMD(CALL APP/WHO) JOB(NIGHT) USER(SVC)"); call check "*USE to the profile is needed", \o~ok & o~message~id == "CPF9802", o~text; call ok "GRTOBJAUT QSYS/SVC *USRPRF ANN *USE"; o = b~do("SBMJOB CMD(CALL APP/WHO) JOB(NIGHT) USER(SVC)"); call check "now it goes", o~ok, o~text; ignore = .j~do("DSPLIBL"); call shows "DSPDTAARA APP/WHO", "SVC"; call check "it hears of it who submitted it, not the account", s~queueOf("ANN")~messages~items = 1 & s~queueOf("SVC")~messages~items = 0
call refuses "SBMJOB CMD(DSPLIBL) USER(NOBODY)", "CPF2204|CPF9801|CPF1120|CPF2213", "no such user"; call ok "CRTLIB SECRET"; call ok "CHGLIB SECRET 'x'"; s~library("SECRET")~public = "*EXCLUDE"; call ok "CHGCURLIB SECRET"; call refuses "SBMJOB CMD(CALL APP/WHO) JOB(LATE) USER(SVC)", "ALC0086", "a library that the account may not use"; call check "  and there is no such job", .j~do("WRKJOBQ")~text~pos("LATE") = 0; call ok "SBMJOB CMD(DSPLIBL) JOB(OWNLIST) USER(SVC) INLLIBL(*JOBD) CURLIB(*USRPRF)"; ignore = .j~do("DSPLIBL"); call check "  with its own list it goes", s~jobNamed("OWNLIST")~libraryList~items = 4 & s~jobNamed("OWNLIST")~currentLibrary~name == "QGPL"; call ok "CHGCURLIB QGPL"
call ok "CHGUSRPRF SVC STATUS(*DISABLED)"; call ok "SBMJOB CMD(CALL APP/WHO) JOB(DIS) USER(SVC)"; call check "a disabled profile still runs batch jobs", s~jobNamed("DIS")~kind == "BATCH"; call ok "CHGUSRPRF SVC STATUS(*ENABLED)"
say "an owner that nobody signs on with"
call ok "CRTUSRPRF APPOWNER PASSWORD(*NONE)"; call ok "CRTDTAARA APP/PAY *CHAR 5 'gold'"; call ok "CHGOBJOWN APP/PAY *DTAARA APPOWNER"; call ok "RVKOBJAUT APP/PAY *DTAARA *PUBLIC"; call write "PEEK.clp", "  PGM", "  DCL VAR(&V) TYPE(*CHAR) LEN(5)", "  RTVDTAARA DTAARA(APP/PAY) RTNVAR(&V)", "  SNDPGMMSG MSG(&V)", "  ENDPGM"; call attach "PEEK.clp"; o = b~do("CALL APP/PEEK"); call check "ANN alone may not", \o~ok, o~text; call ok "CHGOBJOWN APP/PEEK *PGM APPOWNER"; call ok "CHGPGM APP/PEEK USRPRF(*OWNER)"; o = b~do("CALL APP/PEEK"); call check "through the program she may", o~ok & o~text~pos("gold") > 0, o~text; o = b~do("DSPDTAARA APP/PAY"); call check "  and only through it", \o~ok, o~text
say "classes, changes, and what is worth a look"
call ok "CRTUSRPRF OPER USRCLS(*SYSOPR)"; call check "*SYSOPR gives *JOBCTL *SAVSYS", s~user("OPER")~special == "*JOBCTL *SAVSYS", s~user("OPER")~special; call ok "CRTUSRPRF DEV USRCLS(*PGMR)"; call check "*PGMR gives nothing", s~user("DEV")~special == ""; call ok "CRTUSRPRF SEC USRCLS(*SECADM)"; c = s~newJob("C", "SEC"); o = c~do("CRTUSRPRF BIG SPCAUT(*ALLOBJ)"); call check "nobody gives what he has not", o~message~id == "CPF2292"; call ok "GRTOBJAUT QSYS/DEV *USRPRF SEC *ALL"; o = c~do("CHGUSRPRF DEV SPCAUT(*ALLOBJ)"); call check "  nor by changing", o~message~id == "CPF2292", o~text; call refuses "CHGUSRPRF DEV SPCAUT(*ROOT)", "CPD0084", "no such authority"
call ok "CHGUSRPRF DEV CURLIB(APP) JOBD(QGPL/SVCJOB) GRPPRF(OPER) INLPGM(APP/WHO) INLMNU(*SIGNOFF) TEXT('Changed') USRCLS(*SYSOPR) SPCAUT(*USRCLS)"; u = s~user("DEV"); call check "all of it", u~currentLibrary u~jobDescription u~group u~initialProgram u~initialMenu u~text u~special == "APP QGPL/SVCJOB OPER APP/WHO *SIGNOFF Changed *JOBCTL *SAVSYS", u~initialProgram u~special; call ok "CHGUSRPRF DEV INLPGM(*NONE) GRPPRF(*NONE) SPCAUT(*NONE)"; call check "  and away", u~initialProgram || u~group || u~special == ""
call ok "CHGUSRPRF SVC SPCAUT(*ALLOBJ)"; call ok "PRTUSRPRF"; q = s~library("QGPL")~find("QPRINT", "*OUTQ")~files; t = q[q~items]~lines~toString; call check "a service account with *ALLOBJ is named", t~pos("LOOK: holds *ALLOBJ at all times, and jobs can run under it without anybody signing on.") > 0, t; call check "  QSECOFR is not", t~countStr("LOOK") = 2, t; call check "  who may not ask", b~do("PRTUSRPRF")~message~id == "CPF2292"
s~powerDown; s = .As400System~new(root); .local~s = s; .local~j = s~newJob("H", "QSECOFR"); call check "kept over a power down", \s~user("SVC")~signsOn & s~user("OPER")~userClass == "*SYSOPR" & s~user("ANN")~signsOn
say "a directory checks them"
u = "uid=&USER,ou=people,dc=example,dc=org"
do x over .array~of("http://h|" || u, "ldap://far.example.org|" || u, "ldaps://h:x|" || u, "ldaps://a@h|" || u, "ldaps://h|uid=me", "ldaps://h|", "|" || u); parse var x url "|" p; call check "refused:" url p, caught(url, p) == "ALC0085", caught(url, p); end
address system "openssl req -x509 -newkey rsa:2048 -sha256 -days 2 -nodes -subj /CN=localhost -addext 'subjectAltName=DNS:localhost' -keyout" src"/key.pem -out" src"/cert.pem 2>/dev/null; openssl req -x509 -newkey rsa:2048 -days 2 -nodes -subj /CN=other -keyout" src"/k2.pem -out" src"/other.pem 2>/dev/null"
inst = .As400InstanceDirectory~new(s, root); one = fixture(1); a = door("ldap://127.0.0.1:"one, u); call check "the right one", a~check("ANN", "sesame"); call check "a wrong one", \a~check("ANN", "Sesame"); call check "an empty one is no", \a~check("ANN", ""); call check "nobody", \a~check("NOBODY", "x"); call check "$ in a name", a~check("SG$1", "odd"); call check "a name does not become a part of the entry", \a~check("ANN,OU=PEOPLE", "sesame")
f = .stream~new(src"/pw"); f~lineOut("readpw"); f~close; f = .stream~new(src"/pw2"); f~lineOut("wrong"); f~close
a = find("ldap://127.0.0.1:"one, "reader", "pw"); call check "looked for by a service account", a~check("ANN", "sesame") & \a~check("ANN", "x") & \a~check("NOBODY", "x"); call check "  a star finds nobody", \a~check("*", "sesame"); call check "  two of one name: nobody comes in, and it is said", trouble(a, "DUP", "a")~pos("2 entries") > 0, trouble(a, "DUP", "a"); call check "  a wrong secret of its own is not a wrong password", trouble(find("ldap://127.0.0.1:"one, "reader", "pw2"), "ANN", "sesame")~pos("service account is refused") > 0; call check "  one that may not search", trouble(find("ldap://127.0.0.1:"one, "bob", "pw"), "ANN", "sesame") \== ""
two = fixture(2); a = door("ldaps://localhost:"two, u, src"/cert.pem"); call check "over TLS", a~check("ANN", "sesame") & \a~check("ANN", "x"), a~trouble; call check "  a certificate that nobody trusts: no password goes there", trouble(door("ldaps://localhost:"two, u, src"/other.pem"), "ANN", "sesame") \== ""; call check "  the right certificate under another name", trouble(door("ldaps://127.0.0.1:"two, u, src"/cert.pem"), "ANN", "sesame") \== ""
three = fixture(3); a = door("ldap://localhost:"three, u, src"/cert.pem", 1); call check "STARTTLS", a~check("ANN", "sesame") & \a~check("ANN", "x"), a~trouble; call check "  that the server does not have", trouble(door("ldap://localhost:"one, u, src"/cert.pem", 1), "ANN", "sesame") \== ""
call check "nobody there", trouble(door("ldap://127.0.0.1:"freePort(), u), "ANN", "sesame")~pos("LDAP_CONNECT_FAILED") > 0; n = freePort(); k = .Socket~new; ignore = k~bind(.InetAddress~new("127.0.0.1", n)); ignore = k~listen(5); a = door("ldap://127.0.0.1:"n, u); a~seconds = 1; call time "R"; t = trouble(a, "ANN", "sesame"); e = time("E"); call check "one that never answers holds nobody for ever", t~pos("no answer in 1 seconds") > 0 & e < 3, t e; ignore = k~close
say "  at the sign on and at the servers"
a = door("ldap://127.0.0.1:"one, u); w = .As400Session~new(s); .local~w = w; w~authenticator = a; call turn "USER=ANN; PASSWD=wrong", "CPF1107"; call turn "USER=ANN; PASSWD=sesame", "Main Menu"; call turn "F3", "Sign On"; call turn "USER=BOB; PASSWD=hunter", "CPF1120"; call turn "USER=SVC; PASSWD=svcpw", "CPF1118"; w~authenticator = door("ldap://127.0.0.1:"freePort(), u); call turn "USER=ANN; PASSWD=sesame", "ALC0085"
f = .As400FtpServer~new(s, a, 0); p = .Peer~new; call check "FTP: ANN comes in", f~known(p, "ann", "sesame")~name == "ANN"; call check "  not with another", f~known(p, "ann", "x") == .nil & p~misses = 1; call check "  BOB is in the directory and not here", f~known(p, "bob", "hunter") == .nil; call check "  the service account has a password there, and none here", f~known(p, "svc", "svcpw") == .nil; n = p~misses; f = .As400FtpServer~new(s, w~authenticator, 0); call check "  a directory that is away is nobody's mistake", f~known(p, "ann", "sesame") == .nil & p~misses = n; call check "  the operator hears of it", s~operatorQueue~messages~lastItem~id == "ALC0085", s~operatorQueue~messages~lastItem~string
s~network~server = f; call shows "DSPNETA", "checked by the directory"
do i = 1 to 3; inst~kill(src"/d"i); end
say "a directory of its own"; d = inst~start; q = inst~people; call check "each who may sign on has a password, SVC and APPOWNER have none", q~hasIndex("ann") & q~hasIndex("qsecofr") & \q~hasIndex("svc") & \q~hasIndex("appowner"); call check "ANN comes in with hers", d~check("ANN", q["ann"]) & \d~check("ANN", q["qsecofr"]); call check "nobody else reads the file", SysGetFileMode(root"/directory/people") == "rw-------", SysGetFileMode(root"/directory/people"); was = q["ann"]; inst~stop; d = inst~start; call check "the next time it is the same one", inst~people["ann"] == was & d~check("ANN", was); inst~stop; call check "it ends with the server", trouble(d, "ANN", was) \== ""
s~powerDown; address system "rm -rf '"root"' '"src"'"
say; say .checks "checks," .bad "failed"; exit .bad > 0
fixture: procedure expose src inst; kind = arg(1); e = value("ESTATE_PACKAGES", , "ENVIRONMENT"); at = src"/d"kind; call SysMkDir at; more = ""; if kind > 1 then more = src"/cert.pem" src"/key.pem" e"/oorexx_ldap_identity_v0.1-dev9/bridge"; if kind = 3 then more = more "start"
  f = .stream~new(src"/people"); f~open("write replace"); do l over .array~of("base ou=people,dc=example,dc=org", "user ann sesame", "user bob hunter", "user svc svcpw", "user sg$1 odd", "alike dup1 dup a", "alike dup2 dup b", "reader reader readpw"); f~lineOut(l); end; f~close
  inst~run(src"/people", at, more); return inst~port
qualify: return .File~new(arg(1))~absolutePath
freePort: k = .Socket~new; ignore = k~bind(.InetAddress~new("127.0.0.1", 0)); fp = k~getSockName~port; ignore = k~close; return fp
door: d = .directory~new; d["URL"] = arg(1); d["USER"] = arg(2); if arg(3, "E") then d["CA"] = arg(3); if arg(4, "E") then d["STARTTLS"] = arg(4); return .As400LdapDoor~new(d)
find: d = .directory~new; d["URL"] = arg(1); d["BASE"] = "ou=people,dc=example,dc=org"; d["FILTER"] = "(uid=&USER)"; d["BINDDN"] = "uid="arg(2)",ou=people,dc=example,dc=org"; d["SECRET"] = .As400SecretFile~new(src"/"arg(3)); return .As400LdapDoor~new(d)
SysGetFileMode: address system "stat -c %A" arg(1) with output stem m.; return m.1~substr(2)
caught: procedure; signal on syntax name c1; d = .directory~new; d["URL"] = arg(1); d["USER"] = arg(2); ignore = .As400LdapDoor~new(d); return "taken"
c1: return as400Caught(condition("O"))~id
trouble: procedure; signal on syntax name c2; ignore = arg(1)~check(arg(2), arg(3)); return ""
c2: m = as400Caught(condition("O")); if m~id \== "ALC0085" then return ""; return m~text
turn: procedure; use arg k, x; if k~pos("=") > 0 then k = k"; ENTER"; r = .w~send(k); call check k "->" x, .w~text~pos(x) > 0 & r == "", r .w~text; return
write: procedure expose src; f = .stream~new(src"/"arg(1)); f~open("write replace"); do i = 2 to arg(); f~lineOut(arg(i)); end; f~close; return
attach: o = .s~attach(.j, src"/"arg(1), "APP"); call check arg(1), o~toString~pos("NOT created") = 0, o~toString; return
shows: o = .j~do(arg(1)); call check arg(1) "->" arg(2), o~text~pos(arg(2)) > 0, o~text; return
ok: o = .j~do(arg(1)); call check arg(1), o~ok, o~text; return
refuses: o = .j~do(arg(1)); id = ""; if o~message \== .nil then id = o~message~id; call check arg(3), id \== "" & arg(2)~pos(id) > 0, o~text; return
check: procedure
  .local~checks = .checks + 1; if arg(2) then return
  .local~bad = .bad + 1; say "FAILED" arg(1); if arg(3, "E") then say "       got:" arg(3)
  return
::class Ear
::attribute heard get
::method init; expose heard; heard = ""
::method check; expose heard; use strict arg user, password; heard = user; return password == "yes"
::class Peer
::attribute misses
::attribute from
::method init; self~misses = 0; self~from = "127.0.0.1"
::requires "As400System.cls"
::requires "As400Session.cls"
::requires "As400Ftp.cls"
::requires "socket.cls"
