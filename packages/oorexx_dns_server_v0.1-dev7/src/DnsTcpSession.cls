/* DNS framing shared by TCP4 and TCP6. Lab session, not a public worker pool. */
::class DnsTcpSession public
::method serve class
  use strict arg peer,snap
  do forever
    prefix = self~readExact(peer,2)
    if prefix == .nil then return
    n = c2d(prefix)
    if n < 12 then return
    packet = self~readExact(peer,n)
    if packet == .nil then return
    response = snap~answer(packet,.true)
    if response == .nil then return
    if peer~sendAll(d2c(length(response),2)||response) <> length(response)+2 then return
  end
  return
::method readExact class private
  use strict arg peer,n
  result = ""
  do while length(result) < n
    chunk = peer~recv(n-length(result))
    if chunk == .nil then return .nil
    if chunk == "" | chunk == -1 then return .nil
    result ||= chunk
  end
  return result
