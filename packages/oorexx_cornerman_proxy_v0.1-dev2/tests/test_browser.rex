/* test_browser.rex - the Cornerman browser through the proxy over XTP: HTTPS end to end, its keys passed back, and
   what follows from that. Architecture: Tom Dyer. Code: Claude (Opus 5.6). */
port = value("B",, "ENVIRONMENT")
w = value("W",, "ENVIRONMENT")
token = value("TOKEN",, "ENVIRONMENT")
n = 0
bad = 0
call check "XTP keys", .XtpAccess~keys(w || "/xtp.keys") == ""
secure = "https://localhost:" || port + 1
t = transport("tls", "")
r = page(t, secure || "/article")
call check "an HTTPS page, verified and shown:" r["error"], r["status"] = 200 & r["body"]~pos("ledger") > 0
call check "it went through a tunnel, and the keys were welcome:" t~lastAnswer, t~lastAnswer~pos("TUNNEL; keys=welcome") = 1
call check "the page came as the site sent it: the proxy changed nothing", r["body"]~pos("google-analytics") > 0
f = wait(t, "mouse ledger", 1)
call check "it can be searched, with the key passed back", f~items = 1
if f~items = 1 then call check "and says where it was read:" f[1]["url"], f[1]["url"] == secure || "/article"
r = page(t, secure || "/article")
call check "asked for again it comes from this session's shelf:" t~lastAnswer, t~lastAnswer~left(3) == "HIT" & r["body"]~pos("ledger") > 0
call check "so the site was asked once", seen("https GET /article") = 1
/* prefetch from an HTTPS page: the proxy's own retrieval, without cookies */
do i = 1 to 60 until seen("https GET /two") > 0 & seen("https GET /three") > 0
  call SysSleep 0.1
end
call SysSleep 0.5
before = seen("https GET /two")
r = page(t, secure || "/two")
call check "a page it leads to was there before it was asked for:" t~lastAnswer, before = 1 & seen("https GET /two") = 1 & t~lastAnswer~left(3) == "HIT" & r["body"]~pos("lighthouses") > 0
/* another session, another user */
o = transport("other", "")
call check "another session finds none of it", o~search("mouse")~items = 0
r = page(o, secure || "/article")
call check "nor is it given the page from the shelf:" o~lastAnswer, o~lastAnswer~left(6) == "TUNNEL" & seen("https GET /article") = 2
/* keys not passed */
k = transport("silent", "")
call check "keys are not passed unless that is said", \.ProxyTransport~new(.ProxyPlace~xtp("PROXYA", "web.proxy", "tom", token), policy())~passKeys
k~passKeys = .false
r = page(k, secure || "/account")
call SysSleep 1
call check "with passKeys off the page is shown and the proxy has read nothing:" k~lastAnswer, r["status"] = 200 & k~lastAnswer~pos("keys") = 0 & k~search("walrus")~items = 0
/* over TCP on the same machine */
c = .ProxyTransport~new(.ProxyPlace~tcp("127.0.0.1", port + 2, "tom", token, "tcp"), policy())
c~caFile = w || "/c"
c~passKeys = .true
r = page(c, secure || "/account")
f = wait(c, "walrus", 1)
call check "the same over TCP on this machine", r["status"] = 200 & f~items = 1
/* TLS is checked here, by the browser */
x = transport("strict", "")
x~caFile = w || "/c2"
r = page(x, secure || "/five")
call check "a certificate nobody vouches for is refused by the browser:" r["error"], r["status"] = 0 & r["error"]~pos("certificate verify failed") > 0 & seen("https GET /five") = 0
/* POST inside HTTPS */
q = .directory~new
q["url"] = secure || "/take"
q["method"] = "POST"
q["body"] = "a=1"
r = t~fetch(q)
call check "a form over HTTPS:" r["error"], r["body"]~pos("took a=1") > 0
r = t~fetch(q)
call check "is sent each time", seen("https POST /take") = 2
/* trackers and routes */
r = page(t, "https://stats.g.doubleclick.net/")
call check "a tracker by HTTPS is refused with its reason:" r["error"], r["error"] \== "" & r["status"] = 0
l = transport("travel", "london")
r = page(l, secure || "/where")
call check "HTTPS by way of London over XTP, twice through:" r["error"], r["body"]~pos("You are in London") > 0
f = wait(l, "London", 1)
call check "and searched here", f~items = 1
y = transport("travel2", "newyork")
r = page(y, "http://127.0.0.1:" || port || "/where")
call check "HTTP by way of New York over TCP:" r["error"], r["body"]~pos("You are in New York") > 0
/* the browser's own rules still hold */
r = page(t, "http://127.0.0.1:22/")
call check "the browser's policy is asked first:" r["error"], r["refused"] == "PRIVATE"
z = .ProxyTransport~new(.ProxyPlace~xtp("PROXYA", "web.proxy", "tom", "0123"), policy())
r = page(z, "http://127.0.0.1:" || port || "/two")
call check "a wrong token over XTP:" r["error"], r["error"]~pos("does not know") > 0
do a over .array~of(t, o, k, c, l, y)
  a~hangUp
end
say word("PASS FAIL", 1 + (bad > 0)) "test_browser (" || n "checks," bad "bad)"
exit bad > 0

check: procedure expose n bad
  use arg what, good
  n = n + 1
  if \good then do
    bad = bad + 1
    say "  FAIL" what
  end
  return
policy: procedure expose port
  p = .WebPolicy~interactive
  dummy = p~allowPrivate("127.0.0.1:" || port)
  dummy = p~allowPrivate("127.0.0.1:" || port + 1)
  controlled = .WebPolicy~new(1)
  controlled~allowSite("*")
  controlled~effects = "ALLOW"
  dummy = controlled~allowPrivate("127.0.0.1:" || port)
  dummy = controlled~allowPrivate("127.0.0.1:" || port + 1)
  return controlled
transport: procedure expose port w token
  use arg label, route
  a = .ProxyTransport~new(.ProxyPlace~xtp("PROXYA", "web.proxy", "tom", token, label, route), policy())
  a~caFile = w || "/c"
  a~passKeys = .true
  return a
page: procedure
  use arg t, address
  t~pageStarted
  q = .directory~new
  q["url"] = address
  return t~fetch(q)
seen: procedure expose w
  use arg what
  s = .stream~new(w || "/log")
  s~open("read")
  text = s~charIn(1, s~chars)
  s~close
  return text~countStr(what || " ")
wait: procedure
  use arg t, question, many
  do i = 1 to 50
    f = t~search(question)
    if f~items >= many then return f
    call SysSleep 0.1
  end
  return f
::requires "ProxyTransport.cls"
