/* test_lost.rex - a worker takes an order at the very moment when the host ends it: whoever
   asked is told. BL01 to BL03. Architecture: Tom Dyer. Code: Claude (Opus 5.6), 1 Jan 2027. */
parse arg work port .
parse source . . me
root = me~left(me~lastPos("/") - 1)
root = root~left(root~lastPos("/") - 1)
data = work || "/data"; spool = work || "/spool"
rulesFile = work || "/rules.txt"
do d over .array~of(spool, data, data || "/t1", data || "/t1/browser", data || "/t1/browser/orders", data || "/t1/browser/answers")
  dummy = .BrowserFiles~makeDir(d)
end
dummy = .BrowserFiles~write(rulesFile, "site 127.0.0.1" || "0a"x || "private 127.0.0.1:" || port || "0a"x)
host = .SlowLook~new(data, spool, rulesFile, root || "/bin", .BrowserLog~new(work || "/host.log"), "")
ann = copies("a", 32)
bad = 0
call check "BL01", order("/"), "OK 0"
host~memoryKb = 1000
call check "BL02", order("/slow"), "INTERRUPTED 1"
host~memoryKb = 1500000
call check "BL03", order("/"), "OK 0"
host~stopAll
if bad > 0 then do
  say "FAIL test_lost" bad
  exit 1
end
say "PASS test_lost (3 checks)"
exit 0
check:
  if arg(2) == arg(3) then return
  bad = bad + 1
  say arg(1) "FAIL got [" || arg(2) || "] wanted [" || arg(3) || "]"
  return
order:
  n = "n" || random(1, 99999)
  o = .directory~new
  o["id"] = n
  o["account"] = ann
  o["verb"] = "fetch"
  o["args"] = .directory~new~~put("http://127.0.0.1:" || port || arg(1), "url")
  dummy = .BrowserFiles~writeEntry(data || "/t1/browser/orders", "o:" || n, .JsonText~write(o))
  do 200
    if host~turn = 0 then call SysSleep 0.1
    e = .BrowserFiles~readEntry(data || "/t1/browser/answers/" || .BrowserFiles~digest("a:" || n) || ".e")
    if e~identityHash == .nil~identityHash then iterate
    a = .JsonText~read(e[2])["answer"]
    return a["code"] (a["detail"]~string~pos("memory") > 0)
  end
  return "NO ANSWER"
/* the host with a pause where the order slipped through: after it read what the worker does */
::class SlowLook subclass BrowserHost
::method alive private
  if self~memoryKb = 1000 then call SysSleep .5
  forward class (super)
::requires "BrowserHost.cls"
::requires "WorkerSide.cls"
::requires "BrowserLog.cls"
