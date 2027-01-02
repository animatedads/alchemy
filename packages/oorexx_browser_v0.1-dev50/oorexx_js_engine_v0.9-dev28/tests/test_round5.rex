/* Rexxmas Round 5 suite: Promise/microtasks/async-await, event loop
   timers (virtual clock, deterministic), destructuring, generators,
   super.method(), private fields, strict mode, logical assignment.
   Map/Set/WeakMap/WeakSet/Date have their own suite
   (test_collections.rex). Async assertions rely on runSafe draining
   the event loop before returning.
   Run from package root: REXX_PATH=src rexx tests/test_round5.rex */
signal on syntax name testFailed
engine = .Rexxmas~new
.R5State~setup(engine)

call section "Promise"
call checkRun "globalThis.out=''; Promise.resolve(41).then(v=>{globalThis.out='p'+(v+1);}); globalThis.out", ""
call check "globalThis.out", "p42"
call checkRun "globalThis.out=''; new Promise((res,rej)=>res(3)).then(v=>v*2).then(v=>{globalThis.out=''+v;}); 0", "0"
call check "globalThis.out", "6"
call checkRun "globalThis.out=''; Promise.reject(new Error('no')).catch(e=>{globalThis.out=e.message;}); 0", "0"
call check "globalThis.out", "no"
call checkRun "globalThis.out=''; new Promise(()=>{throw new Error('exec');}).catch(e=>{globalThis.out=e.message;}); 0", "0"
call check "globalThis.out", "exec"
call checkRun "globalThis.out=''; Promise.resolve(1).then(()=>{throw new Error('chain');}).catch(e=>{globalThis.out=e.message;}); 0", "0"
call check "globalThis.out", "chain"
call checkRun "globalThis.out=''; Promise.resolve({then(res){res(7);}}).then(v=>{globalThis.out='t'+v;}); 0", "0"
call check "globalThis.out", "t7"
call checkRun "globalThis.out=''; Promise.resolve(5).finally(()=>{globalThis.out+='f';}).then(v=>{globalThis.out+='v'+v;}); 0", "0"
call check "globalThis.out", "fv5"
call checkRun "globalThis.out=''; Promise.reject('bad').finally(()=>{globalThis.out+='f';}).catch(e=>{globalThis.out+='c'+e;}); 0", "0"
call check "globalThis.out", "fcbad"
call checkRun "globalThis.out=''; Promise.all([Promise.resolve(1),2,Promise.resolve(3)]).then(v=>{globalThis.out=v.join(',');}); 0", "0"
call check "globalThis.out", "1,2,3"
call checkRun "globalThis.out=''; Promise.all([]).then(v=>{globalThis.out='empty'+v.length;}); 0", "0"
call check "globalThis.out", "empty0"
call checkRun "globalThis.out=''; Promise.all([Promise.reject('x')]).catch(e=>{globalThis.out='rej'+e;}); 0", "0"
call check "globalThis.out", "rejx"
call checkRun "globalThis.out=''; Promise.race([Promise.resolve('fast'),new Promise(()=>{})]).then(v=>{globalThis.out=v;}); 0", "0"
call check "globalThis.out", "fast"
call checkRun "globalThis.out=''; Promise.allSettled([Promise.resolve(1),Promise.reject('x')]).then(v=>{globalThis.out=v[0].status+':'+v[0].value+'|'+v[1].status+':'+v[1].reason;}); 0", "0"
call check "globalThis.out", "fulfilled:1|rejected:x"
call checkRun "globalThis.out=''; Promise.any([Promise.reject(1),Promise.resolve(2)]).then(v=>{globalThis.out='any'+v;}); 0", "0"
call check "globalThis.out", "any2"
call checkRun "globalThis.out=''; Promise.any([Promise.reject('a'),Promise.reject('b')]).catch(e=>{globalThis.out=e.name+':'+e.errors.join(',');}); 0", "0"
call check "globalThis.out", "AggregateError:a,b"
call checkRun "globalThis.out=''; const p=Promise.resolve(9); Promise.resolve(p)===p ? globalThis.out='same' : globalThis.out='diff'; 0", "0"
call check "globalThis.out", "same"
call checkThrows "Promise.resolve(1).then.call({})", "TypeError"
call checkThrows "Promise()", "TypeError"

call section "microtask order"
call checkRun "globalThis.out=''; queueMicrotask(()=>{globalThis.out+='q';}); Promise.resolve().then(()=>{globalThis.out+='p';}); globalThis.out+='s'; 0", "0"
call check "globalThis.out", "sqp"

call section "async/await"
call checkRun "globalThis.out=''; async function f(){ const a=await Promise.resolve(20); const b=await 22; return a+b; } f().then(v=>{globalThis.out+='a'+v;}); globalThis.out+='sync'; 0", "0"
call check "globalThis.out", "synca42"
call checkRun "globalThis.out=''; async function g(){ try{ await Promise.reject(new Error('no')); }catch(e){ return 'caught '+e.message; } } g().then(v=>{globalThis.out=v;}); 0", "0"
call check "globalThis.out", "caught no"
call checkRun "globalThis.out=''; async function h(){ throw new Error('async boom'); } h().catch(e=>{globalThis.out=e.message;}); 0", "0"
call check "globalThis.out", "async boom"
call checkRun "globalThis.out=''; async function inner(){ return 5; } async function outer(){ return (await inner())*2; } outer().then(v=>{globalThis.out=''+v;}); 0", "0"
call check "globalThis.out", "10"
call checkRun "globalThis.out=''; const af=async()=>{ let s=0; for(const n of [1,2,3]){ s+=await Promise.resolve(n); } return s; }; af().then(v=>{globalThis.out=''+v;}); 0", "0"
call check "globalThis.out", "6"
call checkRun "globalThis.out=''; async function par(){ const [a,b]=await Promise.all([Promise.resolve(3),Promise.resolve(4)]); return a*b; } par().then(v=>{globalThis.out=''+v;}); 0", "0"
call check "globalThis.out", "12"

call section "timers (virtual clock)"
call checkRun "globalThis.out=''; setTimeout(()=>{globalThis.out+='t30';},30); setTimeout(()=>{globalThis.out+='t10';},10); Promise.resolve().then(()=>{globalThis.out+='m';}); 0", "0"
call check "globalThis.out", "mt10t30"
call checkRun "globalThis.out=''; let n=0; const id=setInterval(()=>{n++; if(n===3){clearInterval(id); globalThis.out='i'+n;}},5); 0", "0"
call check "globalThis.out", "i3"
call checkRun "globalThis.out='alive'; const dead=setTimeout(()=>{globalThis.out='SHOULD NOT';},1); clearTimeout(dead); 0", "0"
call check "globalThis.out", "alive"
call checkRun "globalThis.out=''; setTimeout((a,b)=>{globalThis.out=a+b;},1,'x','y'); 0", "0"
call check "globalThis.out", "xy"
call checkRun "globalThis.out=''; setTimeout(()=>{globalThis.out+='T'; Promise.resolve().then(()=>{globalThis.out+='m';});},0); setTimeout(()=>{globalThis.out+='U';},0); 0", "0"
call check "globalThis.out", "TmU"

call section "manual clock advance"
engine~setLoopMode("manual")
call checkRun "globalThis.out=''; setTimeout(()=>{globalThis.out+='A';},10); setTimeout(()=>{globalThis.out+='B';},20); 0", "0"
call check "globalThis.out", ""
engine~advanceTime(10)
call check "globalThis.out", "A"
engine~advanceTime(10)
call check "globalThis.out", "AB"
engine~setLoopMode("virtual")

call section "destructuring"
call checkRun "const [a,b=5,...r]=[1,2,3,4]; a+'|'+b+'|'+r.join(',')", "1|2|3,4"
call checkRun "const [a,b=5]=[1]; a+'|'+b", "1|5"
call checkRun "const {x,y:z=9}={x:2}; x+'|'+z", "2|9"
call checkRun "let p=1,q=2; [p,q]=[q,p]; p+'|'+q", "2|1"
call checkRun "const {a:{b},c:[d]}={a:{b:3},c:[4]}; b+'|'+d", "3|4"
call checkRun "const key='k'; const {[key]:v}={k:8}; v", "8"
call checkRun "const {a,...rest}={a:1,b:2,c:3}; a+'|'+Object.keys(rest).join(',')", "1|b,c"
call checkRun "function f({a,b=2},[c,...rest]){ return a+b+c+rest.length; } f({a:1},[10,20,30])", "15"
call checkRun "function g(...args){ return args.length; } g(1,2,3)", "3"
call checkRun "const [[a],[b]]=[[1],[2]]; a+b", "3"
call checkRun "let s=''; for(const [k,v] of [['a',1],['b',2]]){ s+=k+v; } s", "a1b2"
call checkRun "let s=''; try{ throw {code:7}; }catch({code}){ s='c'+code; } s", "c7"
call checkRun "const o={}; [o.x,o.y]=[3,4]; o.x+o.y", "7"
call checkThrows "const {a}=null;", "TypeError"
call checkRun "const [a,,c]=[1,2,3]; a+'|'+c", "1|3"

call section "generators"
call checkRun "function* g(){ yield 1; const x=yield 2; yield x; return 9; } const it=g(); it.next().value+'|'+it.next().value+'|'+it.next(7).value+'|'+it.next().value+'|'+it.next().done", "1|2|7|9|true"
call checkRun "function* g(){ yield 1; yield 2; } [...g()].join(',')", "1,2"
call checkRun "function* g(){ yield 1; yield 2; } let s=0; for(const v of g()) s+=v; s", "3"
call checkRun "function* inner(){ yield 1; yield 2; return 3; } function* outer(){ const r=yield* inner(); yield r; } [...outer()].join(',')", "1,2,3"
call checkRun "function* g(){ yield* [4,5]; } [...g()].join(',')", "4,5"
call checkRun "function* g(){ try{ yield 1; }catch(e){ yield 'caught:'+e; } finally{ yield 'fin'; } } const it=g(); it.next().value+'|'+it.throw('boom').value+'|'+it.next().value+'|'+it.next().done", "1|caught:boom|fin|true"
call checkRun "function* g(){ try{ yield 1; yield 2; }finally{ globalThis.out='cleaned'; } } globalThis.out=''; const it=g(); it.next(); const r=it.return(99); r.value+'|'+r.done+'|'+globalThis.out", "99|true|cleaned"
call checkRun "function* g(){ yield 1; } const it=g(); const r=it.return(5); r.value+'|'+r.done+'|'+it.next().done", "5|true|true"
call checkRun "const o={*m(){ yield 'm1'; yield 'm2'; }}; [...o.m()].join(',')", "m1,m2"
call checkRun "class C{ *m(){ yield 1; yield 2; } } [...new C().m()].join(',')", "1,2"

call section "super and private fields"
call checkRun "class A{ greet(){ return 'A'; } } class B extends A{ greet(){ return super.greet()+'B'; } } new B().greet()", "AB"
call checkRun "const proto={hi(){ return 'proto'; }}; const o={__proto__:proto, hi(){ return super.hi()+'!'; }}; o.hi()", "proto!"
call checkRun "class Vault{ #secret=42; #double(){ return this.#secret*2; } reveal(){ return this.#double(); } } new Vault().reveal()", "84"
call checkRun "class C{ #x=1; getX(){ return this.#x; } setX(v){ this.#x=v; } } const c=new C(); c.setX(9); c.getX()+'|'+('#x' in c)", "9|false"
call checkRun "class C{ static #s=3; static getS(){ return C.#s; } } C.getS()", "3"
call checkRun "class C{ x=5; static y=6; } new C().x+'|'+C.y", "5|6"
call checkThrows "class C{ #x=1; static peek(o){ return o.#x; } } C.peek({});", "TypeError"

call section "strict mode"
call checkRun "'use strict'; const santa={ho:'Ho',laugh(){ return this===undefined ? 'NO THIS' : this.ho; }}; const detached=santa.laugh; santa.laugh()+'|'+detached()", "Ho|NO THIS"
call checkRun "const santa={ho:'Ho',laugh(){ return this===undefined ? 'NO THIS' : (this.ho||'global'); }}; const detached=santa.laugh; detached()", "global"
call checkThrows "'use strict'; undeclaredStrictVar = 1;", "ReferenceError"
call checkRun "undeclaredSloppyVar = 12; undeclaredSloppyVar", "12"
call checkThrows "'use strict'; let delVar=1; delete delVar;", "SyntaxError"
call checkThrows "'use strict'; const oct = 0123;", "SyntaxError"
call checkRun "const oct = 0123; oct", "83"
call checkRun "function f(){ 'use strict'; return this; } f()", "undefined"
call checkRun "class C{ m(){ return this; } } const m=new C().m; m()", "undefined"
call checkThrows "function f(){ 'use strict'; return f.caller; } f();", "TypeError"
call checkRun "'use strict'; const o=Object.freeze({a:1}); let r='ok'; try{ o.a=2; }catch(e){ r=e.name; } r+'|'+o.a", "TypeError|1"

call section "logical assignment"
call checkRun "let x=null; x??=5; let y=0; y||=9; let z=1; z&&=2; let w=1; w&&=0; x+'|'+y+'|'+z+'|'+w", "5|9|2|0"

call section "unhandled rejection reporting"
out = engine~runSafe("Promise.reject(new Error('orphan'));")
call assertEq out["status"], "ok", "orphan script itself ok"
call assertEq out["unhandledRejections"]~items, 1, "one unhandled rejection reported"
out = engine~runSafe("Promise.reject(new Error('handled')).catch(()=>{});")
call assertEq out["unhandledRejections"]~items, 1, "handled rejection not added"

engine~dispose
say "PASS test_round5:" .R5State~count "asserts"
exit 0

testFailed:
cond = condition('O')
say "FAIL test_round5:" cond["MESSAGE"] cond["ADDITIONAL"]
exit 1

::routine section
  use strict arg name
  say "--" name
  return

::routine check
  use strict arg source, expected
  v = .R5State~engine~eval(source)
  call assertEq stringify(v), expected, source
  return

::routine checkRun
  use strict arg source, expected
  out = .R5State~engine~runSafe(source)
  if out["status"] \= "ok" then do
    raise syntax 93.900 additional ("checkRun failed for: "source" -> "out["error"]~string)
  end
  call assertEq stringify(out["value"]), expected, source
  return

::routine checkThrows
  use strict arg source, needle
  out = .R5State~engine~runSafe(source)
  .R5State~bump
  if out["status"] = "ok" then do
    raise syntax 93.900 additional ("expected throw for: "source)
  end
  errText = out["error"]~string
  if out["error"]~isA(.JSValue) then errText = .JSConvert~inspect(out["error"])
  if pos(needle, errText) = 0 then do
    raise syntax 93.900 additional ("throw for "source" missing '"needle"': "errText)
  end
  return

::routine stringify
  use strict arg v
  if v~isA(.JSString) then return v~value
  if v~isA(.JSUndefined) then return "undefined"
  if v~isA(.JSNull) then return "null"
  return .JSConvert~toStringJS(v)

::routine assertEq
  use strict arg actual, expected, label
  .R5State~bump
  if actual~identityHash == .nil~identityHash then do
    if expected~identityHash == .nil~identityHash then return
    raise syntax 93.900 additional ("assertEq ["label"]: expected ["expected"] got [.nil]")
  end
  if actual \== expected then do
    raise syntax 93.900 additional ("assertEq ["label"]: expected ["expected"] got ["actual"]")
  end
  return

::class R5State public
::method setup class unguarded
  expose engine count
  use strict arg engineArg
  engine = engineArg
  count = 0
::method engine class unguarded
  expose engine
  return engine
::method count class unguarded
  expose count
  return count
::method bump class unguarded
  expose count
  count = count + 1
  return count

::requires "Rexxmas.cls"
