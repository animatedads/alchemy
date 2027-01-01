/* test_person.rex - what a page hears when a person clicks or types, the event before a form
   goes, and the sheets of its links. Architecture: Tom Dyer. Code: Claude (Opus 5.6), 1 Jan 2027. */
bad = 0
count = 0
all = '["pointerdown","mousedown","focus","pointerup","mouseup","click","blur"].forEach(function(t){document.addEventListener(t,function(e){log.push(t+(e.target.id||e.target.nodeName))},true)});'
w = page('<input id=f><button id=q type=button>Go</button><label id=l for=f>L</label><script>var log=[];' || all || '</script>')
call press w, "q"
call check "PE01 the order", log(w), "pointerdownq,mousedownq,focusq,pointerupq,mouseupq,clickq"
w~setControlValue(w~documentNode~getElementByIdNode("f"), "x")
call check "PE02 typing moves the focus", log(w), "blurq,focusf"
w~clickNode(w~documentNode~getElementByIdNode("l"))
call check "PE03 a label", log(w), "pointerdownl,mousedownl,blurf,pointerupl,mouseupl,clickl,clickf"
/* a menu that opens when the button goes down; a click that the page asks for its button and keys */
w = page('<button id=q type=button>M</button><p id=m hidden>menu</p><script>var log=[];q.onpointerdown=function(e){if(e.button===0&&e.ctrlKey===false&&e.pointerType==="mouse")m.hidden=false};q.onclick=function(e){log.push(e instanceof MouseEvent,e.button,e.metaKey,e.detail)}</script>')
call press w, "q"
call check "PE04 it opens", w~render(0)~pos("menu") > 0, 1
call check "PE05 the click's values", log(w), "true,0,false,1"
w = page('<input id=f><button id=q type=button>Go</button><script>var log=[];f.focus();q.onmousedown=function(e){e.preventDefault()}</script>')
call press w, "q"
call check "PE06 the page keeps the focus", w~documentNode~focused~getAttributeValue("id"), "f"
/* formdata: what the page adds is sent, and what it takes out is not */
w = page('<form id=g action=/take><input name=a value=1><input name=b value=2><button id=q>Send</button></form><script>g.addEventListener("formdata",function(e){e.formData.delete("b");e.formData.append("c","x y")})</script>')
call press w, "q"
call check "PE07 formdata", w~transport~asked~lastItem, "http://a.test/take?a=1&c=x+y"
w = page('<form id=g><input name=a value=1></form><script>var log=[];g.onformdata=function(e){e.formData.set("a","9")};log.push(new FormData(g).get("a"))</script>')
call check "PE08 and for a script", log(w), "9"
w = page('<form id=g action=/take onsubmit="return false"><input name=a value=1><button id=q>Send</button></form><script>addEventListener("formdata",function(e){e.formData.append("z","1")})</script>')
n = w~transport~asked~items
call press w, "q"
call check "PE09 a guard still holds", w~transport~asked~items - n, 0
/* link.sheet */
w = page('<link id=k rel=stylesheet href=/s.css><link id=o rel=stylesheet href=http://b.test/s.css><link id=x rel=stylesheet href=/none.css><p class=h>one</p><p class=i>two</p><script>var log=[];log.push(k.sheet.cssRules.length,k.sheet.href,document.styleSheets.length,x.sheet);try{o.sheet.cssRules}catch(e){log.push(e.name)}k.sheet.insertRule(".i{display:none}",0);k.sheet.deleteRule(1)</script>')
call check "PE10 link.sheet", log(w), "1,http://a.test/s.css,2,,SecurityError"
call check "PE11 and it counts", (w~render(0)~pos("one") > 0) (w~render(0)~pos("two") > 0), "0 0"
/* the second page of one browser: what was moved while it was read is of its own engine */
two = '<p>a</p><link id=k rel=stylesheet href=/s.css><script>document.title=[k instanceof HTMLElement,document.querySelector("p") instanceof HTMLParagraphElement].join()</script>'
w = page(two)
w~loadHTML(two, 1, "http://a.test/2")
call check "PE12 the page after", w~title, "true,true"
if bad > 0 then do
  say "FAIL test_person" bad "of" count
  exit 1
end
say "PASS test_person (" || count "checks)"
exit 0
press: procedure
  use arg w, id
  do c over w~controls
    if c["element"]~getAttributeValue("id") == id then w~activateControl(c)
  end
  return
/* what the page noted since the last look */
log: procedure
  use arg w
  text = w~engineObject~eval("log.splice(0).join()")~string
  return text
page: procedure
  use arg body
  b = .RexxmasBrowser~new(80, .Spy~new)
  b~loadHTML("<!DOCTYPE html><head></head><body>" || body, 1, "http://a.test/")
  do n over b~notices
    if n~pos("script failed") > 0 then say "NOTE" n
  end
  return b
check:
  count = count + 1
  if arg(2)~string == arg(3)~string then return
  bad = bad + 1
  say "FAIL" arg(1) "got [" || arg(2) || "] wanted [" || arg(3) || "]"
  return
::class Spy subclass WebTransport
::attribute asked
::method init
  self~init:super(.WebPolicy~interactive)
  self~asked = .array~new
::method fetch unguarded
  use arg request
  u = request["url"]
  self~asked~append(u)
  d = .directory~new
  d["status"] = 200; d["error"] = ""; d["refused"] = ""; d["url"] = u; d["headers"] = .directory~new; d["body"] = ""
  if u~pos("none.css") > 0 then d["status"] = 404
  if u == "http://a.test/s.css" then d["body"] = ".h{color:red}"
  if u == "http://b.test/s.css" then d["body"] = ".h{display:none}"
  return d
::method fetchAll unguarded
  out = .array~new
  do r over arg(1)
    out~append(self~fetch(r))
  end
  return out
::requires "Browser.cls"
::requires "WebTransport.cls"
