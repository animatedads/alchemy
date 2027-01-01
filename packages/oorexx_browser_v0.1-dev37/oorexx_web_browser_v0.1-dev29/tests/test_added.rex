/* test_added.rex - scripts and style sheets that a page's script adds: what runs, in which
   order, what is asked of the network, and when. Architecture: Tom Dyer. Code: Claude
   (Opus 5.6), 1 Jan 2027. */
bad = 0
count = 0
add = 'function add(a){var s=document.createElement("script");for(var k in a)s[k]=a[k];s.onload=function(){log.push("load "+a.src)};s.onerror=function(){log.push("error "+a.src)};document.head.appendChild(s);return s}'
/* their order, their events, and one that adds another */
w = page('<div id=o></div><script>var log=[];' || add || -
 'add({text:"log.push(1); var made=5; log.push(document.currentScript!==null)"});log.push(2,made);add({src:"/a.js"});add({src:"/none.js"});add({src:"/b.js"});add({text:"{}",type:"application/json"});' -
 'document.getElementById("o").innerHTML="<script>log.push(\x27never\x27)<\/script>";var l=document.createElement("link");l.rel="stylesheet";l.href="/s.css";l.onload=function(){log.push("css")};document.head.appendChild(l);log.push("end");' -
 'setTimeout(function(){document.title=log.join()},50)</script><p class=h>hidden by css</p><p>shown</p>')
call check "AD01 order", w~documentNode~titleValue, "1,true,2,5,end,a /a.js,load /a.js,error /none.js,b,load /b.js,css,c,load /c.js"
call check "AD02 their style sheet counts", (w~render(0)~pos("hidden by css") > 0) (w~render(0)~pos("shown") > 0), "0 1"
/* the site list decides, as for the page's own scripts: nothing is asked of another host */
w = page('<script>' || add || ';var log=[];add({src:"http://other.test/x.js?secret=1"});setTimeout(function(){document.title=log.join()},50)</script>')
call check "AD03 a host that is not allowed", w~documentNode~titleValue, "error http://other.test/x.js?secret=1"
call check "AD04 and not asked", w~transport~asked~toString("L", " ")~pos("other.test"), 0
call check "AD05 and said", w~notices~toString~pos("added by a script was refused") > 0, 1
/* the profile decides too */
w = page('<script>' || add || ';var log=[];add({src:"/b.js"});add({src:"/c.js"});setTimeout(function(){document.title=log.join()},50)</script>', .ScriptProfiles~new("profile p" || "0a"x || "script *b.js*" || "0a"x || "site a.test p"))
call check "AD10 a script that the profile puts out", w~documentNode~titleValue w~transport~asked~items w~noops~items, "c,load /c.js 1 1"
/* no more than MOSTADDED of them */
w = page('<script>' || add || ';var log=[];for(var i=0;i<40;i++)add({src:"/b.js?"+i})</script>')
call check "AD06 the most", w~transport~asked~items w~leftOut, .RexxmasBrowser~MOSTADDED (40 - .RexxmasBrowser~MOSTADDED)
/* a page that can be read already: they wait for the first thing that is done on it */
w = page('<p>' || copies("word ", 250) || '</p><button id=q>Go</button><script>var log=[];' || add || 'add({src:"/late.js"})</script>')
call check "AD07 not asked yet", w~transport~asked~items, 0
do c over w~controls
  w~activateControl(c)
end
call check "AD08 there before the click", w~documentNode~titleValue w~transport~asked~items, "clicked 1"
/* what is watched is reported once, and a list without end comes to one */
w = page('<p id=p>x</p><div id=l></div><script>var o=[],n=0;new IntersectionObserver(function(e,w){e.forEach(function(x){o.push(x.isIntersecting+x.target.id);w.unobserve(x.target)})}).observe(p);new ResizeObserver(function(e){o.push(e[0].contentRect.width>0)}).observe(p);' -
 'var g=new IntersectionObserver(function(e){if(e[0].isIntersecting){n++;var d=document.createElement("i");l.appendChild(d);g.observe(d)}});g.observe(l);setTimeout(function(){document.title=o.join()+n},100)</script>')
call check "AD09 observers", w~documentNode~titleValue, "truep,true3"
if bad > 0 then do
  say "FAIL test_added" bad "of" count
  exit 1
end
say "PASS test_added (" || count "checks)"
exit 0
page: procedure
  use arg body, profiles = .nil
  b = .RexxmasBrowser~new(80, .Spy~new)
  if profiles~identityHash \== .nil~identityHash then b~profiles = profiles
  b~loadHTML("<!DOCTYPE html><head></head><body>" || body, 1, "http://a.test/")
  return b
check:
  count = count + 1
  if arg(2)~string == arg(3)~string then return
  bad = bad + 1
  say "FAIL" arg(1) "got [" || arg(2) || "] wanted [" || arg(3) || "]"
  return
/* a network of its own: a.test only */
::class Spy subclass WebTransport
::attribute asked
::method init
  self~init:super(.WebPolicy~interactive)
  self~asked = .array~new
::method fetch unguarded
  use arg request
  u = request["url"]
  d = .directory~new
  d["status"] = 200; d["error"] = ""; d["refused"] = ""; d["url"] = u; d["headers"] = .directory~new; d["body"] = ""
  if u~pos("://a.test/") = 0 then do
    d["status"] = 0; d["error"] = "refused (SITE)"; d["refused"] = "SITE"
    return d
  end
  self~asked~append(u)
  select
    when u~pos("/a.js") > 0 then d["body"] = 'log.push("a "+document.currentScript.src.slice(-5)); add({src:"/c.js"})'
    when u~pos("/b.js") > 0 then d["body"] = 'log.push("b")'
    when u~pos("/c.js") > 0 then d["body"] = 'log.push("c")'
    when u~pos("/s.css") > 0 then d["body"] = ".h{display:none}"
    when u~pos("/late.js") > 0 then d["body"] = 'document.getElementById("q").onclick=function(){document.title="clicked"}'
    otherwise d["status"] = 404
  end
  return d
::method fetchAll unguarded
  out = .array~new
  do r over arg(1)
    out~append(self~fetch(r))
  end
  return out
::requires "Browser.cls"
::requires "WebTransport.cls"
