/* arrays behind a Proxy, splice, rounding, with and this, functions made from text, instanceof, the class above the typed arrays */
(function () {
var log=[];var t=[1,2];var p=new Proxy(t,{set(t,k,v,r){log.push('set '+String(k)+'='+v);return Reflect.set(t,k,v,r)},get(t,k,r){log.push('get '+String(k));return Reflect.get(t,k,r)},deleteProperty(t,k){log.push('del '+k);return delete t[k]}});
function R(n,f){log=[];var v=f();console.log(n,JSON.stringify(v),log.join(),JSON.stringify(t))}
R('push',()=>p.push(3));R('pop',()=>p.pop());R('splice',()=>p.splice(0,1,'a','b'));R('shift',()=>p.shift());R('unshift',()=>p.unshift(0));R('sort',()=>p.sort().length);R('reverse',()=>p.reverse().length);R('idx',()=>p.indexOf(0));R('map',()=>p.map(x=>x));R('join',()=>p.join());R('len',()=>{p.length=1;return 1});R('fill',()=>p.fill(9).length);R('spread',()=>[...p]);R('ent',()=>Object.entries(p));R('inc',()=>p.includes(9));R('forof',()=>{var o=[];for(var x of p)o.push(x);return o});R('push2',()=>Array.prototype.push.apply(p,[4,5]));R('concat',()=>p.concat([1]).length);R('slice',()=>p.slice(1));

})();
(function () {
var t=[1,2],p=new Proxy(t,{set(t,k,v,r){return Reflect.set(t,k,v,r)}});p[2]=3;console.log(JSON.stringify(t));p.length=1;console.log(JSON.stringify(t));p[1]=5;console.log(JSON.stringify(t),p.push(6),JSON.stringify(t));
var q=new Proxy([1],{});q.push(2);console.log(JSON.stringify(q));

})();
(function () {
var S=(a,...x)=>{var r=a.splice(...x);console.log(JSON.stringify(r),JSON.stringify(a),a.length)};S([1,2,3]);S([1,2,3],1);S([1,2,3],-1);S([1,2,3],1,1,'x','y');S([1,2,3],5,1,'x');S([1,2,3],0,-1,9);S([1,,3],0,2);S([],0,0,1);S([1,2,3],undefined);S([1,2,3],1,undefined);S([1,2,3],0,99);S([1,2,3],-9,1);S([1,2,3],'1','1');
var o={length:3,0:'a',1:'b',2:'c'};console.log(JSON.stringify([].splice.call(o,1,1)),JSON.stringify(o));console.log(JSON.stringify([].shift.call(o)),JSON.stringify(o));[].unshift.call(o,1,2);console.log(JSON.stringify(o));[].reverse.call(o);console.log(JSON.stringify(o));[].sort.call(o);console.log(JSON.stringify(o));
try{Object.freeze([1]).splice(0,1)}catch(e){console.log(e.name)}class A extends Array{};console.log(new A(1,2,3).splice(0,1) instanceof A,[].splice.length,[].splice.name);

})();
(function () {
console.log([-1.7,-1.5,-1.2,-9999.9999,-0.5,-0.4,2.5,1.4999,-10000.0000001,-2.5,0.49999999999999994].map(x=>Object.is(Math.round(x),-0)?'-0':Math.round(x)).join());
console.log(Math.round(-9.9999999999*1000)/1000,Math.floor(-0.5),Math.ceil(-0.5),Math.trunc(-1.9));

})();
(function () {
var o=[];function t(n,f){try{o.push(n+' '+f())}catch(e){o.push(n+' !'+e)}}
t('bind',function(){function A(){};var B=A.bind(null);return new A instanceof B});
t('proxy',function(){function A(){};var B=new Proxy(A,{});return new A instanceof B});
t('native',function(){return [1] instanceof Array.bind(null)});
t('static',function(){class A{static from(x){return x instanceof this?x:new this()}};return typeof A.from(1)});
t('static5',function(){var A=function(){function A(){} return A}();Object.defineProperty(A,'from',{value:function from(t){return t instanceof this?t:new this(t)}});return typeof A.from(1)});
t('symInst',function(){return 1 instanceof {[Symbol.hasInstance]:function(){return true}}});
t('u8',function(){var T=typeof Uint8Array!=='undefined'&&Object.getPrototypeOf(Uint8Array);return (function(x){return T&&x instanceof T})(new Uint8Array(2))+' '+typeof T+' '+T.name});
t('abort',function(){return typeof Object.getPrototypeOf(Int8Array)+typeof Object.getPrototypeOf(Uint8Array).prototype});
t('genF',function(){function Generator(){};function GF(){};var n=GF;return n.prototype instanceof Generator});
console.log(o.join('\n'));

})();
(function () {
var o=[];function t(n,f){try{o.push(n+' '+f())}catch(e){o.push(n+' !'+e)}}
var T=Object.getPrototypeOf(Uint8Array);
t('own',function(){return Object.getOwnPropertyNames(Uint8Array.prototype).sort()+' | '+Object.getOwnPropertyNames(Uint8Array).sort()});
t('tag',function(){return Object.prototype.toString.call(new Uint8Array(1))});
t('getter',function(){var g=Object.getOwnPropertyDescriptor(T.prototype,Symbol.toStringTag).get;return g.call(new Int16Array(1))+' '+g.call([])});
t('inst',function(){return new Uint8Array(1) instanceof T});
t('call',function(){return T()});
t('same',function(){return Int8Array.prototype.set===Uint8Array.prototype.set});
t('len',function(){return Object.getOwnPropertyDescriptor(T.prototype,'length').get.call(new Uint8Array(3))});
t('from',function(){return Uint8Array.from===Int8Array.from});
t('f2',function(){return Uint8Array.from([1,2],x=>x*2)+' '+Int16Array.of(3,4)});
t('class',function(){class B extends Uint8Array{static get [Symbol.species](){return Uint8Array} z(){return this.length}};var b=new B(3);return b.z()+' '+(b instanceof Uint8Array)+(b instanceof B)+(b.slice(1) instanceof B)});
t('buf',function(){var b=new Uint8Array([1,2,3]);Object.setPrototypeOf(b,{__proto__:Uint8Array.prototype,hi:function(){return 'hi'+this.length}});return b.hi()+b[1]+b.subarray(1).length});
t('iter',function(){return T.prototype[Symbol.iterator]===T.prototype.values});
console.log(o.join('\n'));

})();
(function () {
  function t(n, f) { try { console.log(n + ' ' + f()); } catch (e) { console.log(n + ' ! ' + e.name); } }
  var box = { n: 5, get: function () { return this === box ? this.n : 'lost'; }, more: { k: 1, up: function () { return this.k + 1; } } };
  t('with1', new Function('box', 'with (box) { return get() + "," + more.up() + "," + n; }').bind(null, box));
  t('with2', new Function('box', 'with (box) { var f = function () { return get(); }; return f(); }').bind(null, box));
  t('with3', new Function('box', 'var get = function () { return this === undefined || this === globalThis || this === box; }; with ({}) { return get(); }').bind(null, box));
  t('with4', new Function('box', 'with (box) { n = 7; } return box.n;').bind(null, box));
  var AF = Object.getPrototypeOf(async function () {}).constructor, GF = Object.getPrototypeOf(function* () {}).constructor;
  t('af', function () { var f = AF('a', 'return await a'); return f.name + ' ' + (f instanceof AF) + ' ' + Object.prototype.toString.call(f) + ' ' + (f(1) instanceof Promise); });
  t('gf', function () { var g = GF('a', 'yield a; yield a + 1'); return [...g(3)] + ' ' + Object.prototype.toString.call(g); });
  t('agf', function () { return Object.prototype.toString.call(Object.getPrototypeOf(async function* () {}).constructor('yield 1')); });
  ['a', 'x y', 'b 1', '2020-01-02', 'Jan 2 2020 10:00 GMT', 'Thu, 02 Jan 2020 10:00:00 GMT', '2020-01-02T03:04:05Z', ''].forEach(function (d) { t('date ' + d, function () { return new Date(d).getTime(); }); });
  t('concat1', function () { return JSON.stringify(new Proxy([1], {}).concat([2, 3])); });
  t('concat2', function () { return JSON.stringify([0].concat(new Proxy([1, 2], {}), 3)); });
  t('concat3', function () { var r = [].concat.call({ length: 1, 0: 'z' }, [1]); return r.length + typeof r[0] + r[1]; });
  t('neg', function () { return ['abc'.indexOf('a', -5), 'abc'.includes('a', -5), 'abc'.startsWith('a', -5), 'abc'.indexOf('c', 9), 'abc'.lastIndexOf('a', -5)].join(); });
  t('nolen', function () { var o = {}; [].push.call(o, 'q'); return JSON.stringify(o) + [].slice.call({}).length + [].map.call({ 0: 1 }, String).length; });
  t('long', function () { var a = []; for (var i = 0; i < 3000; i++) a.push(i); while (a.length > 10) a.splice(5, 1); return a.join(); });
})();
