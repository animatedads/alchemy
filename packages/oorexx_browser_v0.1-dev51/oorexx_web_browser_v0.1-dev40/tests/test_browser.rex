/* Rexxmas Browser tests. Run: REXX_PATH=src rexx tests/test_browser.rex */
asserts = 0
failures = 0

html = "<!doctype html><html><head><title>Test &amp; Title</title><style>" || ,
  "body { color: black; } .hot { color: red; } #main .hot { color: green; }" || ,
  "p.hot { color: blue; } div > p { font-weight: bold; } .gone { display: none; }" || ,
  "li:nth-child(2) { color: purple; } @media (max-width: 400px) { .hot { color: orange; } }" || ,
  "</style></head><body><div id='main'><p class='hot' id='first'>Hello <b>world</b></p>" || ,
  "<p class='gone'>secret</p><ul><li>one<li>two<li>three</ul>" || ,
  "<button id='go'>Go</button><p id='out'>waiting</p></div>" || ,
  "<script>document.getElementById('go').addEventListener('click', function(e) {" || ,
  " document.querySelector('#out').textContent = 'clicked ' + e.type;" || ,
  " document.querySelectorAll('li')[1].classList.add('hot'); });</script>" || ,
  "</body></html>"

browser = .RexxmasBrowser~new(60)
browser~loadHTML(html)
doc = browser~documentNode
call check browser~title, "Test & Title", "title and entity"
call check doc~getElementByIdNode("first")~textContentValue, "Hello world", "textContent"
call check doc~querySelectorAllNodes("#main .hot")~items, 1, "descendant selector"
call check doc~querySelectorAllNodes("div > p")~items, 3, "child selector"
call check doc~querySelectorAllNodes("li:nth-child(2)")~items, 1, "nth-child"
call check doc~querySelectorAllNodes("p:not(.hot)")~items, 2, ":not"
call check doc~querySelectorAllNodes("[id]")~items, 4, "attribute selector"
call check doc~querySelectorAllNodes("li + li")~items, 2, "adjacent sibling"
call check doc~querySelectorAllNodes("li ~ li")~items, 2, "general sibling"

browser~restyle
first = doc~getElementByIdNode("first")
call check first~computed["color"], "green", "specificity: #main .hot beats p.hot"
call check first~computed["font-weight"], "bold", "child combinator rule"
gone = doc~querySelectorAllNodes(".gone")[1]
call check gone~computed["display"], "none", "display none"

rendered = browser~render(0)
call checkTrue pos("Hello world", rendered) > 0, "render contains text"
call checkTrue pos("secret", rendered) = 0, "render hides display:none"
call checkTrue pos("* one", rendered) > 0, "list marker"
call checkTrue pos("[ Go ]", rendered) > 0, "button rendering"

browser~clickSelector("#go")
call check doc~getElementByIdNode("out")~textContentValue, "clicked click", "JS click handler ran"
call checkTrue doc~querySelectorAllNodes("li.hot")~items = 1, "classList.add from JS"

engine = browser~engineObject
call check engine~eval("document.getElementById('first') === document.querySelector('#first')")~value, 1, "wrapper identity"
call check engine~eval("document.querySelectorAll('li').length")~value, 3, "querySelectorAll length"
call check engine~eval("document.querySelectorAll('li')[0].textContent")~value, "one", "indexing NodeList-as-array"
engine~run("var d = document.createElement('div'); d.id = 'made'; d.textContent = 'made by JS'; document.body.appendChild(d);")
call check doc~getElementByIdNode("made")~textContentValue, "made by JS", "createElement/appendChild"
engine~run("document.getElementById('first').style.color = 'pink';")
browser~restyle
call check first~computed["color"], "pink", "element.style from JS"
engine~run("document.getElementById('out').innerHTML = '<em>inner</em> html';")
call check doc~getElementByIdNode("out")~textContentValue, "inner html", "innerHTML setter parses"
call checkTrue pos("<em>inner</em>", doc~getElementByIdNode("out")~innerHTMLValue) > 0, "innerHTML getter serializes"

small = .RexxmasBrowser~new(40)
small~loadHTML(html)
small~restyle
call check small~documentNode~getElementByIdNode("first")~computed["color"], "green", "media query does not beat specificity"

hidden = .RexxmasBrowser~new(60)
hidden~loadHTML("<body><form><input type='hidden' value='secret-token'><input type='text' value='visible'></form></body>")
call checkTrue pos("secret-token", hidden~render(0)) = 0, "hidden input not rendered"
call checkTrue pos("visible", hidden~render(0)) > 0, "text input rendered"
units = .RexxmasBrowser~new(60)
units~loadHTML("<body><div style='padding: 1rem; width: 50vw; margin: calc(1em + 2px)'>units</div></body>")
call checkTrue pos("units", units~render(0)) > 0, "rem/vw/calc lengths do not crash layout"
flex = .RexxmasBrowser~new(60)
flex~loadHTML("<style>.row{display:flex;gap:1em}.col{width:45%}</style><body><div class='row'><div class='col'>LEFT column text here</div><div class='col'>RIGHT column text</div></div></body>")
flexOut = flex~render(0)
call checkTrue pos("LEFT", flexOut) > 0 & pos("RIGHT", flexOut) > pos("LEFT", flexOut), "flex row side by side"
firstLine = flexOut~makeArray("0a"x)
found = 0
do line over firstLine
  if pos("LEFT", line) > 0, pos("RIGHT", line) > 0 then found = 1
end
call checkTrue found, "flex columns share a line"
nav = .RexxmasBrowser~new(60)
nav~loadHTML("<body><a href='examples/christmas.html'>dispatch office</a></body>", 1, "")
call checkTrue nav~followLinkText("dispatch") \== 0, "follow link by text"
call checkTrue pos("Dispatch Office", nav~title) > 0, "navigated to linked page"
asyncPage = .RexxmasBrowser~new(60)
asyncPage~loadHTML("<body><p id='out'>waiting</p><script>" || ,
  "setTimeout(function(){ document.getElementById('out').textContent = 'timer fired'; }, 50);" || ,
  "Promise.resolve('promise').then(function(v){ document.title = v; });" || ,
  "</script></body>")
call checkTrue pos("timer fired", asyncPage~render(0)) > 0, "setTimeout runs before render (virtual clock)"
call checkTrue asyncPage~title = "promise", "Promise microtask drained"
formPage = .RexxmasBrowser~new(60)
formPage~loadHTML("<body><form action='examples/christmas.html' method='get'><input type='hidden' name='src' value='panel'><input type='search' name='q'></form></body>", 1, "")
call checkTrue formPage~submitFirstForm("santa claus") \== 0, "form submit navigates"
call checkTrue pos("q=santa+claus", formPage~urlValue) > 0, "form query encoded"
call checkTrue pos("src=panel", formPage~urlValue) > 0, "hidden field included"
modPage = .RexxmasBrowser~new(60)
modPage~loadHTML("<body><p id='m'>before</p><script type='module'>const v = await Promise.resolve('module ran'); document.getElementById('m').textContent = v;</script></body>")
call checkTrue pos("module ran", modPage~render(0)) > 0, "type=module script with top-level await"
modPage = .RexxmasBrowser~new(90)
modPage~loadHTML("<body><p id=m></p><script>var m = document.getElementById('m');</script><script type=module>const a = 1; m.textContent += a;</script><script type=module>const a = 2; m.textContent += a + import.meta.url;</script><script type=module>m.textContent += 3</script></body>", 1, "https://a.test/p#x")
call checkTrue pos("12https://a.test/p3", modPage~render(0)) > 0, "each inline module of a page runs"
madePage = .RexxmasBrowser~new(90)
madePage~loadHTML("<body><p id=m></p><script>var m = document.getElementById('m'), o = []; class E extends Event { constructor() { super('q', { bubbles: true }); this.z = 4; } } class T extends EventTarget { } var t = new T();" ,
  "t.addEventListener('q', function (e) { o.push('t' + e.z + (this === t && e.target === t && e instanceof E)); }, { once: true }); t.dispatchEvent(new E()); t.dispatchEvent(new E()); document.addEventListener('q', function (e) { o.push('d' + e.z + (e instanceof E) + (e.target === m)); }); m.dispatchEvent(new E());" ,
  "class C extends CustomEvent { } o.push(new C('w', { detail: 7 }).detail); o.push(document.createRange().createContextualFragment('<i>a</i><b>b</b>').childNodes.length); m.textContent = o.join(' ');</script></body>", 1, "https://a.test/")
call checkTrue pos("t4true d4truetrue 7 2", madePage~render(0)) > 0, "classes made from Event and EventTarget; a range" madePage~render(0)
spanPage = .RexxmasBrowser~new(80)
spanPage~loadHTML("<body><p><a href='a.html'>Alpha</a> and <a href='b.html'>Beta</a> and <a href='c.html'>Gamma</a></p></body>", 1, "")
spans = spanPage~linkSpansInLine("Alpha and Beta and Gamma")
call checkTrue spans~items = 3, "three links identified on one line"
call checkTrue spans[1]["href"] = "a.html" & spans[2]["href"] = "b.html" & spans[3]["href"] = "c.html", "spans in column order with own hrefs"
call checkTrue spans[2]["start"] > spans[1]["end"], "span columns distinct"
spanPage~loadHTML("<body><a href='a'>Transparency</a><a href='b'>Transparency documents</a><a href='c'>Transparency</a></body>", 1, "")
spans = spanPage~linkSpansInLine("   * Transparency documents")
call checkTrue spans~items = 1 & spans[1]["href"] = "b", "words inside a longer link are not a link of their own"
/* text that looks like a number stays text */
numPage = .RexxmasBrowser~new(60)
numPage~loadHTML("<body><p id='p'>007</p><input id='i' value='10'><script>var p=document.getElementById('p'),i=document.getElementById('i');document.title=[typeof p.textContent,p.textContent+1,i.value.split('').length,typeof i.getAttribute('value'),typeof p.nodeType,document.body.hasAttribute('x')].join()</script></body>")
call check numPage~title, "string,0071,2,string,number,false", "numeric text"
strayPage = .RexxmasBrowser~new(60)
strayPage~loadHTML("<body><div class=""thread """"><p title='a > b'>kept <b>bold</b></p></div></body>")
call check strayPage~render(0)~changeStr("0a"x, " ")~space, "kept bold", "a stray quote in a tag"
/* the screen: where everything stands */
scr = .RexxmasBrowser~new(60)
scr~loadHTML("<body style='margin:0'><p><a href='a'>Gmail</a> <a href='b'>Two words</a></p><form><select name='s'><option>One<option>Two</select> <input name='q'><button>Go on</button></form><table><tr><td>caf" || "c3a9"x || "</td><td><a href='c'>In a table</a> and more words than fit in the cell, so that they must wrap</td></tr></table></body>")
s1 = scr~screen
got = ""
do it over s1["items"]
  got = got it["kind"] || "@" || it["line"] || "," || it["column"] || "+" || it["width"] || ":" || .RexxmasBrowser~cutCells(s1["lines"][it["line"]], it["column"], it["width"])~changeStr(" ", "_")
end
call check got~strip~left(61), "LINK@1,1+5:Gmail LINK@1,7+9:Two_words CHOICE@3,1+7:[One_v] EN", "positions of links and controls"
call checkTrue pos(":In_a_table", got) > 0, "a link inside a table has its place"
call checkTrue s1["lines"]~toString~pos("must wrap") > 0, "no words of a table cell are lost"
call checkTrue s1["lines"]~toString~pos("1b"x) = 0, "no marks left in the text"
bgPage = .RexxmasBrowser~new(60)
bgPage~loadHTML("<style>body{background-color:#102030}</style><body>dark</body>")
rgb = bgPage~pageBackground
call checkTrue rgb~identityHash \== .nil~identityHash & rgb[1] = 16 & rgb[2] = 32 & rgb[3] = 48, "page background hex parsed"
bgPage~loadHTML("<body style='background-color: red'>red</body>")
rgb = bgPage~pageBackground
call checkTrue rgb[1] = 255 & rgb[2] = 0, "page background named colour"
ctlPage = .RexxmasBrowser~new(60)
ctlPage~loadHTML("<body style='background:#00ff00'><button onclick='document.title=&quot;Pressed&quot;'>Press me</button><input type='checkbox' name='agree'></body>")
rgb = ctlPage~pageBackground
call checkTrue rgb[2] = 255, "background shorthand colour"
controls = ctlPage~controlsInLine("[ Press me ] [ ]")
call checkTrue controls~items >= 1, "button identified on line"
call checkTrue ctlPage~activateControl(controls[1]) = 1, "button activates"
call checkTrue ctlPage~title == "Pressed", "the button's onclick ran"
/* a page's own guard stops its form, as in any browser; the question is kept */
gForm = "<input type='hidden' name='a' value='1'><button>Go</button></form>"
guards = .array~of("<form method='post' action='/x' onsubmit=""return confirm('Sure?')"">" || gForm, -
  "<form method='post' action='/x' onsubmit='return false'>" || gForm, -
  "<form method='post' action='/x'><input type='hidden' name='a' value='1'><button onclick=""return confirm('Sure?')"">Go</button></form>", -
  "<form id='f' method='post' action='/x'>" || gForm || "<script>document.getElementById('f').onsubmit=function(){return confirm('Sure?')}</script>")
do gi = 1 to guards~items
  gPage = .RexxmasBrowser~new(60)
  gPage~loadHTML("<body>" || guards[gi] || "</body>", 1, "http://127.0.0.1:1/")
  gPage~activateControl(gPage~controlsInLine("[ Go ]")[1])
  call checkTrue gPage~title \== "Cannot load" & gPage~notices~toString~pos("not sent") > 0, "guard" gi "stops the form and says so"
  if gi \= 2 then call checkTrue gPage~asked~items = 1 & gPage~asked[1]["text"] == "Sure?" & gPage~asked[1]["answer"] == "no", "guard" gi "asked, answered no"
end
gPage = .RexxmasBrowser~new(60)
gPage~loadHTML("<body>" || guards[1] || "</body>", 1, "http://127.0.0.1:1/")
gPage~answerYes("Another?")
gPage~activateControl(gPage~controlsInLine("[ Go ]")[1])
call checkTrue gPage~title \== "Cannot load", "a yes to other words is no yes"
gPage~answerYes("Sure?")
gPage~activateControl(gPage~controlsInLine("[ Go ]")[1])
call checkTrue gPage~title == "Cannot load" & gPage~asked[2]["answer"] == "yes", "a yes to the exact words lets the form go"
gPage~loadHTML("<body>" || guards[1] || "</body>", 1, "http://127.0.0.1:1/")
gPage~activateControl(gPage~controlsInLine("[ Go ]")[1])
call checkTrue gPage~title \== "Cannot load", "the yes was for one question"
gPage~loadHTML("<body><form method='post' action='/x'><button>Go</button></form></body>", 1, "http://127.0.0.1:1/")
gPage~activateControl(gPage~controlsInLine("[ Go ]")[1])
call checkTrue gPage~title == "Cannot load", "a form with no field is sent"
/* noscript: text beside scripts, part of the page without them */
ns = "<body><noscript><style>p{display:none}</style>no scripts here</noscript><p>shown</p></body>"
nsPage = .RexxmasBrowser~new(60)
nsPage~loadHTML(ns)
call checkTrue nsPage~render(0)~pos("shown") > 0 & nsPage~render(0)~pos("no scripts here") = 0, "noscript and its styles do not count when scripts run"
nsPage~scripts = 0
nsPage~loadHTML(ns)
call checkTrue nsPage~render(0)~pos("no scripts here") > 0, "noscript is shown when scripts do not run"
/* a JavaScript caller may give more arguments than a function takes */
xaPage = .RexxmasBrowser~new(60)
xaPage~loadHTML("<body><p id='a'>x</p><script>document.getElementById('a','b').addEventListener('click',function(){},false,1);document.title='sent '+navigator.sendBeacon('/x','y')</script></body>")
call check xaPage~title, "sent false", "extra arguments are ignored; sendBeacon sends nothing"
/* where things stand on the screen */
scPage = .RexxmasBrowser~new(80)
scPage~loadHTML("<body style='margin:0'><p><a href='/a'>One</a> and <a href='/b'>Two</a> <input name='q' value='hey'></p></body>")
sc = scPage~screen
its = sc["items"]
call check its~items, 3, "two links and a field on the screen"
call check sc["lines"][its[2]["line"]]~substr(its[2]["column"], its[2]["width"]), "Two", "an item's line, column and width cut out its words"
call check its[3]["kind"], "ENTRY", "the field's kind"
/* only rules that can fit are tried; var() */
vaPage = .RexxmasBrowser~new(60)
vaPage~loadHTML("<style>body{--c:#010203} a:link{color:var(--c,red)} a:hover{color:lime} .none p{color:red} p:before{color:red} p{color:var(--no, green)} div>.x~b{color:navy}</style><body><p>t <a href='/'>l</a></p><div><i class='x'></i><b>s</b></div></body>")
call check vaPage~computedStyleFor("a")["color"], "#010203", "a:link and a variable from above"
call check vaPage~computedStyleFor("p")["color"], "green", "a variable's fallback; rules that cannot fit do not count"
call check vaPage~computedStyleFor("b")["color"], "navy", "a sibling rule still fits"
/* what the libraries of real pages do with a page: one script a line, then
   after => what it leaves in the title */
do line over .resources~library
  if line~strip == "" | left(line~strip, 2) == "//" then iterate
  parse value line with code " ==> " want
  liPage = .RexxmasBrowser~new(60)
  liPage~loadHTML("<body><ul><li id='q'>a<b>t</b></li><li class='z' hx-on:click='1'>b</li><li>c</li></ul><script>function t(v){document.title=String(v)}</script><script>"code"</script></body>")
  call check liPage~title, want, code~left(100)
end
/* profiles: scripts out of action */
nl = "0a"x
pfRules = "profile r" || nl || "script *ga.js* ga dataLayer" || nl || "holds gtm.start" || nl || "once requestAnimationFrame" || nl || "once setInterval" || nl || "code initCarousel" || nl || "browser matchMedia" || nl ||,
  "profile all" || nl || "script *" || nl || "holds *" || nl || "keep-holds needed()" || nl || "profile hard" || nl || "script *" || nl || "holds *" || nl || "thin r" || nl ||,
  "site a.test r" || nl || "site b.a.test none" || nl || "site all.test all" || nl || "site hard.test hard"
pf = .ScriptProfiles~new(pfRules)
call check pf~problem, "", "the profiles are read"
call check pf~forHost("www.a.test")~name (pf~forHost("b.a.test")~identityHash == .nil~identityHash) (pf~forHost("nota.test")~identityHash == .nil~identityHash), "r 1 1", "the most exact site line counts"
do bad over .array~of("script x", "profile p" || nl || "blah x", "profile p" || nl || "once alert", "profile p" || nl || "code abc", "profile p" || nl || "browser a;b", "profile p" || nl || "like q", "site a.test p", "profile none", "profile p" || nl || "holds abc")
  call checkTrue .ScriptProfiles~new(bad)~problem \== "", "refused:" bad~changeStr(nl, " / ")
end
call check .ScriptProfile~fits("*x.js*", "https://a/x.js?1") .ScriptProfile~fits("*x.js", "https://a/x.js?1") .ScriptProfile~fits("https://a/*b*b", "https://a/b") .ScriptProfile~fits("*", "z"), "1 0 0 1", "patterns"
pfPage = .RexxmasBrowser~new(80)
pfPage~profiles = pf
pfPage~loadHTML(.resources~profiled~toString("L", nl), 1, "https://a.test/")
call check pfPage~title, "function||0|0|0|{}||then|awaited|false|2|1", "what stands for a script answers everything with nothing"
call check pfPage~noops~items pfPage~notices~hasItem("profile r: 2 of 3 scripts were not run"), "2 1", "the page's list and notice"
pfHtml = "<body><noscript>plain words</noscript><p>x</p><script>document.title='ran'</script><script>document.title+='needed()'</script></body>"
pfPage~loadHTML(pfHtml, 1, "https://all.test/")
call check pfPage~title pfPage~noops~items, "needed() 1", "keep-holds runs the one that is needed"
pfPage~loadHTML(pfHtml~changeStr("needed()", "x"), 1, "https://all.test/")
call check pfPage~title pfPage~noops~items (pfPage~render(0)~pos("plain words") > 0), " 2 1", "with no script left the noscript part is shown"
/* a page that is empty without scripts; and the recorder, with a transport of its own */
site = .PagesTransport~new
pfPage = .RexxmasBrowser~new(80, site)
pfPage~profiles = pf
pfPage~loadURL("https://hard.test/app")
call check (pfPage~render(0)~words > 40) site~asked["https://hard.test/app"], "1 1", "an empty page is read again under thin, and asked for once"
pfPage~loadURL("https://hard.test/words")
call check pfPage~title pfPage~noops~items, " 1", "a page with words is not read again"
rec = .ScriptRecorder~new(.PagesTransport~new)
call check rec~record("https://hard.test/rec"), 1, "the recorder loads the page"
rp = rec~proposal("p1", "hard.test")
call check rec~leftOut~items (rp~hasItem("absent track")) (rp~toString("L", nl)~pos(nl || "keep-holds document.querySelector('p').textContent = 'shown'") > 0) (rp~toString("L", nl)~pos("DECIDE") > 0), "1 1 1 1", "one is left out, one must run, one is for a person"
call check .ScriptProfiles~new(rp~toString("L", nl))~problem, "", "the proposal is a profile"
call check .ScriptRecorder~general("https://a/b/app-0a1b2c3d4e.min.js?v=3"), "https://a/b/app-*.min.js*", "an address without its version"
say asserts "asserts," failures "failures"
if failures > 0 then exit 1
say "PASS"
exit 0

check: procedure expose asserts failures
  use strict arg actual, expected, label
  asserts = asserts + 1
  if actual \== expected then do
    failures = failures + 1
    say "FAIL:" label "- expected" expected "got" actual
  end
  return
checkTrue: procedure expose asserts failures
  use strict arg actual, label
  asserts = asserts + 1
  if \actual then do
    failures = failures + 1
    say "FAIL:" label
  end
  return

::class PagesTransport subclass OfflineTransport
::attribute asked
::method init
  self~init:super
  self~asked = .directory~new
::method fetch
  use strict arg request
  u = request["url"]
  if \self~asked~hasIndex(u) then self~asked[u] = 0
  self~asked[u] = self~asked[u] + 1
  d = .directory~new
  d["status"] = 200
  d["headers"] = .directory~new~~put("text/html", "content-type")
  d["url"] = u
  d["error"] = ""
  d["refused"] = ""
  select
    when u~pos("/app") > 0 then d["body"] = "<body><div id='r'></div><script>document.getElementById('r').textContent = new Array(60).join('word ')</script></body>"
    when u~pos("/words") > 0 then d["body"] = "<body><p>" || "word "~copies(60) || "</p><script>document.title='ran'</script></body>"
    otherwise d["body"] = "<body><p>x</p><form><input name='q'><button>Go</button></form><script>var track = function () { return 'a long enough line'; };</script>" || ,
      "<script>document.querySelector('p').textContent = 'shown';</script><script>var checker = 1; function look(f) { return f.checkValidity(); }</script></body>"
  end
  return d

::resource profiled
<body><script src="https://x.test/ga.js?1"></script><script>/* gtm.start */ document.title='wrong'</script>
<script>var out = []; ga('send'); dataLayer.push({ a: 1 });
out.push(typeof ga, ga + '', +ga, [...ga].length, ga.a.b(3).c.length, JSON.stringify({ x: ga }));
(function () { function initCarousel() { out.push('CAROUSEL'); } initCarousel(); out.push(initCarousel().on('x').nodeType); new initCarousel().go(); })();
var frames = 0; (function f() { frames++; requestAnimationFrame(f); })(); var ticks = 0; setInterval(function () { ticks++; }, 5);
ga('x').then(function () { out.push('then'); }); (async function () { await ga(); out.push('awaited'); })();
setTimeout(function () { out.push(matchMedia('x').matches === true); document.title = out.concat(frames, ticks).join('|'); }, 200);</script></body>
::END
::resource library
t(document.querySelector('li') instanceof HTMLElement && document.querySelector('li') instanceof Node) ==> true
t([self === window, window === top, self.Object === Object, (function () { return this; })() === window].join()) ==> true,true,true,true
self.x1 = 4; window.x2 = 5; var x3 = 6; t([x1, x2, window.x3, this.x1].join()) ==> 4,5,6,4
// taking a node out leaves no gap
var u = document.querySelector('ul'); u.removeChild(u.children[1]); t(u.childNodes.length + u.firstChild.nextSibling.textContent) ==> 2c
// a function of one node, called for another
t(document.querySelector('ul').getElementsByTagName.call(document.getElementById('q'), 'b').length + document.querySelector.call(document.getElementById('q'), 'b').textContent) ==> 1t
var g = Object.getOwnPropertyDescriptor(Node.prototype, 'parentNode').get; t(g.call(document.getElementById('q')).nodeName + Element.prototype.getAttribute.call(document.getElementById('q'), 'id')) ==> ULq
// a cleaner of HTML removes what it walks over: nothing after it may be missed
var w = document.createNodeIterator(document.querySelector('ul'), NodeFilter.SHOW_ELEMENT), n, r = []; while ((n = w.nextNode())) { r.push(n.nodeName); if (n.className === 'z') n.parentNode.removeChild(n); } t(r.join()) ==> UL,LI,B,LI,LI
var w = document.createTreeWalker(document.querySelector('ul'), 5, { acceptNode: function (n) { return n.id === 'q' ? NodeFilter.FILTER_REJECT : 1; } }), n, r = []; while ((n = w.nextNode())) r.push(n.nodeName); t(r.join()) ==> LI,#text,LI,#text
var d = new DOMParser().parseFromString('<i>x</i>', 'text/html'); t(document.getElementsByTagName.call(d, 'i').length + ' ' + document.getElementsByTagName('i').length) ==> 1 0
// the same listener once, and removed again
var c = 0, f = function () { c++; }, q = document.getElementById('q'); q.addEventListener('click', f); q.addEventListener('click', f); q.click(); q.removeEventListener('click', f); q.click(); t(c) ==> 1
// XPath as pages use it
t(document.evaluate('//li[2]', document, null, 9).singleNodeValue.textContent + document.evaluate('//ul/li[contains(text(),&quot;c&quot;)]'.replace(/&quot;/g, String.fromCharCode(34)), document, null, 7).snapshotLength) ==> b1
t(new XPathEvaluator().createExpression('.//*[@*[ starts-with(name(), "hx-on:") or starts-with(name(), "data-hx-on:") ]]').evaluate(document.body).iterateNext().className) ==> z
t(document.querySelector('.z').attributes['class'].value + document.querySelector('.z').attributes.length) ==> z2
var f = document.createDocumentFragment(); f.append('x', document.createElement('i')); document.querySelector('ul').replaceChildren(f); t(document.querySelector('ul').innerHTML) ==> x<i></i>
::END
::requires "ScriptRecorder.cls"
::requires "Browser.cls"
