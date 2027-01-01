/* test_waiting.rex - a page whose scripts do not come to an end, and one that empties
   itself. Architecture: Tom Dyer. Code: Claude (Opus 5.6), 27 Dec 2026, lane cornerman-browser. */
bad = 0
count = 0
/* work in small tasks without end: it is left in time, and a click still works */
b = .RexxmasBrowser~new(80)
b~scriptSeconds = 3                       /* and the engine's start before it */
call time "R"
b~loadHTML(.resources["BUSY"]~makeString, 1, "https://a.test/")
t = time("E")
call check "WT01", (t < 7) noted("had more to do") noted("were stopped"), "1 1 0"
n = text("n")
call check "WT02", n > 3, 1
call time "R"
b~clickNode(b~documentNode~getElementByIdNode("go"))
t = time("E")
call check "WT03", text("said") (t < 2.5) noted("were stopped"), "clicked 1 0"
call check "WT04", text("n") > n, 1                       /* the rest went on */
call check "WT05", b~notices~items, 1                     /* said once */
/* work that comes to an end does, with nothing said */
b = .RexxmasBrowser~new(80)
b~loadHTML("<body><p id=n>0</p><script>var i = 0; function f() { if (++i < 40) setTimeout(f, 100); document.getElementById('n').textContent = i; } f();</script>", 1, "https://a.test/")
call check "WT06", text("n") b~notices~items, "40 0"
/* a script that polls: ten seconds of the page's time in one step, then the next ten */
b = .RexxmasBrowser~new(80)
b~loadHTML("<body><p id=n>0</p><p id=l>no</p><button id=go>Go</button><script>var i = 0; setInterval(function() { document.getElementById('n').textContent = ++i; }, 500); setTimeout(function() { document.getElementById('l').textContent = 'late'; }, 15000);</script>", 1, "https://a.test/")
call check "WT16", text("n") text("l") b~notices~items, "20 no 0"
b~clickNode(b~documentNode~getElementByIdNode("go"))
call check "WT17", text("n") text("l"), "40 late"
/* the page's clock: timers move it, and work moves it slowly */
e = b~engineObject
call check "WT07", e~eval("(window.t0 = performance.now(), window.t1 = 0, setTimeout(function() { window.t1 = performance.now() - window.t0; }, 500), 1)")~string, 1
e~drainEventLoop
x = e~eval("window.t1")~string
call check "WT08", x >= 500 & x < 520, 1
call check "WT09", e~eval("(function() { var a = performance.now(), n = 0; while (performance.now() - a < 5) n++; return n > 20; })()")~string, "true"
/* a message is a task: after the microtasks, in turn with timers; and a window can post to itself */
b~loadHTML("<body><p id=n></p><script>var o = []; function p(x) { o.push(x); document.getElementById('n').textContent = o.join(' '); } var c = new MessageChannel(); c.port1.onmessage = function(e) { p(e.data); };" ,
  "window.addEventListener('message', function(e) { p(e.data.w + (e.origin == location.origin)); }); setTimeout(function() { p('t'); }, 0); c.port2.postMessage('m'); window.postMessage({w: 'w'}, '*'); window.postMessage({w: 'no'}, 'https://b.test');" ,
  "Promise.resolve().then(function() { p('micro'); }); p('now');</script>", 1, "https://a.test/")
call check "WT13", text("n"), "now micro t m wtrue"
/* the next script comes before the timers of the one before it, and load before them too */
b~loadHTML("<body><p id=n></p><script>var o = []; function p(x) { o.push(x); document.getElementById('n').textContent = o.join(' '); } setTimeout(function() { p('timer'); }, 0); Promise.resolve().then(function() { p('micro'); });</script>" ,
  "<script>p('second'); window.addEventListener('load', function() { p('load'); });</script>", 1, "https://a.test/")
call check "WT14", text("n"), "micro second load timer"
/* a module waits for the scripts after it; a script finds its own element */
b~loadHTML("<body><p id=n></p><script>window.o = []; function p(x) { o.push(x); document.getElementById('n').textContent = o.join(' '); }</script><script type=module>p('module' + document.currentScript);</script>" ,
  "<div id=here><script data-k=7>p(document.currentScript.dataset.k + document.currentScript.parentElement.id); setTimeout(function() { p(String(document.currentScript)); }, 0);</script></div>", 1, "https://a.test/")
call check "WT15", text("n"), "7here modulenull null"
/* scripts that take the page away */
words = copies("word ", 60)
b = .RexxmasBrowser~new(80)
b~loadHTML("<body><div id=r><p>" || words || "</p></div><script>document.getElementById('r').innerHTML = '';</script>", 1, "https://a.test/")
call check "WT10", b~render(0)~countStr("word") noted("as it was sent"), "60 1"
/* a page that puts other words there, and one that had none, stay as they are */
b = .RexxmasBrowser~new(80)
b~loadHTML("<body><div id=r><p>" || words || "</p></div><script>document.getElementById('r').innerHTML = 'five words are quite enough';</script>", 1, "https://a.test/")
call check "WT11", b~render(0)~changeStr("0a"x, " ")~space b~notices~items, "five words are quite enough 0"
b = .RexxmasBrowser~new(80)
b~loadHTML("<body><script>" || words~changeStr("word", "1;") || "</script><p>two words</p>", 1, "https://a.test/")
call check "WT12", b~render(0)~changeStr("0a"x, " ")~space b~notices~items, "two words 0"
if bad > 0 then do
  say "FAIL test_waiting" bad "of" count
  exit 1
end
say "PASS test_waiting (" || count "checks)"
exit 0
text: procedure expose b
  return b~documentNode~getElementByIdNode(arg(1))~textContentValue
noted: procedure expose b
  use arg what
  do x over b~notices
    if x~pos(what) > 0 then return 1
  end
  return 0
check: procedure expose bad count
  use arg name, got, want
  count = count + 1
  if got == want then return
  bad = bad + 1
  say "FAIL" name "got <" || got || "> wanted <" || want || ">"
  return

::requires "Browser.cls"

::resource BUSY
<body><p id="n">0</p><p id="said">nothing</p><button id="go">Go</button>
<script>
var i = 0, c = new MessageChannel();
c.port1.onmessage = function () {
  for (var k = 0, x = 0; k < 2000; k++) x += k;
  document.getElementById('n').textContent = ++i;
  c.port2.postMessage(1);
};
c.port2.postMessage(1);
document.getElementById('go').addEventListener('click', function () { document.getElementById('said').textContent = 'clicked'; });
</script></body>
::END
