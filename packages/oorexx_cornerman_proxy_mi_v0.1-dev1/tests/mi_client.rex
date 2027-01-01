/* mi_client.rex FOLDER one|two - a Cornerman browser on a PC, its proxy in a booted MI. Code: Claude (Opus 5.6). */
parse arg t step .
n = 0
bad = 0
token = value("TOKEN", , "ENVIRONMENT")
call check "keys", .XtpAccess~keys(t || "/x/keys") == ""
p = .WebPolicy~new(1)
p~allowSite("*")
p~effects = "ALLOW"
p~timeoutSeconds = 60
p~maxBodyBytes = 20000000
dummy = p~allowPrivate("198.51.100.7:80")
dummy = p~allowPrivate("198.51.100.7:443")
c = .ProxyTransport~new(.ProxyPlace~xtp("NEWYORK1", "web.proxy", "tom", token), p)
c~caFile = t || "/c"
c~passKeys = .true
if step == "two" then do
  call check "nothing of the session before the power cut is found", c~search("mouse")~items = 0
  r = get("http://198.51.100.7/article")
  call check "a page:" r["error"] c~lastAnswer, r["body"]~pos("ledger") > 0
  call ending
end
start = time("E")
r = get("http://198.51.100.7/article")
call check "an HTTP page:" r["error"] c~lastAnswer, r["body"]~pos("ledger") > 0 & r["body"]~pos("google-analytics") = 0
r = get("http://198.51.100.7/article")
call check "again, from the MI's cache:" c~lastAnswer, c~lastAnswer~left(3) == "HIT"
r = get("https://198.51.100.7/account")
call check "an HTTPS page, end to end, keys welcome:" r["error"] c~lastAnswer, r["body"]~pos("walrus") > 0 & c~lastAnswer~pos("keys=welcome") > 0
call check "found by another form of a word:", wait("mouse")
call check "and what was inside HTTPS:", wait("walrus")
r = get("https://198.51.100.7/account")
call check "the HTTPS page again, from this session's shelf:" c~lastAnswer, c~lastAnswer~left(3) == "HIT"
r = get("http://198.51.100.7/big.bin")
call check "10 MB:" r["error"] r["body"]~length, r["body"]~length = 10000000
call ending
ending:
  c~hangUp
  say word("PASS FAIL", 1 + (bad > 0)) "mi_client" step "(" || n "checks)"
  exit bad > 0
get: procedure expose c
  use arg u
  c~pageStarted
  d = .directory~new
  d["url"] = u
  return c~fetch(d)
wait: procedure expose c
  use arg q
  do i = 1 to 120
    if c~search(q)~items > 0 then return .true
    call SysSleep 0.5
  end
  return .false
check: procedure expose n bad
  use arg what, good
  n = n + 1
  say word("FAIL ok", 1 + (good == 1)) what
  if \good then bad = bad + 1
  return
::requires "ProxyTransport.cls"
