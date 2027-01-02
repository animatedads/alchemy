/* test_session.rex PORT LOG - a driven browser against a site that misbehaves
   (site.py of the transport package). Architecture: Tom Dyer. Code: Claude
   (Opus 5.6), 23 Dec 2026. */
parse arg port logFile .
base = "http://127.0.0.1:" || port
bad = 0
count = 0
rulesText = "site 127.0.0.1" || "0a"x || "site localhost" || "0a"x || "private 127.0.0.1:" || port || "0a"x || "script-seconds 3"
s = .BrowserSession~new(.SessionRules~new(rulesText))
/* pages, refs */
a = do_("fetch", "url", base || "/")
call check "BS01", a["code"] a["page"]["title"] a["elements"]~items, "OK Home 3"
two = refOf(a, "Second page")
f = do_("click", "ref", refOf(a, "File"))
call check "BS02", f["page"]["title"] (f["notices"]~toString~pos("not followed") > 0), "Home 1"
f = do_("click", "ref", refOf(a, "Script link"))
call check "BS03", f["page"]["title"] (f["notices"]~toString~pos("not followed") > 0), "Home 1"
b = do_("click", "ref", two)
call check "BS04", b["code"] b["page"]["title"], "OK Two"
c = do_("click", "ref", two)
call check "BS05", c["code"], "STALE"
c = do_("back")
call check "BS06", c["page"]["title"], "Home"
c = do_("click", "ref", "p99e1")
d = do_("click", "ref", "e1; rm")
call check "BS07", c["code"] d["code"], "STALE INVALID_ARGUMENT"
/* a button that changes what it says after it was read */
a = do_("fetch", "url", base || "/switch")
cancel = refOf(a, "Cancel")
b = s~browser                             /* the page's own script changes it: no new list for the caller */
b~clickNode(b~documentNode~getElementByIdNode("s"))
c = do_("click", "ref", cancel)
call check "BS08", c["code"], "STALE"
a = do_("fetch", "url", base || "/gone")
first = refOf(a, "First")
b~clickNode(b~documentNode~getElementByIdNode("s"))
c = do_("click", "ref", first)
call check "BS09", c["code"], "STALE"
/* the same safeguards in a shadow tree, one that the page sent and one that a script made */
f = do_("fetch", "url", base || "/shadow")
c = do_("type", "ref", refOf(f, "pw"), "text", "x")
d = do_("type", "ref", refOf(f, "pw2"), "text", "x")
call check "BS12a", c["code"] d["code"] .JsonText~write(f)~pos("prefilled") .JsonText~write(f)~pos("madefilled") (refOf(f, "Made button") \== "(none)"), "SECRET_FIELD SECRET_FIELD 0 0 1"
c = do_("click", "ref", refOf(f, "Made button"))
d = do_("click", "ref", refOf(f, "Made link"))
call check "BS12b", c["code"] d["code"] d["page"]["title"], "NEEDS_APPROVAL OK Two"
/* fields */
a = do_("fetch", "url", base || "/form")
c = do_("type", "ref", refOf(a, "Name"), "text", "Tom & Co")
call check "BS10", c["code"] elementOf(c, "Name")["value"], "OK Tom & Co"
c = do_("type", "ref", refOf(a, "pw"), "text", "x")
d = do_("type", "ref", refOf(a, "cardnumber"), "text", "x")
e = do_("type", "ref", refOf(a, "Name"), "text", "4111 1111 1111 1111")
call check "BS11", c["code"] d["code"] e["code"], "SECRET_FIELD SECRET_FIELD SECRET_FIELD"
call check "BS12", .JsonText~write(a)~pos("prefilled") .JsonText~write(a)~pos("abc"), "0 0"
c = do_("choose", "ref", refOf(a, "size"), "option", "Large")
d = do_("choose", "ref", refOf(a, "size"), "option", "Huge")
call check "BS13", elementOf(c, "size")["value"] d["code"], "Large NOT_FOUND"
c = do_("click", "ref", refOf(a, "agree"))
call check "BS14", elementOf(c, "agree")["checked"]~value, "1"
c = do_("type", "ref", refOf(a, "note"), "text", "new" || "0a"x || "line")
/* sending waits for a person */
before = posts()
c = do_("submit", "ref", refOf(a, "Name"))
call check "BS15", c["code"] (posts() = before) c["approval"]["to"], "NEEDS_APPROVAL 1" base
shown = .JsonText~write(c["approval"])
call check "BS16", (shown~pos("Tom & Co") > 0) (shown~pos('"token"') > 0) (shown~pos("Large") + shown~pos('"l"') > 0), "1 1 1"
call check "BS16b", shown~pos("prefilled") shown~pos('"abc"'), "0 0"
call check "BS16c", .JsonText~write(.JsonText~read(.JsonText~write(c))) == .JsonText~write(c), 1
id = c["approval"]["id"]
call check "BS17", s~pending~items s~pending[1]["id"], "1" id
x = s~approve("abcdefgh")
call check "BS18", x["code"] (posts() = before), "NOT_FOUND 1"
x = s~perform("approve", args("id", id))
call check "BS19", x["code"] (posts() = before), "INVALID_ARGUMENT 1"
x = s~approve(id)
call check "BS20", x["code"] (posts() - before) (x["screen"]~pos("took name=Tom") > 0), "OK 1 1"
x = s~approve(id)
call check "BS21", x["code"] (posts() - before), "NOT_FOUND 1"
/* an approval is for the page it was asked on */
a = do_("fetch", "url", base || "/form")
c = do_("click", "ref", refOf(a, "Send it"))
id = c["approval"]["id"]
before = posts()
d = do_("fetch", "url", base || "/")
x = s~approve(id)
call check "BS22", c["code"] x["code"] (posts() = before), "NEEDS_APPROVAL STALE 1"
/* a search is not held */
a = do_("fetch", "url", base || "/form")
c = do_("type", "ref", refOf(a, "q"), "text", "ice")
c = do_("click", "ref", refOf(a, "Search"))
call check "BS23", c["code"] (c["screen"]~pos("results for q=ice") > 0), "OK 1"
/* a script that sends */
a = do_("fetch", "url", base || "/autopost")
call check "BS24", a["screen"]~strip~pos("blocked") > 0, 1
a = do_("fetch", "url", base || "/scriptpost")
before = posts()
c = do_("click", "ref", refOf(a, "Buy"))
call check "BS25", c["code"] (posts() = before) (.JsonText~write(c["approval"])~pos("item=1") > 0), "NEEDS_APPROVAL 1 1"
x = s~approve(c["approval"]["id"])
call check "BS26", (posts() - before) (x["screen"]~pos("sent: took item=1") > 0), "1 1"
c = do_("click", "ref", refOf(a, "Buy"))
call check "BS27", c["code"] (posts() - before), "NEEDS_APPROVAL 1"
/* headers of a page's script: they go to its own site, a person sees them, and the yes is for what was shown */
a = do_("fetch", "url", base || "/hget")
call check "BH70", (a["screen"]~pos("got 200") > 0) lastHead(), "1 h=[application/json|tok|||]"
a = do_("fetch", "url", base || "/hpost")
before = posts()
c = do_("click", "ref", refOf(a, "Save"))
call check "BH71", c["code"] (posts() = before) (.JsonText~write(c["approval"])~pos("(header) x-csrf-token") > 0) (.JsonText~write(c["approval"])~pos("tok1") > 0), "NEEDS_APPROVAL 1 1 1"
x = s~approve(c["approval"]["id"])
call check "BH72", (posts() - before) (x["screen"]~pos("sent: took item=1") > 0) (lastHead()~pos("|tok1|") > 0), "1 1 1"
before = posts()
do where over .array~of("/hturn", "/hhead")
  a = do_("fetch", "url", base || where)
  c = do_("click", "ref", refOf(a, "Save"))
  x = s~approve(c["approval"]["id"])
  call check "BH73" where, x["code"] (posts() - before), "NEEDS_APPROVAL 0"
  if x~hasIndex("approval") then dummy = s~refuse(x["approval"]["id"])
end
/* what a page's script can reach */
a = do_("fetch", "url", base || "/login")
a = do_("fetch", "url", base || "/thief")
call check "BS28", a["screen"]~strip~pos("no,no,no,no,GOT 11 cookie=seen=yes") > 0, 1
/* the record of searches: what the model brought in itself (Tom Dyer, 26 Dec 2026) */
s = .BrowserSession~new(.SessionRules~new(rulesText))
a = do_("fetch", "url", base || "/search?q=uk+prices+up+42%25")
b = do_("fetch", "url", base || "/form", "show", "Search | 57%")
b = do_("read")
c = do_("type", "ref", refOf(b, "q"), "text", "prices 42% 1,950 pounds")
d = do_("type", "ref", refOf(b, "Name"), "text", "77 High Street")       /* a form that sends: data, no search */
e = do_("submit", "ref", refOf(b, "q"))
x = do_("fetch", "url", "https://not.allowed.test/s?q=13+000+things")      /* refused: no search was made */
r = do_("searches")
call check "BS90", r["code"] e["code"] r["total"]~string r["with_own"]~string, "OK OK 3 3"
call check "BS91", ownsOf(r), "ADDRESS:42% LOOK:57% FIELD:42%+,1,950"
call check "BS92", .JsonText~write(r)~pos("High Street") r["searches"][2]["where"], "0 f2"
x = do_("close"); r = do_("searches")
call check "BS93", r["total"]~string r["closed"]~value, "3 1"
x = do_("fetch", "url", base || "/two"); r = do_("searches")
call check "BS94", r["total"]~string r["closed"]~value, "0 0"
/* an answer of the site that is no page is said to be one */
x = do_("fetch", "url", base || "/nowhere")
call check "BS95", x["code"] x["page"]~hasIndex("status") x["page"]["status"]~string, "OK 1 404"
x = do_("fetch", "url", base || "/two")
call check "BS96", x["page"]~hasIndex("status"), 0
if bad > 0 then say a["screen"]
a = do_("fetch", "url", base || "/escape")
call check "BS29", a["screen"]~space~changeStr("0a"x, "")~strip, "1: reached:"
/* words that a person cannot see */
a = do_("fetch", "url", base || "/hidden")
call check "BS30", (a["screen"]~pos("Visible text") > 0) (a["screen"]~pos("tag end") > 0) a["screen"]~pos("SECRET") a["screen"]~verify(xrange("00"x, "09"x) || xrange("0b"x, "1f"x), "M"), "1 1 0 0"
a = do_("fetch", "url", base || "/latin")
call check "BS31", a["screen"]~changeStr("0a"x, "")~strip, "1: caf" || "c3a9"x
call check "BS32", a["untrusted"]~value, 1
/* a page that never stops */
call time "R"
a = do_("fetch", "url", base || "/spin")
took = time("E")
call check "BS33", a["code"] (a["screen"]~pos("before") > 0) (took < 8) (a["notices"]~toString~pos("stopped after") > 0), "OK 1 1 1"
a = do_("fetch", "url", base || "/")
call check "BS34", a["code"] a["page"]["title"], "OK Home"
/* the list of sites, and files */
c = do_("fetch", "url", "https://example.com/")
d = do_("fetch", "url", "/etc/passwd")
e = do_("fetch", "url", "file:///etc/passwd")
g = do_("fetch", "url", base || "/file")
call check "BS35", c["code"] d["code"] e["code"] g["code"], "REFUSED REFUSED REFUSED FAILED"
a = do_("fetch", "url", base || "/")
before = requests()
c = do_("show", "show", "HELLO", "around", 0)
call check "BS36", c["code"] c["matches"]["found"] (c["page"]["fetch"] == a["page"]["fetch"]) (requests() - before), "OK 1 1 0"
c = do_("show", "from", 1, "to", 1)
call check "BS37", c["code"] c["screen"]~caselessPos("1:") c["screen"]~pos("2:"), "OK 1 0"
/* closed means forgotten */
c = do_("close")
d = do_("read")
a = do_("fetch", "url", base || "/")
last = lastLine()
call check "BS38", c["code"] d["code"] last~pos("cookie=[]") > 0, "1"
/* profiles: beside the rules file, the operator's, and they decide */
dir = logFile || ".d"
call SysMkDir dir
call charout dir || "/p.profiles", "profile all" || "0a"x || "script *" || "0a"x || "holds *" || "0a"x || "site 127.0.0.1 all" || "0a"x
call charout dir || "/p.profiles"
call charout dir || "/r.rules", rulesText || "0a"x || "script-profiles p.profiles" || "0a"x
call charout dir || "/r.rules"
ps = .BrowserSession~new(.SessionRules~fromFile(dir || "/r.rules"))
was = ps~browser~profiles~forHost("127.0.0.1")~name
call check "PF01", was, "all"
f = ps~perform("fetch", args("url", base || "/switch", "scripts", .JsonFlag~true))
call check "PF02", f["code"] (f["notices"]~toString~pos("profile all: none of the page's") > 0), "OK 1"
f = ps~perform("fetch", args("url", base || "/", "show", "Home"))
call check "PF03", f["notices"]~toString~pos("fetch with scripts true"), 0
call check "PF04", .SessionRules~new("site a.test" || "0a"x || "script-profiles ../x")~problem~pos("bad value") > 0, 1
call check "PF05", .SessionRules~new("site a.test" || "0a"x || "script-profiles nofile", "/tmp/")~problem~pos("missing") > 0, 1
parse source . . me
r = .SessionRules~fromFile(me~left(me~lastPos("/")) || "../rules/example.rules")
call check "PF06", r~problem, ""
call check "PF07", r~profiles~forHost("any.test")~name r~profiles~named("trackers")~verdict("https://www.googletagmanager.com/gtm.js?id=1", ""), "relentless dataLayer gtag google_tag_manager"
/* what the MI's side of a µMI says without a browser in it */
call check "UA00", .UmiBundle~userAgent(.UmiBundle~make(packagesHome())), .RexxmasBrowser~userAgent
call check "UA00b", .OrderLoop~VERBS, .BrowserSession~VERBS
/* our own name; the common form only where the operator says so */
dummy = do_("fetch", "url", base || "/")
call check "UA01", lastLine()~pos("agent=[" || .RexxmasBrowser~userAgent || "]") > 0, 1
u = .BrowserSession~new(.SessionRules~new(rulesText || "0a"x || "compatible-name 127.0.0.1"))
dummy = u~perform("fetch", args("url", base || "/"))
sent = u~browser~engineObject~eval("navigator.userAgent")~string
call check "UA02", (lastLine()~pos("agent=[" || sent || "]") > 0) (sent~pos("Chrome/") > 0) (sent~pos(.RexxmasBrowser~userAgent) > 0) u~browser~engineObject~eval("navigator.webdriver")~string, "1 1 1 true"
/* rules */
n = .SessionRules~new("site x.test" || "0a"x || "efects HOLD")
m = .BrowserSession~new(n)
x = m~perform("fetch", args("url", "https://x.test/"))
call check "BS39", (n~problem \== "") n~policy~siteAllowed("x.test") x["code"], "1 0 REFUSED"
v = .BrowserSession~new(.SessionRules~new(rulesText || "0a"x || "effects NEVER"))
a = v~perform("fetch", args("url", base || "/form"))
c = v~perform("submit", args("ref", refOf(a, "Name")))
call check "BS40", c["code"] v~pending~items, "REFUSED 0"
/* a page's own guard: "return confirm(...)" and "return false" stop the form
   as in any browser; the question is answered no and shown; yes only by its
   exact words, once; a form with no field is sent (REQ-00016963, REQ-00016965) */
a = do_("fetch", "url", base || "/guard")
before = posts()
out = ""
do g over .array~of("G1", "G2", "G3", "G4", "G5")
  c = do_("click", "ref", refOf(a, g))
  q = "-"
  if c["questions"]~isA(.Array) then q = c["questions"][1]["text"] || "=" || c["questions"][1]["answer"]
  out = out c["code"] q || ";"
end
call check "BS60", out~strip (posts() - before), "OK Sure 1?=no; OK -; OK Sure 3?=no; OK Sure 4?=no; OK Sure 5?=no; 0"
c = do_("click", "ref", refOf(a, "G2"))
call check "BS61", (c["notices"]~toString~pos("not sent") > 0) c["page"]["title"], "1 Guard"
c = do_("click", "ref", refOf(a, "G1"))
call check "BS62", (c["notices"]~toString~pos("answered no") > 0), 1
c = do_("click", "ref", refOf(a, "G1"), "yes_to", "Sure 3?")
call check "BS63", c["code"] c["questions"][1]["answer"] (posts() - before), "OK no 0"
c = do_("click", "ref", refOf(a, "G1"), "yes_to", "Sure 1?")
call check "BS64", c["code"] c["questions"][1]["answer"] (posts() - before), "NEEDS_APPROVAL yes 0"
c = do_("click", "ref", refOf(a, "G3"))                  /* the yes was for one action */
call check "BS65", c["code"] c["questions"][1]["answer"] (posts() - before), "OK no 0"
c = do_("click", "ref", refOf(a, "G5"), "yes_to", "Sure 5?")
x = s~approve(c["approval"]["id"])
call check "BS66", x["code"] (posts() - before) (x["screen"]~pos("took g=5") > 0), "OK 1 1"
a = do_("fetch", "url", base || "/guard")
before = posts()
c = do_("click", "ref", refOf(a, "Lend"))
call check "BS67", c["code"] (posts() - before), "NEEDS_APPROVAL 0"
x = s~approve(c["approval"]["id"])
call check "BS68", x["code"] (posts() - before) (x["screen"]~pos("took") > 0), "OK 1 1"
a = do_("fetch", "url", base || "/guard")
c = do_("click", "ref", refOf(a, "Dead link"))
d = do_("click", "ref", refOf(a, "Find"))
call check "BS69", c["page"]["title"] (d["screen"]~pos("results for") > 0), "Guard 1"
v = .BrowserSession~new(.SessionRules~new(rulesText || "0a"x || "effects NEVER"))
a = v~perform("fetch", args("url", base || "/guard"))
before = posts()
c = v~perform("click", args("ref", refOf(a, "Lend")))
call check "BS70", c["code"] (posts() - before), "REFUSED 0"
v = .BrowserSession~new(.SessionRules~new(rulesText || "0a"x || "effects ALLOW"))
a = v~perform("fetch", args("url", base || "/guard"))
c = v~perform("click", args("ref", refOf(a, "G1")))
n = posts() - before
a = v~perform("fetch", args("url", base || "/guard"))
c = v~perform("click", args("ref", refOf(a, "G1"), "yes_to", "Sure 1?"))
call check "BS71", n (posts() - before) (c["screen"]~pos("took g=1") > 0), "0 1 1"
/* forms as the HTML standard has them (dev27): what each control sends, and
   what stops it. v may send at once, so that the log shows the body. */
v = .BrowserSession~new(.SessionRules~new(rulesText || "0a"x || "effects ALLOW"))
call check "BS80", one("Akeep") elementOf(c, "Akeep")["checked"]~value, "OK - 0"
call check "BS81", one("B plain"), "OK -"
call check "BS82", one("C off") || ";" one("C set") || ";" one("C legend") || ";" one("C on"), "REFUSED -; REFUSED -; OK /take c=c; OK /take c=c"
call check "BS83", one("D send") said("who"), "OK - 1"
call check "BS84", one("D skip"), "OK /take c=d&who="
call check "BS85", one("E send"), "OK /take c=e&who="
call check "BS86", one("F script") (c["page"]["title"]), "OK /take c=f&z= T"
call check "BS87", one("G ask1") || ";" one("G ask2") || ";" one("G ask3") said("z"), "OK -; OK /take c=g2&by=handler; OK - 1"
call check "BS88", one("H other"), "OK /other c=h"
call check "BS89", one("I outside"), "OK /take c=i&out=o"
call check "BS90", one("J no"), "OK /take c=j&go=no"
call check "BS91", one("K image"), "OK /take c=k&pic.x=0&pic.y=0"
a = v~perform("fetch", args("url", base || "/forms"))
c = v~perform("type", args("ref", refOf(a, "Kfield"), "text", "typed"))
c = v~perform("type", args("ref", refOf(c, "Karea"), "text", "new"))
c = v~perform("choose", args("ref", refOf(c, "Ksel"), "option", "one"))
c = v~perform("click", args("ref", refOf(c, "Kbox")))
before = posts()
c = v~perform("click", args("ref", refOf(c, "K reset")))
call check "BS92", elementOf(c, "Kfield")["value"] elementOf(c, "Karea")["value"] elementOf(c, "Ksel")["value"] elementOf(c, "Kbox")["checked"]~value (posts() - before), "start was two 1 0"
call check "BS93", sub("Lfield") || ";" sub("L second"), "OK /take c=l&t=&which=first; OK /take c=l&t=&which=second"
call check "BS94", sub("Lguard"), "OK -"
call check "BS95", sub("C set"), "REFUSED -"
call check "BS96", one("M send") said("uncaught"), "OK /take c=m 1"
call check "BS97", one("N script") c["page"]["title"] said("not followed"), "OK - T 1"
call check "BS98", one("N blank") c["page"]["title"] said("new window"), "OK - Two 1"
a = v~perform("fetch", args("url", base || "/forms"))
c = v~perform("click", args("ref", refOf(a, "Otwo")))
c = v~perform("click", args("ref", refOf(c, "Otwo")))
call check "BS100", elementOf(c, "Oone")["checked"]~value elementOf(c, "Otwo")["checked"]~value, "0 1"
call check "BS101", one("P once"), "OK -"
before = posts()
a = v~perform("fetch", args("url", base || "/autosend"))
call check "BS102", a["code"] (posts() - before) (a["notices"]~toString~pos("while the page loaded") > 0), "OK 0 1"
/* what a script sends is held as any sending is */
a = do_("fetch", "url", base || "/forms")
before = posts()
c = do_("click", "ref", refOf(a, "F script"))
call check "BS99", c["code"] (posts() - before), "NEEDS_APPROVAL 0"
/* an approval asked for and then left: the session closed, another page read,
   or a newer one asked. The old number sends nothing (dev29) */
v = .BrowserSession~new(.SessionRules~new(rulesText))
before = posts()
out = ""
do way over .array~of("close", "fetch", "newer", "back")
  a = v~perform("fetch", args("url", base || "/two"))
  a = v~perform("fetch", args("url", base || "/forms"))
  c = v~perform("click", args("ref", refOf(a, "F script")))
  id = c["approval"]["id"]
  select
    when way == "close" then d = v~perform("close", .directory~new)
    when way == "fetch" then d = v~perform("fetch", args("url", base || "/forms"))
    when way == "back" then d = v~perform("back", .directory~new)
    otherwise d = v~perform("click", args("ref", refOf(c, "J yes")))
  end
  e = v~approve(id)
  out = out way e["code"] (posts() - before) || ";"
end
call check "BS103", out~strip, "close NOT_FOUND 0; fetch STALE 0; newer NOT_FOUND 0; back STALE 0;"
/* a page that comes back with nothing on it says so, with what the site answered */
do code over .array~of(200, 202)
  a = do_("fetch", "url", base || "/nothing?" || code)
  call check "BS104-" || code, a["code"] (a["notices"]~toString~pos("nothing to read (HTTP" code) > 0), "OK 1"
end
a = do_("fetch", "url", base || "/two")
call check "BS105", (a["notices"]~toString~pos("nothing to read") > 0), "0"
/* a page that asks to go on: followed once, when soon, and said */
a = do_("fetch", "url", base || "/x-refresh")
call check "BS106", a["page"]["url"]~right(4) (a["notices"]~toString~pos("was followed") > 0), "/two 1"
a = do_("fetch", "url", base || "/x-chain")
call check "BS107", a["page"]["url"]~right(10) (a["notices"]~toString~pos("only one such step") > 0), "/x-refresh 1"
a = do_("fetch", "url", base || "/x-late")
call check "BS108", a["page"]["url"]~right(7) (a["notices"]~toString~pos("after 60 seconds") > 0), "/x-late 1"
a = do_("fetch", "url", base || "/x-off")
call check "BS109", a["page"]["url"]~right(6) (a["screen"]~pos("stays here") > 0) (a["notices"]~toString~pos("not followed") > 0), "/x-off 1 1"
a = do_("fetch", "url", base || "/x-noscript")
call check "BS110", a["page"]["url"]~right(11), "/x-noscript"
a = do_("fetch", "url", base || "/x-open")
c = do_("click", "ref", refOf(a, "O open"))
call check "BS111", c["page"]["title"] (c["notices"]~toString~pos("open a window") > 0) (c["notices"]~toString~pos("failed") > 0), "got null 1 0"
a = do_("fetch", "url", base || "/x-loc")
c = do_("click", "ref", refOf(a, "L go"))
call check "BS112", c["page"]["title"] (c["notices"]~toString~pos("wanted to go to /two") > 0), "kept 7 1"
a = do_("fetch", "url", base || "/x-file")
call check "BS113", (a["screen"]~pos("file: none can be sent") > 0), "1"
/* element.slot is the attribute, both ways */
a = do_("fetch", "url", base || "/x-slot")
call check "BS114", a["page"]["title"], "a|x|true"
v = .BrowserSession~new(.SessionRules~new(rulesText || "0a"x || "effects ALLOW"))
/* what the page's own checks of a field say is obeyed: setCustomValidity, checkValidity, type, pattern, limits */
call check "BS115", typed("Ain", "bad", "A send") said("must be good") || ";" typed("Ain", "good", "A send"), "OK - 1; OK c=a&t=good"
call check "BS116", typed("", "", "B send"), "OK -"
call check "BS117", typed("Cmail", "nope", "C send") || ";" typed("Cmail", "a@b", "C send") || ";" typed("", "", "C send"), "OK -; OK c=c&t=a%40b; OK c=c&t="
call check "BS118", typed("Durl", "x.y/z", "D send") || ";" typed("Durl", "http://x.y/", "D send"), "OK -; OK c=d&t=http%3A%2F%2Fx.y%2F"
call check "BS119", typed("Epat", "1234", "E send") || ";" typed("Epat", "123", "E send"), "OK -; OK c=e&t=123"
call check "BS120", typed("Gnum", "1", "G send") || ";" typed("Gnum", "11", "G send") || ";" typed("Gnum", "2.5", "G send") || ";" typed("Gnum", "x", "G send") || ";" typed("Gnum", "10", "G send"), "OK -; OK -; OK -; OK -; OK c=g&t=10"
call check "BS121", typed("Hlen", "abc", "H send") || ";" typed("Hlen", "abcdefg", "H send") || ";" typed("", "", "H send"), "OK -; OK -; OK c=h&t=ab"
call check "BS122", typed("Idate", "2026-01-09", "I send") || ";" typed("Idate", "2026-01-10", "I send"), "OK -; OK c=i&t=2026-01-10"
call check "BS123", typed("Jstep", "1.2", "J send") || ";" typed("Jstep", "1.5", "J send"), "OK -; OK c=j&t=1.5"
call typed "", "", "K ask"
call check "BS124", c["page"]["title"], "true,false,false,true,false,true,true,own,true,true"
/* a script ticks the other button: one is sent, not both; a script that sends the form by fetch sends what is in it */
a = v~perform("fetch", args("url", base || "/controls"))
a = v~perform("click", args("ref", refOf(a, "C pick")))
a = v~perform("type", args("ref", refOf(a, "Cold"), "text", "new"))
c = v~perform("click", args("ref", refOf(a, "C send")))
call check "BS125", lastPost(), "c=r&q=2&t=new"
a = v~perform("fetch", args("url", base || "/controls"))
a = v~perform("type", args("ref", refOf(a, "Cold"), "text", "new"))
call check "BS126", elementOf(a, "Cold")["value"], "new"
c = v~perform("click", args("ref", refOf(a, "C fetch")))
call check "BS127", lastPost(), "c=r&q=1&t=new"
a = v~perform("read", args())
c = v~perform("click", args("ref", refOf(a, "C multi")))
p = .stream~new(logFile)~~open("read")
p = p~charIn(1, p~chars)
p = p~substr(p~lastPos("POST "))                 /* this body has many lines */
call check "BS129", (p~pos('name="q"') > 0) (p~pos('name="t"') > 0) (p~pos("new") > 0), "1 1 1"
a = v~perform("read", args())
a = v~perform("click", args("ref", refOf(a, "C reset")))
call check "BS128", elementOf(a, "Cold")["value"], "old"
/* a page's own guard says no to the form: wherever it stands and whenever it was made, nothing is sent */
sent = ""
do g = 1 to 13
  a = v~perform("fetch", args("url", base || "/guard" || g))
  before = posts()
  if wordpos(g, "9 10 11 12") > 0 then a = v~perform("click", args("ref", refOf(a, "Arm")))
  a = v~perform("click", args("ref", refOf(a, "Go")))
  if posts() > before then sent = sent g
end
call check "BS130", sent, " 13"                    /* the last has no guard */
v = .BrowserSession~new(.SessionRules~new(rulesText))
/* scripts fetched together still run in the page's order */
call time "R"
a = do_("fetch", "url", base || "/many")
call check "BS41", a["screen"]~strip("T", "0a"x) (time("E") < 6), "1: 01234567 1"
/* a page is fetched once and looked in often */
a = do_("fetch", "url", base || "/long", "show", '"needle" | "thread"', "around", 1)
id = a["page"]["fetch"]
call check "BS42", a["screen"]~changeStr("0a"x, "/"), ".../9: line 9/10: the Needle/11: line 11/.../29: line 29/30: a thread | here/31: line 31/.../39: line 39/40: needle two/41: line 41/"
call check "BS43", a["matches"]["found"] a["matches"]["shown"] a["page"]["lines"], "3 3 60"
x = do_("fetch", "url", base || "/")                 /* on to another page */
if x["code"] \== "OK" then say "BS44 NOTE that page did not come:" x["code"] x["message"]
before = requests()
c = do_("show", "fetch", id, "show", "needle", "around", 0)
call check "BS44", c["screen"]~changeStr("0a"x, "/") c["page"]["current"]~value (requests() - before), ".../10: the Needle/.../40: needle two/ 0 0"
c = do_("show", "fetch", id, "show", '"a thread | here"', "around", 0)
call check "BS45", c["matches"]["found"], 1                                  /* | inside quotes is a word's own */
c = do_("show", "fetch", id, "show", "needle", "max_tokens", 25)
call check "BS46", (c["tokens"]~string <= 25) c["matches"]["shown"] (c["screen"]~countStr("line") < 12), "1 2 1"
c = do_("show", "fetch", id, "show", "line", "around", 0, "max_tokens", 12)
d = do_("show", "fetch", id, "show", "line", "around", 0, "max_tokens", 12, "from", c["next"])
call check "BS47", (c["matches"]["shown"]~string < c["matches"]["found"]~string) (d["screen"]~pos(c["next"] || ":") > 0), "1 1"
c = do_("show", "fetch", "f999", "show", "needle")
d = do_("show", "show", "needle", "around", "many")
e = do_("show", "show", '"" | ')
call check "BS48", c["code"] d["code"] e["code"], "NOT_FOUND INVALID_ARGUMENT INVALID_ARGUMENT"
/* scripts are not run for someone who looks for words, unless asked */
a = do_("fetch", "url", base || "/many", "show", "01234567")
c = do_("fetch", "url", base || "/many", "show", "01234567", "scripts", "true")
call check "BS49", a["matches"]["found"] (a["notices"]~toString~pos("scripts were not run") > 0) c["matches"]["found"], "0 1 1"
/* an element says on which line it stands; a page that has gone gives no refs */
a = do_("fetch", "url", base || "/")
e = elementOf(a, "Second page")
call check "BS50", a["screen"]~pos(e["line"] || ": ") > 0, 1
b = do_("click", "ref", e["ref"])
c = do_("show", "fetch", a["page"]["fetch"])
call check "BS51", c["elements"]~items c["elements"][1]~hasIndex("ref"), "3 0"
/* only the last pages are kept */
do round = 1 to 20
  x = do_("read")
end
c = do_("show", "fetch", id)
call check "BS52", c["code"], "NOT_FOUND"
if bad > 0 then do
  say bad "of" count "FAIL"
  exit 1
end
say "PASS test_session (" || count "checks)"
exit 0

do_:
  dd = .directory~new
  do i = 2 to arg() by 2
    dd[arg(i)] = arg(i + 1)
  end
  return s~perform(arg(1), dd)
args: procedure
  d = .directory~new
  do i = 1 to arg() by 2
    d[arg(i)] = arg(i + 1)
  end
  return d
packagesHome: procedure
  parse source . . me
  do 3
    me = me~left(me~lastPos("/") - 1)
  end
  return me
ownsOf: procedure
  use arg r
  out = ""
  do s over r["searches"]
    w = ""
    do o over s["own"]
      w = w || "," || o["text"]
      if o["again"]~value then w = w || "+"
    end
    out = out s["kind"] || ":" || w~substr(2)
  end
  return out~strip
elementOf: procedure
  use arg answer, label
  if answer~hasIndex("elements") then do e over answer["elements"]
    if e["label"] == label then return e
  end
  return .directory~new~~put("(none)", "ref")~~put("(none)", "value")
/* one click (or submit) on a fresh /forms: the code, then what was posted */
one: procedure expose v base logFile c
  return doForm("click", arg(1))
sub: procedure expose v base logFile c
  return doForm("submit", arg(1))
doForm: procedure expose v base logFile c
  a = v~perform("fetch", args("url", base || "/forms"))
  before = posts()
  c = v~perform(arg(1), args("ref", refOf(a, arg(2))))
  if posts() = before then return c["code"] "-"
  lines = .stream~new(logFile)~arrayIn
  do i = lines~items to 1 by -1 until lines[i]~word(1) == "POST"
  end
  parse value lines[i] with . . path . "body=[" body "]"
  return c["code"] path body
/* on /valid: type into a field ("" for none), press a button, and say what was sent */
typed: procedure expose v base logFile c
  a = v~perform("fetch", args("url", base || "/valid"))
  if arg(1) \== "" then a = v~perform("type", args("ref", refOf(a, arg(1)), "text", arg(2)))
  before = posts()
  c = v~perform("click", args("ref", refOf(a, arg(3))))
  if posts() = before then return c["code"] "-"
  lines = .stream~new(logFile)~arrayIn
  do i = lines~items to 1 by -1 until lines[i]~word(1) == "POST"
  end
  parse value lines[i] with "body=[" body "]"
  return c["code"] body
lastPost: procedure expose logFile
  lines = .stream~new(logFile)~arrayIn
  do i = lines~items to 1 by -1 until lines[i]~word(1) == "POST"
  end
  parse value lines[i] with "body=[" body "]"
  return body
said: procedure expose c
  return c["notices"]~toString~pos(arg(1)) > 0
refOf: procedure
  use arg answer, label
  return elementOf(answer, label)["ref"]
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
requests: procedure expose logFile
  return .stream~new(logFile)~arrayIn~items
lastLine: procedure expose logFile
  all = .stream~new(logFile)~arrayIn
  return all[all~items]
check:
  count = count + 1
  if arg(2)~string == arg(3)~string then return
  bad = bad + 1
  say arg(1) "FAIL got [" || arg(2) || "] wanted [" || arg(3) || "]"
  return
::requires "BrowserSession.cls"
::requires "UmiBundle.cls"
::requires "OrderLoop.cls"
