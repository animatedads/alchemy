/* Private loopback test peer, no authentication or application data. */
parse arg mode portFileOrNumber
if mode == "CLIENT" then do
  sock = .Socket~new("AF_INET","SOCK_STREAM",0)
  if sock~connect(.InetAddress~new("127.0.0.1",portFileOrNumber)) \= 0 then exit 2
  call SysSleep 6
  ignore = sock~close
end
else if mode == "SERVER" then do
  listener = .Socket~new("AF_INET","SOCK_STREAM",0)
  if listener~bind(.InetAddress~new("127.0.0.1",0)) \= 0 then exit 3
  if listener~listen(4) \= 0 then exit 4
  call lineout portFileOrNumber,listener~getSockName~port
  call lineout portFileOrNumber
  sock = listener~accept
  if sock == .nil then exit 5
  call SysSleep 6
  ignore = sock~close
  ignore = listener~close
end
else exit 6
exit 0
::requires "socket.cls"
