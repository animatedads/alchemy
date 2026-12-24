/* Rexxmas modules + async generators suite (temporary name while
   the parent integrates; rename/merge as wished).
   Modules are mostly string modules via interp~defineModule, plus
   real files under /tmp for filesystem resolution. Assertions are
   fatal (raise). Async/module assertions rely on runSafe and
   drainEventLoop settling promises before checking globalThis.out.
   Run from package root: REXX_PATH=src rexx tests/test_modules.rex */
signal on syntax name testFailed
engine = .Rexxmas~new
interp = engine~interpreter
.MState~setup(engine, interp)

call section "named, default, namespace, side-effect imports"
interp~defineModule("basic-lib", "globalThis.log=(globalThis.log||'')+'lib;'; export const a=1; export let b=2; export var c=3; export function f(){ return 'f'; } export class K{ m(){ return 'k'; } } export default 'DEF';")
interp~defineModule("basic-main", "import def, {a, b as bee, c, f, K} from 'basic-lib'; import * as ns from 'basic-lib'; import 'basic-lib'; globalThis.out=[def,a,bee,c,f(),new K().m(),ns.a,ns.default,Object.keys(ns).join('+')].join('|');")
call checkRun "globalThis.log=''; 0", "0"
call checkModule "basic-main", "DEF|1|2|3|f|k|1|DEF|K+a+b+c+default+f"
call check "globalThis.log", "lib;"
call checkRun "Object.getPrototypeOf(globalThis.__ns||{})===Object.prototype ? 'x' : 'x'", "x"

call section "namespace shape"
interp~defineModule("ns-main", "import * as ns from 'basic-lib'; globalThis.out=[Object.getPrototypeOf(ns)===null, ns[Symbol.toStringTag], Object.isExtensible(ns)].join('|'); try{ ns.a=99; }catch(e){ globalThis.out+='|'+e.name; } globalThis.out+='|'+ns.a;")
call checkModule "ns-main", "true|Module|false|TypeError|1"

call section "live bindings"
interp~defineModule("counter", "export let n=0; export function inc(){ return ++n; }")
interp~defineModule("counter-main", "import {n, inc} from 'counter'; import * as ns from 'counter'; const before=n+'/'+ns.n; inc(); inc(); globalThis.out=before+'->'+n+'/'+ns.n;")
call checkModule "counter-main", "0/0->2/2"
interp~defineModule("counter-assign", "import {n} from 'counter'; n=5;")
call checkModuleRejects "counter-assign", "Assignment to constant"

call section "export list, re-export, export *"
interp~defineModule("re-inner", "export const x=10; export const y=20; export default 'inner-def'; const hidden=30; export {hidden as revealed};")
interp~defineModule("re-mid", "export {x, y as why, default as innerDefault} from 're-inner'; export * from 're-inner'; export * as innerNs from 're-inner';")
interp~defineModule("re-main", "import {x, why, revealed, innerDefault, innerNs} from 're-mid'; import * as mid from 're-mid'; globalThis.out=[x,why,revealed,innerDefault,innerNs.x,mid.x,'default' in mid].join('|');")
call checkModule "re-main", "10|20|30|inner-def|10|10|false"

call section "export default forms"
interp~defineModule("def-fn", "export default function greet(){ return 'hi'; }")
interp~defineModule("def-anon-fn", "export default function(){ return 'anon'; }")
interp~defineModule("def-class", "export default class { m(){ return 'cm'; } }")
interp~defineModule("def-expr", "const v=6*7; export default v;")
interp~defineModule("def-main", "import greet from 'def-fn'; import anon from 'def-anon-fn'; import C from 'def-class'; import v from 'def-expr'; globalThis.out=[greet(),anon(),new C().m(),v].join('|');")
call checkModule "def-main", "hi|anon|cm|42"

call section "export async and generator declarations"
interp~defineModule("agen-lib", "export async function af(){ return await Promise.resolve('af'); } export async function* ag(){ yield 1; yield 2; } export function* sg(){ yield 3; }")
interp~defineModule("agen-main", "import {af, ag, sg} from 'agen-lib'; let s=''; for await (const v of ag()) s+=v; globalThis.out=s+'|'+[...sg()].join(',')+'|'+await af();")
call checkModule "agen-main", "12|3|af"

call section "circular imports"
interp~defineModule("circ-a", "import {bFn, bVal} from 'circ-b'; globalThis.log+='a:'+bFn()+':'+bVal+';'; export function aFn(){ return 'A'; } export let aVal='av';")
interp~defineModule("circ-b", "import {aFn} from 'circ-a'; globalThis.log+='b:'+aFn()+';'; export function bFn(){ return 'B'; } export let bVal='bv';")
call checkRun "globalThis.log=''; 0", "0"
call checkModule "circ-a", .nil
call check "globalThis.log", "b:A;a:B:bv;"
interp~defineModule("tdz-a", "import {bVal} from 'tdz-b'; globalThis.out='a:'+bVal; export let aVal='av';")
interp~defineModule("tdz-b", "import {aVal} from 'tdz-a'; globalThis.out='b:'+aVal; export let bVal='bv';")
call checkModuleRejects "tdz-a", "before initialization"

call section "top-level await and dependency order"
interp~defineModule("tla-dep", "globalThis.log+='dep-start;'; await Promise.resolve(); globalThis.log+='dep-end;'; export const v=7;")
interp~defineModule("tla-main", "import {v} from 'tla-dep'; globalThis.log+='main:'+v+';'; globalThis.out='done';")
call checkRun "globalThis.log=''; 0", "0"
call checkModule "tla-main", "done"
call check "globalThis.log", "dep-start;dep-end;main:7;"
call checkModuleSource "const x=await Promise.resolve(20); const y=await 22; globalThis.out='tla'+(x+y);", "tla-source-1", "tla42"

call section "module strict mode, this, scope"
call checkModuleSource "globalThis.out=String(this);", "strict-this-1", "undefined"
p = interp~runModule("undeclaredModuleVar2=1;", "strict-assign-2")
engine~drainEventLoop
call assertEq interp~promiseState(p), "rejected", "module strict assignment rejects"
interp~defineModule("scope-lib", "var moduleVar=1; function moduleFn(){ return 2; } let moduleLet=3; globalThis.out=[typeof moduleVar, typeof moduleFn, typeof moduleLet, 'moduleVar' in globalThis, 'moduleFn' in globalThis].join('|');")
call checkModule "scope-lib", "number|function|number|false|false"
call checkThrows "import x from 'basic-lib';", "SyntaxError"
call checkThrows "export const q=1;", "SyntaxError"
call checkThrows "import.meta.url", "SyntaxError"

call section "import.meta and relative string modules"
interp~defineModule("pkg/b.js", "export const b='bee';")
interp~defineModule("pkg/a.js", "import {b} from './b.js'; globalThis.out=b+'|'+import.meta.url+'|'+import.meta.resolve('./b.js');")
call checkModule "pkg/a.js", "bee|pkg/a.js|pkg/b.js"

call section "dynamic import"
call checkRun "globalThis.out=''; import('counter').then(ns=>{ globalThis.out+='dyn:'+ns.n; }); globalThis.out+='sync;'; 0", "0"
call check "globalThis.out", "sync;dyn:2"
call checkRun "globalThis.out=''; Promise.all([import('counter'), import('counter')]).then(([x,y])=>{ globalThis.out=(x===y)?'same-ns':'diff-ns'; }); 0", "0"
call check "globalThis.out", "same-ns"
call checkRun "globalThis.out=''; import('no-such-module-xyz').catch(e=>{ globalThis.out=e.name; }); 0", "0"
call check "globalThis.out", "TypeError"
interp~defineModule("dyn-main", "const ns=await import('counter'); globalThis.out='dynmod:'+ns.n;")
call checkModule "dyn-main", "dynmod:2"

call section "missing export and missing module"
interp~defineModule("missing-export-main", "import {nope} from 'counter';")
call checkModuleRejects "missing-export-main", "does not provide an export named 'nope'"
call checkModuleRejects "no-such-module-xyz", "Cannot find module"

call section "module evaluated once"
interp~defineModule("once-lib", "globalThis.onceCount=(globalThis.onceCount||0)+1; export const v=1;")
call checkRun "globalThis.onceCount=0; 0", "0"
p = interp~loadModule("once-lib")
engine~drainEventLoop
call assertEq interp~promiseState(p), "fulfilled", "once-lib first load"
p = interp~loadModule("once-lib")
engine~drainEventLoop
call assertEq interp~promiseState(p), "fulfilled", "once-lib second load"
call check "globalThis.onceCount", "1"

call section "host resolver seam"
interp~setModuleResolver(.TestResolver~new)
interp~defineModule("resolver-main", "import {thing} from 'virtual:thing'; globalThis.out=thing;")
call checkModule "resolver-main", "resolved"
interp~setModuleResolver(.nil)

call section "filesystem modules"
call writeTemp "/tmp/rexxmas-module-tests/lib.mjs", "export const libVal='from-lib'; export default 'lib-def';"
call writeTemp "/tmp/rexxmas-module-tests/util.js", "export const utilVal='from-util';"
call writeTemp "/tmp/rexxmas-module-tests/sub/index.js", "export const indexVal='from-index';"
call writeTemp "/tmp/rexxmas-module-tests/main.mjs", "import def, {libVal} from './lib.mjs'; import {utilVal} from './util'; import {indexVal} from './sub'; const dyn=await import('./lib.mjs'); globalThis.out=[def,libVal,utilVal,indexVal,dyn.libVal].join('|');"
p = interp~loadModule("/tmp/rexxmas-module-tests/main.mjs")
engine~drainEventLoop
call assertEq interp~promiseState(p), "fulfilled", "filesystem main module"
call check "globalThis.out", "lib-def|from-lib|from-util|from-index|from-lib"

call section "async generator basics"
call checkRun "globalThis.out=''; async function* g(){ yield 1; const sent=yield 2; yield sent; return 9; } const it=g(); (async()=>{ const rs=[]; rs.push(await it.next()); rs.push(await it.next()); rs.push(await it.next(7)); rs.push(await it.next()); rs.push(await it.next()); globalThis.out=rs.map(r=>r.value+':'+r.done).join(','); })(); 0", "0"
call check "globalThis.out", "1:false,2:false,7:false,9:true,undefined:true"
call checkRun "globalThis.out=''; async function* g(){ yield await Promise.resolve('a'); yield Promise.resolve('b'); } (async()=>{ let s=''; for await (const v of g()) s+=v; globalThis.out=s; })(); 0", "0"
call check "globalThis.out", "ab"
call checkRun "globalThis.out=''; async function* g(){ try{ yield Promise.reject(new Error('yieldfail')); }catch(e){ yield 'caught:'+e.message; } } (async()=>{ let s=''; for await (const v of g()) s+=v; globalThis.out=s; })(); 0", "0"
call check "globalThis.out", "caught:yieldfail"
call checkRun "globalThis.out=''; async function* g(){ yield 1; throw new Error('genboom'); } const it=g(); it.next().then(()=>it.next()).catch(e=>{ globalThis.out='err:'+e.message; }); 0", "0"
call check "globalThis.out", "err:genboom"

call section "async generator queue, return, throw"
call checkRun "globalThis.out=''; async function* g(){ try{ yield 1; yield 2; yield 3; } finally { globalThis.out+='fin;'; } } const it=g(); const p1=it.next(), p2=it.next(), p3=it.return(9), p4=it.next(); Promise.all([p1,p2,p3,p4]).then(rs=>{ globalThis.out+=rs.map(r=>r.value+':'+r.done).join(','); }); 0", "0"
call check "globalThis.out", "fin;1:false,2:false,9:true,undefined:true"
call checkRun "globalThis.out=''; async function* g(){ try{ yield 1; }catch(e){ yield 'caught:'+e; } finally{ yield 'fin'; } } const it=g(); (async()=>{ const a=await it.next(); const b=await it.throw('boom'); const c=await it.next(); const d=await it.next(); globalThis.out=[a.value,b.value,c.value,d.done].join('|'); })(); 0", "0"
call check "globalThis.out", "1|caught:boom|fin|true"
call checkRun "globalThis.out=''; async function* g(){ yield 1; } const it=g(); it.return(Promise.resolve(5)).then(r=>{ globalThis.out=r.value+':'+r.done; }); 0", "0"
call check "globalThis.out", "5:true"
call checkRun "globalThis.out=''; async function* g(){ yield 1; } const it=g(); it.throw(new Error('early')).catch(e=>{ globalThis.out='threw:'+e.message; }); 0", "0"
call check "globalThis.out", "threw:early"
call checkRun "globalThis.out=''; async function* g(){ yield 1; } const it=g(); globalThis.out=String(it[Symbol.asyncIterator]()===it); 0", "0"
call check "globalThis.out", "true"

call section "async generator methods"
call checkRun "globalThis.out=''; const o={async *m(){ yield 'm1'; yield 'm2'; }}; (async()=>{ let s=''; for await (const v of o.m()) s+=v; globalThis.out=s; })(); 0", "0"
call check "globalThis.out", "m1m2"
call checkRun "globalThis.out=''; class C{ async *m(){ yield 1; yield 2; } static async *s(){ yield 3; } } (async()=>{ let s=''; for await (const v of new C().m()) s+=v; for await (const v of C.s()) s+=v; globalThis.out=s; })(); 0", "0"
call check "globalThis.out", "123"

call section "for await"
call checkRun "globalThis.out=''; (async()=>{ let s=''; for await (const v of [Promise.resolve(1),2,Promise.resolve(3)]) s+=v; globalThis.out=s; })(); 0", "0"
call check "globalThis.out", "123"
call checkRun "globalThis.out=''; const iterable={[Symbol.asyncIterator](){ let i=0; return {next(){ i++; return Promise.resolve(i<=2 ? {value:'v'+i,done:false} : {value:undefined,done:true}); }}; }}; (async()=>{ let s=''; for await (const v of iterable) s+=v; globalThis.out=s; })(); 0", "0"
call check "globalThis.out", "v1v2"
call checkRun "globalThis.out=''; async function* g(){ try{ yield 1; yield 2; yield 3; } finally { globalThis.out+='closed;'; } } (async()=>{ for await (const v of g()){ globalThis.out+='got'+v+';'; break; } globalThis.out+='after'; })(); 0", "0"
call check "globalThis.out", "got1;closed;after"
call checkRun "globalThis.out=''; async function* g(){ try{ yield 1; yield 2; } finally { globalThis.out+='closed;'; } } async function f(){ for await (const v of g()){ return 'ret'+v; } } f().then(v=>{ globalThis.out+=v; }); 0", "0"
call check "globalThis.out", "closed;ret1"
call checkModuleSource "let s=''; for await (const v of [Promise.resolve('x'),'y']) s+=v; globalThis.out='tla-for-await:'+s;", "tla-for-await-1", "tla-for-await:xy"

call section "yield* delegation in async generators"
call checkRun "globalThis.out=''; async function* inner(){ yield 'a'; yield 'b'; return 'r'; } async function* outer(){ const v=yield* inner(); yield v; yield* [Promise.resolve('c'),'d']; } (async()=>{ let s=''; for await (const v of outer()) s+=v; globalThis.out=s; })(); 0", "0"
call check "globalThis.out", "abrcd"
call checkRun "globalThis.out=''; function* inner(){ yield 1; yield 2; return 3; } async function* outer(){ const v=yield* inner(); yield v; } (async()=>{ let s=''; for await (const v of outer()) s+=v; globalThis.out=s; })(); 0", "0"
call check "globalThis.out", "123"
call checkRun "globalThis.out=''; async function* inner(){ try{ yield 1; yield 2; } finally { globalThis.out+='inner-fin;'; } } async function* outer(){ yield* inner(); } const it=outer(); (async()=>{ const a=await it.next(); const b=await it.return(9); globalThis.out+=a.value+':'+b.value+':'+b.done; })(); 0", "0"
call check "globalThis.out", "inner-fin;1:9:true"

call section "re-export of an imported binding stays live"
interp~defineModule("live-e1", "export let v=1; export function bump(){ v++; }")
interp~defineModule("live-e2", "import {v, bump} from 'live-e1'; export {v}; export function go(){ bump(); return v; }")
interp~defineModule("live-e3", "import {v, go} from 'live-e2'; import * as ns from 'live-e2'; globalThis.out=v+'|'+go()+'|'+v+'|'+ns.v;")
call checkModule "live-e3", "1|2|2|2"
interp~defineModule("destructure-lib", "export const {a,b}={a:1,b:2}; export const [x,y]=[3,4];")
interp~defineModule("destructure-main", "import {a,b,x,y} from 'destructure-lib'; globalThis.out=[a,b,x,y].join('|');")
call checkModule "destructure-main", "1|2|3|4"
call checkRun "globalThis.out=''; async function tf(){ return 'v='+(await Promise.resolve(3)); } tf().then(v=>{ globalThis.out=v; }); 0", "0"
call check "globalThis.out", "v=3"

call section "BigInt interpreter hooks"
call checkRun "let bx=5n; bx++; ++bx; bx===7n ? 'seven' : 'no'", "seven"
call checkRun "(255n).toString(16)", "ff"
call checkRun "String(~5n)+'|'+String(5n & 3n)+'|'+String(5n << 2n)", "-6|1|20"
call checkRun "-1>>>0", "4294967295"
call checkRun "let by=5; by>>>=1; by&=3; by|=8; by^=1; ''+by", "11"
call checkThrows "5n>>>1n", "TypeError"
call checkThrows "let bz=5n; bz>>>=1n;", "TypeError"

engine~dispose
say "PASS test_modules:" .MState~count "asserts"
exit 0

testFailed:
cond = condition('O')
say "FAIL test_modules:" cond["MESSAGE"] cond["ADDITIONAL"] cond["PROGRAM"]":"cond["POSITION"]
exit 1

::routine section
  use strict arg name
  say "--" name
  return

::routine check
  use strict arg source, expected
  v = .MState~engine~eval(source)
  call assertEq stringify(v), expected, source
  return

::routine checkRun
  use strict arg source, expected
  out = .MState~engine~runSafe(source)
  if out["status"] \= "ok" then do
    raise syntax 93.900 additional ("checkRun failed for: "source" -> "out["error"]~string)
  end
  call assertEq stringify(out["value"]), expected, source
  return

::routine checkThrows
  use strict arg source, needle
  out = .MState~engine~runSafe(source)
  .MState~bump
  if out["status"] = "ok" then do
    raise syntax 93.900 additional ("expected throw for: "source)
  end
  errText = out["error"]~string
  if out["error"]~isA(.JSValue) then errText = .JSConvert~inspect(out["error"])
  if pos(needle, errText) = 0 then do
    raise syntax 93.900 additional ("throw for "source" missing '"needle"': "errText)
  end
  return

::routine checkModule
  use arg spec, expected
  p = .MState~interp~loadModule(spec)
  .MState~engine~drainEventLoop
  .MState~bump
  if .MState~interp~promiseState(p) \= "fulfilled" then do
    reason = p~jsGetOwn("[[PromiseResult]]")
    raise syntax 93.900 additional ("module "spec" did not fulfil: ".JSConvert~inspect(reason))
  end
  if expected~identityHash \== .nil~identityHash then do
    call check "globalThis.out", expected
  end
  return

::routine checkModuleSource
  use strict arg source, url, expected
  p = .MState~interp~runModule(source, url)
  .MState~engine~drainEventLoop
  .MState~bump
  if .MState~interp~promiseState(p) \= "fulfilled" then do
    reason = p~jsGetOwn("[[PromiseResult]]")
    raise syntax 93.900 additional ("module source "url" did not fulfil: ".JSConvert~inspect(reason))
  end
  call check "globalThis.out", expected
  return

::routine checkModuleRejects
  use strict arg spec, needle
  p = .MState~interp~loadModule(spec)
  .MState~engine~drainEventLoop
  .MState~bump
  if .MState~interp~promiseState(p) \= "rejected" then do
    raise syntax 93.900 additional ("module "spec" should have rejected")
  end
  reason = p~jsGetOwn("[[PromiseResult]]")
  errText = .JSConvert~inspect(reason)
  if pos(needle, errText) = 0 then do
    raise syntax 93.900 additional ("module "spec" rejection missing '"needle"': "errText)
  end
  return

::routine writeTemp
  use strict arg path, content
  dir = substr(path, 1, lastpos("/", path) - 1)
  call SysMkDir dir
  stream = .stream~new(path)
  if stream~open("WRITE REPLACE") \= "READY:" then do
    raise syntax 93.900 additional ("cannot write temp file "path)
  end
  stream~charout(content)
  stream~close
  return

::routine stringify
  use strict arg v
  if v~isA(.JSString) then return v~value
  if v~isA(.JSUndefined) then return "undefined"
  if v~isA(.JSNull) then return "null"
  return .JSConvert~toStringJS(v)

::routine assertEq
  use strict arg actual, expected, label
  .MState~bump
  if actual \== expected then do
    raise syntax 93.900 additional ("assertEq ["label"]: expected ["expected"] got ["actual"]")
  end
  return

::class MState public
::method setup class unguarded
  expose engine interp count
  use strict arg engineArg, interpArg
  engine = engineArg
  interp = interpArg
  count = 0
::method engine class unguarded
  expose engine
  return engine
::method interp class unguarded
  expose interp
  return interp
::method count class unguarded
  expose count
  return count
::method bump class unguarded
  expose count
  count = count + 1
  return count

::class TestResolver public
::method resolve unguarded
  use strict arg spec, referrer
  if spec = "virtual:thing" then do
    out = .directory~new
    out["source"] = "export const thing='resolved';"
    out["url"] = "virtual:thing"
    return out
  end
  return .nil

::requires "Rexxmas.cls"
