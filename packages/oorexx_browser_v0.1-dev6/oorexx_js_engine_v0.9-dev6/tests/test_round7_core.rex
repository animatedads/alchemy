/* Rexxmas Round 7 core: using/await using, SuppressedError,
   import attributes + JSON modules. Fatal asserts. */
signal on syntax name testFailed
engine = .Rexxmas~new
.R7State~setup(engine)

call section "using declarations"
call checkRun "let log=[]; { using a={[Symbol.dispose](){log.push('a')}}, b={[Symbol.dispose](){log.push('b')}}; log.push('body'); } log.join(',')", "body,b,a"
call checkRun "let log=[]; function f(){ using r={[Symbol.dispose](){log.push('r')}}; return 42; } f() + ':' + log.join(',')", "42:r"
call checkRun "let log=[]; for (let i=0;i<2;i++){ using r={[Symbol.dispose](){log.push('loop'+i)}}; } log.join(',')", "loop0,loop1"
call checkRun "let log=[]; { using a=null, b=undefined; log.push('ok'); } log.join(',')", "ok"
call checkRun "let log=[]; try { using x={[Symbol.dispose](){log.push('d')}}; throw new Error('x'); } catch(e) { log.push('caught'); } log.join(',')", "d,caught"
call checkRun "let log=[]; outer: for (let i=0;i<3;i++){ using r={[Symbol.dispose](){log.push('d'+i)}}; if (i===1) break outer; } log.join(',')", "d0,d1"
call checkThrows "{ using x = 42; }", "TypeError"
call checkThrows "{ using x = {}; }", "TypeError"
call checkRun "typeof Symbol.dispose + '/' + typeof Symbol.asyncDispose", "symbol/symbol"

call section "SuppressedError"
call checkRun "try { using x={[Symbol.dispose](){throw new Error('dispose fail')}}; throw new Error('body fail'); } catch(e) { e.name + ':' + e.error.message + ':' + e.suppressed.message }", "SuppressedError:dispose fail:body fail"
call checkRun "let e = new SuppressedError('a','b','msg'); e.name + ':' + e.error + ':' + e.suppressed + ':' + e.message + ':' + (e instanceof Error)", "SuppressedError:a:b:msg:true"
call checkRun "let e = new AggregateError([1,2],'agg'); e.name + ':' + e.errors.length + ':' + e.message", "AggregateError:2:agg"
call checkRun "try { using x={[Symbol.dispose](){throw new Error('only dispose')}}; } catch(e) { e.name + ':' + e.message }", "Error:only dispose"

call section "await using"
call checkRun "var __log = []; async function g(){ await using r={async [Symbol.asyncDispose](){__log.push('async disposed')}}; __log.push('g body'); } g().then(()=>__log.push('done')); 'started'", "started"
engine~drainEventLoop
call checkRun "__log.join(',')", "g body,async disposed,done"
call checkRun "var __log2 = []; async function h(){ await using r={[Symbol.dispose](){__log2.push('sync fallback')}}; } h(); 'ok'", "ok"
engine~drainEventLoop
call checkRun "__log2.join(',')", "sync fallback"

call section "JSON modules"
engine~defineModule("data.json", '{"name":"rexxmas","nested":{"x":7},"list":[1,2]}')
call checkRun "var __json = 'pending'; import('data.json', {with:{type:'json'}}).then(m => { __json = m.default.name + ':' + m.default.nested.x + ':' + Object.isFrozen(m.default) + ':' + Object.isFrozen(m.default.nested) + ':' + Object.isFrozen(m.default.list); }); 'started'", "started"
engine~drainEventLoop
call checkRun "__json", "rexxmas:7:true:true:true"
engine2 = .Rexxmas~new
engine2~defineModule("cfg.json", '{"a":1}')
p = engine2~runModule("import cfg from 'cfg.json' with { type: 'json' }; globalThis.__cfg = cfg.a;", "main.mjs")
engine2~drainEventLoop
out = engine2~runSafe("globalThis.__cfg")
call assertEq .JSConvert~toStringJS(out["value"]), "1", "static json import"
engine3 = .Rexxmas~new
engine3~defineModule("cfg.json", '{"a":2}')
p = engine3~runModule("import cfg from 'cfg.json' assert { type: 'json' }; globalThis.__cfg = cfg.a;", "main.mjs")
engine3~drainEventLoop
out = engine3~runSafe("globalThis.__cfg")
call assertEq .JSConvert~toStringJS(out["value"]), "2", "legacy assert json import"
engine4 = .Rexxmas~new
engine4~defineModule("x.txt", "hello")
p = engine4~runModule("import x from 'x.txt' with { type: 'text' };", "main.mjs")
engine4~drainEventLoop
call checkRun "var __bad = 'pending'; import('x.txt', {with:{type:'text'}}).then(()=>__bad='resolved', e=>__bad=e.name); 'started'", "started"
engine~drainEventLoop
call checkRun "__bad", "TypeError"

say "PASS test_round7_core:" .R7State~count "asserts"
exit 0

testFailed:
cond = condition('O')
say "FAIL test_round7_core:" cond["MESSAGE"] cond["PROGRAM"] cond["SIGL"]
if cond["ADDITIONAL"]~identityHash \== .nil~identityHash then do
  add = cond["ADDITIONAL"]
  if add~isA(.array) then say add[1]~string
end
exit 1

::routine section
  use strict arg name
  say "--" name
  return

::routine checkRun
  use strict arg source, expected
  out = .R7State~engine~runSafe(source)
  if out["status"] \= "ok" then do
    raise syntax 93.900 additional ("checkRun failed for: "source" -> "out["error"]~string)
  end
  call assertEq stringify(out["value"]), expected, source
  return

::routine checkThrows
  use strict arg source, needle
  out = .R7State~engine~runSafe(source)
  .R7State~bump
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
  .R7State~bump
  if actual \== expected then do
    raise syntax 93.900 additional ("assertEq ["label"]: expected ["expected"] got ["actual"]")
  end
  return

::class R7State public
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
