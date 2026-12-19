/* Architecture: Tom Dyer. Test client: ChatGPT. Only literal loopback. */
parse arg family port
call RxFuncAdd "SockLoadFuncs","rxsock","SockLoadFuncs"
call SockLoadFuncs
if family=="PORT" then do
  fd=SockSocket("AF_INET","SOCK_DGRAM",0)
  if fd<0 then exit 1
  a.!family="AF_INET"; a.!addr="127.0.0.1"; a.!port=0
  if SockBind(fd,"a.!")<0 then exit 1
  if SockGetSockName(fd,"local.!")<0 then exit 1
  say local.!port
  call SockClose fd
  exit 0
end
if \datatype(port,"W") then exit 2
if port<1024 | port>65535 then exit 2
if family<>"4" & family<>"6" then exit 2
f=.stream~new("fixtures/wire_vectors.tsv")
f~open("READ")
do while f~lines>0
  parse value f~linein with label mode query expected
  if label=="A_mixed_case" then do; aq=x2c(query); ar=x2c(expected); end
  if label=="EDNS_large" then do; lq=x2c(query); lr=x2c(expected); end
end
f~close
if family=="4" then do
  provider=.SocketProvider~new(.RegisteredSocketAddressProvider~new)
  provider~registerBinding("UDP",.RxSockUdpBinding~new)
  endpoint=provider~senderAt(.SocketAddresses~udp("127.0.0.1",port))
  if endpoint==.nil then exit 3
  if endpoint~send(aq)<>length(aq) then exit 3
  first=endpoint~recvFrom(65535,1)
  if endpoint~send(lq)<>length(lq) then exit 3
  second=endpoint~recvFrom(65535,1)
  endpoint~close
  host="127.0.0.1"
end
else do
  sock=.Socket6~new("SOCK_DGRAM","IPPROTO_UDP")
  if sock~string<0 then exit 3
  if sock~setV6Only(1)<>0 then exit 3
  if sock~bind(.Inet6Address~new("::1",0))<>0 then exit 3
  if DnsLabSend6(sock~string,aq,"::1",port,0,0)<>length(aq) then exit 3
  first=DnsLabRecv6(sock~string)
  if DnsLabSend6(sock~string,lq,"::1",port,0,0)<>length(lq) then exit 3
  second=DnsLabRecv6(sock~string)
  sock~close
  host="::1"
end
if first==.nil | second==.nil | first==-1 | second==-1 then exit 4
if first[2]\==host | first[3]<>port | second[2]\==host | second[3]<>port then exit 4
if first[1]\==ar then do; say "FAIL small A UDP" family; exit 4; end
expected=.DnsWire~header(left(lq,2),c2d(substr(lr,3,2))+512,1,0,0,1)||.DnsWire~parse(lq)["question"]||.DnsWire~opt
if second[1]\==expected then do; say "FAIL large TXT TC UDP" family; exit 4; end
/* TCP retry reaches same numeric port on same family and returns full RRset. */
if family=="4" then do
  stream=.Socket~new
  peer=.InetAddress~new("127.0.0.1",port)
end
else do
  stream=.Socket6~new("SOCK_STREAM","IPPROTO_TCP")
  peer=.Inet6Address~new("::1",port)
end
if stream~connect(peer)<>0 then exit 5
request=d2c(length(lq),2)||lq
if stream~send(request)<>length(request) then exit 5
prefix=readExact(stream,2)
if prefix==.nil then exit 5
whole=readExact(stream,c2d(prefix))
stream~close
if whole\==lr then do; say "FAIL TCP retry wire differs"; exit 5; end
say "PASS actual UDP"||family "small A, high-ratio TC and full TCP"||family "retry"
exit 0
readExact: procedure
  use strict arg sock,n
  bytes=""
  do while length(bytes)<n
    part=sock~recv(n-length(bytes))
    if part==.nil | part=="" | part==-1 then return .nil
    bytes||=part
  end
  return bytes
::requires "DnsWire.cls"
::requires "RxSockUdpBinding.cls"
::requires "socket6.cls"
::requires "dns_lab_udp6" LIBRARY
