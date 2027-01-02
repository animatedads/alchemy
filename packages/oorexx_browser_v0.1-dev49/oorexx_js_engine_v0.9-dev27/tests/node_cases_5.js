// Architecture: Tom Dyer. Code: Claude (Opus 5.6). What Node writes for it is in node_cases_5.txt
function w(n,f){try{console.log(n,JSON.stringify(f()))}catch(e){console.log(n,'ERR',e.name,e.message)}}
class A extends Array{sum(){return this.reduce((a,b)=>a+b,0)}}
w('a1',()=>new A(1,2,3).length);w('a2',()=>new A(1,2,3).sum());w('a3',()=>A.from([1,2,3]).sum());w('a4',()=>A.of(1,2) instanceof A);w('a5',()=>new A(1,2).map(x=>x) instanceof A);w('a6',()=>new A(1,2,3).filter(x=>x>1).sum());w('a7',()=>{var a=new A;a.push(4);a[1]=5;return [a.length,a.sum(),Array.isArray(a)]});
class E2 extends Error{constructor(m){super(m);this.name='E2'}}
w('e1',()=>{var e=new E2('q');return [String(e),e instanceof E2,e instanceof Error,e.message]});
w('o1',()=>{function O(){if(!new.target)return new O;this.v=1}return O().v});
w('o2',()=>Object.create({z:1}).z);
class M extends Map{get(k){return super.get(k)||'d'}}w('m1',()=>{var m=new M([['a',1]]);return [m.get('a'),m.get('b'),m.size,m instanceof M]});
class S2 extends Set{}w('s1',()=>new S2([1,1,2]).size);class F extends Function{}w('f1',()=>typeof F);class P2 extends Promise{}w('p1',()=>P2.resolve(1) instanceof P2);
class R extends RegExp{test(s){return !super.test(s)}}w('r1',()=>new R('a').test('b'));class D extends Date{y(){return this.getTime()}}w('d1',()=>new D(5).y());class U extends Uint8Array{}w('u1',()=>new U(3).length);class St extends String{x(){return this+'!'}}w('st',()=>new St('a').x());
