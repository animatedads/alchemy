/* test_prepared.rex - pages that run no script are prepared: no engine, only what is
   read. Idea and architecture: Tom Dyer. Code: Claude (Opus 5.6), 24 Dec 2026, lane
   cornerman-browser. */
bad = 0
count = 0
html = .resources["PAGE"]~makeString
/* the same page three ways: as it is, scripts off, all scripts out of action */
full = .RexxmasBrowser~new(80)
full~loadHTML(html, 1, "https://a.test/x")
held = .JSMethodDispatch~registeredCount
off = .RexxmasBrowser~new(80)
off~scripts = 0
off~loadHTML(html, 1, "https://a.test/x")
out = .RexxmasBrowser~new(80)
out~profiles = .ScriptProfiles~new("profile all" || "0a"x || "script *" || "0a"x || "holds *" || "0a"x || "site * all")
out~loadHTML(html, 1, "https://a.test/x")
made = .JSMethodDispatch~registeredCount - held
call check "PP01", textOf(off), textOf(full)
call check "PP02", textOf(out), textOf(full)
call check "PP03", itemsOf(off), itemsOf(full)
call check "PP04", textOf(off)~pos("SECRET"), 0
call check "PP05", (textOf(off)~pos("Shown by a variable") > 0) (off~documentNode~getElementsNamed("button")[1]~textContentValue), "1 Print"
/* no engine was made, and the script and drawing nodes are gone */
call check "PP06", made, 0
call check "PP07", off~documentNode~getElementsNamed("script")~items off~documentNode~getElementsNamed("path")~items full~documentNode~getElementsNamed("path")~items, "0 1 2"     /* a drawing with words in it stays: they name the button */
/* a click and a field still work */
link = off~documentNode~querySelectorAllNodes("a")[1]
box = off~documentNode~querySelectorAllNodes("input")[1]
off~setControlValue(box, "abc")
call check "PP08", box~getAttributeValue("value") off~clickNode(off~documentNode~querySelectorAllNodes("p")[1]), "abc 1"
/* asked for its engine, it makes one */
call check "PP09", off~engineObject~eval("document.querySelectorAll('li').length + ' ' + document.title")~string, "3 Kept"
/* drawing changes nothing: a page is styled once */
n = .DOMNode~changes
x = off~screen(0)
x = off~screen(0)
call check "PP10", .DOMNode~changes - n, 0
/* a text cannot be made to hold what all texts would then show */
t = .DOMText~new("one")
u = .DOMText~new("two")
t~appendChildNode(.DOMText~new("x"))
call check "PP11", t~childNodesList~items u~childNodesList~items .DOMText~new("three")~childNodesList~items, "1 0 0"
call check "PP12", listens(), "1 0"
/* selectors that lean on what stands above and beside */
do test over .array~of("ul li:first-child 1", "ul > li:last-child 1", "li + li 2", "li ~ li 2", "nav li 0", "div.b ul li 3", "#n .b a 1", "li:not(.k) 2", "p:not(.k):not(.q) 1", "ul li:nth-child(2) 1")
  wanted = test~word(test~words)
  rule = test~subword(1, test~words - 1)
  one = .RexxmasBrowser~new(80)
  one~scripts = 0
  one~loadHTML("<style>" || rule || "{color:red}</style><div id=n><div class=b><ul><li class=k>1<li>2<li>3</ul><a href=x>y</a></div></div><p>4</p><p class=q>5</p>", 0, "https://a.test/")
  n = 0
  do el over one~documentNode~descendants
    c = el~computed
    if el~tagNameValue \== "a" | rule~pos(" a") > 0 then if c~hasIndex("color") & el~parentNode~nodeType = 1 then do
      above = el~parentNode~computed
      if c["color"] == "red" & \(above~hasIndex("color") & above["color"] == "red") then n = n + 1
    end
  end
  call check "PS" rule, n, wanted
end
/* the same sheets and blocks on another page: the same rules, and nothing of the first page in them */
css = "<style>.a { display:none } #b { display:none } p.c { font-weight:bold }</style>"
one = .RexxmasBrowser~new(80); one~scripts = 0; one~loadHTML(css || "<p class=a>gone</p><p id=x>one</p>", 1, "https://a.test/1"); t1 = textOf(one)
two = .RexxmasBrowser~new(80); two~scripts = 0; two~loadHTML(css || "<p id=b>gone</p><p class=a>gone</p><p class=c>two</p>", 1, "https://a.test/2"); t2 = textOf(two)
call check "PP23", (t1~pos("gone") + t2~pos("gone")) (t1~pos("one") > 0) (t2~pos("two") > 0), "0 1 1"
call check "PP24", one~collectStyles~identityHash == two~collectStyles~identityHash, 1
/* another width, or scripts on, is another set */
wide = .RexxmasBrowser~new(120); wide~scripts = 0; wide~loadHTML(css || "<p>w</p>", 1, "https://a.test/3")
call check "PP25", wide~collectStyles~identityHash == one~collectStyles~identityHash, 0
/* one page changes its sheet: the other keeps its rules */
two~documentNode~getElementsNamed("style")[1]~setInnerHTMLValue(".c { display:none }")
call check "PP26", (textOf(two)~pos("two") > 0) (textOf(one)~pos("gone") > 0), "0 0"
/* a page with scripts is let go when the next one comes, or its engine is disposed of */
refs = .array~new
do 3
  refs~append(gone())
end
do 3; junk = .array~new; do i = 1 to 150000; junk~append(i || copies("z", 300)); end; end
alive = 0
do ref over refs
  if ref~value~identityHash \== .nil~identityHash then alive = alive + 1
end
call check "PP27", alive <= 1, 1       /* the last one may still be in the interpreter's hand */
if bad > 0 then exit 1
say "PASS test_prepared (" || count "checks)"
exit 0
listens: procedure
  a = .DOMElement~new("p")
  b = .DOMElement~new("p")
  a~addEventListener("click", .routines["NOTHING"])
  return a~listenerTypes~items b~listenerTypes~items
gone: procedure
  b = .RexxmasBrowser~new(80)
  b~loadHTML("<p id=a>x</p><script>setTimeout(function () { }, 1); document.getElementById('a').textContent = 'y';</script>", 1, "https://a.test/")
  b~engineObject~dispose
  return .WeakReference~new(b~documentNode)
textOf: procedure
  use arg b
  return b~screen(0)["lines"]~toString("L", "\")
itemsOf: procedure
  use arg b
  o = ""
  do i over b~screen(0)["items"]
    o = o i["kind"] i["line"] i["column"] i["width"]
  end
  return o
check:
  count = count + 1
  if arg(2)~string == arg(3)~string then return
  bad = bad + 1
  say arg(1) "FAIL got [" || arg(2) || "] wanted [" || arg(3) || "]"
  return
::routine nothing
::resource page
<html><head><title>Kept</title><style>:root { --show: block; --hide: none } .v { display: var(--show) } .h { display: var(--hide) }
.f { display: flex } nav { position: absolute; width: 1px; height: 1px; overflow: hidden } b { box-shadow: 0 0 red; transition: all 1s }</style></head>
<body><nav>SECRET skip</nav><p class=v>Shown by a variable</p><p class=h>SECRET hidden</p><p style="visibility:hidden">SECRET too</p>
<div class=f>left<span>middle</span>right</div><ul><li>one<li>two<li>three</ul>
<a href="/next"><svg><path d="M0 0"/></svg>Next page</a> <button><svg><title>Print</title><path d="M1 1"/></svg></button>
<input name=q value=""><template><p>SECRET template</p></template><script>var made = 1;</script></body></html>
::END
::requires "Browser.cls"
