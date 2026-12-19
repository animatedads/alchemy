/* Socket send reports bytes written. Exercise partial and stalled writes. */
sock = .FakeSocket~new(3)
stream = .QueueSocketByteStream~new(sock, .FakeReader~new)
remaining = stream~charOut("abcdefghi")
if remaining \= 0 | sock~written \== "abcdefghi" then exit 1
stalled = .QueueSocketByteStream~new(.FakeSocket~new(0), .FakeReader~new)
signal on notready name stalledWrite
ignored = stalled~charOut("x")
say "FAIL stalled write accepted"
exit 1
stalledWrite:
signal off notready
if left(stalled~description, 19) \== "SOCKET_WRITE_FAILED" then exit 1
say "PASS socket byte-stream partial and stalled writes"
exit 0
::class FakeSocket
::attribute written get
::method init
  expose limit written
  use strict arg limit
  written = ""
::method send
  expose limit written
  use strict arg bytes
  count = min(limit, bytes~length)
  written ||= bytes~left(count)
  return count
::attribute errno get
::class FakeReader
::method close
  return .true
::requires "QueueSocketByteStream.cls"
