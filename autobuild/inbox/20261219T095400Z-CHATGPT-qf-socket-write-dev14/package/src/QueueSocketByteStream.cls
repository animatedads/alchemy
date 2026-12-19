/* Architecture Tom Dyer. Implementation ChatGPT.
 * Own the connected socket and count bytes from Socket~send directly.
 * The read side retains StreamSocket buffering. */
::class QueueSocketByteStream public
::attribute description get
::method init
  expose sock reader description
  use strict arg sock, reader = .nil
  if reader == .nil then reader = .StreamSocket~new(sock)
  description = "READY:"
::method charIn
  expose reader
  use strict arg start = 0, count = 1
  return reader~charIn(start, count)
::method charOut
  expose sock description
  use strict arg bytes = "", start = 0
  offset = 1
  do while offset <= bytes~length
    wrote = sock~send(bytes~substr(offset, min(65536, bytes~length - offset + 1)))
    if \datatype(wrote, "W") then do
      description = "SOCKET_WRITE_INVALID"
      raise notready array("Socket") return (bytes~length - offset + 1)
    end
    if wrote <= 0 | wrote > min(65536, bytes~length - offset + 1) then do
      description = "SOCKET_WRITE_FAILED:" || sock~errno
      raise notready array("Socket") return (bytes~length - offset + 1)
    end
    offset += wrote
  end
  return 0
::method close
  expose reader
  return reader~close
::requires "streamsocket.cls"
