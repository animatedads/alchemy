/* Rexxmas Round 7 suite: full typed array family + DataView.
   Run from package root:
     REXX_PATH=src ~/workspace/oorexx-local/bin/rexx ,
       tests/test_round7_typed.rex
   Every check is fatal: first failure raises and exits 1. */
signal on syntax name testFailed
numeric digits 17
engine = .Rexxmas~new
.TypedState~setup(engine)

call section "globals, brands, sizes"
call check "typeof Int8Array", "function"
call check "typeof Uint8Array", "function"
call check "typeof Uint8ClampedArray", "function"
call check "typeof Int16Array", "function"
call check "typeof Uint16Array", "function"
call check "typeof Int32Array", "function"
call check "typeof Uint32Array", "function"
call check "typeof Float32Array", "function"
call check "typeof Float64Array", "function"
call check "typeof BigInt64Array", "function"
call check "typeof BigUint64Array", "function"
call check "typeof DataView", "function"
call check "Int8Array.BYTES_PER_ELEMENT", "1"
call check "Uint8ClampedArray.BYTES_PER_ELEMENT", "1"
call check "Int16Array.BYTES_PER_ELEMENT", "2"
call check "Uint32Array.BYTES_PER_ELEMENT", "4"
call check "Float32Array.BYTES_PER_ELEMENT", "4"
call check "Float64Array.BYTES_PER_ELEMENT", "8"
call check "BigInt64Array.BYTES_PER_ELEMENT", "8"
call check "BigUint64Array.BYTES_PER_ELEMENT", "8"
call check "new Int32Array(2).BYTES_PER_ELEMENT", "4"
call check "new Int32Array(1) instanceof Int32Array", "true"
call check "new Int32Array(1) instanceof Uint8Array", "false"
call check "Object.prototype.toString.call(new Float64Array(1))", ,
  "[object Float64Array]"
call check "Object.prototype.toString.call(new DataView(new ArrayBuffer(1)))", ,
  "[object DataView]"
call check "ArrayBuffer.isView(new Int16Array(1))", "true"
call check "ArrayBuffer.isView(new DataView(new ArrayBuffer(1)))", "true"
call check "ArrayBuffer.isView(new ArrayBuffer(1))", "false"
call check "ArrayBuffer.isView(null)", "false"
call check "ArrayBuffer.isView({})", "false"
call check "Int32Array.length", "3"
call check "DataView.length", "1"
call check "Int32Array.prototype.constructor === Int32Array", "true"
call checkThrows "Int32Array(3)", "TypeError"
call checkThrows "DataView(new ArrayBuffer(1))", "TypeError"

call section "integer conversion wraps"
call check "new Int8Array([127,128,-129,255]).join(',')", "127,-128,127,-1"
call check "new Uint8Array([255,256,-1,1.9,NaN,Infinity]).join(',')", ,
  "255,0,255,1,0,0"
call check "new Int16Array([32767,32768,-32769]).join(',')", ,
  "32767,-32768,32767"
call check "new Uint16Array([-1,65536,70000]).join(',')", "65535,0,4464"
call check "new Int32Array([2147483647,2147483648,-2147483649]).join(',')", ,
  "2147483647,-2147483648,2147483647"
call check "new Uint32Array([-1,4294967296]).join(',')", "4294967295,0"
call checkRun "const a=new Int16Array(1); a[0]=70000; ''+a[0]", "4464"
call check "new Uint8ClampedArray([-1,300,NaN,Infinity,-Infinity]).join(',')", ,
  "0,255,0,255,0"
call check "new Uint8ClampedArray([0.4,0.5,1.5,2.5,3.5,254.5]).join(',')", ,
  "0,0,2,2,4,254"

call section "float conversion"
call check "new Float64Array([0.1])[0] === 0.1", "true"
call check "new Float64Array([0.1])[0]", "0.1"
call check "new Float32Array([0.1])[0]", "0.10000000149011612"
call check "new Float32Array([0.1])[0] === 0.1", "false"
call check "new Float32Array([16777217])[0]", "16777216"
call check "new Float32Array([1e39])[0]", "Infinity"
call check "new Float32Array([3.4028235e38])[0]", "3.4028234663852886e+38"
call check "new Float32Array([1e-45])[0]", "1.401298464324817e-45"
call check "new Float32Array([7e-46])[0]", "0"
call check "new Float64Array([5e-324])[0]", "5e-324"
call check "new Float64Array([2.4e-324])[0]", "0"
call check "new Float64Array([1.7976931348623157e308])[0]", ,
  "1.7976931348623157e+308"
call check "new Float64Array([NaN,Infinity,-Infinity]).join(',')", ,
  "NaN,Infinity,-Infinity"
call check "Object.is(new Float64Array([-0])[0], -0)", "true"
call check "Object.is(new Float32Array([-0])[0], -0)", "true"
call check "Object.is(new Float64Array([0])[0], -0)", "false"
call check "new Float64Array([1e21])[0]", "1e+21"
call checkRun "const a=new Float64Array([Math.PI]); const b=new Float64Array([a[0]]); ''+(new Uint8Array(a.buffer).join(',')===new Uint8Array(b.buffer).join(','))", ,
  "true"
call checkRun "const dv=new DataView(new ArrayBuffer(8)); dv.setFloat64(0,0.1); new Uint8Array(dv.buffer).join(',')", ,
  "63,185,153,153,153,153,153,154"
call checkRun "const dv=new DataView(new ArrayBuffer(4)); dv.setFloat32(0,0.1,true); new Uint8Array(dv.buffer).join(',')", ,
  "205,204,204,61"

call section "BigInt arrays"
call check "new BigInt64Array([10n,-1n]).join(',')", "10,-1"
call check "typeof new BigInt64Array([1n])[0]", "bigint"
call check "new BigUint64Array([-1n]).join(',')", "18446744073709551615"
call check "new BigUint64Array([18446744073709551616n])[0]", "0"
call check "new BigInt64Array([9223372036854775807n+1n])[0]", ,
  "-9223372036854775808"
call checkThrows "new BigInt64Array([1])", "TypeError"
call checkThrows "new Int32Array([1n])", "TypeError"
call checkThrows "const a=new BigInt64Array(1); a[0]=1", "TypeError"
call checkThrows "const a=new Int32Array(1); a[0]=1n", "TypeError"
call checkThrows "new BigInt64Array(new Int32Array([1]))", "TypeError"
call checkThrows "new Int32Array(new BigInt64Array([1n]))", "TypeError"
call check "new BigInt64Array(new BigUint64Array([18446744073709551615n]))[0]", ,
  "-1"

call section "constructors"
call check "new Int32Array().length", "0"
call check "new Int32Array(3).join(',')", "0,0,0"
call check "new Int32Array(3).byteLength", "12"
call check "new Int32Array(2.9).length", "2"
call check "new Int32Array('3').length", "3"
call check "new Int32Array(null).length", "0"
call check "new Int32Array(true).length", "1"
call check "new Int32Array(-0.5).length", "0"
call checkThrows "new Int32Array(-1)", "RangeError"
call checkThrows "new Int32Array(Infinity)", "RangeError"
call check "new Int32Array([1,2,3]).join(',')", "1,2,3"
call check "new Int32Array(new Set([4,5])).join(',')", "4,5"
call checkRun "function* gen(){yield 7;yield 8;} new Int32Array(gen()).join(',')", ,
  "7,8"
call check "new Int32Array({length:3,0:7,1:8,2:9}).join(',')", "7,8,9"
call check "new Int32Array(new Float64Array([1.9,-1.9,NaN,Infinity])).join(',')", ,
  "1,-1,0,0"
call check "new Float64Array(new Int32Array([3,4])).join(',')", "3,4"
call check "new Uint8Array(new Int16Array([0x1234])).join(',')", "52"
call check "new Int32Array(new ArrayBuffer(16),4,2).byteOffset", "4"
call check "new Int32Array(new ArrayBuffer(16),4,2).byteLength", "8"
call check "new Int32Array(new ArrayBuffer(16),4).length", "3"
call checkThrows "new Int32Array(new ArrayBuffer(16),2)", "RangeError"
call checkThrows "new Int32Array(new ArrayBuffer(6))", "RangeError"
call checkThrows "new Int32Array(new ArrayBuffer(16),12,2)", "RangeError"
call checkThrows "new Int32Array(new ArrayBuffer(16),20)", "RangeError"
call checkThrows "new Int32Array(new ArrayBuffer(16),-4)", "RangeError"
call checkRun "class M extends Int32Array{}; const m=new M([1,2]); ''+(m instanceof M)+':'+(m instanceof Int32Array)+':'+m.join(',')", ,
  "true:true:1,2"
call check "new Int32Array([1,2]).buffer instanceof ArrayBuffer", "true"
call check "new Int32Array([1,2]).buffer.byteLength", "8"

call section "views alias the buffer"
call checkRun "const buf=new ArrayBuffer(8); const a=new Int32Array(buf); a[0]=0x01020304; new Uint8Array(buf).join(',')", ,
  "4,3,2,1,0,0,0,0"
call checkRun "const buf=new ArrayBuffer(8); const a=new Int32Array(buf); const b=new Uint8Array(buf); b[0]=255; ''+a[0]", ,
  "255"
call checkRun "const a=new Int32Array([1,2,3]); const v=a.subarray(1); v[0]=99; a.join(',')+':'+v.byteOffset+':'+(v.buffer===a.buffer)", ,
  "1,99,3:4:true"
call checkRun "const a=new Int32Array([1,2,3]); const v=a.slice(1); v[0]=99; a.join(',')+':'+v.join(',')+':'+(v.buffer===a.buffer)", ,
  "1,2,3:99,3:false"
call check "new Int32Array([1,2,3,4]).subarray(-2).join(',')", "3,4"
call check "new Int32Array([1,2,3,4]).slice(1,-1).join(',')", "2,3"
call check "new Int32Array([1,2,3]).subarray(2,1).length", "0"

call section "set fill copyWithin reverse"
call checkRun "const a=new Int32Array(5); a.set([7,8],1); a.join(',')", ,
  "0,7,8,0,0"
call checkRun "const a=new Int32Array(4); a.set(new Float64Array([1.9,2.9])); a.join(',')", ,
  "1,2,0,0"
call checkRun "const a=new Int32Array([1,2,3,4]); a.set(a.subarray(0,3),1); a.join(',')", ,
  "1,1,2,3"
call checkRun "const a=new Int32Array([1,2,3,4]); a.set(a.subarray(1),0); a.join(',')", ,
  "2,3,4,4"
call checkThrows "new Int32Array(2).set([1,2,3])", "RangeError"
call checkThrows "new Int32Array(2).set([1],-1)", "RangeError"
call checkThrows "new Int32Array(2).set(5)", "TypeError"
call checkThrows "new BigInt64Array(2).set(new Int32Array([1]))", "TypeError"
call checkRun "const a=new Int32Array(5); a.fill(7,1,3); a.join(',')", ,
  "0,7,7,0,0"
call checkRun "const a=new BigInt64Array(2); a.fill(9n); a.join(',')", "9,9"
call checkThrows "new BigInt64Array(2).fill(9)", "TypeError"
call checkRun "const a=new Int32Array([1,2,3,4,5]); a.copyWithin(0,3); a.join(',')", ,
  "4,5,3,4,5"
call checkRun "const a=new Int32Array([1,2,3,4,5]); a.copyWithin(2,0,2); a.join(',')", ,
  "1,2,1,2,5"
call checkRun "const a=new Int32Array([1,2,3]); ''+(a.reverse()===a)+':'+a.join(',')", ,
  "true:3,2,1"
call checkRun "const a=new Int32Array([1,2,3]); const b=a.toReversed(); a.join(',')+':'+b.join(',')", ,
  "1,2,3:3,2,1"

call section "sort and friends"
call check "new Int32Array([3,1,2]).sort().join(',')", "1,2,3"
call check "new Int32Array([3,1,2]).sort((a,b)=>b-a).join(',')", "3,2,1"
call check "new Float64Array([2,NaN,1]).sort().join(',')", "1,2,NaN"
call check "Object.is(new Float64Array([0,-0]).sort()[0], -0)", "true"
call check "new BigInt64Array([10n,2n,-5n]).sort().join(',')", "-5,2,10"
call checkThrows "new Int32Array([2,1]).sort(5)", "TypeError"
call checkThrows "new BigInt64Array([2n,1n]).sort(()=>1n)", "TypeError"
call checkRun "const a=new Int32Array([3,1,2]); const b=a.toSorted(); a.join(',')+':'+b.join(',')", ,
  "3,1,2:1,2,3"
call check "new Int32Array([1,2,3]).with(1,99).join(',')", "1,99,3"
call check "new Int32Array([1,2,3]).with(-1,99).join(',')", "1,2,99"
call checkThrows "new Int32Array([1]).with(1,9)", "RangeError"
call checkThrows "new BigInt64Array([1n]).with(0,9)", "TypeError"

call section "search and access"
call check "new Int32Array([10,20,30]).at(-1)", "30"
call check "new Int32Array([10,20,30]).at(3)", "undefined"
call check "new Int32Array([10,20,20]).indexOf(20)", "1"
call check "new Int32Array([10,20,20]).lastIndexOf(20)", "2"
call check "new Int32Array([10,20]).indexOf('20')", "-1"
call check "new Float64Array([NaN]).indexOf(NaN)", "-1"
call check "new Float64Array([NaN]).includes(NaN)", "true"
call check "new Float64Array([-0]).indexOf(0)", "0"
call check "new BigInt64Array([1n]).indexOf(1)", "-1"
call check "new BigInt64Array([1n]).includes(1n)", "true"
call check "new Int32Array([10,20,30]).includes(20,2)", "false"
call check "new Int32Array([10,20,30]).indexOf(10,-2)", "-1"

call section "iteration and callbacks"
call check "[...new Int16Array([3,1,2])].join(',')", "3,1,2"
call check "[...new BigUint64Array([1n,2n])].join(',')", "1,2"
call check "[...new Int32Array([10,20]).keys()].join(',')", "0,1"
call check "[...new Int32Array([10,20]).values()].join(',')", "10,20"
call check "[...new Int32Array([10,20]).entries()].map(p=>p.join(':')).join(',')", ,
  "0:10,1:20"
call checkRun "const a=new Int32Array([10,20,30]); const it=a.values(); const first=it.next().value; a[1]=222; first+':'+it.next().value+':'+it.next().value+':'+it.next().done", ,
  "10:222:30:true"
call checkRun "let s=''; for(const v of new Float32Array([1.5,2.5])) s+=v+','; s", ,
  "1.5,2.5,"
call check "new Int32Array([1,2,3]).map(x=>x*10).join(',')", "10,20,30"
call check "new Int32Array([1,2,3]).map(x=>x*10) instanceof Int32Array", "true"
call check "new Int32Array([1,2,3,4]).filter(x=>x%2===0).join(',')", "2,4"
call checkRun "let s=0; new Int32Array([1,2,3]).forEach((v,i)=>{s+=v*i;}); ''+s", ,
  "8"
call check "new Int32Array([10,20,30]).find(x=>x>15)", "20"
call check "new Int32Array([10,20,30]).findIndex(x=>x>15)", "1"
call check "new Int32Array([10,20,30]).findLast(x=>x<30)", "20"
call check "new Int32Array([10,20,30]).findLastIndex(x=>x<30)", "1"
call check "new Int32Array([10,20]).find(x=>x>99)", "undefined"
call check "new Int32Array([2,4]).every(x=>x%2===0)", "true"
call check "new Int32Array([2,4]).some(x=>x>3)", "true"
call check "new Int32Array([1,2,3]).reduce((s,x)=>s+x,0)", "6"
call check "new Int32Array([1,2,3]).reduce((s,x)=>s+x)", "6"
call check "new Int32Array([1,2,3]).reduceRight((s,x)=>s+'-'+x,'')", "-3-2-1"
call check "new Int32Array(0).reduce((s,x)=>s+x,42)", "42"
call checkThrows "new Int32Array(0).reduce((s,x)=>s+x)", "TypeError"
call checkThrows "new Int32Array([1]).map(5)", "TypeError"
call check "new Int32Array([1,2]).map(function(x){return x+this.inc;},{inc:10}).join(',')", ,
  "11,12"
call checkThrows "new BigInt64Array([1n]).map(x=>1)", "TypeError"

call section "from and of"
call check "Int32Array.from([1,2],x=>x*3).join(',')", "3,6"
call check "Int32Array.from([1],function(x){return x+this.inc;},{inc:5}).join(',')", ,
  "6"
call check "Int32Array.of(4,5).join(',')", "4,5"
call check "BigInt64Array.of(4n,5n).join(',')", "4,5"
call check "Float32Array.from([0.1])[0]", "0.10000000149011612"
call check "Int32Array.from('ab').join(',')", "0,0"
call check "Int32Array.from(123).length", "0"
call checkThrows "Int32Array.from(null)", "TypeError"
call checkThrows "Int32Array.from([1],5)", "TypeError"
call check "Uint8ClampedArray.of(300,-1).join(',')", "255,0"

call section "string conversion"
call check "new Int32Array([1,2]).join('-')", "1-2"
call check "new Int32Array([1,2]).join()", "1,2"
call check "String(new BigInt64Array([1n,2n]))", "1,2"
call check "new Float64Array([1.5,-0]).toString()", "1.5,0"
call check "new Int32Array([1000,2000]).toLocaleString('en-GB')", "1,000,2,000"
call check "new BigInt64Array([1234567n]).toLocaleString('en-GB')", "1,234,567"
call check "Object.keys(new Int16Array([5,6])).join(',')", "0,1"
call check "JSON.stringify(new Int16Array([5,6]))", '{"0":5,"1":6}'

call section "DataView"
call checkRun "const buf=new ArrayBuffer(16); const dv=new DataView(buf,2,8); dv.byteOffset+':'+dv.byteLength+':'+(dv.buffer===buf)", ,
  "2:8:true"
call checkRun "const dv=new DataView(new ArrayBuffer(8)); dv.setUint16(0,0x1234); dv.getUint16(0)+':'+dv.getUint16(0,true)+':'+new Uint8Array(dv.buffer,0,2).join(',')", ,
  "4660:13330:18,52"
call checkRun "const dv=new DataView(new ArrayBuffer(8)); dv.setUint16(0,0x1234,true); dv.getUint16(0,true)+':'+new Uint8Array(dv.buffer,0,2).join(',')", ,
  "4660:52,18"
call checkRun "const dv=new DataView(new ArrayBuffer(8)); dv.setInt8(0,200); dv.getInt8(0)+':'+dv.getUint8(0)", ,
  "-56:200"
call checkRun "const dv=new DataView(new ArrayBuffer(8)); dv.setInt32(0,-2); dv.getInt32(0)+':'+dv.getUint32(0)+':'+dv.getInt16(0)", ,
  "-2:4294967294:-1"
call checkRun "const dv=new DataView(new ArrayBuffer(8)); dv.setFloat64(0,0.1); ''+(dv.getFloat64(0)===0.1)", ,
  "true"
call checkRun "const dv=new DataView(new ArrayBuffer(8)); dv.setFloat32(0,0.1,true); ''+dv.getFloat32(0,true)", ,
  "0.10000000149011612"
call checkRun "const dv=new DataView(new ArrayBuffer(8)); dv.setBigInt64(0,-2n); dv.getBigInt64(0)+':'+dv.getBigUint64(0)", ,
  "-2:18446744073709551614"
call checkRun "const dv=new DataView(new ArrayBuffer(8)); dv.setBigUint64(0,18446744073709551615n,true); ''+dv.getBigInt64(0,true)", ,
  "-1"
call checkRun "const buf=new ArrayBuffer(8); const dv=new DataView(buf); const a=new Int32Array(buf); dv.setInt32(0,0x01020304,true); ''+a[0]", ,
  "16909060"
call checkThrows "new DataView([1])", "TypeError"
call checkThrows "new DataView(new ArrayBuffer(8),20)", "RangeError"
call checkThrows "new DataView(new ArrayBuffer(8),0,99)", "RangeError"
call checkThrows "new DataView(new ArrayBuffer(8)).getInt32(6)", "RangeError"
call checkThrows "new DataView(new ArrayBuffer(8)).setInt32(6,1)", "RangeError"
call checkThrows "new DataView(new ArrayBuffer(8)).getInt8(-1)", "RangeError"
call checkThrows "new DataView(new ArrayBuffer(8)).setBigInt64(0,1)", "TypeError"
call check "new DataView(new Uint8Array([200]).buffer).getUint8(0.9)", "200"

call section "ArrayBuffer"
call check "new ArrayBuffer(5).byteLength", "5"
call check "new ArrayBuffer(5).slice(1,3).byteLength", "2"
call check "new ArrayBuffer(5).slice(-2).byteLength", "2"
call checkRun "const buf=new ArrayBuffer(4); new Uint8Array(buf)[0]=9; const copy=buf.slice(0); new Uint8Array(copy)[0]=1; ''+new Uint8Array(buf)[0]", ,
  "9"
call check "new ArrayBuffer(4).detached", "false"
call check "new ArrayBuffer(4).resizable", "false"
call check "new ArrayBuffer(4).maxByteLength", "4"
call checkThrows "new ArrayBuffer(4).resize(8)", "TypeError"
call checkThrows "new ArrayBuffer(-1)", "RangeError"
call check "new ArrayBuffer(2.9).byteLength", "2"

call section "structuredClone, crypto, text, body"
call checkRun "const a=new Int32Array([1,2]); const c=structuredClone(a); c[0]=99; a[0]+':'+c[0]+':'+(c instanceof Int32Array)", ,
  "1:99:true"
call checkRun "const buf=new ArrayBuffer(4); const o={x:new Uint8Array(buf),y:new DataView(buf)}; const c=structuredClone(o); c.x[0]=77; c.y.getUint8(0)+':'+new Uint8Array(buf)[0]", ,
  "77:0"
call checkRun "const a=new Float64Array([0.1]); const c=structuredClone(a); ''+(c[0]===0.1)", ,
  "true"
call checkRun "const u=new Uint32Array(4); const r=crypto.getRandomValues(u); ''+(r===u)+':'+u.some(v=>v!==0)", ,
  "true:true"
call checkRun "const u=new BigInt64Array(2); crypto.getRandomValues(u); typeof u[0]", ,
  "bigint"
call checkThrows "crypto.getRandomValues(new Float64Array(2))", "TypeError"
call checkThrows "crypto.getRandomValues(new DataView(new ArrayBuffer(4)))", ,
  "TypeError"
call check "new TextDecoder().decode(new Int16Array([0x6968]))", "hi"
call check "new TextDecoder().decode(new DataView(new Uint8Array([104,105]).buffer))", ,
  "hi"
call checkRun "const dest=new Uint8Array(4); const r=new TextEncoder().encodeInto('hi',dest); r.written+':'+dest[0]+':'+dest[1]", ,
  "2:104:105"
call checkThrows "new TextEncoder().encodeInto('hi',new Uint8ClampedArray(4))", ,
  "TypeError"
call checkRun "globalThis.out=''; new Response(new Int16Array([0x6968])).text().then(t=>{globalThis.out=t;}); 0", ,
  "0"
engine~drainEventLoop
call check "globalThis.out", "hi"

engine~dispose
say "PASS test_round7_typed:" .TypedState~count "asserts"
exit 0

testFailed:
cond = condition('O')
say "FAIL test_round7_typed:" cond["MESSAGE"] cond["ADDITIONAL"]
exit 1

::routine section
  use strict arg name
  say "--" name
  return

::routine check
  use strict arg source, expected
  v = .TypedState~engine~eval(source)
  call assertEq stringify(v), expected, source
  return

::routine checkRun
  use strict arg source, expected
  out = .TypedState~engine~runSafe(source)
  if out["status"] \= "ok" then do
    raise syntax 93.900 additional ("checkRun failed for: "source" -> "out["error"]~string)
  end
  call assertEq stringify(out["value"]), expected, source
  return

::routine checkThrows
  use strict arg source, needle
  out = .TypedState~engine~runSafe(source)
  .TypedState~bump
  if out["status"] = "ok" then do
    raise syntax 93.900 additional ("expected throw for: "source)
  end
  errText = out["error"]~string
  if out["error"]~isA(.JSValue) then do
    errText = .JSConvert~inspect(out["error"])
    if out["error"]~isObject then do
      errText = errText" ".JSConvert~toStringJS(out["error"]~jsGet("name"))
      errText = errText" ".JSConvert~toStringJS(out["error"]~jsGet("message"))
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
  .TypedState~bump
  if actual~identityHash == .nil~identityHash then do
    if expected~identityHash == .nil~identityHash then return
    raise syntax 93.900 additional ("assertEq ["label"]: expected ["expected"] got [.nil]")
  end
  if actual \== expected then do
    raise syntax 93.900 additional ("assertEq ["label"]: expected ["expected"] got ["actual"]")
  end
  return

::class TypedState public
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
