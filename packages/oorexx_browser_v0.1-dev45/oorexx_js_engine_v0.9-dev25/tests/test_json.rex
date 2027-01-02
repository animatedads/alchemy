/* test_json.rex - JSON.parse and Response.json take JSON and nothing else, and never run it.
   Architecture: Tom Dyer. Code: Claude (Opus 5.6), 27 Dec 2026, lane cornerman-browser. */
bad = 0
count = 0
e = .Rexxmas~new
bs = "\"
/* nothing is run */
r = e~runSafe("var ran = 0; function run_() { ran = 1; return 5; } function thrown(t) { try { return 'gave ' + JSON.parse(t); } catch (x) { return x.name; } }")
do t over .array~of("run_()", "(run_())", "[run_()]", "{""a"": run_()}", "ran = 1", "undefined", "NaN", "Infinity", "{a: 1}", "{'a': 1}", "[1,]", "{""a"":1,}", "'x'", "01", "1.", ".5", "+1", "0x10", "1e", "--1", "- 1", "tru", "truex", "", " ", "[", "[1", "{", "{""a""", "{""a"":", "{""a"":1", """", """a", "[1 2]", "{""a"" 1}", "1 2", "//x" || "0a"x || "1", "/**/1", "[1,,2]", "nulll", """a" || "0a"x || "b""", """" || bs || "x""", """" || bs || "u12g4""", """" || bs || "u12""", "`1`", "1n", "a", "]", "{""a"":1}}", "00", "-", "-01")
  e~interpreter~globalObject~jsSet("text", .JSString~new(t))
  got = e~eval("thrown(text)")~string
  call check "refused: <" || t || ">", got, "SyntaxError"
end
call check "and nothing ran", e~eval("ran")~string, "0"
/* what is JSON */
call js "numbers", "JSON.parse('[0,-0,1,-12,1.50,2e3,2E-1,1.5e+2,123456789012]').join()", "0,0,1,-12,1.5,2000,0.2,150,123456789012"
call js "words", "JSON.parse(' [ true , false ,null ] ').join()", "true,false,"
call js "white space", "JSON.stringify(JSON.parse('" || bs || "n" || bs || "t{ ""a"" :" || bs || "r[ ] , ""b"":{ } }" || bs || "n'))", "{""a"":[],""b"":{}}"
e~interpreter~globalObject~jsSet("text", .JSString~new("[""" || bs || """" || bs || bs || bs || "/" || bs || "b" || bs || "f" || bs || "n" || bs || "r" || bs || "t" || bs || "u00e9" || bs || "ud83d" || bs || "ude00x"",""" || "c3a9"x || """,""""]"))
call check "escapes", e~eval("JSON.parse(text)[0]")~string~c2x, "225C2F080C0A0D09C3A9F09F988078"
call check "plain text after them", e~eval("JSON.parse(text)[1] + JSON.parse(text)[2].length")~string, "c3a9"x || "0"
call js "the last of two names counts", "JSON.parse('{""a"":1,""a"":2}').a", 2
call js "__proto__ is a name", "(function () { var o = JSON.parse('{""__proto__"":{""admin"":true}}'); return o.admin + ':' + Object.prototype.hasOwnProperty.call(o, '__proto__') + ':' + (Object.getPrototypeOf(o) === Object.prototype); })()", "undefined:true:true"
call js "names like methods", "JSON.parse('{""toString"":1,""length"":2,""constructor"":3}').constructor", 3
call js "a reviver", "JSON.stringify(JSON.parse('{""a"":1,""b"":[2,3],""c"":4}', function (k, v) { return k === 'c' ? undefined : typeof v === 'number' ? v * 2 : v; }))", "{""a"":2,""b"":[4,6]}"
call js "a reviver sees the whole last", "JSON.parse('[1]', function (k, v) { return k === '' ? 'top' : v; })", "top"
call js "too deep", "thrown('['.repeat(5000))", "SyntaxError"
call js "deep enough", "JSON.stringify(JSON.parse('['.repeat(200) + ']'.repeat(200))).length", 400
call js "a number is written as in other browsers", "[1.50, 2.0, 0x10, 1e3, .5, 010].join()", "1.5,2,16,1000,0.5,8"
/* the size may not count twice */
t1 = seconds(4000); t2 = seconds(16000)
call check "four times the text, about four times the time" t1 t2, t2 < 10 * t1 + .5, 1
/* a response's json() */
r = e~runSafe("var out = ''; new Response('run_()').json().then(function (v) { out += 'gave ' + v; }, function (x) { out += x.name; }); new Response('{""a"":[1]}').json().then(function (v) { out += v.a[0]; });")
e~drainEventLoop
call check "Response.json", e~eval("out")~string || e~eval("ran")~string, "SyntaxError10"
if bad > 0 then do
  say "FAIL test_json" bad "of" count
  exit 1
end
say "PASS test_json (" || count "checks)"
exit 0
seconds: procedure expose e
  b = .MutableBuffer~new("[")
  do i = 1 to arg(1); b~append("{""name"":""function ", i, """,""n"":", i, "},"); end
  b~append("0]")
  e~interpreter~globalObject~jsSet("text", .JSString~new(b~string))
  call time "R"
  x = e~eval("JSON.parse(text).length")
  return time("E")
js: procedure expose bad count e
  use arg name, code, want
  signal on syntax name failed
  call check name, e~eval(code)~string, want
  return
  failed:
  call check name, "raised" condition("O")~message, want
  return
check: procedure expose bad count
  use arg name, got, want
  count = count + 1
  if got == want~string then return
  bad = bad + 1
  say "FAIL" name "got <" || got || "> wanted <" || want || ">"
  return
::requires "Rexxmas.cls"
