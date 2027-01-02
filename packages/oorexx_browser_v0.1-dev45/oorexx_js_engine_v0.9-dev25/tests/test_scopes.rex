/* test_scopes.rex - the short ways of the engine give what the long ones gave: scopes made
   only where a name needs one, plain arithmetic, shared nodes and descriptors.
   Architecture: Tom Dyer. Engine: Muse. Code: Claude (Opus 5.6), 25 Dec 2026. */
bad = 0
count = 0
e = .Rexxmas~new
/* loops and blocks */
call js "a function in a let loop keeps its turn", "(function () { var f = []; for (let i = 0; i < 3; i++) { f.push(function () { return i; }); } return f.map(function (g) { return g(); }).join(); })()", "0,1,2"
call js "an arrow function too", "(function () { var f = []; for (let i = 0; i < 3; i++) f.push(() => i); return f.map(g => g()).join(); })()", "0,1,2"
call js "in a var loop they share one", "(function () { var f = []; for (var i = 0; i < 3; i++) { f.push(function () { return i; }); } return f.map(function (g) { return g(); }).join(); })()", "3,3,3"
call js "a method and a getter count", "(function () { var f = []; for (let i = 0; i < 2; i++) { f.push({ m() { return i; }, get g() { return i; } }); } return f[0].m() + '' + f[0].g + f[1].m(); })()", "001"
call js "the loop's name is gone after it", "(function () { for (let i = 0; i < 2; i++) { } return typeof i; })()", "undefined"
call js "a var loop's is not", "(function () { for (var i = 0; i < 2; i++) { } return i; })()", 2
call js "a changed let in the body counts", "(function () { var n = 0; for (let i = 0; i < 9; i++) { i += 2; n++; } return n; })()", 3
call js "let in a block hides", "(function () { let a = 1; { let a = 2; } return a; })()", 1
call js "var in a block does not", "(function () { var a = 1; { var a = 2; } return a; })()", 2
call js "a block's function is in the block, then outside", "(function () { var r = typeof f; { r += typeof f; function f() { } } return r + typeof f; })()", "undefinedfunctionfunction"
call js "a block made twice has a new name each time", "(function () { var f = []; [1, 2].forEach(function (x) { { let y = x; f.push(() => y); } }); return f[0]() + f[1](); })()", 3
call js "class in a block", "(function () { { class A { m() { return 5; } } var r = new A().m(); } return r + typeof A; })()", "5undefined"
call js "a name before its let", "(function () { try { { x; let x = 1; } return 'ran'; } catch (e) { return 'threw'; } })()", e~eval("(function () { try { { x; class q { } let x = 1; } return 'ran'; } catch (e) { return 'threw'; } })()")~string
/* what a function declares, at the first and at the second call */
call js "functions are there before their line, again and again", "(function () { function o(n) { return i(n); function i(k) { return k + 1; } } return o(1) + o(2); })()", 5
call js "each call has its own", "(function () { function o(n) { function i() { return n; } return i; } var a = o(1), b = o(2); return (a !== b) + ':' + a() + b(); })()", "true:12"
call js "var is undefined before its line, at each call", "(function () { function o() { var t = typeof v; var v = 1; return t; } return o() + o(); })()", "undefinedundefined"
call js "a parameter is not lost to a var of its name", "(function () { function o(a) { var a; return a; } return o(7) + o(8); })()", 15
call js "the last of two functions counts", "(function () { function o() { function f() { return 1; } function f() { return 2; } return f(); } return o() + o(); })()", 4
call js "names in for, try, switch", "(function () { function o() { for (var p in { z: 1 }) { var q = p; } try { var r = 1; } catch (e) { var s; } switch (1) { case 1: var t = 2; } return q + r + t + typeof s; } return o() + o(); })()", "z12undefinedz12undefined"
call js "eval sees the loop's name", "(function () { var s = ''; for (let i = 0; i < 2; i++) { s += eval('typeof i') === 'undefined' ? '-' : 'i'; } return s.length; })()", 2
/* eval by that name sees the place where it stands; by another name it does not */
call js "eval sees a parameter", "(function (a, req) { return eval('req(2)'); })(1, function (x) { return x * 2; })", 4
call js "in an arrow that names nothing", "(function () { var o = {}; ((u, e, req) => { eval('""use strict"";\nvar i=req(1);function h(){return i+req(1)}\ne.x=h()'); })(0, o, x => x * 2); return o.x; })()", 4
call js "what it made lives on", "(function () { var o = {}; ((e, req) => { eval('class K{m(){return req(5)}}\ne.K=K'); })(o, x => x * 2); return new o.K().m(); })()", 10
call js "its var and function go to the function", "(function () { eval('var v = 1; function w() { return 2; } let z = 3;'); return v + w() + typeof z; })()", "3undefined"
call js "not in strict code", "(function () { 'use strict'; eval('var v = 1;'); return typeof v; })()", "undefined"
call js "nor when its text is strict", "(function () { eval('""use strict""; var v = 1;'); return typeof v; })()", "undefined"
call js "it changes what is there", "(function () { var a = 1; eval('a = 5'); return a; })()", 5
call js "this and arguments", "(function () { return eval('this.k + arguments.length'); }).call({ k: 1 }, 7, 8)", 3
call js "in a let loop", "(function () { var s = ''; for (let i = 0; i < 3; i++) { s += eval('i'); } return s; })()", "012"
call js "another name sees the page only", "(function () { var inner = 1; return (0, eval)('typeof inner') + eval?.('typeof inner'); })()", "undefinedundefined"
call js "another function called eval", "(function () { function eval(x) { return x + '!'; } return eval('a'); })()", "a!"
call js "a function by a symbol", "(function () { var o = {}; o[Symbol.iterator] = function () { return 4; }; return o[Symbol.iterator](); })()", 4
call js "no text", "(function () { return eval(7) + typeof eval(); })()", "7undefined"
call js "bad text", "(function () { try { eval('a +'); } catch (e) { return e.name; } })()", "SyntaxError"
/* an address that cannot be read */
call js "URIError", "['%', '%E0%A4%A', '%C3%28', '%ED%A0%80', '%C0%80', '%F4%90%80%80', '%zz'].map(function (s) { try { decodeURIComponent(s); return 'read'; } catch (e) { return e.name[0] + (e instanceof URIError); } }).join()", "Utrue,Utrue,Utrue,Utrue,Utrue,Utrue,Utrue"
call js "what can be read", "decodeURIComponent('a%20b%C3%A9%E2%82%AC%F0%9F%98%80+') === 'a b\u00e9\u20ac\ud83d\ude00+'", "true"
call js "half a character", "(function () { try { encodeURIComponent('\ud800'); } catch (e) { return e.name + typeof EvalError; } })()", "URIErrorfunction"
/* a character written as two escapes, and the array functions on a text that is not all ASCII */
call js "two halves are one character", "(function () { var e = '\u{1F600}', h = '\ud83d', l = '\ude00'; return ['\ud83d\ude00' === e, `\ud83d\ude00` === e, [h, l].join('') === e, (h + 'x').replace('x', l) === e, (h + 'x').replace(/x/, l) === e, l.padStart(2, h) === e, encodeURIComponent('\ud83d\ude00')].join(); })()", "true,true,true,true,true,true,%F0%9F%98%80"
call js "array functions on a text", "[[].map.call('\u00e9x', function (c) { return c.charCodeAt(0); }).join(), [].join.call('\u00e9x', '-').length, Object.keys('\u00e9x').join(), Object.values('\u00e9x').length, Object.keys(5).length].join(';')", "233,120;3;0,1;2;0"
call js "the characters of a text, one by one", "(function () { var s = ''; for (var i in '\u00e9x') s += i; return s; })()", "01"
/* a pattern that names half of a character, and a text spread into an object */
call js "halves in a pattern", "(function () { var e = 'a\u{1F600}b\u00e9\u{1F601}', p = /[\ud800-\udbff][\udc00-\udfff]/g; return [e.replace(p, '*'), e.match(p).length, e.match(p)[0] === '\u{1F600}', e.search(/[\udc00-\udfff]/), e.replace(/[\ud800-\udfff]/g, '').length, p.exec(e).index, p.lastIndex, e.split(p).join('|'), /[\ud800-\udfff]/.test('ab\u00e9')].join(); })()", "a*bé*,2,true,2,3,1,3,a|bé|,false"
call js "what is not half stays whole", "(function () { var e = 'x\u{1F600}y'; return [e.replace(/[^\ud800-\udfff]/g, '') === '\u{1F600}', /\ud83d\ude00/.test(e), /^x\ud83d[\ude00-\ude4f]y$/.test(e), e.replace(/(\ud83d[\ude00-\ude4f])/, '<$1>') === 'x<\u{1F600}>y', e.replace(/\ud83d[\ude00-\ude4f]/, function (m, at, all) { return (m === '\u{1F600}') + at + (all === e); })].join(); })()", "true,true,true,true,x3y"
call js "a text spread into an object", "JSON.stringify({ ...'\u00e9x', ...5, ...null })", '{"0":"é","1":"x"}'
/* names */
call js "a constant stays", "(function () { const c = 1; try { c = 2; } catch (e) { return e.name + c; } })()", "TypeError1"
call js "also from a function inside", "(function () { const c = 1; try { (function () { c++; })(); } catch (e) { return e.name + c; } })()", "TypeError1"
call js "a name with = in its text is no kind", "(function () { let constant = 1; constant = 2; return constant; })()", 2
call js "with", "(function () { var o = { a: 1 }; with (o) { a = 2; var b = a; } return o.a + b; })()", 4
e~run("zz = 1; zz = 2;")
call js "a global and window", "globalThis.zz", 2
many = ""
do i = 1 to 80; many = many || "let n" || i "=" i || ";"; end
call js "many names, one constant", "(function () {" many "const k = 1; n80 = 5; try { k = 2; } catch (e) { return n80 + n79 + e.name; } })()", "84TypeError"
/* arithmetic: signs of zero, not a number, large, mixed */
call js "zero", "[1 / (0 * -1), 1 / (0 - 0), 1 / (-0 + -0), 1 / (0 + -0), 1 / (-5 % 5), 1 / (-0)].join()", "-Infinity,Infinity,-Infinity,Infinity,-Infinity,-Infinity"
call js "not a number", "[NaN === NaN, NaN != NaN, NaN < 1, 1 >= NaN, 0 / 0, 5 % 0].join()", "false,true,false,false,NaN,NaN"
call js "infinite", "[1 / 0, -1 / 0, Infinity - Infinity, Infinity > 5, 5 % Infinity].join()", "Infinity,-Infinity,NaN,true,5"
call js "remainder", "[7 % 3, -7 % 3, 7 % -3, 5.5 % 2].join()", "1,-1,1,1.5"
call js "mixed", "[1 + '2', '3' - 1, '3' * '2', true + 1, null + 1, 1 == '1', 1 === '1', 0 == ''].join()", "12,2,6,2,1,true,false,true"
call js "compared", "[2 < 10, 10 < 9, 2 <= 2, 3 > 2, 2 >= 3, 1 === 1.0, 1 !== 2].join()", "true,false,true,true,false,true,true"
call js "up and down", "(function () { var i = 5, a = i++, b = ++i, c = i--, d = --i; return [a, b, c, d, i].join(); })()", "5,7,7,5,5"
call js "up from a text, a fraction, nothing", "(function () { var s = '5', f = 1.5, u; s++; f++; u++; return [s, f, u, typeof s].join(); })()", "6,2.5,NaN,number"
call js "past the whole numbers", "(function () { var i = 9007199254740990; i++; return i; })()", 9007199254740991
/* descriptors are shared, their properties are not */
call js "one hidden does not hide the other", "(function () { var a = { x: 1, y: 2 }, b = { x: 1 }; Object.defineProperty(a, 'x', { enumerable: false }); return Object.keys(a).join() + Object.keys(b).join(); })()", "yx"
call js "one frozen does not freeze the other", "(function () { var a = Object.freeze({ x: 1 }), b = { x: 1 }; a.x = 2; b.x = 2; return a.x + '' + b.x; })()", "12"
call js "a descriptor that is read is a copy", "(function () { var a = { x: 1 }; var d = Object.getOwnPropertyDescriptor(a, 'x'); d.writable = false; a.x = 3; return a.x + '' + d.enumerable; })()", "3true"
call js "a function's name and length", "(function () { function f(a, b) { } f.name = 'g'; return f.name + f.length + Object.keys(f).length; })()", "f20"
call js "undefined is a value", "(function () { var o = { a: undefined }; return ('a' in o) + ':' + Object.keys(o).length; })()", "true:1"
call js "an array's length can be fixed", "(function () { var a = [1, 2]; Object.defineProperty(a, 'length', { writable: false }); var b = [1]; b.length = 0; return a.length + '' + b.length; })()", "20"
/* nodes are shared, what is made from them is not */
call js "two regular expressions", "(function () { function r() { return /a/g; } return r() === r(); })()", "false"
call js "names in a pattern", "(function () { var { a, b: [c, d = a] } = { a: 1, b: [2] }; return a + c + d; })()", 4
e~dispose
if bad > 0 then exit 1
say "PASS test_scopes (" || count "checks)"
exit 0
js:
  count = count + 1
  signal on syntax name threw
  got = e~eval(arg(2))~string
  if got == arg(3)~string then return
  bad = bad + 1
  say "FAIL" arg(1) "got [" || got || "] wanted [" || arg(3) || "]"
  return
  threw:
  bad = bad + 1
  say "FAIL" arg(1) condition("O")~message
  return
::requires "Rexxmas.cls"
