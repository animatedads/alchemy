/* test_hostseam.rex - what a script can reach through a host object, and
   whether the limits hold. Architecture: Tom Dyer. Code: Claude (Opus 5.6),
   23 Dec 2026. HS02 to HS05 failed on engine v0.8 (rexxmas-browser v3.0.21). */
marker = "/tmp/hostseam-" || random(100000, 999999)
e = .Rexxmas~new
e~registerHost("open", .OpenHost~new)
e~registerHost("listed", .ListedHost~new)
call expect "HS01", "open.hello('x')", "hello x"
call expect "HS02", "typeof open.instanceMethod + typeof open.start + typeof open.setMethod + typeof open['class'] + typeof listed.instanceMethod", "undefinedundefinedundefinedundefinedundefined"
call expect "HS03", "typeof listed.yes + ' ' + typeof listed.no", "function undefined"
e~runSafe("var f = open.hello; f['[[hostKey]]'] = 'INSTANCEMETHOD'; try { open.hello('HELLO')['package']().findClass('ROUTINE')['new']('x', 'address system ""touch" marker"""').call(); } catch (x) {}")
call check "HS04", stream(marker, "c", "query exists") == "", "a forged method name ran a command"
call expect "HS05", "var m = open.method(); [typeof m.package, typeof m.source, typeof m.scope, typeof m['new']].join()", "undefined,undefined,undefined,undefined"
e~setFilesystemModules(0)
r = e~runSafe("var got = 'none'; import('/etc/hostname').then(function(){got='loaded'}, function(){got='refused'});")
call expect "HS06", "got", "refused"
m = .JSSecurityManager~new
e~setSecurityManager(m)
m~setDepthLimit(150)
call expect "HS07", "var n=0; function deep(){n++; deep()} try { deep() } catch (x) { x.name + (n < 200) }", "RangeErrortrue"
call expect "HS08", "function count(k){ return k ? 1 + count(k - 1) : 0 } count(100)", "100"
m~setTimeLimit(1)
n = 8
do code over .array~of("while (true) {}", "for(;;){ try { for(;;); } catch (x) {} }", "function g(){ try { h() } catch (x) { g() } } function h(){ h() } g()", "function again(){ try { for(;;); } finally { again() } } again()", "setInterval(function(){ for(;;); }, 1)")
  n = n + 1
  m~resetCounts
  call time "R"
  r = e~runSafe(code)
  took = time("E")
  call check "HS" || right(n, 2, "0"), took < 6 & m~stopped, code "took" took
end
m~setTimeLimit(0)
m~resetCounts
call expect "HS14", "1 + 1", "2"
w = .ListedHost~new
e~setGlobalDelegate(e~wrapHost(w))
call expect "HS15", "shared + typeof notThere", "from the hostundefined"
/* methods named by a symbol, with and without rules (failed on v0.8) */
call expect "HS16", "var n=0; for (const a of (function*(){ yield 1; yield 2 })()) n += a; n", "3"
m~deny("secret")
call expect "HS17", "var n=0; for (const a of (function*(){ yield 1; yield 2 })()) n += a; n + new Request('http://a.test/', {method:'POST', body:'x'}).method", "3POST"
/* a kept program runs afresh in the next engine */
do 2
  f = .Rexxmas~new
  dummy = f~runModule("globalThis.r = (function(){ var o = {k: 1}; o.k++; return o.k })(); //" || copies("y", 6000), "http://a.test/m.js")
  f~drainEventLoop
  r = f~runSafe("String(globalThis.r)")
  call check "HS18", r["value"]~string == "2", r["value"]~string
end
/* an assignment evaluates its target once, and before the right side */
call assign "AS01", "var i=0,a=[1,2,3]; a[i++]+=10; i+':'+a", "1:11,2,3"
call assign "AS02", "var i=0,a=[1,2,3]; a[i++]++; i+':'+a", "1:2,2,3"
call assign "AS03", "var t; (t={b:5}).a=t.b; t.a", "5"
call assign "AS04", "var log=[]; function f(n){log.push(n);return {}} f('o')[(f('k'),'x')]=f('v'); log.join()", "o,k,v"
call assign "AS05", "var n=0,o={get p(){n++;return this}}; o.p.q||=7; n+':'+o.q", "1:7"
call assign "AS06", "class C{#x=1; m(){this.#x+=4; this.#x??=9; return this.#x}}; new C().m()", "5"
call assign "AS07", "var s=Symbol(),o={[s]:2}; o[s]*=3; o[s]", "6"
call assign "AS08", "var i=0,a=[0,0]; a[i++]=i; i+':'+a", "1:1,0"
call assign "AS09", "var k=0; ({get a(){return 1}})[(k++,'a')]&&=0; k", "1"
call assign "AS10", "var i=5,a=[0,0,0,0,0,0,0]; a[--i]--; i+':'+a[4]", "4:-1"
call assign "AS11", "performance.getEntriesByType('mark').length+':'+typeof performance.mark('a')", "0:undefined"
call assign "AS12", "[].push.call({length:4294967296},1)", "4294967297"
call assign "AS13", "var o={length:2,0:'a',1:'b'}; [].push.call(o,'c','d')+':'+o.length+o[3]+[].pop.call(o)+o.length", "4:4dd3"
/* what the reader of scripts did not take before v0.9-dev4 */
call assign "RD01", "var f=(x, y=')')=>x+y; f(1)", "1)"
call assign "RD02", "var a={b:{c:[7]}}; [a?.['b']?.['c']?.[0], a?.['z']?.['c'], a?.b?.c[0]].join('|')", "7||7"
call assign "RD03", "var é=3, 漢='x'; é+漢", "3x"
call assign "RD04", "1?.5:2", "0.5"
call assign "RD05", "var i=0;var s=i" || "0a"x || "++" || "0a"x || "i; s+':'+i", "0:1"
call assign "RD06", "(function(){var r=/[/\]]+x/.test('/]x'), a=8, b=2, g=2; return r+':'+a/b/g})()", "true:2"
call assign "RD07", "`a${`b${(1,2)}`}` + '\" || "0a"x || "c' /* x" || "0a"x || "y */ // z", "ab2c"
/* a built-in function cannot run away, or fill the memory */
do src over .array~of("Array.from({length:5e8})", "new Array(4e8)", "var a=[];a.length=4e9", "var a=[];a[3e8]=1", "'x'.repeat(2**30)", "[].indexOf.call({length:4294967296},1)", "[].slice.call({length:9e6})", "[...'a'.repeat(9e6)]", "var a=[1]; for(;;) a=a.concat(a)")
  g = .Rexxmas~new
  gm = .JSSecurityManager~new
  gm~setTimeLimit(1)
  gm~resetCounts
  g~setSecurityManager(gm)
  began = .DateTime~new
  r = g~runSafe(src)
  took = (.DateTime~new - began)~totalSeconds
  call check "RA01", r["status"] \== "ok" & took < 10, src r["status"] took
end
/* the time to read a script is given back, to three times the budget */
gm = .JSSecurityManager~new
gm~setTimeLimit(10)
gm~resetCounts
dummy = gm~timeDecision("a", "t", 1)
gm~giveBack(12)
gm~giveBack(100)
call check "GB01", gm~timeDecision("a", "t", 1)~identityHash == .nil~identityHash, "stopped too early"
call SysFileDelete marker
say "PASS test_hostseam (40 checks)"
exit 0

assign:
  use arg id, source, wanted
  g = .Rexxmas~new
  r = g~runSafe(source)
  if r["status"] == "ok" then got = .JSConvert~toStringJS(r["value"])
  else got = "ERROR" .JSConvert~inspect(r["error"])
  call check id, got == wanted, "got" got "wanted" wanted
  return
expect:
  use arg id, source, wanted
  r = e~runSafe(source)
  if r["status"] == "ok" then got = .JSConvert~toStringJS(r["value"])
  else got = "ERROR" .JSConvert~inspect(r["error"])
  call check id, got == wanted, "got" got "wanted" wanted
  return
check:
  use arg id, ok, detail
  if ok then return
  say id "FAIL" detail
  exit 1

::class OpenHost
::method hello
  use arg who
  return "hello" who
::method method
  return .OpenHost~method("HELLO")
::class ListedHost
::method jsHostMethods
  return "yes"
::method yes
  return 1
::method no
  return 2
::method jsHostGet
  use arg key
  if key == "shared" then return "from the host"
  return .nil
::requires "Rexxmas.cls"
