/* test_proxy.rex - all traffic by the estate's proxy, when the rules say so; against
   oorexx_cornerman_proxy as it is on main. Started by run_proxy.sh.
   Architecture: Tom Dyer. Code: Claude (Opus 5.6), 1 Jan 2027.
   WORK PORT LOG PROXYPORT TOKEN KIND: KIND is tcp, or xtp (peer PROXYA, service web.proxy).
   FIRSTUSER: a number, umi, or -                                              */
parse arg work port logFile proxyPort token kind firstUser .
base = "http://127.0.0.1:" || port
bad = 0
count = 0
umi = firstUser == "umi"
if firstUser == "-" | umi then firstUser = ""
parse source . . me
root = me~left(me~lastPos("/") - 1)
root = root~left(root~lastPos("/") - 1)
good = "user tom" || "0a"x || "token" token || "0a"x
if kind == "xtp" then good = good || "xtp PROXYA web.proxy" || "0a"x || "xtp-keys xtp.keys" || "0a"x
else good = good || "tcp 127.0.0.1:" || proxyPort || "0a"x
rulesFile = work || "/rules.txt"
file = work || "/my.proxy"
dummy = .BrowserFiles~write(rulesFile, "site 127.0.0.1" || "0a"x || "private 127.0.0.1:" || port || "0a"x || "effects HOLD" || "0a"x || "proxy my.proxy" || "0a"x)
rules = .SessionRules~fromFile(rulesFile)
call check "PX01", rules~problem || "|" || rules~proxyFile, "|" || file
/* settings that are not right: no page, and nothing goes direct */
call refused "PX02", .nil, "no file"
call refused "PX03", good, "open to others", "rw-r--r--"
call refused "PX04", "user tom" || "0a"x || "token abc", "no proxy"
call refused "PX05", "tcp 127.0.0.1:1" || "0a"x || "user tom", "a user and a token"
call refused "PX06", good || "tcp 127.0.0.1:2", "line"
call refused "PX07", "tcp 10.0.0.1:3128" || "0a"x || "user tom" || "0a"x || "token abc", "another machine"
call refused "PX08", good || "fallback direct", "line"
call refused "PX09", "tokens" token || "extra words here", "line 1 of"
/* nobody there, and a wrong token */
call refused "PX10", "tcp 127.0.0.1:1" || "0a"x || "user tom" || "0a"x || "token abc", "no connection to the proxy"
if kind == "tcp" then call refused "PX11", good~changeStr(token, "0123"), "does not know this user"
/* a program that does not ask TransportChoice is stopped, not sent direct */
signal on syntax name stopped
s = .BrowserSession~new(rules)
call check "PX12", "a session without the proxy", "an error"
stopped:
signal off syntax
call check "PX13", .SessionRules~new("proxy a")~problem \== "", 1
call check "PX14", lines(), 0
/* the keys of HTTPS connections go back to the proxy as Tom Dyer designed it, and one line stops that */
call put good
call check "PX25", .TransportChoice~make(rules, .ProxySettings~forRules(rules), "x")~passKeys~string, 1
call put good || "keys off"
call check "PX26", .TransportChoice~make(rules, .ProxySettings~forRules(rules), "x")~passKeys~string, 0
/* a page by HTTPS, read through the session: with keys on its words can be searched at the proxy afterwards */
secure = "https://localhost:" || port + 4
dummy = .BrowserFiles~write(rulesFile, "site localhost" || "0a"x || "private 127.0.0.1:" || port + 4 || "0a"x || "proxy my.proxy" || "0a"x)
do turn over .array~of("on", "off")
  call put good || "keys" turn
  own = .SessionRules~fromFile(rulesFile)
  settings = .ProxySettings~forRules(own)
  settings~installKeys
  t = .TransportChoice~make(own, settings, .RexxmasBrowser~userAgent, "https" turn work)
  s = .BrowserSession~new(own, .nil, t)
  a = s~perform("fetch", .directory~new~~put(secure || "/article", "url"))
  k = 0
  do 20 until k > 0
    call SysSleep 0.1
    k = t~search("mouse ledger")~items
  end
  call check "PX27" turn, a["code"] (k > 0), "OK" (turn == "on")
  s~close
  .TransportChoice~done(t)
end
dummy = .BrowserFiles~write(rulesFile, "site 127.0.0.1" || "0a"x || "private 127.0.0.1:" || port || "0a"x || "effects HOLD" || "0a"x || "proxy my.proxy" || "0a"x)
/* the host: two accounts, each with a session of its own at the proxy */
call put good
spool = work || "/spool"
data = work || "/data"
dummy = .BrowserFiles~makeDir(spool)
host = .BrowserHost~new(data, spool, rulesFile, root || "/bin", .BrowserLog~new(work || "/host.log"), firstUser)
if umi then host~umiSource = .UmiMaker~find(.BrowserLog~new(work || "/host.log"))
/* of each run its own: the proxy gives an account what it has read before without asking the site */
letters = word("ab cd ef", 1 + umi + 2 * (kind == "xtp"))
ann = copies(letters~left(1), 32)
bob = copies(letters~right(1), 32)
a = order("t1", ann, "fetch", "url", base || "/login")
call check "PX15", a["code"] a["page"]["title"] lines(), "OK T 1"
a = order("t1", bob, "fetch", "url", base || "/form")
call check "PX16", a["code"], "OK"
call check "PX17", found(ann, "cookie") found(bob, "cookie") (found(bob, "send") > 0), "0 0 1"
/* what waits for a person's yes waits, and is sent once */
ref = ""
do e over a["elements"]
  if e["label"] == "Send it" then ref = e["ref"]
end
a = order("t1", bob, "click", "ref", ref)
call check "PX18", a["code"] posts(), "NEEDS_APPROVAL 0"
address system "rexx '" || root || "/bin/approve.rex' '" || spool || "' yes" a["approval"]["id"] with output stem shown.
do 60 while posts() = 0
  dummy = host~turn
  call SysSleep 0.1
end
a = order("t1", bob, "read")
call check "PX19", posts() (a["screen"]~pos("took") > 0), "1 1"
/* the log names the proxy's session and never the token; no file of a worker holds it */
text = .BrowserFiles~read(work || "/host.log")
call check "PX20", (text~pos(.ProxySettings~label("t1." || ann)) > 0) (text~pos(.ProxySettings~label("t1." || bob)) > 0), "1 1"
address system "grep -rl" token "'" || spool || "' '" || data || "' '" || work || "/host.log' | wc -l" with output stem n.
call check "PX21", n.1~strip, 0
if firstUser \== "" then do
  side = .WorkerSide~new(spool, firstUser)
  side~enter(side~numberOf("t1." || ann))
  seen = .stream~new(file)~open("read")~left(5)
  side~leave
  call check "PX22", seen, "ERROR"
end
/* the settings go wrong while the host runs: the next worker has no way out */
call put "nothing good"
n = lines()
a = order("t2", ann, "fetch", "url", base || "/")
call check "PX23", (a["code"] == "OK") (.JsonText~write(a)~pos("no way out") > 0) (lines() = n), "0 1 1"
host~stopAll
/* not asked for: as before */
dummy = .BrowserFiles~write(rulesFile, "site 127.0.0.1" || "0a"x || "private 127.0.0.1:" || port || "0a"x)
call check "PX24", .TransportChoice~make(.SessionRules~fromFile(rulesFile), .nil, "x")~class~id~upper, "WEBTRANSPORT"
if bad > 0 then do
  say "FAIL test_proxy" kind arg(1)~word(7) bad "of" count
  exit 1
end
say "PASS test_proxy" kind arg(1)~word(7) "(" || count "checks)"
exit 0
put:
  dummy = .BrowserFiles~remove(file)
  if arg(1)~identityHash == .nil~identityHash then return
  dummy = .BrowserFiles~write(file, arg(1))
  rights = "rw-------"
  if arg() > 1 then rights = arg(2)
  x = SysChmod(file, rights)
  return
/* NAME TEXT WORDS: with these settings a page does not come, WORDS are said, the token is not */
refused:
  if arg() > 3 then call put arg(2), arg(4)
  else call put arg(2)
  n = lines()
  settings = .ProxySettings~forRules(rules)
  settings~installKeys
  t = .TransportChoice~make(rules, settings, "x")
  q = .directory~new
  q["url"] = base || "/"
  r = t~fetch(q)
  call check arg(1), (r["body"] == "") (r["error"]~pos(arg(3)) > 0) (r["error"]~pos(token) > 0) (lines() = n), "1 1 0 1"
  if r["error"]~pos(arg(3)) = 0 then say "  said:" r["error"]
  return
/* how much of an account's reading the proxy finds for its session */
found:
  settings = .ProxySettings~forRules(rules)
  settings~installKeys
  do 30
    f = .TransportChoice~make(rules, settings, "x", "t1." || arg(1))~search(arg(2))
    if f~items > 0 then leave
    call SysSleep 0.1
  end
  return f~items
order:
  oid = "n" || random(1, 99999) || time("L")~changeStr(":", "")~changeStr(".", "")
  o = .directory~new
  o["id"] = oid
  o["account"] = arg(2)
  o["verb"] = arg(3)
  aa = .directory~new
  if arg() > 3 then aa[arg(4)] = arg(5)
  o["args"] = aa
  dir = data || "/" || arg(1)
  do d over .array~of(data, dir, dir || "/browser", dir || "/browser/orders", dir || "/browser/answers")
    dummy = .BrowserFiles~makeDir(d)
  end
  dummy = .BrowserFiles~writeEntry(dir || "/browser/orders", "o:" || oid, .JsonText~write(o))
  do 600
    if host~turn = 0 then call SysSleep 0.1
    e = .BrowserFiles~readEntry(dir || "/browser/answers/" || .BrowserFiles~digest("a:" || oid) || ".e")
    if e~identityHash == .nil~identityHash then iterate
    return .JsonText~read(e[2])["answer"]
  end
  return .directory~new~~put("NO ANSWER", "code")
lines:
  return .stream~new(logFile)~arrayIn~items
posts: procedure expose logFile
  k = 0
  do l over .stream~new(logFile)~arrayIn
    if l~word(1) == "POST" then k = k + 1
  end
  return k
check:
  count = count + 1
  if arg(2)~string == arg(3)~string then return
  bad = bad + 1
  say arg(1) "FAIL got [" || arg(2) || "] wanted [" || arg(3) || "]"
  return
::requires "BrowserHost.cls"
::requires "BrowserSession.cls"
::requires "WorkerSide.cls"
::requires "TransportChoice.cls"
::requires "BrowserLog.cls"
