/* Isolated IPv4 lab listener using the estate SocketProvider API.
   No bind to a public address; no reload, DNS UPDATE, or production credentials. */
parse arg mode port snapshotPath
if snapshotPath == "" then do; say "Usage: rexx dns_lab.rex UDP|UDP-GUARDED|TCP port snapshotPath"; exit 2; end
if \datatype(port,"W") then exit 2
if port < 1024 | port > 65535 then exit 2
snap = .DnsLabLoader~load(snapshotPath)
call RxFuncAdd "SockLoadFuncs","rxsock","SockLoadFuncs"
call SockLoadFuncs
provider = .SocketProvider~new(.RegisteredSocketAddressProvider~new)
mode = translate(mode)
guard = .nil
if mode == "UDP-GUARDED" then do
  mode = "UDP"
  guard = .DnsUdpGuard~new
  call time "R"
end
select
  when mode = "UDP" then do
    provider~registerBinding("UDP",.RxSockUdpBinding~new)
    listener = provider~listenerAt(.SocketAddresses~udp("127.0.0.1",port))
    if listener == .nil then exit 3
    say "LAB UDP 127.0.0.1:"port
    do forever
      datagram = listener~recvFrom(65535,1)
      if datagram == .nil then iterate
      response = snap~answer(datagram[1])
      if guard <> .nil then response = guard~filter("4",datagram[2],datagram[1],response,time("E"))
      if response == .nil then iterate
      sent = listener~sendTo(response,datagram[2],datagram[3])
    end
  end
  when mode = "TCP" then do
    provider~registerBinding("TCP",.RxSockTcpBinding~new)
    listener = provider~listenerAt(.SocketAddresses~tcp("127.0.0.1",port),8)
    if listener == .nil then exit 3
    say "LAB TCP 127.0.0.1:"port
    do forever
      peer = listener~accept
      if peer == .nil then iterate
      /* One connection at a time by design. Never externally expose this lab loop;
         a production event-runtime adapter must enforce deadlines and admission. */
      .DnsTcpSession~serve(peer,snap)
      peer~close
    end
  end
  otherwise exit 2
end
exit 0

::requires "DnsLabLoader.cls"
::requires "SocketProvider.cls"
::requires "RxSockUdpBinding.cls"
::requires "RxSockSocketBinding.cls"

::requires "DnsTcpSession.cls"

::requires "DnsUdpGuard.cls"
