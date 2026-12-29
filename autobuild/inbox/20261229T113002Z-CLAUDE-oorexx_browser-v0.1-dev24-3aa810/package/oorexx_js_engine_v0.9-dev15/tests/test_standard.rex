/* What libraries of real pages stumbled over, 24 December 2026.
   Architecture: Tom Dyer. Test: Claude (Opus 5.6). One line a check:
   the expression, then after => what a JavaScript engine answers. */
e = .Rexxmas~new
count = 0
do line over .resources~cases
  if line~strip == "" | left(line~strip, 2) == "//" then iterate
  at = line~lastPos(" => ")
  code = line~left(at - 1)
  want = line~substr(at + 4)
  r = e~runSafe(code)
  if r["status"] == "ok" then got = .JSConvert~toStringJS(r["value"])
  else if r["error"]~isA(.JSObject) then got = r["error"]~jsGet("name")~string
  else got = r["error"]~string
  count += 1
  if got \== want then do
    say "FAIL test_standard:" code "expected" want "got" got
    exit 1
  end
end
i = e~interpreter
i~setStandIns(.array~of("trackIt"), .JSString~new("S"))
r = e~runSafe("(function () { function trackIt() { return 1; } return trackIt + '' + typeof trackIt; })()")
if .JSConvert~toStringJS(r["value"]) \== "Sstring" | i~standInUses["trackIt"] = 0 then do
  say "FAIL test_standard: a stand-in"
  exit 1
end
count += 1
say "PASS test_standard:" count "checks"
exit 0

::resource cases
// a function is made once for each time its scope is entered
var e1 = fx; function fx() {} fx.q = 1; (e1 === fx) + ' ' + e1.q => true 1
(function () { x.fn = f; f.prototype = { a: 1 }; function f() {} return new x.fn().a; function x() {} })() => 1
(function () { var r = typeof g; { function g() {} } return r + ' ' + typeof g; })() => undefined function
(function () { 'use strict'; { function g() {} } return typeof g; })() => undefined
var fs = []; for (let i = 0; i < 3; i++) { function hh() { return i; } fs.push(hh); } fs.map(f => f()).join() => 0,1,2
// "#x" is an ordinary name for a property; a.#x is not
var a = {}; a['#x'] = 1; a['#x']++; a['#f'] = function () { return this['#x']; }; a['#x'] + ' ' + a['#f']() + ' ' + delete a['#x'] => 2 2 true
class P { #v = 1; #m() { return this.#v; } static #s = 5; g() { this.#v++; this.#v += 2; return this.#m() + P.#s; } } new P().g() + ' ' + JSON.stringify(new P()) => 9 {}
class Q { #v = 1; static h(o) { return #v in o; } } Q.h(new Q()) + ' ' + Q.h({}) => true false
// a regular expression or a division
var n = 0; for (var i = 0; i < 2; i++) /a(b)/.test('xab') && n++; n => 2
if (1) {} /b/.test('b') => true
var z = { if: function (q) { return q * 8; } }; z.if(2) / 4 / 2 => 2
`${/[}]/.test('}') ? 'y' : 'n'}` => y
// the word in
var o = { k: 1 }, s = ''; for (var i = ('k' in o) ? 0 : 5; i < 2; i++) s += i; s => 01
var k; for (k in { p: 1 }) ; k => p
// tagged templates
function tg(t) { return t.join('|') + '/' + t.raw.join('|') + '/' + [].slice.call(arguments, 1); } tg`a${1}\\${2}` => a|\|/a|\\|/1,2
String.raw`x\n${1}y` => x\n1y
// with, eval, new Function
var w = { m: 2 }; with (w) { m = 3; } w.m => 3
eval('var ev = 3; ev * 2') + ' ' + eval('({ a: 1 })').a => 6 1
eval('1 +') => SyntaxError
new Function('a', 'b', 'return a + b')(2, 3) => 5
// the global object and the names of the program
var gv = 1; globalThis.gv = 2; gv => 2
gw = 5; globalThis.gw + ' ' + delete globalThis.gw + ' ' + typeof gw => 5 true undefined
// __proto__
var f = function () {}; f.__proto__ = { peek: 1 }; f.peek => 1
var o = {}; o.__proto__ = null; typeof o.toString => undefined
({ __proto__: [] }) instanceof Array => true
// standard functions
(12345.678).toPrecision(4) + ' ' + (0.00001234).toPrecision(2) + ' ' + (123456).toExponential(2) + ' ' + (99.99).toPrecision(3) => 1.235e+4 0.000012 1.23e+5 100
encodeURI('http://a.b/c d?e=f&g#h') + ' ' + decodeURI('%3Fa%20b') + ' ' + unescape('%41%u0042') => http://a.b/c%20d?e=f&g#h %3Fa b AB
Math.imul(0xffffffff, 5) + ' ' + Math.clz32(1) + ' ' + Math.log1p(0) + ' ' + Math.cosh(0) => -5 31 0 1
[1, 2, 3].reduceRight(function (a, b) { return a + b; }, '') => 321
[].reduceRight(function () {}) => TypeError
'abcdef'.substr(-3, 2) + ' ' + 'abc'.slice(NaN, 2) + ' ' + 'abcd'.slice(1, Infinity) => de ab bcd
new WeakRef(fx).deref() === fx => true
String([].push).indexOf('[native code]') > 0 => true
// text: the quick way for ASCII and the thorough one for the rest agree
'AbC'.toLowerCase() + 'abÉ'.toUpperCase() + 'É'.toLowerCase() => abcABÉé
'abc'.padStart(5, '-') + ' ' + 'abc'.at(-1) + ' ' + 'abc'.codePointAt(1) + ' ' + 'abc'.codePointAt(9) => --abc c 98 undefined
String.prototype.toLowerCase.call(12) + ' ' + String.prototype.slice.call(12345, 1, 3) => 12 23
'abc'.normalize('NFX') => RangeError
// Unicode categories
/^\p{P}+$/u.test('!«') + ' ' + /\p{P}/u.test('a') + ' ' + /\p{Sc}/u.test('€') + ' ' + /^\p{Symbol}$/u.test('+') => true false true true
// a proxy of a function is one
typeof new Proxy(function () {}, {}) + ' ' + typeof new Proxy({}, {}) => function object
// arguments only where they are named
(function () { return (() => arguments.length)(); })(1, 2) + ' ' + (function () { return `${arguments[0]}`; })(7) => 2 7
// using
var log = ''; { using r = { [Symbol.dispose]() { log += 'd'; } }; log += 'b'; } log => bd
::END
::requires "Rexxmas.cls"
