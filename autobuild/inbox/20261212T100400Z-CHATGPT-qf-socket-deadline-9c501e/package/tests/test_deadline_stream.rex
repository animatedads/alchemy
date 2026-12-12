/* Actual private loopback sockets; test-only clock is wall time.
 * Production must inject a qualified monotonic provider. */
numeric digits 30
checks = 0
use arg clock = .nil
if clock == .nil then clock = .FixtureClock~new
listener = .Socket~new('AF_INET','SOCK_STREAM',0)
call check listener~bind(.InetAddress~new('127.0.0.1',0)) = 0,'bind'
call check listener~listen(4)=0,'listen'
port = listener~getSockName~port
/* Silence: first read must expire without waiting for peer close. */
call pair
stream = .QueueSocketDeadlineStream~new(server,clock,150)
call check readFailed(stream,8),'silent read fails'
call check stream~description == 'SESSION_DEADLINE','silent deadline'
call check readFailed(stream,8),'failed stream cannot resume'
call check stream~close,'close timed-out stream'
ignore = client~close
/* Partial header already available must not restart the budget. */
call pair
stream = .QueueSocketDeadlineStream~new(server,clock,180)
call check client~send('0000') = 4,'partial bytes sent'
call check readFailed(stream,8),'partial read fails'
call check stream~description == 'SESSION_DEADLINE','partial deadline'
ignore = stream~close; ignore = client~close
/* A successful first read does not reset the session budget. */
call pair
stream = .QueueSocketDeadlineStream~new(server,clock,180)
call check client~send('12345678') = 8,'complete header sent'
call check stream~charIn(,8) == '12345678','complete header read'
call SysSleep 0.22
call check readFailed(stream,1),'expired session rejects another read'
call check stream~description == 'SESSION_DEADLINE','shared deadline'
ignore = stream~close; ignore = client~close
/* Backpressure: peer deliberately reads nothing. */
call pair
ignore = server~setOption('SO_SNDBUF',4096)
ignore = client~setOption('SO_RCVBUF',4096)
stream = .QueueSocketDeadlineStream~new(server,clock,200)
call check writeFailed(stream,'x'~copies(8388608)),'backpressure fails'
call check stream~description == 'SESSION_DEADLINE','write deadline'
ignore = stream~close; ignore = client~close
/* A regressing or unavailable clock must fail closed, not extend a budget. */
call pair
stream = .QueueSocketDeadlineStream~new(server,.RollbackClock~new,200)
call check readFailed(stream,1),'clock rollback fails'
call check stream~description == 'MONOTONIC_CLOCK_FAILED','rollback evidence'
ignore = stream~close; ignore = client~close
/* Subsequent healthy binary connection still works. */
call pair
stream = .QueueSocketDeadlineStream~new(server,clock,1000)
payload = '410042ff'x
call check client~send(payload)=4,'binary send'
call check stream~charIn(,4)==payload,'binary exact read'
call check stream~charOut(payload)=0,'binary exact write'
call check client~recv(4)==payload,'binary reply'
call check stream~close,'healthy close'
call check stream~close,'idempotent close'
ignore = client~close
/* Exercise the existing QueueSocketFramer, unchanged frame format. */
framer = .QueueSocketFramer~new
call pair
stream = .QueueSocketDeadlineStream~new(server,clock,180)
call check client~send('00000004ab')=10,'partial framed body sent'
received = framer~receiveFrame(stream)
call check \received~ok,'partial body rejected by framer'
call check received~code == 'SOCKET_READ_FAILED','framer read failure'
call check received~detail == 'SESSION_DEADLINE','framer deadline evidence'
ignore = stream~close; ignore = client~close
call pair
stream = .QueueSocketDeadlineStream~new(server,clock,1000)
call check client~send('00000004'||payload)=12,'complete frame sent'
received = framer~receiveFrame(stream)
call check received~ok,'framer read succeeds'
call check received~value == payload,'framed binary preserved'
sent = framer~sendFrame(stream,payload)
call check sent~ok,'framer write succeeds'
call check client~recv(12)==('00000004'||payload),'wire format preserved'
ignore = stream~close; ignore = client~close; ignore = listener~close
say 'PASS bounded loopback stream checks='checks
exit 0
pair:
  client = .Socket~new('AF_INET','SOCK_STREAM',0)
  call check client~connect(.InetAddress~new('127.0.0.1',port))=0,'connect'
  server = listener~accept
  call check server \== .nil,'accept'
  return
readFailed: procedure
  use strict arg stream,count
  signal on notready name failed
  bytes = stream~charIn(,count)
  return .false
failed:
  return .true
writeFailed: procedure
  use strict arg stream,bytes
  signal on notready name failed
  ignore = stream~charOut(bytes)
  return .false
failed:
  return .true
check: procedure expose checks
  use strict arg yes,label
  if \yes then do; say 'FAIL' label; exit 1; end
  checks += 1
  return
::requires 'QueueSocketDeadlineStream.cls'
::requires 'ObjectQueueSocketTransport.cls'
::class FixtureClock
::method monotonicNanos
  numeric digits 30
  return time('F')*1000
::class RollbackClock
::method init
  expose n
  n = 2
::method monotonicNanos
  expose n
  n -= 1
  return n
