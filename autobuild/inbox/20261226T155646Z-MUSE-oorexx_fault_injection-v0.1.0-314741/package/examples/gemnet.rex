/* gemnet.rex - listen on a port and connect from an unguarded method thread */
port = 15432
host = "127.0.0.1"

srv = .socket~new()
if srv = 1 then do
  say "Failed to create listener socket, errno:" srv~errno
  exit 1
end

srv~setOption("SO_REUSEADDR", 1)
addr = .inetAddress~new(host, port)

if srv~bind(addr) \= 0 then do
  say "Bind failed, errno:" srv~errno
  srv~close
  exit 1
end

if srv~listen(2) \= 0 then do
  say "Listen failed, errno:" srv~errno
  srv~close
  exit 1
end

say "Listening on" host":"port

worker = .PeerWorker~new
msg = worker~start("connectTo", host, port, "ping from unguarded thread")

clientSock = srv~accept()
if clientSock \= .nil then do
  say "Accepted connection; received:" clientSock~recv(1024)
  clientSock~send("pong")
  clientSock~close
end

say "Worker status:" msg~result
srv~close
exit 0

::class PeerWorker
::method connectTo unguarded
  use strict arg host, port, payload
  s = .socket~new()
  if s = 1 then return "socket error" s~errno
  target = .inetAddress~new(host, port)
  if s~connect(target) \= 0 then do
    rc = s~errno
    s~close
    return "connect error" rc
  end
  s~send(payload)
  reply = s~recv(1024)
  s~close
  return "reply=" || reply

::requires "socket.cls"
