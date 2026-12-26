/* run_tests.rex - fault injection framework tests.
 * Run via run_tests.sh (sets REXX_PATH so socket.cls is findable),
 * or directly if your ooRexx finds socket.cls on its own.
 * Exit code is the number of failed tests.
 */
signal on syntax name blewUp
t = .Tester~new
call RxFuncAdd "SockLoadFuncs", "rxsock", "SockLoadFuncs"
call SockLoadFuncs
server = .EchoServer~new(18766)
server~startServing

/* --- Gemini transform, unmodified, rewrite route --- */
call writeFile "t-in.txt", "the quick brown fox" || "0a"x
plan = .FaultPlan~new
mgr = .FaultSecurityManager~new(plan)
runner = .FaultRunner~new(mgr)
rc = runner~runFile("../examples/transform_file.rex", "t-in.txt t-out.txt")
t~check("no fault: rc 0", rc = 0)
t~check("no fault: output upper", ,
        readFile("t-out.txt") = "THE QUICK BROWN FOX" || "0a"x)
t~check("no fault: two .stream rewrites", runner~lastRewriteCount = 2)
t~check("no fault: nothing injected", mgr~injectedCount = 0)

plan = .FaultPlan~new
plan~when("stream.write")~target("t-out.txt")~afterBytes(10) ,
    ~fail(.Fault~diskFull)
mgr = .FaultSecurityManager~new(plan)
runner = .FaultRunner~new(mgr)
rc = runner~runFile("../examples/transform_file.rex", "t-in.txt t-out.txt")
t~check("disk full: program still exits 0 (untrapped NOTREADY)", rc = 0)
t~check("disk full: partial file is the allowed prefix", ,
        readFile("t-out.txt") = "THE QUICK ")
t~check("disk full: one injection ledgered", mgr~injectedCount = 1)

plan = .FaultPlan~new
plan~when("stream.write")~target("t-out.txt")~afterBytes(10) ,
    ~fail(.Fault~diskFull)
mgr = .FaultSecurityManager~new(plan)
runner = .FaultRunner~new(mgr)
rc = runner~runFile("../examples/transform_file_careful.rex", ,
                    "t-in.txt t-out.txt")
t~check("disk full, careful program: rc 1", rc = 1)
t~check("disk full, careful program: partial file", ,
        readFile("t-out.txt")~length = 10)

/* --- the proved limit: no rewrite, .stream is invisible --- */
plan = .FaultPlan~new
plan~when("stream.write")~target("t-out.txt")~afterBytes(10) ,
    ~fail(.Fault~diskFull)
mgr = .FaultSecurityManager~new(plan)
runner = .FaultRunner~new(mgr)
options = .Directory~new
options~rewrite = .false
rc = runner~runFile("../examples/transform_file.rex", ,
                    "t-in.txt t-out.txt", options)
t~check("no rewrite: .stream writes are invisible to the manager", ,
        mgr~injectedCount = 0)
t~check("no rewrite: full file written despite the plan", ,
        readFile("t-out.txt")~length = 20)

/* --- query exists fault: Gemini reports input not found --- */
plan = .FaultPlan~new
plan~when("stream.query")~target("t-in.txt")~operation("QUERY") ,
    ~fail(.Fault~returnValue(""))
mgr = .FaultSecurityManager~new(plan)
runner = .FaultRunner~new(mgr)
rc = runner~runFile("../examples/transform_file.rex", "t-in.txt t-out.txt")
t~check("query exists -> '' : rc 1", rc = 1)

/* --- read faults --- */
src = .array~of( ,
  "s = .stream~new('t-in.txt')", ,
  "s~open('read')", ,
  "data = s~charin(1, s~chars)", ,
  "s~close", ,
  "o = .stream~new('t-out.txt')", ,
  "o~open('write replace')", ,
  "o~charout(data)", ,
  "o~close", ,
  "return data~length")
plan = .FaultPlan~new
plan~when("stream.read")~target("t-in.txt")~fail(.Fault~truncate(5))
mgr = .FaultSecurityManager~new(plan)
runner = .FaultRunner~new(mgr)
rc = runner~runSource("read-truncate", src)
t~check("read truncate: 5 bytes read", rc = 5)
t~check("read truncate: 5 bytes written", ,
        readFile("t-out.txt") = "the q")

plan = .FaultPlan~new
plan~when("stream.read")~target("t-in.txt")~fail(.Fault~eof)
mgr = .FaultSecurityManager~new(plan)
runner = .FaultRunner~new(mgr)
rc = runner~runSource("read-eof", src)
t~check("read eof: 0 bytes", rc = 0)

/* --- write faults: corrupt, drop, partialReturn, closeFailure --- */
src = .array~of( ,
  "o = .stream~new('t-out.txt')", ,
  "o~open('write replace')", ,
  "r = o~charout('hello world')", ,
  "c = o~close", ,
  "return r")
plan = .FaultPlan~new
plan~when("stream.write")~fail(.Fault~corrupt)
mgr = .FaultSecurityManager~new(plan)
runner = .FaultRunner~new(mgr)
rc = runner~runSource("write-corrupt", src)
t~check("write corrupt: first byte flipped, rest intact", ,
        readFile("t-out.txt") = "iello world")

plan = .FaultPlan~new
plan~when("stream.write")~fail(.Fault~drop)
mgr = .FaultSecurityManager~new(plan)
runner = .FaultRunner~new(mgr)
rc = runner~runSource("write-drop", src)
t~check("write drop: reports success, writes nothing", ,
        rc = 0 & readFile("t-out.txt") = "")

plan = .FaultPlan~new
plan~when("stream.write")~afterBytes(5)~fail(.Fault~partialReturn(6))
mgr = .FaultSecurityManager~new(plan)
runner = .FaultRunner~new(mgr)
rc = runner~runSource("write-partial-return", src)
t~check("partialReturn: caller sees the return value", rc = 6)
t~check("partialReturn: prefix on disk", readFile("t-out.txt") = "hello")

plan = .FaultPlan~new
plan~when("stream.close")~target("t-out.txt") ,
    ~fail(.Fault~closeFailure)
mgr = .FaultSecurityManager~new(plan)
runner = .FaultRunner~new(mgr)
src2 = .array~of( ,
  "signal on notready name nr", ,
  "o = .stream~new('t-out.txt')", ,
  "o~open('write replace')", ,
  "o~charout('data')", ,
  "o~close", ,
  "return 0", ,
  "nr: return 9")
rc = runner~runSource("close-failure", src2)
t~check("closeFailure: NOTREADY at close, trapped by program", rc = 9)

/* --- BIF route: no rewrite needed, STREAM checkpoint substitutes --- */
src = .array~of( ,
  "call charout 't-out.txt', 'bif-data-here'", ,
  "return chars('t-out.txt')")
call deleteFile "t-out.txt"
plan = .FaultPlan~new
plan~when("stream.write")~target("t-out.txt")~afterBytes(4) ,
    ~fail(.Fault~diskFull)
mgr = .FaultSecurityManager~new(plan)
runner = .FaultRunner~new(mgr)
options = .Directory~new
options~rewrite = .false
rc = runner~runSource("bif-write", src, "", options)
t~check("BIF charout faulted via STREAM checkpoint: 4 bytes", ,
        readFile("t-out.txt") = "bif-")

/* --- CALL checkpoint: Sys* return substitution --- */
src = .array~of("return SysFileExists('t-in.txt')")
plan = .FaultPlan~new
plan~when("call")~target("SYSFILEEXISTS")~fail(.Fault~returnValue(0))
mgr = .FaultSecurityManager~new(plan)
runner = .FaultRunner~new(mgr)
rc = runner~runSource("call-sys", src)
t~check("CALL: SysFileExists made to lie", rc = 0)

/* --- COMMAND checkpoint --- */
src = .array~of( ,
  "signal on failure name failed", ,
  "address system 'echo should-not-run'", ,
  "return rc", ,
  "failed: return 100 + rc")
plan = .FaultPlan~new
plan~when("command")~fail(.Fault~commandFailure(28))
mgr = .FaultSecurityManager~new(plan)
runner = .FaultRunner~new(mgr)
rc = runner~runSource("command-failure", src)
t~check("COMMAND: FAILURE condition with rc 28", rc = 128)

/* --- custom injector class --- */
mgr = .FaultSecurityManager~new(.SecretGuard)
runner = .FaultRunner~new(mgr)
call writeFile "t-secret.txt", "the SECRET plans" || "0a"x
rc = runner~runFile("../examples/transform_file.rex", ,
                    "t-secret.txt t-out.txt")
t~check("custom injector: SECRET write refused, empty file", ,
        readFile("t-out.txt") = "" & mgr~injectedCount = 1)

/* --- rule mechanics: every, once, wildcard --- */
src = .array~of( ,
  "o = .stream~new('t-out.txt')", ,
  "o~open('write replace')", ,
  "do i = 1 to 4", ,
  "  o~lineout('line' i)", ,
  "end", ,
  "o~close", ,
  "return 0")
plan = .FaultPlan~new
plan~when("stream.write")~target("t-*.txt")~every(2)~once ,
    ~fail(.Fault~drop)
mgr = .FaultSecurityManager~new(plan)
runner = .FaultRunner~new(mgr)
rc = runner~runSource("rule-every-once", src)
t~check("rule every(2) once: exactly one line dropped", ,
        mgr~injectedCount = 1 & ,
        readFile("t-out.txt")~pos("line 2") = 0 & ,
        readFile("t-out.txt")~pos("line 4") > 0)

/* --- delay --- */
plan = .FaultPlan~new
plan~when("stream.open")~target("t-out.txt")~fail(.Fault~delay(200))
mgr = .FaultSecurityManager~new(plan)
runner = .FaultRunner~new(mgr)
started = .DateTime~new
rc = runner~runSource("delay", src)
elapsed = .DateTime~new - started
t~check("delay: operation proceeded after >= 0.15s", ,
        rc = 0 & elapsed~totalSeconds >= 0.15)

/* --- rewrite scanner: strings and comments untouched --- */
runner = .FaultRunner~new(.FaultSecurityManager~new(.FaultPlan~new))
lines = .array~of( ,
  "say '.stream in a string'", ,
  "/* .stream in a comment */", ,
  "s = .stream~new('x') -- .stream in a line comment", ,
  "t = .Stream~new('y')", ,
  "u = mystream~new('z')")
out = runner~rewriteSource(lines)
t~check("rewrite: string untouched", out[1] = "say '.stream in a string'")
t~check("rewrite: block comment untouched", ,
        out[2] = "/* .stream in a comment */")
t~check("rewrite: code rewritten, line comment untouched", ,
        out[3] = "s = .faultstream~new('x') -- .stream in a line comment")
t~check("rewrite: case-insensitive", out[4] = "t = .faultstream~new('y')")
t~check("rewrite: longer names untouched", out[5] = "u = mystream~new('z')")
t~check("rewrite: count reported", runner~lastRewriteCount = 2)

/* --- sockets: RxSock CALL route --- */
plan = .FaultPlan~new
plan~when("socket.send")~onOccurrence(2)~fail(.Fault~socketClosed)
mgr = .FaultSecurityManager~new(plan)
runner = .FaultRunner~new(mgr)
rc = runner~runFile("../examples/socket_client.rex", "18766")
t~check("socket RxSock: second send closed for real", ,
        mgr~injectedCount = 1)

/* --- sockets: socket.cls METHOD route --- */
plan = .FaultPlan~new
plan~when("socket.send")~onOccurrence(2)~fail(.Fault~socketClosed)
mgr = .FaultSecurityManager~new(plan)
runner = .FaultRunner~new(mgr)
options = .Directory~new
options~protectClasses = .array~of("SOCKET")
rc = runner~runFile("../examples/socket_client_cls.rex", "18766", options)
t~check("socket.cls: second send closed via METHOD checkpoint", ,
        mgr~injectedCount = 1 & runner~lastProtectedCount > 0)


/* --- fault controller loading: script, name, file, failure --- */
mgr = .FaultSecurityManager~new(.FaultPlan~new)
ctl = mgr~loadController("../examples/controllers/disk_full.ctl")
t~check("controller script loads with one plan rule", ,
        ctl~plan~rules~items = 1)
runner = .FaultRunner~new(mgr)
call writeFile "t-in.txt", "the quick brown fox" || "0a"x
rc = runner~runFile("../examples/transform_file.rex", "t-in.txt output.txt")
t~check("controller script faults the write at 10 bytes", ,
        readFile("output.txt")~length = 10)

ctl = .FaultControllerLoader~loadName("disk_full", ,
        .array~of("../examples/controllers"))
t~check("controller loads by bare name", ctl~name = "disk_full.ctl")

mgr = .FaultSecurityManager~new(.FaultPlan~new)
ctl = mgr~loadController("../examples/controllers/gemnet_controller.cls", ,
                         .nil, .array~of("bind-fails"))
t~check("controller file loads with scenario argument", ,
        ctl~scenario = "bind-fails")

t~check("unknown controller name raises, never silently passes", ,
        loadFails("no_such_controller_xyz"))
call writeFile "t-bad.ctl", "when stream.write frobnicate fail diskFull" || "0a"x
t~check("bad controller script raises with line context", ,
        loadFails("t-bad.ctl"))

/* --- live arming: schedule a fault while the program runs --- */
plan = .FaultPlan~new
plan~when("socket.recv")~onOccurrence(1)~fail(.Fault~delay(400))
mgr = .FaultSecurityManager~new(plan)
ctl = mgr~loadController(.FaultController)
ctl~plan~when("socket.recv")~onOccurrence(1)~fail(.Fault~delay(400))
say ctl~schedule(100, "arm socket.send socketClosed")
runner = .FaultRunner~new(mgr)
rc = runner~runFile("../examples/socket_client.rex", "18766")
t~check("live scheduled arm closes the second send", ,
        mgr~injectedCount >= 2)

/* --- closeLive unblocks a parked accept --- */
mgr = .FaultSecurityManager~new(.FaultController)
ctl = mgr~controller
say ctl~schedule(300, "close-live socket*")
runner = .FaultRunner~new(mgr)
options = .Directory~new
options~protectClasses = .array~of("SOCKET")
src = .array~of( ,
  "srv = .Socket~new", ,
  "srv~setOption('SO_REUSEADDR', 1)", ,
  "srv~bind(.InetAddress~new('127.0.0.1', 18767))", ,
  "srv~listen(2)", ,
  "client = srv~accept", ,
  "if client = .nil then return 5", ,
  "return 6", ,
  "::requires 'socket.cls'")
rc = runner~runSource("close-live-accept", src, "", options)
t~check("closeLive unblocks accept, which returns .nil", rc = 5)

/* --- gemnet under a loaded controller --- */
do scenario over .array~of("none", "connect-fails", "send-closes")
  mgr = .FaultSecurityManager~new(.FaultPlan~new)
  ctl = mgr~loadController("../examples/controllers/gemnet_controller.cls", ,
                           .nil, .array~of(scenario))
  runner = .FaultRunner~new(mgr)
  options = .Directory~new
  options~protectClasses = .array~of("SOCKET")
  rc = runner~runFile("../examples/gemnet.rex", "", options)
  if scenario = "none" then ,
    t~check("gemnet no fault: rc 0, nothing injected", ,
            rc = 0 & mgr~injectedCount = 0)
  if scenario = "connect-fails" then ,
    t~check("gemnet connect-fails: connect and accept faulted", ,
            rc = 0 & mgr~injectedCount = 2)
  if scenario = "send-closes" then ,
    t~check("gemnet send-closes: ping send closed for real", ,
            rc = 0 & mgr~injectedCount = 1)
  call SysSleep 0.3
end

say ""
say t~passed "passed," t~failed "failed"
server~stop
exit t~failed

blewUp:
  say "SYNTAX in tests:" condition("O")~message
  say "line" sigl
  exit 99

::class Tester
::method init
  expose passed failed
  passed = 0
  failed = 0
::attribute passed get
::attribute failed get
::method check
  expose passed failed
  use arg name, ok
  if ok then do
    passed = passed + 1
    say "ok -" name
  end
  else do
    failed = failed + 1
    say "FAIL -" name
  end

::class SecretGuard subclass FaultInjector
::method decide
  use arg event
  if event~kind = "stream.write", \event~data~isNil, ,
     event~data~pos("SECRET") > 0 then return .Fault~diskFull
  return .nil

::class EchoServer
::method init
  expose listenSock
  use arg port
  listenSock = SockSocket("AF_INET", "SOCK_STREAM", "IPPROTO_TCP")
  addr.!family = "AF_INET"
  addr.!port = port
  addr.!addr = "127.0.0.1"
  call SockSetSockOpt listenSock, "SOL_SOCKET", "SO_REUSEADDR", 1
  rc = SockBind(listenSock, "addr.!")
  if rc \= 0 then raise syntax 98.948 array ("echo server bind failed")
  call SockListen listenSock, 5
::method startServing
  self~start("serve")
::method stop
  expose listenSock
  /* Shutdown first: close alone does not wake a thread parked in
   * accept on Linux, and the process then never exits. */
  call SockShutDown listenSock, 2
  call SockClose listenSock
::method serve unguarded
  expose listenSock
  do forever
    conn = SockAccept(listenSock)
    if conn = -1 then return
    do forever
      got = SockRecv(conn, "buf", 4096)
      if got <= 0 then leave
      call SockSend conn, "PONG" buf
    end
    call SockClose conn
  end

::routine writeFile
  use arg name, data
  s = .stream~new(name)
  s~open("write replace")
  s~charout(data)
  s~close
::routine readFile
  use arg name
  s = .stream~new(name)
  if s~query("exists") = "" then return ""
  s~open("read")
  data = s~charin(1, s~chars)
  s~close
  return data
::routine loadFails
  use arg source
  signal on syntax name failed
  mgr = .FaultSecurityManager~new(.FaultPlan~new)
  ctl = mgr~loadController(source)
  return .false
  failed:
    return .true
::routine deleteFile
  use arg name
  call SysFileDelete name
::requires "../faultinject.cls"
