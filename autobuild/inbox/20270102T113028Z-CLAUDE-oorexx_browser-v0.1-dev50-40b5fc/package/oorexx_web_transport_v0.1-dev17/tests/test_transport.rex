/* test_transport.rex PORT TLSPORT LOG - the transport by itself, against
   site.py. Architecture: Tom Dyer. Code: Claude (Opus 5.6), 23 Dec 2026. */
parse arg port tls logFile .
base = "http://127.0.0.1:" || port
bad = 0
count = 0
/* the list of sites */
t = make("site 127.0.0.1")
call check "WT01", code(t, base || "/"), ""
call check "WT02", code(t, "http://localhost:" || port || "/"), "SITE"
q = .WebPolicy~new(1)
q~allowSite("example.com")
q~allowSite("=www.other.test")
q~denySite("bad.example.com")
call check "WT03", q~siteAllowed("example.com") q~siteAllowed("a.example.com") q~siteAllowed("notexample.com") q~siteAllowed("www.other.test") q~siteAllowed("a.www.other.test") q~siteAllowed("x.bad.example.com"), "1 1 0 1 0 0"
/* a site list of * is still only the public internet */
any = .WebTransport~new(.WebPolicy~new(1)~~allowSite("*"))
do host over .array~of("127.0.0.1", "127.1", "2130706433", "0177.0.0.1", "localhost", "169.254.169.254", "10.0.0.1", "192.168.1.1", "100.64.0.1", "0.0.0.0")
  c = code(any, "http://" || host || "/")
  call check "WT04" host, (c == "PRIVATE" | c == "DNS"), 1
end
call check "WT05", code(any, "http://[::1]/"), "HOST"
call check "WT06", code(any, "http://x@example.com/"), "HOST"
call check "WT07", code(any, "http://example.com:22/"), "PORT"
call check "WT08", code(any, "gopher://example.com/"), "SCHEME"
/* our own name, but for the hosts that have a line */
n = make("site 127.0.0.1")
n~userAgent = "OurBrowser/1(x)"
dummy = get(n, base || "/")
call check "WT30", lastLine()~pos("agent=[OurBrowser/1(x)]") > 0, 1
call check "WT31", n~policy~setting("compatible-name", "*") n~policy~setting("compatible-name", "a b") n~policy~setting("compatible-chrome", "x"), "0 0 0"
call check "WT32", n~policy~setting("compatible-name", "127.0.0.1") n~policy~setting("compatible-chrome", "151"), "1 1"
dummy = get(n, base || "/")
call check "WT33", lastLine()~pos("agent=[Mozilla/5.0 (X11; Linux x86_64) AppleWebKit/537.36 (KHTML, like Gecko; compatible; OurBrowser/1(x)) Chrome/151.0.0.0 Safari/537.36]") > 0, 1
call check "WT34", n~nameFor("other.test") n~nameFor("x127.0.0.1"), "OurBrowser/1(x) OurBrowser/1(x)"
/* redirects are examined too */
call check "WT09", code(t, base || "/go?http://169.254.169.254/"), "SITE"
call check "WT10", code(t, base || "/go?file:///etc/passwd"), "SCHEME"
r = get(t, base || "/loop")
call check "WT11", r["error"], "too many redirects"
r = get(t, base || "/go?/two")
call check "WT12", r["url"], base || "/two"
/* nothing slips into the request */
r = get(t, base || "/two" || "0d0a"x || "X-Injected: yes")
call check "WT13", lastLine()~pos("x=[]") > 0, 1
/* cookies */
r = get(t, base || "/login")
r = get(t, base || "/")
call check "WT14", between(lastLine()), "sid=1; seen=yes"
r = get(t, base || "/deep/er")
call check "WT15", between(lastLine()), "sid=1; seen=yes; deep=1"
r = get(t, base || "/deeper")
call check "WT16", between(lastLine()), "sid=1; seen=yes"
call check "WT17", t~scriptCookies(base || "/"), "seen=yes"
t~setScriptCookie(base || "/", "sid=stolen; Path=/")
r = get(t, base || "/")
call check "WT18", between(lastLine()), "sid=1; seen=yes"
r = ask(t, base || "/", "GET", "", "SCRIPT", "http://elsewhere.test/")
call check "WT19", between(lastLine()), ""
r = get(t, base || "/logout")
r = get(t, base || "/")
call check "WT20", between(lastLine()), "seen=yes"
u = make("site 127.0.0.1")
r = get(u, base || "/")
call check "WT21", between(lastLine()), ""
/* sizes and times */
r = get(t, base || "/zip")
call check "WT22", r["body"]~pos("zipped") > 0, 1
r = get(t, base || "/chunk")
call check "WT23", r["body"], "<p>one two</p>"
small = make("site 127.0.0.1", "body-bytes 1000000", "timeout 2")
call time "R"
r = get(small, base || "/bomb")
call check "WT24", (r["error"] \== "") (r["body"]~length = 0), "1 1"
r = get(small, base || "/big")
call check "WT25", r["error"]~pos("over") > 0, 1
r = get(small, base || "/slow")
call check "WT26", r["error"]~pos("in time") > 0, 1
r = get(small, base || "/drip")
call check "WT27", (r["error"]~pos("in time") > 0) (time("E") < 25), "1 1"
/* sending data */
before = lines()
r = ask(t, base || "/take", "POST", "a=1", "FORM", base || "/form")
call check "WT28", r["refused"] (lines() = before) t~heldSends~items, "EFFECT 1 1"
held = t~heldSends[1]
t~arm(held)
r = ask(t, base || "/take", "POST", "a=2", "FORM", base || "/form")
call check "WT29", r["refused"] (lines() = before), "EFFECT 1"
t~arm(held)
r = ask(t, base || "/take", "POST", "a=1", "FORM", base || "/form")
call check "WT30", r["refused"] || r["status"], "200"
r = ask(t, base || "/take", "POST", "a=1", "FORM", base || "/form")
call check "WT31", r["refused"], "EFFECT"
/* headers of a page's script */
d = .directory~new; d["url"] = base || "/deep/x"; d["purpose"] = "SCRIPT"; d["initiator"] = base || "/form"
d["extra"] = "Accept: application/json" || "0a"x || "x-csrf-token: a b" || "0a"x || "x-http-method-override: DELETE" || "0a"x || "cookie: evil=1" || "0a"x || "referer: evil" || "0a"x || "sec-fetch-mode: evil" || "0a"x || "host: evil" || "0a"x || "bad name: 1" || "0a"x || "nothing"
r = t~fetch(d)
call check "WT60", r["status"] lastLine()~substr(lastLine()~pos(" h=[") + 1), "200 h=[application/json|a b|||]"
call check "WT61", lastLine()~pos("evil"), 0
d["initiator"] = "http://other.test/"
r = t~fetch(d)
call check "WT62 another origin gets none", lastLine()~pos("a b") lastLine()~pos("h=[application/json"), "0 0"
d["initiator"] = base || "/form"; d["purpose"] = "PAGE"
r = t~fetch(d)
call check "WT63 only a script's request has them", lastLine()~pos("a b"), 0
x = .WebPolicy~cleanExtra(d["extra"] || "0a"x || "a: 1" || "0d"x || "b: 2", "POST")
call check "WT64", x~makeArray("0a"x)~toString("L", ",") (.WebPolicy~cleanExtra(x, "POST") == x), "accept: application/json,x-csrf-token: a b,x-http-method-override: DELETE 1"
call check "WT65", .WebPolicy~cleanExtra("a:" copies("x", 9000), "GET"), ""
/* a script's yes is for the same data and the same headers */
d = .directory~new; d["url"] = base || "/take"; d["purpose"] = "SCRIPT"; d["initiator"] = base || "/form"; d["method"] = "POST"; d["body"] = "a=1"; d["extra"] = "x-csrf-token: t1"
before = lines(); r = t~fetch(d); held = t~heldSends~lastItem
d["body"] = "a=1000"; t~arm(held); r = t~fetch(d); one = r["refused"]
d["body"] = "a=1"; d["extra"] = "x-csrf-token: t2"; t~arm(held); r = t~fetch(d)
call check "WT66", one r["refused"] (lines() = before), "EFFECT EFFECT 1"
d["extra"] = "x-csrf-token: t1"; t~arm(held); r = t~fetch(d)
call check "WT67", r["refused"] || r["status"] (lastLine()~pos("|t1|") > 0), "200 1"
free = make("site 127.0.0.1", "site localhost", "effects ALLOW")
r = ask(free, base || "/keep", "POST", "a=9", "FORM", base || "/form")
call check "WT32", r["refused"], "EFFECT"
/* budgets */
few = make("site 127.0.0.1", "page-requests 2")
r = get(few, base || "/")
r = get(few, base || "/")
call check "WT33", code(few, base || "/"), "BUDGET"
few~pageStarted
call check "WT34", code(few, base || "/"), ""
/* TLS */
s = make("site 127.0.0.1", "site localhost", "private 127.0.0.1:" || tls)
r = get(s, "https://localhost:" || tls || "/")
call check "WT35", r["status"] (r["error"] == ""), "200 1"
r = get(s, "https://127.0.0.1:" || tls || "/")
call check "WT36", (r["error"] \== ""), 1
s~caFile = "/etc/ssl/certs/ca-certificates.crt"
r = get(s, "https://localhost:" || tls || "/")
call check "WT37", (r["error"] \== "") r["body"]~length, "1 0"
/* a page out on the internet and this computer's network, for a person */
p = .WebTransport~new
call check "WT38", code(p, base || "/"), ""
r = ask(p, base || "/", "GET", "", "SCRIPT", "http://8.8.8.8/")
call check "WT39", r["refused"], "PRIVATE"
/* settings as text */
x = .WebPolicy~new(1)
call check "WT40", x~setting("site", "a b") x~setting("site", "*.example.com") x~setting("effects", "maybe") x~setting("timeout", "-1") x~setting("sites", "x"), "0 0 0 0 -1"
/* several at the same time */
z = make("site 127.0.0.1")
call time "R"
r = z~fetchAll(list(base || "/late?", 8))
took = time("E")
call check "WT41", took < 5, 1                          /* in turn: 6 seconds or more */
all = ""
do o over r
  all = all o["body"]
end
call check "WT42", all, " n0 n1 n2 n3 n4 n5 n6 n7"
call check "WT43", z~cookies~items, 8
r = get(z, base || "/most")
call check "WT44", r["body"], 6
one = make("site 127.0.0.1", "page-requests 5")
do 10                                                    /* a race would show in some round */
  one~pageStarted
  before = lines()
  r = one~fetchAll(list(base || "/two?", 12))
  refused = 0
  do o over r
    refused = refused + (o["refused"] == "BUDGET")
  end
  call check "WT45", refused (lines() - before), "7 5"
end
mix = .array~of(q_(base || "/two"), q_("http://169.254.169.254/"), q_(base || "/go?http://localhost/"), q_("file:///etc/passwd"), q_(base || "/zip"))
r = z~fetchAll(mix)
call check "WT46", r[1]["status"] r[2]["refused"] r[3]["refused"] r[4]["refused"] r[5]["body"]~pos("zipped") > 0, 1
s = make("site localhost", "private 127.0.0.1:" || tls, "parallel 12", "page-requests 500")
fine = 0
do 5
  do o over s~fetchAll(list("https://localhost:" || tls || "/two?", 24))
    fine = fine + (o["status"] = 200 & o["body"]~pos("Second") > 0)
  end
end
call check "WT47", fine, 120
call check "WT48", z~fetchAll(.array~new)~items, 0
/* style sheets and scripts are kept as long as the server allows */
s = make("site 127.0.0.1")
call check "WT49", hits("/keep.js?max-age=60", 3) hits("/keep.js?no-store", 2) hits("/keep.js?max-age=60,no-cache", 2) hits("/keep.js?max-age=0", 2) hits("/keep.css", 2) hits("/two", 2), "1 2 2 2 2 2"
a = part(s, "/keep.js?max-age=60")
call check "WT50", a["body"] a["status"] a["headers"]["content-type"], "var kept = 1; 200 text/javascript"
/* a script's request and another transport get nothing of it */
n = lines(); x = ask(s, base || "/keep.js?max-age=60", "GET", "", "SCRIPT", base || "/"); t = make("site 127.0.0.1"); x = part(t, "/keep.js?max-age=60")
call check "WT51", lines() - n, 2
/* the time is over: asked with the tag, answered 304, the body is ours, and it is good for another minute */
x = part(s, "/keep.js?max-age=1"); call SysSleep 2.1; n = lines(); a = part(s, "/keep.js?max-age=1"); b = part(s, "/keep.js?max-age=1")
call check "WT52", lines() - n a["body"] a["status"] b["body"], "1 var kept = 1; 200 var kept = 1;"
/* forget: nothing is left, and the server is asked again */
s~forget; m = s~kept~items; n = lines(); x = part(s, "/keep.js?max-age=60")
call check "WT53", m lines() - n, "0 1"
k = .KeptFiles~new
do i = 1 to 9
  o = .directory~new; o["status"] = 200; o["body"] = copies("x", 5000000); o["headers"] = .directory~new; o["headers"]["content-type"] = "text/css"; o["headers"]["cache-control"] = "max-age=9"
  k~take(i, o, 100); x = k~find(1)
end
call check "WT54", k~items (k~find(1)~identityHash \== .nil~identityHash) (k~find(9)~identityHash \== .nil~identityHash), "4 1 1"
if bad > 0 then do
  say bad "of" count "FAIL"
  exit 1
end
say "PASS test_transport (" || count "checks)"
exit 0

make:
  pol = .WebPolicy~new(1)
  pol~setting("private", "127.0.0.1:" || port)
  do i = 1 to arg()
    parse value arg(i) with k v
    if pol~setting(k, v) \= 1 then say "setting not taken:" arg(i)
  end
  return .WebTransport~new(pol)
q_: procedure
  use arg url
  d = .directory~new
  d["url"] = url
  return d
list: procedure
  use arg start, n
  out = .array~new
  do i = 0 to n - 1
    out~append(q_(start || i))
  end
  return out
hits: procedure expose s base logFile
  use arg path, times
  n = lines()
  do times; x = part(s, path); end
  return lines() - n
part: procedure expose base
  use arg tr, path
  return ask(tr, base || path, "GET", "", "PART", base || "/")
get: procedure
  use arg tr, url
  return ask(tr, url, "GET", "", "PAGE", "")
ask: procedure
  use arg tr, url, method, body, purpose, initiator
  d = .directory~new
  d["url"] = url
  d["method"] = method
  d["body"] = body
  d["purpose"] = purpose
  d["initiator"] = initiator
  return tr~fetch(d)
code: procedure
  use arg tr, url
  return get(tr, url)["refused"]
lastLine: procedure expose logFile
  all = .stream~new(logFile)~arrayIn
  return all[all~items]
lines: procedure expose logFile
  return .stream~new(logFile)~arrayIn~items
between: procedure
  parse arg "cookie=[" c "]"
  return c
check:
  count = count + 1
  if arg(2) == arg(3) then return
  bad = bad + 1
  say arg(1) "FAIL got [" || arg(2) || "] wanted [" || arg(3) || "]"
  return
::requires "WebTransport.cls"
