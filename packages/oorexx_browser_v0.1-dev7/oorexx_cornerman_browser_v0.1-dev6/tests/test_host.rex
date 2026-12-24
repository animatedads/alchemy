/* test_host.rex WORKDIR PORT LOG - the browser host and its workers: orders
   through a store as Cornerman's plugin writes it, two accounts apart, a page
   that hangs, and approval by the command. Architecture: Tom Dyer. Code:
   Claude (Opus 5.6), 23 Dec 2026. */
parse arg work port logFile .
base = "http://127.0.0.1:" || port
data = work || "/data"
spool = work || "/spool"
rulesFile = work || "/rules.txt"
parse source . . me
root = me~left(me~lastPos("/") - 1)
root = root~left(root~lastPos("/") - 1)
dummy = .BrowserFiles~write(rulesFile, "site 127.0.0.1" || "0a"x || "private 127.0.0.1:" || port || "0a"x || "script-seconds 200")
dummy = .BrowserFiles~makeDir(spool)
host = .BrowserHost~new(data, spool, rulesFile, root || "/bin", .BrowserLog~new(work || "/host.log"))
host~orderSeconds = 25
bad = 0
count = 0
ann = copies("a", 32)
bob = copies("b", 32)
a = order("t1", ann, "fetch", "url", base || "/login")
call check "BH01", a["code"] a["page"]["title"], "OK T"
a = order("t1", ann, "fetch", "url", base || "/")
call check "BH02", lastLine()~pos("sid=1") > 0, 1
a = order("t1", bob, "fetch", "url", base || "/two")
call check "BH03", a["code"] lastLine()~pos("cookie=[]") > 0, "1"
a = order("t2", ann, "fetch", "url", base || "/two")
call check "BH04", lastLine()~pos("cookie=[]") > 0, 1
/* names that are not names, verbs that are not verbs */
a = order("t1", ann, "approve", "id", "x")
call check "BH05", a["code"], "INVALID_ARGUMENT"
n = give("t1", "../../etc", "fetch", "url", base || "/")
n = give("t1", "x'; touch /tmp/pwned; '", "fetch", "url", base || "/")
dummy = .BrowserFiles~writeEntry(data || "/t1/browser/orders", "o:zz", "not json")
do 5
  dummy = host~turn
end
call check "BH06", .BrowserFiles~folders(spool)~items .File~new("/tmp/pwned")~exists .BrowserFiles~list(data || "/t1/browser/orders", ".e")~items, "3 0 0"
/* sending: asked for over the store, allowed only by the command */
a = order("t1", bob, "fetch", "url", base || "/form")
ref = ""
do e over a["elements"]
  if e["label"] == "Send it" then ref = e["ref"]
end
a = order("t1", bob, "click", "ref", ref)
call check "BH07", a["code"] posts(), "NEEDS_APPROVAL 0"
address system "rexx '" || root || "/bin/approve.rex' '" || spool || "'" with output stem shown.
call check "BH08", (shown.1~pos(a["approval"]["id"]) = 1) (shown.0 > 4), "1 1"
address system "rexx '" || root || "/bin/approve.rex' '" || spool || "' yes" a["approval"]["id"] with output stem shown.
do 40 while posts() = 0
  call SysSleep 0.25
end
a = order("t1", bob, "read")
call check "BH09", posts() (a["screen"]~pos("took") > 0) (a["notices"]~toString~pos("was sent") > 0), "1 1 1"
/* a page that hangs its worker: ended, told, and the next one works */
call time "R"
a = order("t1", ann, "fetch", "url", base || "/huge")
call check "BH10", a["code"] (time("E") < 60), "INTERRUPTED 1"
a = order("t1", ann, "fetch", "url", base || "/")
call check "BH11", a["code"] lastLine()~pos("cookie=[]") > 0, "1"
a = order("t1", bob, "read")
call check "BH12", a["code"] (a["screen"]~pos("took") > 0), "OK 1"
/* too many */
host~maxWorkers = 3
a = order("t3", ann, "fetch", "url", base || "/")
call check "BH13", a["code"], "RATE_LIMITED"
text = .BrowserFiles~read(spool || "/t1." || bob || "/browser.log")
call check "BH14", (text~pos("click NEEDS_APPROVAL 127.0.0.1") > 0) text~pos("prefilled") text~pos("name="), "1 0 0"
host~stopAll
if bad > 0 then do
  say bad "of" count "FAIL"
  exit 1
end
say "PASS test_host (" || count "checks)"
exit 0

give:
  parse value "" with id
  number = random(100000, 999999)
  id = "n" || number || time("L")~changeStr(":", "")~changeStr(".", "")
  o = .directory~new
  o["id"] = id
  o["account"] = arg(2)
  o["verb"] = arg(3)
  aa = .directory~new
  if arg() > 3 then aa[arg(4)] = arg(5)
  o["args"] = aa
  dummy = .BrowserFiles~writeEntry(data || "/" || arg(1) || "/browser/orders", "o:" || id, .JsonText~write(o))
  return id
order:
  oid = give(arg(1), arg(2), arg(3), arg(4), arg(5))
  file = data || "/" || arg(1) || "/browser/answers/" || .BrowserFiles~digest("a:" || oid) || ".e"
  do 800
    if host~turn = 0 then call SysSleep 0.1
    entry = .BrowserFiles~readEntry(file)
    if entry~identityHash \== .nil~identityHash then return .JsonText~read(entry[2])["answer"]
  end
  return .directory~new~~put("NO ANSWER", "code")
posts: procedure expose logFile
  n = 0
  do l over .stream~new(logFile)~arrayIn
    if l~word(1) == "POST" then n = n + 1
  end
  return n
lastLine: procedure expose logFile
  all = .stream~new(logFile)~arrayIn
  return all[all~items]
check:
  count = count + 1
  if arg(2)~string == arg(3)~string then return
  bad = bad + 1
  say arg(1) "FAIL got [" || arg(2) || "] wanted [" || arg(3) || "]"
  return
::requires "BrowserHost.cls"
::requires "BrowserLog.cls"
