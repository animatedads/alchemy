/* test_host.rex WORKDIR PORT LOG [FIRSTUSER|umi] - the browser host and its workers: orders
   through a store as Cornerman's plugin writes it, two accounts apart, a page
   that hangs, and approval by the command. Architecture: Tom Dyer. Code:
   Claude (Opus 5.6), 23 and 24 Dec 2026. With FIRSTUSER, as root, each worker
   is a user of its own, and BH20 to BH26 try to get out. */
parse arg work port logFile firstUser .
base = "http://127.0.0.1:" || port
data = work || "/data"
spool = work || "/spool"
rulesFile = work || "/rules.txt"
parse source . . me
root = me~left(me~lastPos("/") - 1)
root = root~left(root~lastPos("/") - 1)
dummy = .BrowserFiles~write(rulesFile, "site 127.0.0.1" || "0a"x || "private 127.0.0.1:" || port || "0a"x || "script-seconds 200")
dummy = .BrowserFiles~makeDir(spool)
host = .BrowserHost~new(data, spool, rulesFile, root || "/bin", .BrowserLog~new(work || "/host.log"), firstUser~changeStr("umi", ""))
host~orderSeconds = 25
umi = firstUser == "umi"                  /* each browser in a µMI: UmiHost.cls on REXX_PATH */
if umi then do
  firstUser = ""
  host~umiSource = .UmiMaker~find(.BrowserLog~new(work || "/host.log"))
end
bad = 0
count = 0
ann = copies("a", 32)
bob = copies("b", 32)
a = order("t1", ann, "fetch", "url", base || "/login")
call check "BH01", a["code"] a["page"]["title"], "OK T"
a = order("t1", ann, "fetch", "url", base || "/")
call check "BH02", lastLine()~pos("sid=1") > 0, 1
a = order("t1", bob, "fetch", "url", base || "/two")
call check "BH03", a["code"] (lastLine()~pos("cookie=[]") > 0), "OK 1"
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
if umi then call check "BH10", a["code"] (time("E") < 60), "TIMEOUT 1"
else call check "BH10", a["code"] (time("E") < 60), "INTERRUPTED 1"
a = order("t1", ann, "fetch", "url", base || "/")
if umi then call check "BH11", a["code"] (lastLine()~pos("sid=1") > 0), "OK 1"       /* the cookies are the MI's: still logged in */
else call check "BH11", a["code"] (lastLine()~pos("cookie=[]") > 0), "OK 1"
a = order("t1", bob, "read")
call check "BH12", a["code"] (a["screen"]~pos("took") > 0), "OK 1"
/* too many */
host~maxWorkers = 3
a = order("t3", ann, "fetch", "url", base || "/")
call check "BH13", a["code"], "RATE_LIMITED"
text = ""
if \umi then text = .BrowserFiles~read(spool || "/t1." || bob || "/browser.log")
if umi then call check "BH14", host~isUmi("t1." || bob), 1
else call check "BH14", (text~pos("click NEEDS_APPROVAL 127.0.0.1") > 0) text~pos("prefilled") text~pos("name="), "1 0 0"
if firstUser \== "" then do
  /* what a worker that a page has taken over could try. The secret is root's */
  side = .WorkerSide~new(spool, firstUser)
  a = side~numberOf("t1." || ann)
  b = side~numberOf("t1." || bob)
  call check "BH20", (a \== b) (a >= firstUser) (.WorkerSide~look(host~processOf("t1." || bob))[1] == b), "1 1 1"
  secret = work || "/secret.json"
  dummy = .BrowserFiles~write(secret, '{"ok":true,"code":"THE KEY"}')
  x = SysChmod(secret, "rw-------")
  mine = spool || "/t1." || bob
  side~enter(b)
  seen = .stream~new(secret)~open("read")~left(5) .stream~new(spool || "/t1." || ann || "/browser.log")~open("read")~left(5) .stream~new(spool || "/new")~open("write")~left(5)
  x = SysSymlink(secret, mine || "/out/n1.json")
  x = SysSymlink(secret, mine || "/busy")
  side~leave
  call check "BH21", seen, "ERROR ERROR ERROR"
  dummy = host~turn
  got = .BrowserFiles~readEntry(data || "/t1/browser/answers/" || .BrowserFiles~digest("a:n1") || ".e")
  said = ""
  if got~identityHash \== .nil~identityHash then said = got[2]
  call check "BH22", said~pos("THE KEY") (.BrowserFiles~read(secret)~pos("THE KEY") > 0), "0 1"
  /* a folder of it that points at root's file: the host writes as the worker */
  side~enter(b)
  x = SysFileDelete(mine || "/busy")
  x = SysSymlink(secret, mine || "/in/n2.json.tmp")
  address path "rm -r" mine || "/decided"
  x = SysSymlink(work, mine || "/decided")
  side~leave
  a = order("t1", bob, "read")
  call check "BH23", .BrowserFiles~read(secret)~pos("THE KEY") > 0, 1
  call check "BH24", .File~new(work || "/zz")~exists SysGeteuid(), "0 0"
  /* a pipe instead of a file: the host does not wait for it */
  side~enter(b)
  address path "mkfifo" mine || "/out/n3.json" mine || "/busy"
  side~leave
  call time "R"
  do 3
    dummy = host~turn
  end
  call check "BH25", time("E") < 5, 1
  /* too much memory */
  host~memoryKb = 1000
  a = order("t1", ann, "fetch", "url", base || "/")
  call check "BH26", a["code"] (a["detail"]~string~pos("memory") > 0), "INTERRUPTED 1"
  host~memoryKb = 1500000
end
host~stopAll
call check "BH15", host~workersAlive, 0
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
::requires "WorkerSide.cls"
::requires "UmiWorker.cls"
::requires "rxunixsys" LIBRARY
::requires "BrowserLog.cls"
