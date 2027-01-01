/* test_classes.rex - classes: what is inherited, fields in their order, new.target,
   private names, static blocks, and the names functions get.
   Two lines a case: the body of a function, and what it returns.
   Architecture: Tom Dyer. Engine: Muse. Code: Claude (Opus 5.6), 28 Dec 2026. */
bad = 0
lines = .resources["CASES"]
e = .Rexxmas~new
do i = 1 to lines~items by 2
  code = lines[i]
  want = lines[i + 1]
  ran = e~runSafe("var out; try { out = (function () {" code "})(); } catch (x) { out = 'THREW ' + x; }")
  if ran["status"] == "ok" then got = e~eval("String(out)")~string
  else got = "NOT RUN" ran["message"]~string
  if got == want then iterate
  bad = bad + 1
  say "FAIL" code
  say "     got <"got"> wanted <"want">"
end
e~dispose
if bad > 0 then do
  say "FAIL test_classes" bad "of" lines~items / 2
  exit 1
end
say "PASS test_classes ("lines~items / 2 "checks)"
exit 0

::requires "Rexxmas.cls"
::resource CASES
class A { f = 1 } class B extends A { } return new B().f;
1
class A { f = 1 } class B extends A { g = this.f + 1 } return new B().g;
2
class A { constructor(x){ this.x = x } } class B extends A { y = this.x * 2 } return new B(4).y;
8
class A { f = 1 } class B extends A { constructor(){ super(); this.h = this.f } } return new B().h;
1
class A { f = 1 } class B extends A { f = 2 } class C extends B { } return new C().f;
2
var o = []; class A { a = o.push('fa'); constructor(){ o.push('ca') } } class B extends A { b = o.push('fb'); constructor(){ o.push('x'); super(); o.push('cb') } } new B(); return o.join();
x,fa,ca,fb,cb
class A { constructor(){ return {z:1} } } class B extends A { k = 5 } var b = new B(); return b.z + '' + b.k;
15
class A { constructor(){ this.n = new.target.name } } class B extends A { } return new B().n + new A().n;
BA
function F(){ return new.target === undefined } return F() + '' + (new F() instanceof F);
truetrue
class A { constructor(){ if (new.target === A) throw new TypeError('abstract') } } class B extends A {} new B(); try { new A() } catch (e) { return e.message }
abstract
class L extends Array { last(){ return this[this.length-1] } } var l = new L(); l.push(3, 4); return l.last() + '' + l.length + (l instanceof L) + Array.isArray(l);
42truetrue
class L extends Array { c = 7 } var l = new L(1,2,3); return l.length + '' + l.c;
37
class E extends Error { constructor(m){ super(m); this.name = 'E'; this.code = 5 } } var e = new E('boo'); return e.message + e.code + (e instanceof E) + (e instanceof Error) + e;
boo5truetrueE: boo
class E extends TypeError { } var e = new E('m'); return e.message + (e instanceof E) + (e instanceof TypeError);
mtruetrue
class M extends Map { inc(k){ this.set(k, (this.get(k) || 0) + 1); return this } } return new M([['a', 1]]).inc('a').get('a');
2
class S extends Set { d = 1; has2(x){ return this.has(x) } } var s = new S([1]); return s.has2(1) + '' + s.d + (s instanceof S);
true1true
class P extends Promise { } var p = new P(function(){}); return (p instanceof P) + '' + (p instanceof Promise);
truetrue
class A { static s = 1; static t = this.s + 1; static u(){ return this.t } } return A.u();
2
class A { static { A.q = 5 } } return A.q;
5
class A { static { this.q = 6 } } return A.q;
6
class A { get #g(){ return 9 } r(){ return this.#g } } return new A().r();
9
class A { #v = 1; get #g(){ return this.#v } set #g(x){ this.#v = x * 2 } r(){ this.#g = 4; this.#g += 1; return this.#g } } return new A().r();
18
class A { static #b(){ return 3 } static c(){ return A.#b() + this.#b() } } return A.c();
6
class A { #p(){ return 1 } static t(o){ try { return o.#p() } catch (e) { return e.name } } } return A.t({}) + A.t(new A());
TypeError1
class A { #p = 1; get(){ return this.#p } } class B extends A { #p = 2; both(){ return this.get() * 10 + this.#p } } return new B().both();
12
class A { m(){ return 'a' } } class B extends A { m(){ return super.m() + 'b' } } class C extends B { m(){ return super.m() + 'c' } } return new C().m();
abc
class A { get v(){ return this.w } } class B extends A { constructor(){ super(); this.w = 3 } get v(){ return super.v + 1 } } return new B().v;
4
class A { static make(){ return new this() } hi(){ return this.constructor.name } } class B extends A {} return B.make().hi();
B
class A { constructor(){ this.f = () => this.g } g = 4 } class B extends A { } return new B().f();
4
class A { h = () => this.i; i = 6 } class B extends A { constructor(){ super() } } var q = new B().h; return q();
6
class B extends null { static x = 1 } return B.x;
1
class A { constructor(){} } try { A() } catch (e) { return e.name }
TypeError
class A {} class B extends A { constructor(){ } } try { new B() } catch (e) { return e.name }
ReferenceError
function P(a){ this.a = a } P.prototype.g = function(){ return this.a }; class K extends P { b = 2 } var k = new K(1); return k.g() + k.b;
3
function E(){ this.x=1 } function F(){ return Reflect.construct(E, [], F) } F.prototype.m = function(){return 5}; return new F().m();
5
function F(){ return Reflect.construct(Array, [1,2], F) } F.prototype = Object.create(Array.prototype); F.prototype.z = () => 8; var f = new F(); return f.length + '' + f.z();
28
function F(){ return Reflect.construct(Error, ['q'], F) } F.prototype = Object.create(Error.prototype); var f = new F(); return f.message + (f instanceof F);
qtrue
class A { constructor(){ this.t = new.target } } function N(){} return Reflect.construct(A, [], N).t === N;
true
try { Reflect.construct(function(){}, [], 1) } catch (e) { return e.name }
TypeError
class A { static async m(){ return 1 } async *g(){ yield 1 } 'a b'(){ return 2 } 3(){ return 4 } } return new A()['a b']() + new A()[3]();
6
var x = class Foo { static n(){ return Foo.name } }; return x.n();
Foo
var K = class { }; return K.name;
K
class A { constructor(){ this.a = 1 } } class B extends A { constructor(){ var s = () => super(); s(); this.b = this.a } } return new B().b;
1
class A { toString(){ return 'T' } } class B extends A { } return `${new B()}`;
T
class A { ['c' + 1] = 5; static ['d'] = 6 } return new A().c1 + A.d;
11
class T extends EventTarget { } var t = new T(), n = 0; t.addEventListener('x', function(){ n++ }); t.dispatchEvent(new Event('x')); return n + '' + (t instanceof T);
1true
class A { constructor(){ this.x = 1 } } class B extends A { constructor(){ super(); return { y: 2 } } } return new B().y;
2
class R extends RegExp { t2(s){ return this.test(s) } } return new R('a+').t2('caat');
true
class U extends URL { h(){ return this.hostname } } return new U('https://a.b/').h();
a.b
class D extends Uint8Array { sum(){ return this.reduce((a, b) => a + b, 0) } } return new D([1,2,3]).sum();
6
return Object.getOwnPropertyNames(class { static a(){} b(){} }).join() + Object.keys(new (class { x = 1; #y = 2 })()).join();
length,name,prototype,ax
function foo(){return 1} var o={foo(){return foo()}}; return o.foo();
1
function foo(){return 1} class A {foo(){return foo()}}; return new A().foo();
1
var K = function(){}; var J = () => 1; var o = {a: function(){}, b: () => 2, c: class {}}; var q; q = () => 1; return [K.name, J.name, o.a.name, o.b.name, o.c.name, q.name].join();
K,J,a,b,c,q
class A{#x=1; m(){ return new (class { g(o){return o.#x} })().g(this)}} return new A().m();
1
class A{#x=1; m(){ return new (class { #y = 1; g(o){return o.#x + this.#y} })().g(this)}} return new A().m();
2
var f = function me(){ return typeof me }; return f() + typeof me;
functionundefined
class A { constructor(){ this.a = [1,2].map(x => new.target.name + x) } } return new A().a.join();
A1,A2
class A { x = [1].map(() => this.k)[0]; } A.prototype.k = 'z'; return new A().x;
z
class A { hi(){ return 'h' } } class B extends A { v = super.hi() + 1 } return new B().v;
h1
class A { static hi(){ return 's' } } class B extends A { static v = super.hi() + 2; static { this.w = super.hi() } } return B.v + B.w;
s2s
class A { async f(){ return this.#g() } async #g(){ return 7 } } var r; new A().f().then(v => r = v); return typeof new A().f().then;
function
function F(){ this.a = 1 } F.call({}); var o = Object.create(F.prototype); F.apply(o, []); return o.a;
1
class A { constructor(a, ...b){ this.s = a + b.length } } class B extends A { constructor(...x){ super(...x, 9) } } return new B(1, 2).s;
3
var P = new Proxy(class { constructor(){ this.n = new.target === P } }, {}); return new P().n;
true
var P = new Proxy(class { constructor(){ this.n = 1 } }, { construct(t, a, n){ return Reflect.construct(t, a, n) } }); class Q extends P { z = 2 } var q = new Q(); return q.n + q.z + (q instanceof Q);
4
var B = class { constructor(x){ this.x = x } }; var C = B.bind(null, 5); return new C().x + (new C() instanceof B);
6
class A { get x(){ return 1 } set x(v){ this.y = v } } var a = new A(); a.x = 3; return a.x + a.y;
4
class A { static async *#g(){ } static t(){ return typeof this.#g } } return A.t();
function
class A { static of(){ return new A(1) } constructor(x){ if (!(this instanceof A)) return 0; this.x = x } } return A.of().x;
1
try { new ({ m(){} }).m() } catch (e) { return e.name }
TypeError
var o = { __proto__: { h(){ return 'p' } }, h(){ return (() => super.h())() + 'c' } }; return o.h();
pc
class A { constructor(){ return () => this } } var a = new A(); return a().constructor.name;
A
class Foo { static make(){ return new Foo() } } var G = Foo; Foo = null; return G.make().constructor.name;
Foo
class A { #a = 1; static eq(x, y){ return x.#a === y.#a } } return A.eq(new A(), new A());
true
class A { #n = 0; inc(){ return ++this.#n } dec(){ return this.#n-- } } var a = new A(); a.inc(); a.inc(); a.dec(); return a.inc();
2
var e; try { null.x } catch (x) { e = x } class E2 extends Error { constructor(m, o){ super(m, o) } } return new E2('a', { cause: 'c' }).cause;
c
class N extends HTMLElementish { } function HTMLElementish(){ return Reflect.construct(Object, [], new.target) } N.prototype.k = 3; return new N().k;
3
return (function(){ 'use strict'; return typeof this }).call(5) + (function(){ return typeof this }).call(5) + (() => typeof this)();
numberobjectobject
var a = { f(){ return [1].map(function(){ return this === undefined || this === globalThis })[0] } }; return a.f();
true
class A { static x = A.name; static y = () => A.x } return A.y();
A
function* g(){ yield this.v } return g.call({v: 4}).next().value;
4
class A { *it(){ yield* [1,2] } [Symbol.iterator](){ return this.it() } } return [...new A()].join();
1,2
class A extends (class { b(){ return 'mix' } }) { } return new A().b();
mix
const M = S => class extends S { m(){ return super.m() + 'M' } }; class X { m(){ return 'x' } } class Y extends M(M(X)) {} return new Y().m();
xMM
function f(a, b) { return a + b } return [f.length, f.name, typeof f.prototype, f.prototype.constructor === f, Object.getOwnPropertyNames(f).join(), f.hasOwnProperty('call'), f.call(null, 1, 2)].join(' ');
2 f object true length,name,prototype false 3
var g = (a) => a; return [g.length, g.name, 'prototype' in g, Object.keys(g).length, g.bind(null)(4)].join(' ');
1 g false 0 4
function F() {} F.prototype.m = function () { return 1 }; F.extra = 2; var o = new F(); return [o.m(), F.extra, o instanceof F, Object.getOwnPropertyNames(F).join()].join(' ');
1 2 true length,name,prototype,extra
'use strict'; function s() {} var d = Object.getOwnPropertyDescriptor(s, 'name'); try { s.caller; return 'no throw' } catch (e) { return [d.writable, d.enumerable, d.configurable, e.name, delete s.name, s.name].join(' ') }
false false true TypeError true 
function a(x, x2) { return arguments.length + x } function b(x = 1, y) { return x } function c(...r) { return r.length } var d = function d2(n) { return n ? d2(n - 1) + 1 : 0 }; return [a(1), a(1, 2, 3), b(), b(5), b.length, c(1, 2, 3), c.length, d(3), (function (p, p) { return p })(1, 2)].join(' ');
2 4 1 5 0 3 0 3 2
var o = { m(a) { return super.toString === Object.prototype.toString && a } }; class K { static s(a) { return a * 2 } n(a) { return a + 1 } } return [o.m(true), K.s(2), new K().n(2), typeof K.prototype.n.prototype, K.s.name].join(' ');
true 4 3 undefined s
var t = Object.prototype.toString; return [t.call(new Proxy({}, {})), t.call(new Proxy([], {})), t.call(new Proxy(function () {}, {})), typeof new Proxy({}, {})].join(' ');
[object Object] [object Array] [object Function] object
return [JSON.stringify(new Proxy({ a: 1, b: [1, 2] }, {})), JSON.stringify({ p: new Proxy({ a: 1 }, {}) }), JSON.stringify(new Proxy([1, { x: 2 }], {})), JSON.stringify(new Proxy({ a: 1 }, { get(t, k) { return k === 'a' ? 7 : t[k] } })), JSON.stringify([new Proxy(function () {}, {})])].join(' ');
{"a":1,"b":[1,2]} {"p":{"a":1}} [1,{"x":2}] {"a":7} [null]
var m = new Map(), o = {}, f = function () {}, y = Symbol('y'); m.set(1, 'a').set('1', 'b').set(1.0, 'c').set(NaN, 'n').set(-0, 'z').set(o, 'o').set(f, 'f').set(y, 'y').set(null, 'l').set(undefined, 'u').set(true, 't').set(10n, 'big'); return [m.size, m.get(1), m.get('1'), m.get(NaN), m.get(0), m.get(o), m.get({}), m.get(f), m.get(y), m.get(null), m.get(undefined), m.get(true), m.get(10n), m.get(1e0), m.has(2)].join(' ');
11 c b n z o  f y l u t big c false
var m = new Map(); for (var i = 0; i < 3000; i++) m.set(i, i * 2); for (var i = 0; i < 3000; i += 2) m.delete(i); m.set(4, 'back'); var k = [...m.keys()]; return [m.size, m.get(2999), m.get(2998), m.has(4), k[0], k[k.length - 1], m.delete(1), m.delete(1), m.size].join(' ');
1501 5998  true 1 4 true false 1500
var s = new Set(); for (var i = 0; i < 3000; i++) s.add(i % 1000); var w = new WeakMap(), ks = []; for (var i = 0; i < 2000; i++) { ks.push({}); w.set(ks[i], i); } s.delete(5); var t = 0; s.forEach(function (v) { t += v }); return [s.size, s.has(999), s.has(5), t, w.get(ks[1999]), w.has(ks[0]), w.delete(ks[0]), w.has(ks[0]), w.get({})].join(' ');
999 true false 499495 1999 true true false 
var m = new Map([[1, 'a'], [2, 'b']]); var seen = []; m.forEach(function (v, k) { seen.push(k); if (k === 1) { m.delete(2); m.set(3, 'c'); } }); m.clear(); m.set(2, 'again'); var c = structuredClone(new Map([[{ x: 1 }, 1], ['k', new Set([1, 2])]])); return [seen.join(), m.size, m.get(2), m.get(1), c.size, c.get('k').has(2), c.get('k').size].join(' ');
1,3 1 again  2 true 2
::END
