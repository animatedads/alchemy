/* smoke.rex: the vendored ooRexx/WASM runtime starts, and js.cls works.
 * Estate packaging: Claude (Opus 5.5). Architecture: Tom Dyer.
 * Run: node bin/rexx.js tests/smoke.rex      exit 0 PASS, 1 FAIL */
parse version v
if \.rexxinfo~platform~caselessAbbrev("EMSCRIPTEN") then call fail "platform is" .rexxinfo~platform
if .js~Math~max(3, 7) \= 7 then call fail "js.cls call"
d = .js~crypto~subtle~digest("SHA-256", .js~bytes("abc"))~await
if c2x(d~js.byteString) \== "BA7816BF8F01CFEA414140DE5DAE2223B00361A396177A9CB410FF61F20015AD" then call fail "WebCrypto round trip"
say "PASS oorexxwasm 0.2.5:" v "on" .rexxinfo~platform
exit 0
fail:
  parse arg why
  say "FAIL" why
  exit 1
::requires "js.cls"
