/* test_rules.rex - the rules file, and the parts that need no network. Code: Claude (Opus 5.6). */
n = 0
bad = 0
nl = "0a"x
do line over .array~of("nonsense 1", "tcp 1.2.3:80", "tcp 127.0.0.1", "tcp localhost:80", "user tom short", "cache * text/html", "cache * html 5", "cache * text/html -1", "route direct direct", "route a tcp 1.2.3.4:1 u", "route-for * mars", "strip perhaps", "prefetch many", "private 1.2.3.4", "trackers not-there.txt", "connect-port 0", "exit-address here", "cache-default 1.5", "name a b", "xtp-wire 10.209.3.1 eth1", "xtp-wire 10.208.3.2 eth1", "xtp-wire 10.209.3.2", "xtp-wire 10.209.300.2 eth1", "xtp-peer a 3 udp 1.2.3.4", "xtp-peer a 2 l2 x", "xtp-peer a 4 udp 1.2.3.4", "include not-there", "timeout=", "=5")
  r = .ProxyRules~new("name x" || nl || line)
  call check "refused:" line, r~problem~pos("line 2") = 1 | r~problem~pos("not there") > 0 | r~problem~pos("is not there") > 0 | r~problem~pos("no route") > 0
end
r = .ProxyRules~new("# all well" || nl || "cache =a.example text/html 60 # note" || nl || "cache a.example * 0" || nl || "tracker t.example" || nl || "tracker-off ok.t.example")
call check "a good file:" r~problem, r~problem == ""
call check "the first period that fits", r~ownPeriod("a.example", "text/html") == 60 & r~ownPeriod("b.a.example", "text/html") == 0 & r~ownPeriod("c.example", "text/html") == ""
call check "trackers by name and below", r~trackerOf("x.t.example") == "t.example" & r~trackerOf("ok.t.example") == "" & r~trackerOf("nott.example") == ""
call check "no user, no proxy", fails("a")
call check "tcp to the network in clear is refused unless said", fails("b")
r = .ProxyRules~new("name=newyork1-web" || nl || "xtp-wire 10.209.12.2 eth1" || nl || "xtp-peer far 3 raw36 1.2.3.4")
call check "name=value, and an MI's wire:" r~problem, r~problem == "" & r~name == "newyork1-web" & r~xtpPeers[1]~toString("L", " ") == "mu 2 l2 02:52:53:01:00:0c eth1" & r~xtpPeers[2][4] == "1.2.3.4"
/* an included file, one that includes itself, one with a fault: the problem names the file, never the line's secret */
t = "/tmp/proxy-rules-" || random(100000, 999999)
call put t, "user a" copies("0", 64) || nl || "route r xtp mu web.exit b" copies("5", 32)
r = .ProxyRules~new("include" t)
call check "include:" r~problem, r~problem == "" & r~hasUsers & r~routes~hasIndex("r")
call put t, "include" t
call check "a file that includes itself ends", .ProxyRules~new("include" t)~problem \== ""
call put t, "route r xtp mu web.exit b" copies("5", 32) "more"
r = .ProxyRules~new("include" t)
call check "a fault in it says where, and no token:" r~problem, r~problem~pos(t) = 1 & r~problem~pos("5555") = 0
call SysFileDelete t
/* REQ-00018255: a name that gives a public address first and a private one next. What is examined is what is
   connected to, each time. */
v = .ProxyServer~new(.ProxyRules~new("timeout 1" || nl || "user a" copies("0", 64)))
v~names = .NameBook~new(.TwoFaces~new, -1)
u = .WebUrl~parseURL("http://two.example/")
one = v~upstream(.array~of("direct"), u)
two = v~upstream(.array~of("direct"), u)
if one~hasIndex("carrier") then if one["carrier"] \== .nil then one["carrier"]~close
call check "a name with two faces: first" one["problem"] "then" two["status"] two["problem"], one["status"] \= 403 & two["status"] = 403 & two["problem"]~pos("127.0.0.1") > 0 & \two~hasIndex("carrier")
v~names = .NameBook~new(.TwoFaces~new, 60)
one = v~upstream(.array~of("direct"), u)
two = v~upstream(.array~of("direct"), u)
if one~hasIndex("carrier") then if one["carrier"] \== .nil then one["carrier"]~close
if two~hasIndex("carrier") then if two["carrier"] \== .nil then two["carrier"]~close
call check "and within its minute the book keeps to the address that was examined", two["status"] \= 403
/* how long */
call judge "max-age=60", "", "SHARED 60"
call judge "max-age=60, s-maxage=30", "", "SHARED 30"
call judge "private, max-age=60", "", "SESSION 60"
call judge "no-store", "", " 0"
call judge "max-age=99999999", "", "SHARED 604800"
call judge "", "", "SHARED 300"
call judge "max-age=60", "Cookie: a", "SESSION 60"
call judge "public, max-age=60", "Cookie: a", "SHARED 60"
call judge "max-age=60", "Authorization: a", "SESSION 60"
own = .ProxyRules~new("cache * * 77")
h = .ProxyHead~new("HTTP/1.1 200 OK")
h~add("Cache-Control", "no-store")
d = .CacheJudge~judge(own, "GET", "a", .ProxyHead~new, h)
call check "our period goes before the server's no-store, on the session's own shelf only", d["shelf"] == "SESSION" & d["seconds"] = 77
h = .ProxyHead~new("HTTP/1.1 200 OK")
h~add("Date", "Thu, 31 Dec 2026 20:00:00 GMT")
h~add("Expires", "Thu, 31 Dec 2026 20:01:30 GMT")
d = .CacheJudge~judge(.ProxyRules~new(""), "GET", "a", .ProxyHead~new, h)
call check "Expires less Date:" d["seconds"], d["seconds"] = 90
t = .ProxyCache~now
call SysSleep 1.1
call check "the clock counts single seconds with the digits everyone has:" t, .ProxyCache~now > t & .ProxyCache~now - t <= 3 & t~length <= 9
/* room */
c = .ProxyCache~new(1000, 600)
q = .ProxyHead~new
a = .ProxyHead~new("HTTP/1.1 200 OK")
do i = 1 to 5
  dummy = c~store("SHARED", "direct", "u" || i, q, a, copies("x", 300), 60)
  dummy = c~find("SHARED", "direct", "u1", q)
end
call check "the one not used for longest goes first:" c~size, c~size <= 1000 & c~find("SHARED", "direct", "u1", q) \== .nil & c~find("SHARED", "direct", "u2", q) == .nil
call check "too big for the shelf", \c~store("SHARED", "direct", "big", q, a, copies("x", 601), 60)
/* pages */
p = .PageReader
x = p~words("<title>A &amp; B</title><p>one<b>two</b> three<br>four<script>var a='<p>nix</p>'</script><!-- nix --><p>5 < 6 &#8364; &unknown; end")
call check "words:" x["text"]~changeStr(nl, "|"), x["title"] == "A & B" & x["text"]~pos("onetwo three") > 0 & x["text"]~pos("nix") = 0 & x["text"]~pos("5 < 6" "e282ac"x "&unknown; end") > 0
l = p~links("<base href=/d/><a href=x.html>1</a><a href='x.html#y'>2</a><a title='a>b' href=""/q"">3</a><a href=javascript:1>4</a><a download href=/f>5</a><!--<a href=/no>-->", "http://h/a/b")
call check "links:" l~toString("L", " "), l~toString("L", " ") == "http://h/d/x.html http://h/q"
do junk over .array~of("", "<", "<a", "<a href", "<a href=", "<a href='", "<!--", "</", "<script>", "&#x;&#;&", copies("<", 5000), "<a " || copies("x=""", 999))
  dummy = p~words(junk)
  dummy = p~links(junk, "http://h/")
end
call check "junk ends", .true
say word("PASS FAIL", 1 + (bad > 0)) "test_rules (" || n "checks," bad "bad)"
exit bad > 0
check: procedure expose n bad
  use arg what, good
  n = n + 1
  if \good then do
    bad = bad + 1
    say "  FAIL" what
  end
  return
put: procedure
  use arg file, text
  call SysFileDelete file
  call charout file, text || "0a"x
  call charout file
  return
judge: procedure expose n bad
  use arg control, asked, wanted
  q = .ProxyHead~new
  if asked \== "" then do
    parse var asked k ":" v
    q~add(k, v~strip)
  end
  a = .ProxyHead~new("HTTP/1.1 200 OK")
  if control \== "" then a~add("Cache-Control", control)
  d = .CacheJudge~judge(.ProxyRules~new(""), "GET", "a.example", q, a)
  call check "kept: [" || control || "] [" || asked || "] gives" d["shelf"] d["seconds"] "not" wanted, d["shelf"] d["seconds"] == wanted
  return
fails: procedure
  use arg which
  text = "tcp 127.0.0.1:1"
  if which == "b" then text = "tcp 0.0.0.0:1" || "0a"x || "user a" copies("0", 64)
  signal on syntax name yes
  s = .ProxyServer~new(.ProxyRules~new(text))
  s~listen
  s~stop
  return .false
  yes:
  return .true
::class TwoFaces
::method init
  expose n
  n = 0
::method ask unguarded
  expose n
  n = n + 1
  if n = 1 then return "93.184.216.34"
  return "127.0.0.1"
::requires "ProxyServer.cls"
