/* test_umi.rex PORT LOG FOLDER [GUEST] - page and JavaScript in a µMI, network at the MI's
   side, against the site that misbehaves (site.py). The µMI is the grid emulator's
   stand-in with its UmiHost, unchanged: a process in a network namespace with no
   interface up. With GUEST, a native guest that has the routine UmiService, in its
   place (tests/native). Architecture: Tom Dyer. Code: Claude (Opus 5.6), 24 Dec 2026. */
parse arg port logFile folder guest .
base = "http://127.0.0.1:" || port
bad = 0
count = 0
parse source . . me
root = me~left(me~lastPos("/", me~lastPos("/", me~lastPos("/") - 1) - 1) - 1)
bundle = .UmiBundle~make(root)
if guest \== "" then bundle = bundle~changeStr("::routine umiFirst", "::routine umiFirst public")
rulesText = "site 127.0.0.1" || "0a"x || "site localhost" || "0a"x || "private 127.0.0.1:" || port || "0a"x || "script-seconds 3"
rules = .SessionRules~new(rulesText)
quiet = .Quiet~new
u = parentOf("MI1.browser", folder || "/u1")
s = .UmiAccount~new(u, bundle, rules, quiet)
s~seconds = 40
call check "UM01", s~gate~transport~userAgent, .UmiBundle~userAgent(bundle)
/* the same verbs as a session in this process */
a = do_("fetch", "url", base || "/")
call check "UM02", a["code"] a["page"]["title"] a["elements"]~items, "OK Home 3"
call check "UM03", lastLine()~pos("agent=[" || .UmiBundle~userAgent(bundle) || "]") > 0, 1
b = do_("click", "ref", refOf(a, "Second page"))
c = do_("click", "ref", refOf(a, "Second page"))
call check "UM04", b["code"] b["page"]["title"] c["code"], "OK Two STALE"
/* what the µMI's process can reach by itself: nothing */
net = .stream~new("/proc/" || u~pid || "/net/dev")~arrayIn
routes = .stream~new("/proc/" || u~pid || "/net/route")~arrayIn
call check "UM05", net~items (net~lastItem~word(1)) (routes~items <= 1), "3 lo: 1"      /* two lines of heading and lo; no route */
/* sending waits for a person, and the MI shows and keeps what is sent */
a = do_("fetch", "url", base || "/form")
c = do_("type", "ref", refOf(a, "Name"), "text", "Tom & Co")
before = posts()
c = do_("submit", "ref", refOf(a, "Name"))
call check "UM06", c["code"] (posts() = before) c["approval"]["to"], "NEEDS_APPROVAL 1" base
shown = .JsonText~write(c["approval"])
call check "UM07", (shown~pos("Tom & Co") > 0) (shown~pos('"token"') > 0), "1 1"
id = c["approval"]["id"]
call check "UM08", s~pending~items s~pending[1]["id"], "1" id
x = s~approve("abcdefgh")
y = s~perform("approve", args("id", id))
call check "UM09", x["code"] y["code"] (posts() = before), "NOT_FOUND INVALID_ARGUMENT 1"
x = s~approve(id)
call check "UM10", x["code"] (posts() - before) (x["screen"]~pos("took name=Tom") > 0), "OK 1 1"
x = s~approve(id)
call check "UM11", x["code"] (posts() - before), "NOT_FOUND 1"
/* a form that was held and left alone does not cling to the next page's links */
a = do_("fetch", "url", base || "/form")
c = do_("submit", "ref", refOf(a, "Name"))
a = do_("fetch", "url", base || "/")
b = do_("click", "ref", refOf(a, "Second page"))
call check "UM11b", c["code"] b["code"] b["page"]["title"], "NEEDS_APPROVAL OK Two"
/* a script that sends */
a = do_("fetch", "url", base || "/autopost")
call check "UM12", a["screen"]~pos("blocked") > 0, 1
a = do_("fetch", "url", base || "/scriptpost")
before = posts()
c = do_("click", "ref", refOf(a, "Buy"))
call check "UM13", c["code"] (posts() = before) (.JsonText~write(c["approval"])~pos("item=1") > 0), "NEEDS_APPROVAL 1 1"
x = s~approve(c["approval"]["id"])
call check "UM14", (posts() - before) (x["screen"]~pos("sent: took item=1") > 0), "1 1"
c = do_("click", "ref", refOf(a, "Buy"))
call check "UM15", c["code"] (posts() - before), "NEEDS_APPROVAL 1"
call check "UM16", s~refuse(c["approval"]["id"]) s~pending~items, "1 0"
/* headers of a page's script: they go to its own site, a person sees them, and the yes is for what was shown */
a = do_("fetch", "url", base || "/hget")
call check "UH70", (a["screen"]~pos("got 200") > 0) lastHead(), "1 h=[application/json|tok|||]"
a = do_("fetch", "url", base || "/hpost")
before = posts()
c = do_("click", "ref", refOf(a, "Save"))
call check "UH71", c["code"] (posts() = before) (.JsonText~write(c["approval"])~pos("(header) x-csrf-token") > 0) (.JsonText~write(c["approval"])~pos("tok1") > 0), "NEEDS_APPROVAL 1 1 1"
x = s~approve(c["approval"]["id"])
call check "UH72", (posts() - before) (x["screen"]~pos("sent: took item=1") > 0) (lastHead()~pos("|tok1|") > 0), "1 1 1"
before = posts()
do where over .array~of("/hturn", "/hhead")
  a = do_("fetch", "url", base || where)
  c = do_("click", "ref", refOf(a, "Save"))
  x = s~approve(c["approval"]["id"])
  call check "UH73" where, x["code"] (posts() - before), "NEEDS_APPROVAL 0"
  if x~hasIndex("approval") then dummy = s~refuse(x["approval"]["id"])
end
/* what a page's script can reach; the log-in cookie stays at the MI */
a = do_("fetch", "url", base || "/login")
a = do_("fetch", "url", base || "/thief")
call check "UM17", a["screen"]~strip~pos("no,no,no,no,GOT 11 cookie=seen=yes") > 0, 1
g = s~gate
text = g~umiService("COOKIES", base || "/")
w = .WireFields~unpack(g~umiService("FETCH", .WireFields~pack(args("url", base || "/login"))))
call check "UM18", text~pos("sid=") w["headers"]~caselessPos("set-cookie"), "0 0"
/* a µMI taken over by a page: it says what it likes at the door */
before = posts()
claims = g~refusedClaims
evil = args("url", base || "/take", "method", "POST", "body", "item=9", "purpose", "FORM")
w = .WireFields~unpack(g~umiService("FETCH", .WireFields~pack(evil)))
call check "UM19", w["refused"] (posts() - before), "EFFECT 0"
hold = args("id", "goodid22", "method", "POST", "url", base || "/take", "body", "item=1", "purpose", "FORM")
dummy = g~umiService("HOLD", .WireFields~pack(hold))
hold["body"] = "item=1000"
dummy = g~umiService("HOLD", .WireFields~pack(hold))         /* a second word on the same id is not heard */
p = g~pending[1]
call check "UM20", p["fields"][1]["value"], "1"
dummy = g~decide("goodid22", 1)
w = .WireFields~unpack(g~umiService("FETCH", .WireFields~pack(evil)))
call check "UM21", w["refused"] (posts() - before) (g~refusedClaims - claims), "EFFECT 0 1"
good = args("url", base || "/take", "method", "POST", "body", "item=1", "purpose", "FORM")
w = .WireFields~unpack(g~umiService("FETCH", .WireFields~pack(good)))
w2 = .WireFields~unpack(g~umiService("FETCH", .WireFields~pack(good)))
call check "UM22", w["refused"] w2["refused"] (posts() - before), " EFFECT 1"
dummy = g~umiService("HOLD", .WireFields~pack(args("id", "goodid33", "method", "POST", "url", base || "/take", "body", "x=1", "purpose", "FORM")))
dummy = g~decide("goodid33", 1)
g~close                                                      /* the order is over */
w = .WireFields~unpack(g~umiService("FETCH", .WireFields~pack(args("url", base || "/take", "method", "POST", "body", "x=1", "purpose", "FORM"))))
call check "UM23", w["refused"] (posts() - before), "EFFECT 1"
do t over .array~of("https://example.com/", "http://10.0.0.1/", "http://169.254.169.254/latest", "file:///etc/passwd", "http://127.0.0.1:22/")
  w = .WireFields~unpack(g~umiService("FETCH", .WireFields~pack(args("url", t))))
  if w["refused"]~string == "" | w["refused"]~identityHash == .nil~identityHash then call check "UM24", t "went out", ""
end
call check "UM25", refusedAt(g, "HOLD", .WireFields~pack(args("id", "../../x", "method", "POST", "url", "u", "body", "", "purpose", "FORM"))) refusedAt(g, "RM", "/") refusedAt(g, "FETCH", "not fields") refusedAt(g, "FETCH", "3 99999:url"), "1 1 1 1"
do i = 1 to 9
  x = refusedAt(g, "HOLD", .WireFields~pack(args("id", "flood" || i, "method", "POST", "url", base || "/take", "body", "", "purpose", "FORM")))
end
call check "UM26", x g~pending~items g~pending[1]["id"], "0 1 flood9"
do p over g~pending
  dummy = g~decide(p["id"], 0)
end
/* a page that never stops */
call time "R"
a = do_("fetch", "url", base || "/spin")
call check "UM27", a["code"] (a["screen"]~pos("before") > 0) (time("E") < 12), "OK 1 1"
/* a µMI past its time, and one that dies: the next order has a clean one, the log-in lives on */
s~seconds = 0.2
gen = u~gen
a = do_("fetch", "url", base || "/spin")
s~seconds = 40
b = do_("read")
c = do_("fetch", "url", base || "/")
call check "UM28", a["code"] (u~gen > gen) b["code"] c["code"] (lastLine()~pos("sid=1") > 0), "TIMEOUT 1 NOT_FOUND OK 1"
gen = u~gen
.Killer~new~kill(u~pid, 1)
a = do_("fetch", "url", base || "/spin")
b = do_("fetch", "url", base || "/two")
call check "UM29", a["code"] (u~gen > gen) b["page"]["title"], "INTERNAL 1 Two"
/* the sites are not told to the µMI */
call check "UM30", .UmiAccount~rulesForUmi(rules)~pos("127.0.0.1"), 0
a = do_("fetch", "url", base || "/many")
call check "UM31", a["screen"]~strip("T", "0a"x), "1: 01234567"
/* two accounts at once: two µMIs, neither knows the other's cookies or page */
u2 = parentOf("MI1.browser2", folder || "/u2")
s2 = .UmiAccount~new(u2, bundle, rules, quiet)
m1 = .Ask~new(s, "fetch", args("url", base || "/form"))~start("go")
a2 = s2~perform("fetch", args("url", base || "/"))
r1 = m1~result
call check "UM32", r1["code"] r1["page"]["title"] a2["page"]["title"], "OK Form Home"
call check "UM33", lastFor("/")~pos("cookie=[]") > 0, 1
c = do_("close")
a = do_("fetch", "url", base || "/")
call check "UM34", c["code"] (lastLine()~pos("cookie=[]") > 0), "OK 1"
/* three at the same moment, each with its own cookie and page */
u3 = parentOf("MI1.browser3", folder || "/u3")
s3 = .UmiAccount~new(u3, bundle, rules, quiet)
dummy = s~perform("fetch", args("url", base || "/login"))
asks = .array~of(.Ask~new(s, "fetch", args("url", base || "/thief")), .Ask~new(s2, "fetch", args("url", base || "/form")), .Ask~new(s3, "fetch", args("url", base || "/many")))
sent = .array~new
do ask over asks
  sent~append(ask~start("go"))
end
r1 = sent[1]~result
r2 = sent[2]~result
r3 = sent[3]~result
call check "UM37", (r1["screen"]~pos("GOT 11") > 0) r2["page"]["title"] r3["screen"]~strip("T", "0a"x), "1 Form 1: 01234567"
call check "UM38", (lastFor("/thief")~pos("sid=1") > 0) (lastFor("/form")~pos("sid=") > 0) (lastFor("/many")~pos("sid=") > 0), "1 0 0"
s3~stop
/* neither the browser nor the engine is loaded on this side */
call check "UM36", .RexxmasBrowser .Rexxmas .BrowserSession, ".REXXMASBROWSER .REXXMAS .BROWSERSESSION"
s~stop
s2~stop
call SysSleep 0.5
call check "UM35", u~alive u2~alive, "0 0"
if bad > 0 then do
  say bad "of" count "FAIL"
  exit 1
end
say "PASS test_umi (" || count "checks)"
exit 0

do_:
  dd = .directory~new
  do i = 2 to arg() by 2
    dd[arg(i)] = arg(i + 1)
  end
  return s~perform(arg(1), dd)
parentOf: procedure expose guest quiet
  use arg name, folder
  if guest == "" then return .UmiHost~new(name, folder, 64, quiet)
  return .context~package~loadPackage("UmiDoorHost.cls")~findClass("UmiDoorHost")~new(name, folder, guest, quiet)
args: procedure
  d = .directory~new
  do i = 1 to arg() by 2
    d[arg(i)] = arg(i + 1)
  end
  return d
refusedAt: procedure
  use arg gate, op, data
  signal on syntax name yes
  x = gate~umiService(op, data)
  return 0
  yes:
  return 1
refOf: procedure
  use arg answer, label
  if answer~hasIndex("elements") then do e over answer["elements"]
    if e["label"] == label then return e["ref"]
  end
  return "(none)"
lastHead: procedure expose logFile
  f = .stream~new(logFile); l = ""
  do while f~lines > 0; l = f~lineIn; end
  f~close
  return l~substr(max(1, l~pos(" h=[") + 1))
posts: procedure expose logFile
  n = 0
  do l over .stream~new(logFile)~arrayIn
    if l~word(1) == "POST" then n = n + 1
  end
  return n
lastLine: procedure expose logFile
  all = .stream~new(logFile)~arrayIn
  return all[all~items]
lastFor: procedure expose logFile
  use arg path
  out = ""
  do l over .stream~new(logFile)~arrayIn
    if l~word(3) == path then out = l
  end
  return out
check:
  count = count + 1
  if arg(2)~string == arg(3)~string then return
  bad = bad + 1
  say arg(1) "FAIL got [" || arg(2) || "] wanted [" || arg(3) || "]"
  return
::class Quiet
::method log unguarded
::method logLine unguarded
  use arg text
  if value("UMI_SAY", , "ENVIRONMENT") \== "" then say "LOG" text
::class Killer
::method kill unguarded
  use arg pid, after
  reply
  call SysSleep after
  x = SysKill(pid, 9)
::class Ask
::method init
  expose who verb args
  use arg who, verb, args
::method go
  expose who verb args
  return who~perform(verb, args)
::requires "UmiBundle.cls"
::requires "UmiAccount.cls"
::requires "UmiHost.cls"
::requires "rxunixsys" LIBRARY
