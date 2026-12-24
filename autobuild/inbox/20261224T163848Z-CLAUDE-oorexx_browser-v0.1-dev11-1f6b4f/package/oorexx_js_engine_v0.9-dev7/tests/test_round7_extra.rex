/* Rexxmas Round 7 widening: WebSocket host seam, Storage,
   crypto.subtle.digest. Fatal asserts, fake transport/host. */
signal on syntax name testFailed
engine = .Rexxmas~new
.R7XState~setup(engine)

call section "Storage in-memory"
call checkRun "localStorage.setItem('a','1'); localStorage.b='2'; localStorage.getItem('a')+localStorage.b+localStorage.length", "122"
call checkRun "localStorage.key(0) + ':' + (localStorage.key(9) === null)", "a:true"
call checkRun "localStorage.removeItem('a'); delete localStorage.b; localStorage.length + ':' + (localStorage.getItem('a') === null)", "0:true"
call checkRun "sessionStorage.setItem('x','y'); sessionStorage.getItem('x') + ':' + localStorage.getItem('x')", "y:null"
call checkRun "localStorage instanceof Storage", "true"
call checkRun "localStorage.clear(); sessionStorage.clear(); localStorage.length + sessionStorage.length", "0"

call section "Storage host-backed"
host = .FakeStorage~new
engine~registerStorage("local", host)
call checkRun "localStorage.setItem('k','v'); localStorage.getItem('k') + ':' + localStorage.length + ':' + localStorage.key(0)", "v:1:k"
call assertEq host~storageGet("k"), "v", "host received setItem"
call checkRun "localStorage.removeItem('k'); localStorage.length", "0"

call section "WebSocket fake transport"
factory = .FakeWSFactory~new(engine)
engine~registerWebSocketFactory(factory)
call checkRun "var __wsLog = []; var __ws = new WebSocket('ws://example.com/chat', 'proto1'); __ws.onopen = function(e) { __wsLog.push('open:' + __ws.readyState); __ws.send('hello'); }; __ws.onmessage = function(e) { __wsLog.push('msg:' + e.data); }; __ws.addEventListener('message', function(e) { __wsLog.push('listener:' + e.data); }); __ws.onclose = function(e) { __wsLog.push('close:' + e.code + ':' + e.wasClean + ':' + __ws.readyState); }; __ws.readyState + ':' + __ws.url", "0:ws://example.com/chat"
call assertEq factory~lastUrl, "ws://example.com/chat", "factory url"
factory~fireOpen
call checkRun "__wsLog.join(',')", "open:1"
call assertEq factory~sent[1], "hello", "transport send"
factory~fireMessage("world")
call checkRun "__wsLog.join(',')", "open:1,listener:world,msg:world"
call checkRun "__ws.binaryType = 'arraybuffer'; __ws.binaryType", "arraybuffer"
call checkRun "__ws.close(1000, 'done'); __ws.readyState", "2"
call assertEq factory~closeCode, "1000", "transport close code"
factory~fireClose(1000, "done", 1)
call checkRun "__wsLog.join(',')", "open:1,listener:world,msg:world,close:1000:true:3"
call checkRun "WebSocket.OPEN + ':' + __ws.CLOSED", "1:3"

call section "crypto.subtle.digest"
call checkRun "var __dig = 'pending'; function hex(buf) { return Array.from(new Uint8Array(buf)).map(b => b.toString(16).padStart(2,'0')).join(''); } crypto.subtle.digest('SHA-256', new TextEncoder().encode('abc')).then(b => __dig = hex(b), e => __dig = 'ERR ' + e.name + ' ' + e.message); 'started'", "started"
engine~drainEventLoop
call checkRun "__dig", "ba7816bf8f01cfea414140de5dae2223b00361a396177a9cb410ff61f20015ad"
call checkRun "crypto.subtle.digest('SHA-1', new TextEncoder().encode('abc')).then(b => __dig = hex(b), e => __dig = 'ERR ' + e.name + ' ' + e.message); 'started'", "started"
engine~drainEventLoop
call checkRun "__dig", "a9993e364706816aba3e25717850c26c9cd0d89d"
call checkRun "crypto.subtle.digest('SHA-512', new TextEncoder().encode('abc')).then(b => __dig = hex(b), e => __dig = 'ERR ' + e.name + ' ' + e.message); 'started'", "started"
engine~drainEventLoop
call checkRun "__dig", "ddaf35a193617abacc417349ae20413112e6fa4e89a97ea20a9eeee64b55d39a2192992a274fc1a836ba3c23a3feebbd454d4423643ce80e2a9ac94fa54ca49f"
call checkRun "crypto.subtle.digest('SHA-384', new TextEncoder().encode('abc')).then(b => __dig = hex(b), e => __dig = 'ERR ' + e.name + ' ' + e.message); 'started'", "started"
engine~drainEventLoop
call checkRun "__dig", "cb00753f45a35e8bb5a03d699ac65007272c32ab0eded1631a8b605a43ff5bed8086072ba1e7cc2358baeca134c825a7"
call checkRun "crypto.subtle.digest('SHA-256', new Uint8Array(0)).then(b => __dig = hex(b), e => __dig = 'ERR ' + e.name + ' ' + e.message); 'started'", "started"
engine~drainEventLoop
call checkRun "__dig", "e3b0c44298fc1c149afbf4c8996fb92427ae41e4649b934ca495991b7852b855"
call checkRun "crypto.subtle.digest('MD5', new Uint8Array(0)).then(() => __dig='resolved', e => __dig=e.name); 'started'", "started"
engine~drainEventLoop
call checkRun "__dig", "NotSupportedError"

call section "WebSocket no factory"
engine2 = .Rexxmas~new
out = engine2~runSafe("try { new WebSocket('ws://example.com/'); 'no throw' } catch(e) { e.name }")
call assertEq out["value"]~value, "TypeError", "no factory throws"


say "PASS test_round7_extra:" .R7XState~count "asserts"
exit 0

testFailed:
cond = condition('O')
say "FAIL test_round7_extra:" cond["MESSAGE"] cond["PROGRAM"]
do line over cond["TRACEBACK"]
  say line
end
exit 1

::routine section
  use strict arg name
  say "--" name
  return

::routine checkRun
  use strict arg source, expected
  out = .R7XState~engine~runSafe(source)
  if out["status"] \= "ok" then do
    raise syntax 93.900 additional ("checkRun failed for: "source" -> "out["error"]~string)
  end
  call assertEq stringify(out["value"]), expected, source
  return

::routine stringify
  use strict arg v
  if v~isA(.JSString) then return v~value
  if v~isA(.JSUndefined) then return "undefined"
  if v~isA(.JSNull) then return "null"
  return .JSConvert~toStringJS(v)

::routine assertEq
  use strict arg actual, expected, label
  .R7XState~bump
  if actual \== expected then do
    raise syntax 93.900 additional ("assertEq ["label"]: expected ["expected"] got ["actual"]")
  end
  return

::class R7XState public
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

::class FakeStorage public
::method init unguarded
  expose map
  map = .table~new
::method storageGet unguarded
  expose map
  use strict arg key
  if map~hasIndex(key) then return map[key]
  return .nil
::method storageSet unguarded
  expose map
  use strict arg key, value
  map[key] = value
  return self
::method storageRemove unguarded
  expose map
  use strict arg key
  map~remove(key)
  return self
::method storageClear unguarded
  expose map
  map = .table~new
  return self
::method storageKeys unguarded
  expose map
  keys = .array~new
  do k over map
    keys~append(k)
  end
  return keys

::class FakeWSFactory public
::method init unguarded
  expose engine events sent lastUrl closeCode
  use strict arg engineArg
  engine = engineArg
  sent = .array~new
  lastUrl = ""
  closeCode = ""
::method connect unguarded
  expose events lastUrl
  use strict arg url, protocols, eventsArg
  lastUrl = url
  events = eventsArg
  return self
::method sendData unguarded
  expose sent
  use strict arg data
  sent~append(data)
  return self
::method close unguarded
  expose closeCode
  use arg code, reason
  closeCode = code
  return self
::method lastUrl unguarded
  expose lastUrl
  return lastUrl
::method sent unguarded
  expose sent
  return sent
::method closeCode unguarded
  expose closeCode
  return closeCode
::method fireOpen unguarded
  expose engine events
  engine~callJS(events~jsGet("onOpen"), .nil, .array~new)
  return self
::method fireMessage unguarded
  expose engine events
  use strict arg data
  engine~callJS(events~jsGet("onMessage"), .nil, .array~of(data, 0))
  return self
::method fireClose unguarded
  expose engine events
  use strict arg code, reason, wasClean
  engine~callJS(events~jsGet("onClose"), .nil, .array~of(code, reason, wasClean))
  return self

::requires "Rexxmas.cls"
