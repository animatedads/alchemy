/* Exercise the actual SocketProvider TCP binding and its TLS raw-socket seam. */
parse arg port
sockets=.SocketProvider~new(.RegisteredSocketAddressProvider~new)
sockets~registerBinding(.SocketTransportKind~TCP,.RxSockTcpBinding~new)
connector=.SmtpPlatformSocketConnector~new(sockets,"smtp.relay")
hop=.FixtureHop~new(port)
r=connector~connect(hop)
if \r~ok then do; say "FAIL connect" r~code; exit 1; end
endpoint=r~value
raw=endpoint~raw
if raw==.nil then do; say "FAIL raw socket"; exit 2; end
reads=.array~of(raw); writes=.array~new; excepts=.array~of(raw)
ready=raw~select(reads,writes,excepts,5)
if ready==.nil then do; say "FAIL select"; exit 3; end
if ready<1 then do; say "FAIL readiness"; exit 4; end
if endpoint~recv(32)<>"SMTP-READY" then do; say "FAIL greeting"; exit 5; end
if endpoint~send("SMTP-ACK")<>8 then do; say "FAIL send"; exit 6; end
endpoint~close
say "PASS native SocketProvider TCP and raw readiness"

::class FixtureHop
::attribute connectAddress get
::attribute port get
::method init
  expose connectAddress port
  use strict arg port
  connectAddress="127.0.0.1"
::method key
  expose port
  return "fixture:"||port
::requires "src/SmtpSocketProviderBinding.cls"
::requires "RxSockSocketBinding.cls"
