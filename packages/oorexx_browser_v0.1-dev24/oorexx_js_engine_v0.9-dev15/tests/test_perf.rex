/* Rexxmas v0.7 performance round suite: acceleration provider
   reporting, digest vectors (same result accelerated or
   fallback), typed-array index-hook semantics, sort stability,
   JSON fast paths, base64/UTF-8 bulk, Math series values.
   Run from package root; also run with REXXMAS_NO_FOREIGN=1 and
   with LD_LIBRARY_PATH=vendor/foreign. Fatal asserts. */
signal on syntax name testFailed
numeric digits 17
engine = .Rexxmas~new
.PerfState~setup(engine)

call section "acceleration reporting"
info = engine~accelerationInfo
call assertTrue info~hasIndex("foreignPresent"), "info foreignPresent"
call assertTrue info~hasIndex("foreignVersion"), "info foreignVersion"
call assertTrue info~hasIndex("features"), "info features"
call assertTrue info["features"]~hasIndex("digest"), "features digest"
digestProvider = info["features"]["digest"]
call assertTrue (digestProvider == "foreign:libcrypto") | ,
  (digestProvider == "fallback:js"), "digest provider named"
if info["foreignPresent"] then do
  call assertEq digestProvider, "foreign:libcrypto", "present implies foreign"
end
else do
  call assertEq digestProvider, "fallback:js", "absent implies fallback"
end
say "   digest provider:" digestProvider ,
  "foreignPresent:" info["foreignPresent"] ,
  "version:" info["foreignVersion"]

call section "digest vectors (provider-independent)"
call checkRun "var __h=''; crypto.subtle.digest('SHA-1', new TextEncoder().encode('abc')).then(b=>{__h=[...new Uint8Array(b)].map(x=>x.toString(16).padStart(2,'0')).join('')}); 'queued'", "queued"
engine~drainEventLoop
call check "__h", "a9993e364706816aba3e25717850c26c9cd0d89d"
call checkRun "crypto.subtle.digest('SHA-512', new TextEncoder().encode('abc')).then(b=>{__h=[...new Uint8Array(b)].map(x=>x.toString(16).padStart(2,'0')).join('')}); 'queued'", "queued"
engine~drainEventLoop
call check "__h", "ddaf35a193617abacc417349ae20413112e6fa4e89a97ea20a9eeee64b55d39a2192992a274fc1a836ba3c23a3feebbd454d4423643ce80e2a9ac94fa54ca49f"

call section "typed array index hook semantics"
call checkRun "const a=new Float64Array([3,1,2]); a.sort(); a.join(',')", "1,2,3"
call check "Object.keys(new Uint8Array([9,8])).join(',')", "0,1"
call check "1 in new Uint8Array(2)", "true"
call check "5 in new Uint8Array(2)", "false"
call check "new Uint8Array([7]).hasOwnProperty('0')", "true"
call checkRun "const d=Object.getOwnPropertyDescriptor(new Uint8Array([7]),'0'); [d.value,d.writable,d.enumerable,d.configurable].join(',')", "7,true,true,false"
call checkRun "const a=new Uint8Array(3); a[5]=9; [a[5], Object.keys(a).length].join(',')", ",3"
call checkRun "const a=new Uint8Array([4]); delete a[0]; a[0]", "4"
call checkRun "const a=new Uint8Array(50000); a.fill(7); a[0]+a[49999]", "14"
call checkRun "const a=new Int32Array([5,3,9,1]); a.sort((x,y)=>y-x); a.join(',')", "9,5,3,1"
call checkRun "const a=new Float64Array([NaN,1,-Infinity,Infinity]); a.sort(); a.join(',')", "-Infinity,1,Infinity,NaN"
call check "JSON.stringify(new Uint8Array([1,2]))", '{"0":1,"1":2}'

call section "array sort stability and defaults"
call checkRun "const a=[{k:1,v:'a'},{k:0,v:'b'},{k:1,v:'c'},{k:0,v:'d'}]; a.sort((x,y)=>x.k-y.k); a.map(o=>o.v).join('')", "bdac"
call checkRun "const a=[10,9,80,100]; a.sort(); a.join(',')", "10,100,80,9"
call checkRun "const a=[3,undefined,1,,2]; a.sort(); a.length+':'+a[0]+a[1]+a[2]+':'+(3 in a)+':'+(4 in a)", "5:123:true:false"

call section "JSON fast paths"
call check "JSON.stringify({a:1,b:'x',c:[1,null,true]})", '{"a":1,"b":"x","c":[1,null,true]}'
call checkRun "const o=JSON.parse('{""a"":[1,2.5e3,true,null,""x""]}'); o.a.join('|')", "1|2500|true||x"
call check "JSON.parse('  [1, 2] ').join(',')", "1,2"
call checkThrows "JSON.parse('{bad}')", "SyntaxError"
call checkRun "JSON.parse('""\\u03b1""')", "α"

call section "base64 and text codec bulk"
call check "btoa('hello world')", "aGVsbG8gd29ybGQ="
call check "atob('aGVsbG8gd29ybGQ=')", "hello world"
call check "atob('YQ')", "a"
call checkThrows "atob('!!!')", "InvalidCharacterError"
call checkRun "const e=new TextEncoder(), d=new TextDecoder(); d.decode(e.encode('héllo'))", "héllo"

call section "math series values"
call check "Math.sqrt(2)", "1.4142135623730951"
call check "Math.sqrt(1e300) / 1e150", "1"
call check "Math.sin(1)", "0.84147098480789647"
call check "Math.cos(1)", "0.54030230586813972"
call check "Math.log(1000)", "6.9077552789821370"

say "PASS test_perf (" .PerfState~count "asserts)"
exit 0
testFailed:
cond = condition("O")
say "FAIL test_perf:" cond["MESSAGE"] cond["ADDITIONAL"]
exit 1

::routine section
  use strict arg name
  say "--" name
  return

::routine check
  use strict arg source, expected
  v = .PerfState~engine~eval(source)
  call assertEq stringify(v), expected, source
  return

::routine checkRun
  use strict arg source, expected
  out = .PerfState~engine~runSafe(source)
  if out["status"] \= "ok" then do
    raise syntax 93.900 additional ("checkRun failed for: "source" -> "out["error"]~string)
  end
  call assertEq stringify(out["value"]), expected, source
  return

::routine checkThrows
  use strict arg source, needle
  out = .PerfState~engine~runSafe(source)
  .PerfState~bump
  if out["status"] = "ok" then do
    raise syntax 93.900 additional ("expected throw for: "source)
  end
  errText = out["error"]~string
  if out["error"]~isA(.JSValue) then do
    errText = .JSConvert~inspect(out["error"])
    if out["error"]~isObject then do
      errText = errText" ".JSConvert~toStringJS(out["error"]~jsGet("name"))
    end
  end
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
  .PerfState~bump
  if actual \== expected then do
    raise syntax 93.900 additional ("assertEq ["label"]: expected ["expected"] got ["actual"]")
  end
  return

::routine assertTrue
  use strict arg cond, label
  .PerfState~bump
  if \cond then do
    raise syntax 93.900 additional ("assertTrue failed ["label"]")
  end
  return

::class PerfState public
::method setup class unguarded
  expose engine count
  use strict arg engineArg
  engine = engineArg
  if \var("count") then count = 0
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
