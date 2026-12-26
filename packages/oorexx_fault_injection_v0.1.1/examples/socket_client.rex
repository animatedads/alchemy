/* socket_client.rex - plain RxSock client, no fault code in it.
 * Usage: rexx socket_client.rex PORT
 * Sends two PINGs to an echo server and prints what comes back,
 * checking return codes the way socket programs have to.
 */
parse arg port
call RxFuncAdd "SockLoadFuncs", "rxsock", "SockLoadFuncs"
call SockLoadFuncs
sock = SockSocket("AF_INET", "SOCK_STREAM", "IPPROTO_TCP")
say "socket:" sock
addr.!family = "AF_INET"
addr.!port = port
addr.!addr = "127.0.0.1"
say "connect:" SockConnect(sock, "addr.!")
do i = 1 to 2
  sent = SockSend(sock, "PING" i || "0a"x)
  say "send" i "returned" sent
  if sent = -1 then do
    say "send failed, giving up"
    leave
  end
  got = SockRecv(sock, "buf", 100)
  say "recv" i "returned" got "["buf~strip("T", "0a"x)"]"
  if got <= 0 then do
    say "recv failed or closed, giving up"
    leave
  end
end
say "close:" SockClose(sock)
exit 0
