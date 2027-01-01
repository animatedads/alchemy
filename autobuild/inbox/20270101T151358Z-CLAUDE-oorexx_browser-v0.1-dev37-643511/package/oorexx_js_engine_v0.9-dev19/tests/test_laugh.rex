/* Rexxmas laugh-test suite: nasty JavaScript snippets.
   Only asserts what the engine actually implements correctly.
   Known deviation asserted as such: ooRexx decimal arithmetic
   makes 0.1 + 0.2 exactly 0.3, where JS doubles do not.
   Run from package root: REXX_PATH=src rexx tests/test_laugh.rex */
signal on syntax name testFailed
engine = .Rexxmas~new
.LaughState~setup(engine)

call section "coercion horrors"
call check "null == undefined", "true"
call check "null === undefined", "false"
call check "'' == 0", "true"
call check "'0' == false", "true"
call check "[] == false", "true"
call check "[0] == false", "true"
call check "NaN !== NaN", "true"
call check "typeof null", "object"
call check "[] + []", ""
call check "[] + {}", "[object Object]"
call check "3 + '5'", "35"
call check "3 + true", "4"
call check "3 + null", "3"
call check "isNaN(3 + undefined)", "true"
call check "'5' - - '3'", "8"
call check "true + true", "2"
call check "[] == ![]", "true"
call check "0.1 + 0.2 === 0.3", "true"
say "   (deviation: JS doubles give 0.30000000000000004; ooRexx decimal is exact here)"

call section "prototype shadowing"
call checkRun "function A() {} A.prototype.x = 1; let a = new A(); a.x", "1"
call checkRun "function A() {} A.prototype.x = 1; let a = new A(); a.x = 2; a.x", "2"
call checkRun "function A() {} A.prototype.x = 1; let a = new A(); a.x = 2; delete a.x; a.x", "1"
call checkRun "let o = {toString: function() { return 'mine'; }}; String(o)", "mine"
call checkRun "let a = [1,2]; a.push = function() { return 'hijacked'; }; a.push(3)", "hijacked"

call section "closures in loops"
call checkRun "let fns = []; for (var i = 0; i < 3; i++) fns.push(() => i); fns.map(f => f()).join(',')", "3,3,3"
call checkRun "let fns = []; for (let i = 0; i < 3; i++) fns.push(() => i); fns.map(f => f()).join(',')", "0,1,2"
call checkRun "let fns = []; for (const x of [10,20,30]) fns.push(() => x); fns.map(f => f()).join(',')", "10,20,30"

call section "this detachment (non-strict: global object)"
call checkRun "globalThis.marker = 'global'; let o = {marker: 'obj', get: function() { return this.marker; }}; let detached = o.get; detached()", "global"
call checkRun "let o = {marker: 'obj', get: function() { return this.marker; }}; o.get()", "obj"
call checkRun "let o = {n: 5, make: function() { return () => this.n; }}; let f = o.make(); f()", "5"

call section "hoisting"
call checkRun "later(); function later() { return 'called'; }", "called"
call checkRun "typeof hoistedVar; var hoistedVar = 5; hoistedVar", "5"
call checkRun "var x = x; typeof x", "undefined"

call section "short-circuit values"
call check "0 || 'x'", "x"
call check "1 && 2", "2"
call check "'' || 'fallback'", "fallback"
call check "'a' && 'b'", "b"
call checkRun "let calls = 0; function side() { calls++; return true; } false && side(); calls", "0"
call checkRun "let calls = 0; function side() { calls++; return true; } true || side(); calls", "0"

call section "more horrors"
call checkRun "let a = [3, 1, 10, 2]; a.sort().join(',')", "1,10,2,3"
call check "parseInt('08')", "8"
call check "'5' + 3 + 1", "531"
call check "1 + 3 + '5'", "45"
call check "typeof typeof 1", "string"
call checkRun "let o = {}; o.self = o; o.self.self === o", "true"
call checkRun "function counter() { let n = 0; return {inc: () => ++n, get: () => n}; } let c = counter(); c.inc(); c.inc(); c.get()", "2"
call check "[1,2,3].map(parseInt).join(',')", "1,NaN,NaN"
call checkRun "let x = 1; { let x = 2; } x", "1"
call checkRun "var y = 1; { var y = 2; } y", "2"
call section "Tom's checks 22 Dec"
call checkRun "const r1 = '5' + 3; r1", "53"
call checkRun "const r2 = 3 + '5'; r2", "35"
call checkRun "const r3 = '5' - 3; r3", "2"
call checkRun "const r4 = true + true; r4", "2"
call checkRun "const r5 = null + 5; r5", "5"
call checkRun "const r6 = undefined + 5; r6", "NaN"
call checkRun "const r7 = ([] + {}); r7", "[object Object]"
call checkRun "const r8 = (0 == false); r8", "true"
call checkRun "const r9 = (0 === false); r9", "false"
call checkRun "const r10 = (null == undefined); r10", "true"
call checkRun "const r11 = (null === undefined); r11", "false"
call check "JSON.stringify('a b')", '"a b"'
call checkRun "const reindeer = {name: 'Rudolph', fly: function () { return this.name + ' flies low'; }, FLY: function () { return this.name + ' FLIES HIGH'; }}; reindeer.fly() + ' / ' + reindeer.FLY()", "Rudolph flies low / Rudolph FLIES HIGH"
call checkRun "const varFns = []; for (var i = 0; i < 3; i++) { varFns.push(function () { return i; }); } JSON.stringify(varFns.map(f => f()))", "[3,3,3]"
call checkRun "const letFns = []; for (let j = 0; j < 3; j++) { letFns.push(function () { return j; }); } JSON.stringify(letFns.map(f => f()))", "[0,1,2]"
call checkRun "function Sleigh(name) { this.name = name; } Sleigh.prototype.speed = 100; Sleigh.prototype.describe = function () { return this.name + ' @ ' + this.speed; }; const s = new Sleigh('Mark I'); const p1 = s.describe(); s.speed = 900; const p2 = s.describe(); const p3 = Sleigh.prototype.speed; delete s.speed; const p4 = s.describe(); p1 + '|' + p2 + '|' + p3 + '|' + p4", "Mark I @ 100|Mark I @ 900|100|Mark I @ 100"
call checkRun "const santa = {ho: 'Ho Ho Ho', laugh: function () { return this ? this.ho : 'NO THIS'; }}; const attached = santa.laugh(); const detached = santa.laugh; const lost = detached(); attached + '|' + lost", "Ho Ho Ho|undefined"
call checkRun "function GiftBox(val) { this.val = val; return 42; } function SneakyBox(val) { this.val = val; return {val: 'replaced'}; } new GiftBox('train').val + '|' + new SneakyBox('coal').val", "train|replaced"
call checkRun "const trap = {toString: function () { return 'custom'; }, string: 'not ooRexx string', class: 'first class', copy: 'mine'}; trap.toString() + '|' + trap.class + '|' + ('' + trap) + '|' + trap.string + '|' + trap.copy", "custom|first class|custom|not ooRexx string|mine"
call checkRun "const h1 = hoisted(); function hoisted() { return 'yes'; } const h2 = typeof beforeVar; var beforeVar = 42; h1 + '|' + h2", "yes|undefined"
call checkRun "const elf = {name: 'Buddy', makeGetter: function () { return () => this.name; }}; const getter = elf.makeGetter(); getter()", "Buddy"
call checkRun "const bare = Object.create(null); bare.x = 10; bare.toString + '|' + bare.x", "undefined|10"
call checkRun "(NaN === NaN) + '|' + (NaN == NaN) + '|' + (typeof null) + '|' + (typeof (() => {}))", "false|false|object|function"
call checkRun "('a' && 'b') + '|' + ('' || 'fallback') + '|' + (0 || 42)", "b|fallback|42"

call section "Tom's round 2: ToPrimitive hints"
call checkRun "const dual = {valueOf: function () { return 10; }, toString: function () { return 'ten'; }}; (dual + 5) + '|' + `${dual}!`", "15|ten!"
call section "Tom's round 2: sparse arrays"
call checkRun "const holey = [1, , 3]; const hMap = holey.map(x => x + 1); holey.length + '|' + (1 in holey) + '|' + hMap.length + '|' + (1 in hMap) + '|' + hMap[0] + '|' + hMap[2]", "3|false|3|false|2|4"
call check "JSON.stringify([2, , 4])", "[2,null,4]"
call checkRun "const h = [1,,3,,5]; let seen = []; h.forEach((v, i) => seen.push(i)); seen.join(',') + '|' + h.filter(x => x > 1).join(',') + '|' + h.reduce((a, b) => a + b) + '|' + h.indexOf(undefined) + '|' + h.includes(undefined) + '|' + h.join('-') + '|' + Object.keys(h).join(',') + '|' + h.hasOwnProperty(1)", "0,2,4|3,5|9|-1|true|1--3--5|0,2,4|false"
call checkRun "const out = []; for (const v of [1,,3]) out.push(String(v)); out.join(',')", "1,undefined,3"
call checkRun "const a = [1,2,3]; const d = delete a[1]; d + '|' + (1 in a) + '|' + a.length + '|' + JSON.stringify(a)", "true|false|3|[1,null,3]"
call checkRun "const a = [3,,1,undefined,2]; a.sort(); a.length + '|' + a[0] + '|' + a[1] + '|' + a[2] + '|' + String(a[3]) + '|' + (4 in a)", "5|1|2|3|undefined|false"
call section "Tom's round 2: ASI restricted productions"
call checkRun "function asiTrap() { return" || "0a"x || "{ a: 1 }; } asiTrap()", "undefined"
call checkSyntaxError "throw" || "0a"x || "new Error('x');"
call checkSyntaxError "const f = x" || "0a"x || "=> x + 1;"
call checkRun "let a = 1; let b = 2; a" || "0a"x || "++b; a + '|' + b", "1|3"
call checkRun "let out = ''; outer: for (let i = 0; i < 3; i++) { for (let j = 0; j < 3; j++) { if (j === 1) continue outer; out += i + '' + j + ' '; } } out", "00 10 20 "
call section "Tom's round 2: signed zero and Object.is"
call checkRun "(-0 === 0) + '|' + (1 / -0) + '|' + Object.is(-0, 0) + '|' + Object.is(NaN, NaN)", "true|-Infinity|false|true"
call checkRun "Object.is(0, -0) + '|' + String(-0) + '|' + (1 / (0 * -1)) + '|' + (-0 + 0) + '|' + (1 / 0) + '|' + (-1 / 0) + '|' + (-1 / -0)", "false|0|-Infinity|0|Infinity|-Infinity|Infinity"
call checkRun "Object.is(Math.sign(-0), -0) + '|' + Object.is(Math.max(-0, 0), 0) + '|' + Object.is(Math.min(-0, 0), -0) + '|' + Object.is(parseInt('-0'), -0)", "true|true|true|true"
call check "Object.is('a', 'a') && !Object.is({}, {})", "true"
call section "Tom's round 2: comma and division vs regex"
call checkRun "let cx = 1; const cy = (cx++, cx * 10); cy", "20"
call checkRun "const d1 = 20, d2 = 2; const d3 = d1 / d2 / 2; const rx = /a\/b/.test('a/b'); d3 + '|' + rx", "5|true"
call checkRun "const m = /(\d+)-(\d+)/.exec('a 12-34 b'); m[0] + '|' + m[1] + '|' + m[2] + '|' + m.index", "12-34|12|34|2"
call checkRun "const r = /\d/g; const a = r.exec('a1b2'); const li = r.lastIndex; const b = r.exec('a1b2'); const c = r.exec('a1b2'); a[0] + '|' + li + '|' + b[0] + '|' + c + '|' + r.lastIndex", "1|2|2|null|0"
call checkRun "'<a><b>'.match(/<.*?>/)[0] + '|' + '<a><b>'.match(/<.*>/)[0] + '|' + 'a1 b22'.match(/\d+/g).join(',')", "<a>|<a><b>|1,22"
call checkRun "'2026-12-22'.replace(/(\d+)-(\d+)-(\d+)/, '$3/$2/$1') + '|' + 'a1b2'.replace(/\d/g, '#') + '|' + 'abc123'.search(/\d+/)", "22/12/2026|a#b#|3"
call checkRun "'a1b2c'.split(/(\d)/).join('|') + '|' + 'abc'.split(/(?:)/).join('|')", "a|1|b|2|c|a|b|c"
call checkRun "[/[a-c]+/.exec('zabcz')[0], /[^a-c]+/.exec('abcXYZabc')[0], /[]/.test('a'), /[^]/.test('\n')].join('|')", "abc|XYZ|false|true"
call checkRun "(/abc/i.test('ABC')) + '|' + (/^b/m.test('a\nb')) + '|' + (/a.b/s.test('a\nb')) + '|' + (/\bword\b/.test('a word here'))", "true|true|true|true"
call checkRun "new RegExp('a+b', 'i').test('AAB') + '|' + /ab/gi.flags + '|' + String(/ab/gi) + '|' + (/x/ instanceof RegExp)", "true|gi|/ab/gi|true"
call checkRun "try { new RegExp('('); 'no throw'; } catch (e) { e.name; }", "SyntaxError"
call section "Tom's round 2: delete semantics"
call checkRun "var globalVar = 1; globalBare = 2; const del1 = delete globalVar; const del2 = delete globalBare; del1 + '|' + globalVar + '|' + del2 + '|' + typeof globalBare", "false|1|true|undefined"
call checkRun "let q = 1; delete q", "false"
call checkRun "function innerFn() {} delete innerFn", "false"
call check "delete neverExistedXYZ", "true"
call checkRun "const o = {a: 1}; delete o.a + '|' + delete o.b + '|' + ('a' in o)", "true|true|false"
call checkRun "const o = {}; Object.defineProperty(o, 'x', {value: 5, configurable: false, enumerable: true}); delete o.x + '|' + o.x", "false|5"

say "PASS test_laugh:" .LaughState~count "asserts"
exit 0

testFailed:
cond = condition('O')
say "FAIL test_laugh:" cond["MESSAGE"] cond["ADDITIONAL"]
exit 1

::routine section
  use strict arg name
  say "--" name
  return

::routine check
  use strict arg source, expected
  v = .LaughState~engine~eval(source)
  call assertEq stringify(v), expected, source
  return

::routine checkRun
  use strict arg source, expected
  out = .LaughState~engine~runSafe(source)
  if out["status"] \= "ok" then do
    raise syntax 93.900 additional ("checkRun failed for: "source" -> "out["error"]~string)
  end
  call assertEq stringify(out["value"]), expected, source
  return

::routine checkSyntaxError
  use strict arg source
  out = .LaughState~engine~runSafe(source)
  call assertEq out["status"], "error", source
  return

::routine stringify
  use strict arg v
  if v~isA(.JSString) then return v~value
  if v~isA(.JSUndefined) then return "undefined"
  if v~isA(.JSNull) then return "null"
  return .JSConvert~toStringJS(v)

::routine assertEq
  use strict arg actual, expected, label
  .LaughState~bump
  if actual \== expected then do
    raise syntax 93.900 additional ("assertEq ["label"]: expected ["expected"] got ["actual"]")
  end
  return

::class LaughState public
::method setup class
  expose engine count
  use strict arg engineArg
  engine = engineArg
  count = 0
::method engine class
  expose engine
  return engine
::method count class
  expose count
  return count
::method bump class
  expose count
  count = count + 1
  return count

::requires "Rexxmas.cls"
