/* socket_client_cls.rex - the same client through socket.cls.
 * Usage: rexx socket_client_cls.rex PORT
 * Faults land underneath it, at the SockSend layer, because the
 * runner attaches the manager to socket.cls's methods.
 */
parse arg port
sock = .Socket~new
say "connect:" sock~connect(.InetAddress~new("127.0.0.1", port))
do i = 1 to 2
  sent = sock~send("PING" i || "0a"x)
  say "send" i "returned" sent
  if sent = -1 then do
    say "send failed, giving up"
    leave
  end
  buf = sock~recv(100)
  if buf~isNil then do
    say "recv" i "returned .nil, giving up"
    leave
  end
  say "recv" i "["buf~strip("T", "0a"x)"]"
  if buf = "" then do
    say "recv closed, giving up"
    leave
  end
end
say "close:" sock~close
exit 0
::requires "socket.cls"
