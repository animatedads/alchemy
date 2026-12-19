/* Loopback-only witness. Synthetic geography and native lab adapters only. */
parse arg family transport port
if family<>'4' & family<>'6' then exit 2
if transport<>'UDP' & transport<>'TCP' then exit 2
if \datatype(port,'W') then exit 2
if port<1024 | port>65535 then exit 2
file=.stream~new('fixtures/lab.zone'); file~open('READ'); zone=file~linein
rows=.array~new
do i=1 to 13; rows~append(file~linein); end
file~close
lf='0a'x
m='DNSGEO1'||lf||'PREFIX 4 127.0.0.2/32 UK'||lf||'PREFIX 4 127.0.0.3/32 US'||lf||'PREFIX 4 127.0.0.4/32 BLOCK'||lf||'PREFIX 6 ::1/128 US'||lf
do id over .array~of('UK','US')
  m||='VIEW '||id||lf
  do line over rows
    if word(line,1)=='www.example.test.' & word(line,2)=='1' then do
      ip='192.0.2.10'; if id=='US' then ip='198.51.100.10'
      line='www.example.test. 1 30' c2x(.DnsRdata~ipv4(ip))
    end
    m||=line||lf
  end
  m||='END'||lf
end
v=.directory~new; v['geoMaterial']=m; v['geoRoutes']=.directory~new
v['geoRoutes']['DEFAULT']='UK'; v['geoRoutes']['UK']='UK'; v['geoRoutes']['US']='US'
s=.DnsGeoGenerationCompiler~new~compile(zone,v)
if s==.nil then exit 3
if family='4' then do
  provider=.SocketProvider~new(.RegisteredSocketAddressProvider~new)
  if transport='UDP' then do
    provider~registerBinding('UDP',.RxSockUdpBinding~new)
    listener=provider~listenerAt(.SocketAddresses~udp('127.0.0.1',port))
  end
  else do
    provider~registerBinding('TCP',.RxSockTcpBinding~new)
    listener=provider~listenerAt(.SocketAddresses~tcp('127.0.0.1',port),8)
  end
end
else do
  if transport='UDP' then do
    listener=.Socket6~new('SOCK_DGRAM','IPPROTO_UDP')
    if listener~string<0 then exit 3
    if listener~setV6Only(1)<>0 then exit 3
    if listener~bind(.Inet6Address~new('::1',port))<>0 then exit 3
  end
  else do
    provider=.SocketSelector~new(.RegisteredSocketAddressProvider~new)
    .RxSock6SocketProviderFactory~install(provider)
    listener=provider~listenerAt(.Inet6SocketAddress~new(.Inet6Address~new('::1',port),'dns.lab6'),8)
  end
end
if listener==.nil then exit 3
say 'LAB DNS GEO' family transport port
if transport='TCP' then do
  bounded=.DnsBoundedTcpSession~new
  do forever
    peer=listener~accept
    if peer==.nil then iterate
    deadline=.DnsLabDeadlinePeer~new(peer)
    identity=deadline~peerAddress
    if identity<>.nil then result=bounded~serve(deadline,.DnsPeerView~new(s,identity[1],identity[2]))
    peer~close
  end
end
if family='4' then do
  do forever
    d=listener~recvFrom(65535,1)
    if d==.nil then iterate
    r=s~answerFrom(d[1],.false,'4',d[2])
    if r<>.nil then sent=listener~sendTo(r,d[2],d[3])
  end
end
else do forever
  d=DnsLabRecv6(listener~string)
  if d==.nil then iterate
  if d==-1 then exit 4
  r=s~answerFrom(d[1],.false,'6',d[2])
  if r<>.nil then sent=DnsLabSend6(listener~string,r,d[2],d[3],d[4],d[5])
end
::requires 'DnsGeoGenerationCompiler.cls'
::requires 'DnsPeerView.cls'
::requires 'DnsBoundedTcpSession.cls'
::requires 'DnsLabDeadlinePeer.cls'
::requires 'SocketProvider.cls'
::requires 'RxSockSocketBinding.cls'
::requires 'RxSockUdpBinding.cls'
::requires 'RxSock6SocketBinding.cls'
::requires 'dns_lab_udp6' LIBRARY
