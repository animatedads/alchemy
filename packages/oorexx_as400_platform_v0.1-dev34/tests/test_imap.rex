/* test_imap.rex - the office mail over IMAP.  The protocol is tested in oorexx_imap; here are the mailboxes, the driver and TLS.  Architecture: Tom Dyer.  Code: Claude (Opus 5.6). */
if SysSearchPath("REXX_PATH", "ImapServer.cls") == "" | SysSearchPath("REXX_PATH", "src/SecureSocketOpenSslServer.cls") == "" then do; say "NOT RUN: oorexx_imap or oorexx_smtp_secure_stack is not in REXX_PATH.  0 checks of IMAP."; exit 0; end
.local~checks = 0; .local~bad = 0; root = SysTempFileName("/tmp/as400-test-??????"); s = .As400System~new(root); .local~s = s; .local~j = s~newJob("H", "QSECOFR"); nl = "0D0A"x; post = s~office
do c over .array~of("CRTUSRPRF ANN TEXT('Ann')", "CRTUSRPRF TOM", "ADDDIRE USRID(ANN ALCHEMY4) USRD('Ann') USER(ANN) INTERNET('ann@example.org')"); call ok c; end; ann = s~newJob("A", "ANN"); tom = s~newJob("T", "TOM")
n1 = post~send(tom, .array~of("ANN ALCHEMY4"), "Lunch at one", .array~of("Shall we go to the harbour?"), "C"); n2 = post~send(tom, .array~of("ANN ALCHEMY4"), "Plans", .array~of("Bring them.", "All.")); ignore = post~send(ann, .array~of("TOM ALCHEMY4"), "Re: Lunch", .array~of("Yes.")); ignore = post~receive("Win ""Big"" <promo@evil.example>", .array~of("ann@example.org"), "Gr"||"C3BC"x||"n"||nl||"Bcc: all@example.org", .array~of("Click"), "UNSIGNED")
n1 = theirs("Lunch at one"); n2 = theirs("Plans"); v = as400ImapServer(s, .Doorman~new, 0); s~network~server = v; .local~v = v
say "the door"
t = talk(); call check "the greeting", t~greeting~pos("* OK [CAPABILITY IMAP4rev1") = 1, t~greeting; call has t, "a1 SELECT INBOX", "AUTHENTICATIONREQUIRED"; call has t, "a2 LOGIN ANN NO", "a2 NO [AUTHENTICATIONFAILED]"; call has t, "a3 LOGIN ann SESAME", "a3 OK"; call has talk(), "b1 LOGIN ANN@Example.org SESAME", "b1 OK"; call has talk(), "b1 LOGIN NOBODY SESAME", "b1 NO"
u = talk(); call has u, "c1 AUTHENTICATE PLAIN", "+ "; call has u, ("00"x"ANN"||"00"x"SESAME")~encodeBase64, "c1 OK"; u = talk(); r = say(u, "d1 LOGIN {3}"); call check "a string as a literal", r == "+ OK"nl, r; r = u~heard("ANN {6+}"nl"SES")~toString("C") || u~heard("AME"nl)~toString("C"); call check "  and its second, in two pieces", r~pos("d1 OK") > 0, r
u = talk(); r = u~heard("e1 LOGIN {9000}"nl)~toString("C"); call check "a string that is too long", r~pos("* BYE") > 0 & u~ending \== "", r; u = talk(); do 5; r = u~heard("f LOGIN ANN X"nl); end; call check "wrong passwords are counted", v~peers~lastItem~misses = 5; u = talk(); ignore = u~heard(copies("x", 70000)); call check "a line without an end", u~ending \== ""
say "the mailboxes"
r = say(t, 'g1 LIST "" "*"'); call check "four of them", r~countStr("* LIST") = 4 & r~pos('\Sent) "/" "Sent"') > 0 & r~pos('"INBOX-UNSIGNED"') > 0, r; call has t, 'g2 LIST "" "INBOX%"', "INBOX-UNSIGNED"; call has t, "g3 STATUS INBOX (MESSAGES UNSEEN UIDVALIDITY)", "(MESSAGES 2 UNSEEN 2 UIDVALIDITY" post~validity")"; call has t, "g4 SELECT Nothing", "g4 NO [NONEXISTENT]"
call has t, "h1 SELECT INBOX", "* 2 EXISTS"; r = say(t, "h2 FETCH 1 BODY.PEEK[]"); call check "a mail", r~pos('From: "TOM ALCHEMY4" <tom@alchemy4>'nl) > 0 & r~pos('To: "ANN ALCHEMY4" <ann@example.org>'nl) > 0 & r~pos("Subject: Lunch at one"nl) > 0 & r~pos("X-AlchemyOS4-Trust: SIGNED"nl) > 0 & r~pos(nl || nl"Shall we go to the harbour?"nl) > 0, r
call has t, "h3 SEARCH UNSEEN", "* SEARCH 1 2"nl; call has t, "h4 SEARCH SUBJECT lunch", "* SEARCH 1"nl; call has t, 'h5 UID SEARCH BODY "bring"', "* SEARCH" n2 + 0 || nl; call has t, "h6 UID FETCH" n2 + 0 "(RFC822.SIZE ENVELOPE)", '"Plans"'; call has t, "h7 FETCH 1,x FLAGS", "h7 BAD"
do x over .array~of("i1 APPEND INBOX {5}", "i2 COPY 1 INBOX-UNSIGNED", "i3 CREATE Mine", "i4 DELETE INBOX", "i5 RENAME Sent Gone", "i6 COPY 1 Sent", "i7 MOVE 1 Sent"); r = say(t, x); call check "refused:" x, r~pos(x~word(1) "NO") > 0 | r~pos(x~word(1) "BAD") > 0, r; end; u = talk(); ignore = say(u, "a LOGIN ANN SESAME"); r = u~heard("b APPEND Sent {5+}"nl"hello"nl)~toString("C"); call check "a mail that comes at once is not taken, and not read as commands", r~pos("b NO") > 0 & r~pos("* BYE") > 0 & u~ending \== "", r
say "what is read here is opened there"
call has t, "j1 FETCH 1 BODY[TEXT]", "FLAGS (\Seen)"; r = ann~do("WRKMAI")~text; call check "WRKMAI: Opened", r~pos("Opened   TOM") > 0 & r~pos("Unread   TOM") > 0, r; call check "the sender asked for it, and hears it", told("TOM", "ANN has opened: Lunch at one"); call has t, "j2 STORE 1 -FLAGS (\Seen)", "FLAGS ()"; call check "  and Unread again", ann~do("WRKMAI")~text~countStr("Unread") = 2
call has t, "j3 EXAMINE INBOX", "READ-ONLY"; r = say(t, "j4 FETCH 2 BODY[]"); call check "EXAMINE opens nothing", ann~do("WRKMAI")~text~countStr("Unread") = 2; call has t, "j5 STORE 2 +FLAGS (\Deleted)", "j5 NO"
say "from outside"
call has t, "k1 SELECT INBOX-UNSIGNED", "* 1 EXISTS"; r = say(t, "k2 FETCH 1 BODY.PEEK[]"); call check "says that it is unsigned", r~pos("X-AlchemyOS4-Trust: UNSIGNED"nl) > 0, r; call check "a subject with line ends makes no line of its own", r~pos(nl"Bcc:") = 0 & r~pos("Subject: =?utf-8?B?") > 0, r; call check "quotes of the sender", r~pos('From: "Win Big" <promo@evil.example>'nl) > 0, r
say "news"
call has t, "l1 SELECT INBOX", "* 2 EXISTS"; call has t, "l2 IDLE", "+ idling"; call check "nothing new", t~news == ""; n3 = post~send(tom, .array~of("ANN ALCHEMY4"), "Third", .array~of("x")); r = t~news; call check "a new mail comes into IDLE", r == "* 3 EXISTS"nl, r; ignore = ann~do("DSPMAI ITEM("n2 + 0")"); r = t~news; call check "  one that was opened at the display", r~pos("* 2 FETCH (FLAGS (\Seen)") = 1, r; post~drop("ANN", n1); r = t~news; call check "  one that is gone", r == "* 1 EXPUNGE"nl, r; call has t, "DONE", "l2 OK"
call has t, "m1 STORE 2 +FLAGS.SILENT (\Deleted)", "m1 OK"; call has t, "m2 EXPUNGE", "* 2 EXPUNGE"; r = ann~do("WRKMAI")~text; call check "deleted for good", r~pos("Third") = 0 & r~pos("Plans") > 0, r; call has t, "m3 LOGOUT", "* BYE"; call check "  the talk is over", t~ending \== ""
w = talk(); ignore = say(w, "a LOGIN TOM SESAME"); call has w, "b SELECT INBOX", "* 1 EXISTS"; call has w, "c SELECT Sent", "* 3 EXISTS"; r = say(w, "d FETCH 1:* BODY.PEEK[HEADER.FIELDS (TO)]"); call check "Sent says to whom", r~countStr('To: "ANN ALCHEMY4" <ann@example.org>') = 3, r
last = post~highest; validity = post~validity; n = post~send(tom, .array~of("TOM ALCHEMY4"), "x", .array~of("y")); post~drop("TOM", n); most = post~highest; do p over v~peers~copy; v~drop(p, "the test"); end; call check "no job stays behind", .j~do("WRKACTJOB")~text~pos("QTIMAP") = 0
s~powerDown; s = .As400System~new(root); .local~s = s; .local~j = s~newJob("H", "QSECOFR"); call check "a number is never given twice, also after a restart", s~office~highest = most & s~office~validity = validity & most > last, s~office~highest most
say "TLS, with openssl as the client"
do port = 21993 to 22040; v = as400ImapServer(s, .Doorman~new, port); s~network~server = v; r = .j~do("STRTCPSVR *IMAP"); if r~ok then leave; end; call check "IMAPD listens", r~ok, r~text; .local~v = v; call shows "NETSTAT *CNN", "127.0.0.1:"port; .local~turner = .HostTurn~new
r = client(port, v~certificate); call check "TLS, and the mail in it", r~pos("a OK LOGIN") > 0 & r~pos("Subject: Plans") > 0 & r~pos("* BYE") > 0, r; r = client(port, .nil); call check "a client that does not know the certificate goes away", r~pos("LOGIN completed") = 0, r
k = .Socket~new; ignore = k~connect(.InetAddress~new("127.0.0.1", port)); ignore = k~send("a LOGIN ANN SESAME"nl); do 20; .turner~turn; end; b = ""; if k~select(.array~of(k), .array~new, .array~new, 0) > 0 then b = k~recv(500); call check "without TLS there is no word, and no sign on", b~pos("OK") = 0 & v~peers~items = 0, b~c2x; ignore = k~close
s~powerDown
say "TLS over the switch"
s = .As400System~new(root); .local~s = s; .local~j = s~newJob("H", "QSECOFR"); lab = .As400Lab~new(s, root); .local~lab = lab; pw = lab~door~text; call ok "CRTLINETH ETHLINE"; call ok "ADDTCPIFC '10.0.10.10' ETHLINE"; call ok "VRYCFG ETHLINE *LIN *ON"; ignore = lab~do("plug ETHLINE 1"); r = .j~do("STRTCPSVR *IMAP"); call check "at port 993 of the line", r~text~pos("IMAPD listens at 10.0.10.10:993.") > 0, r~text
do port = 22051 to 22090; r = lab~do("desk D1 10.0.10.5 2" port "10.0.10.10 993")[1]; if r~left(4) == "Desk" then leave; ignore = lab~do("switch show version"); end; .local~turner = .LabTurn~new; .local~pw = pw; r = client(port, s~network~server("*IMAP")~certificate); call check "openssl - desk - switch - IMAPD", r~pos("a OK LOGIN") > 0 & r~pos("Subject: Plans") > 0, r
lab~powerDown; s~powerDown; address system "rm -rf '"root"'"
say; say .checks "checks," .bad "failed"; exit .bad > 0
talk: q = .v~class~package~findClass("As400ImapPeer")~new(.Nothing~new, "127.0.0.1", "10.0.0.9"); .v~peers~append(q); q~device = "IMAP"; q~talk = .v~talkFor(q); return q~talk
theirs: do m over post~mailOf("ANN"); if m[7] == arg(1) & m[4] == "Unread" then return m[2]; end; return 0
say: return arg(1)~heard(arg(2)"0D0A"x)~toString("C")
has: r = arg(1)~heard(arg(2)"0D0A"x)~toString("C"); call check arg(2) "->" arg(3), r~pos(arg(3)) > 0, r; return
told: do m over .s~queueOf(arg(1))~messages; if m~string~pos(arg(2)) > 0 then return .true; end; return .false
client: procedure
  use arg port, ca
  f = SysTempFileName("/tmp/as400-imap-??????"); secret = "SESAME"; if .local~hasIndex("PW") then secret = .pw; o = .stream~new(f".in"); o~open("write replace"); o~charOut("a LOGIN ANN" secret"0D0A"x || "b SELECT INBOX"||"0D0A"x || "c FETCH 1 BODY.PEEK[HEADER]"||"0D0A"x || "d LOGOUT"||"0D0A"x); o~close
  if ca == .nil then t = ""; else t = "-CAfile '"ca"'"
  address system "(openssl s_client -connect 127.0.0.1:"port "-servername localhost" t "-verify_return_error -quiet < '"f".in' > '"f".out' 2>'"f".err'; echo done > '"f".end') &"
  do 300 until SysIsFile(f".end"); .turner~turn; call SysSleep .02; end; r = ""; if SysIsFile(f".out") then do; o = .stream~new(f".out"); if o~chars > 0 then r = o~charIn(1, o~chars); o~close; end; do ext over .array~of("in", "out", "err", "end"); call SysFileDelete f"."ext; end; return r
shows: o = .j~do(arg(1)); call check arg(1) "->" arg(2), o~text~pos(arg(2)) > 0, o~text; return
ok: o = .j~do(arg(1)); call check arg(1), o~ok, o~text; return
check: procedure
  .local~checks = .checks + 1; if arg(2) then return
  .local~bad = .bad + 1; say "FAILED" arg(1); if arg(3, "E") then say "       got:" arg(3)
  return
::class Doorman
::method check
  return arg(2) == "SESAME"
::class Nothing
::method close
  return 0
::class HostTurn
::method turn
  if .As400Server~turn(.array~of(.v), 0.01) >= 0 then .v~tick
::class LabTurn
::method turn
  ignore = .lab~turn(0.01)
::requires "As400System.cls"
::requires "As400Server.cls"
::requires "socket.cls"
