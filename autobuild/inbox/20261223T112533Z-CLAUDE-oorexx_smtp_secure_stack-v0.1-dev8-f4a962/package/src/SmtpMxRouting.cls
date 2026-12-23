/* Internet destination routing. DNS answers are evidence, never release authority.
 * Native ooSockets P21 or Foreign Runtime system DNS; no DNS subprocess.
 */
::class SmtpMxDns public
::attribute profile get
::method init
  expose network foreignDns profile
  use strict arg bridgeDirectory=.nil
  p=.Package~new("oosockets.cls")
  network=p~publicClasses["NETWORK"]
  foreignDns=.nil
  if network<>.nil then if network~hasMethod("LOOKUP") then do
    profile="oosockets.network"
    return
  end
  network=.nil
  if bridgeDirectory==.nil then bridgeDirectory=value("RF_SMTP_BRIDGE_DIR",,"ENVIRONMENT")
  if bridgeDirectory="" then bridgeDirectory="bridge"
  foreignDns=.SmtpForeignMxDns~new(bridgeDirectory)
  profile=foreignDns~profile
::method lookup
  expose network foreignDns
  use strict arg domain
  if foreignDns<>.nil then return foreignDns~lookup(domain)
  signal on syntax name unavailable
  records=network~lookup(domain,"MX",15)
  return .SmtpResult~success(records,"DNS_MX")
unavailable:
  c=condition("O")
  if c~additional<>.nil then do
    if c~additional~items>=2 then if c~additional[2]=="NXDOMAIN" then
      return .SmtpResult~failure("DNS_NXDOMAIN",domain)
  end
  detail=condition("D")
  if c~additional<>.nil then if c~additional~items>=1 then detail=c~additional[1]
  return .SmtpResult~failure("DNS_TEMPORARY",domain||": "||detail)

/* The Foreign Runtime compatibility provider is a tiny ABI wrapper over
 * libc's DNS resolver; all lookups remain native and in-process. */
::method close
  expose foreignDns
  if foreignDns<>.nil then do; foreignDns~close; foreignDns=.nil; end

::class SmtpForeignMxDns public
::attribute profile get
::method init
  expose lib fixturePort profile
  use strict arg bridgeDirectory,fixturePort=0
  if \fixturePort~datatype("W") | fixturePort<0 | fixturePort>65535 then
    raise syntax 88.900 array("invalid resolver fixture port")
  lib=.foreign~load(bridgeDirectory||"/posix_mx_resolver.bridge.json")
  profile="foreign.libresolv"
::method lookup
  expose lib fixturePort
  use strict arg domain
  buffer=.nil
  signal on any name failed
  buffer=.foreign~buffer(65536)
  rc=lib~lookup_mx(domain,fixturePort,buffer,65536)
  raw=buffer~bytes
  buffer~close; buffer=.nil
  if rc=1 then return .SmtpResult~failure("DNS_NXDOMAIN",domain)
  if rc<>0 then return .SmtpResult~failure("DNS_TEMPORARY",domain)
  e=raw~pos("00"x)
  if e=0 then return .SmtpResult~failure("DNS_TEMPORARY","unterminated DNS result")
  raw=raw~left(e-1)
  records=.array~new
  do row over raw~makeArray("0a"x)
    if row="" then iterate
    if row~words<>2 then signal failed
    records~append(.SmtpMxDnsRecord~new(row~word(1),row~word(2)))
  end
  return .SmtpResult~success(records,"DNS_MX")
failed:
  if buffer<>.nil then buffer~close
  return .SmtpResult~failure("DNS_TEMPORARY",domain)
::method close
  expose lib
  lib~close

::class SmtpMxDnsRecord public
::attribute preference get
::attribute host get
::method init
  expose preference host
  use strict arg preference,host

::class SmtpMxRoute public
::attribute host get
::attribute candidates get
::method init
  expose host candidates
  use strict arg domain,hops
  host=domain; candidates=hops
::method key
  expose host
  return "mx:"||host

::class DnsSmtpNextHopResolver subclass SmtpNextHopResolver public
::method init
  expose dns heloName port
  use strict arg heloArg,dnsArg=.nil,portArg=25
  if \portArg~datatype("W") then raise syntax 88.900 array("Invalid SMTP destination port")
  if portArg<1 | portArg>65535 then raise syntax 88.900 array("Invalid SMTP destination port")
  heloName=heloArg~string~lower; port=portArg
  if pos(".",heloName)=0 | \self~validDomain(heloName) then
    raise syntax 88.900 array("outbound EHLO requires a configured FQDN")
  dns=dnsArg; if dns==.nil then dns=.SmtpMxDns~new
::method resolve
  expose dns heloName port
  use strict arg recipient
  address=recipient~string
  if address~left(1)="<" & address~right(1)=">" then address=address~substr(2,address~length-2)
  p=address~lastPos("@")
  if p<=1 then return .SmtpResult~failure("RECIPIENT_DOMAIN_REQUIRED",recipient)
  domain=address~substr(p+1)~lower
  if \self~validDomain(domain) then return .SmtpResult~failure("RECIPIENT_DOMAIN_INVALID",domain)
  result=dns~lookup(domain)
  if \result~ok then return result
  records=result~value
  hops=.array~new
  if records~items=0 then do
    /* RFC 5321 implicit MX applies ONLY to successful empty MX answers. */
    hops~append(.SmtpNextHop~new(domain,port,heloName,.true))
    return .SmtpResult~success(.SmtpMxRoute~new(domain,hops),"DNS_IMPLICIT_MX")
  end
  ordered=.array~new
  do record over records
    exchange=record~host~lower; pref=record~preference
    if exchange="." then do
      if records~items=1 & pref=0 then return .SmtpResult~failure("DNS_NULL_MX",domain)
      return .SmtpResult~failure("DNS_TEMPORARY","invalid mixed/null MX for "||domain)
    end
    if \self~validDomain(exchange) then return .SmtpResult~failure("DNS_TEMPORARY","invalid MX exchange")
    if \pref~datatype("W") then return .SmtpResult~failure("DNS_TEMPORARY","invalid MX preference")
    if pref<0 | pref>65535 then return .SmtpResult~failure("DNS_TEMPORARY","invalid MX preference")
    ordered~append(pref~right(5,"0")||" "||exchange)
  end
  ordered~sort
  /* Shuffle equal preferences so every resolver does not hammer the same MX. */
  i=1
  do while i<=ordered~items
    j=i+1
    do while j<=ordered~items
      if ordered[j]~word(1)<>ordered[i]~word(1) then leave
      j+=1
    end
    do k=j-1 to i+1 by -1
      n=random(i,k); swap=ordered[n]; ordered[n]=ordered[k]; ordered[k]=swap
    end
    i=j
  end
  seen=.directory~new
  do item over ordered
    exchange=item~word(2)
    if seen~hasIndex(exchange) then iterate
    seen[exchange]=.true
    hops~append(.SmtpNextHop~new(exchange,port,heloName,.true))
  end
  return .SmtpResult~success(.SmtpMxRoute~new(domain,hops),"DNS_MX_RESOLVED")
::method validDomain private
  use strict arg domain
  if domain="" | domain~length>253 then return .false
  if verify(domain,"abcdefghijklmnopqrstuvwxyz0123456789.-")<>0 then return .false
  if domain~left(1)="." | domain~right(1)="." then return .false
  labels=changestr(".",domain," ")
  if pos("..",domain)>0 then return .false
  do part over labels~makeArray(" ")
    if part="" | part~length>63 | part~left(1)="-" | part~right(1)="-" then return .false
  end
  return .true

::class MxFailoverSmtpRelayTransport subclass SmtpRelayTransport public
::method init
  expose transport
  use strict arg transportArg
  transport=transportArg
::method deliver
  expose transport
  use strict arg route,message,recipients
  if \route~isA(.SmtpMxRoute) then return transport~deliver(route,message,recipients)
  /* Fail over only across explicitly pre-transaction errors. A recipient-level
     success, even with ambiguous outcomes, stops traversal of the MX list. */
  safe="NEXT_HOP_CONNECT_FAILED NEXT_HOP_GREETING_FAILED NEXT_HOP_EHLO_FAILED NEXT_HOP_STARTTLS_REQUIRED NEXT_HOP_STARTTLS_REJECTED NEXT_HOP_TLS_FAILED NEXT_HOP_TLS_EHLO_FAILED"
  last=.SmtpResult~failure("NEXT_HOP_CONNECT_FAILED","no suitable MX")
  do hop over route~candidates
    last=transport~deliver(hop,message,recipients)
    if last~ok then return last
    if wordpos(last~code,safe)=0 then return last
  end
  return last

/* Latest interpreter's address selection supports IPv4 and IPv6 and bounds
 * connect/read/write. Adapter retains the existing OpenSSL memory BIO seam. */
::class SmtpNativeTcpConnector subclass SmtpSocketConnector public
::method init
  expose connectTimeout readTimeout writeTimeout localAddress socketClass profile
  use strict arg connectTimeout=30,readTimeout=300,writeTimeout=300,localAddress=""
  if connectTimeout<=0 | readTimeout<=0 | writeTimeout<=0 then raise syntax 88.900 array("SMTP socket timeouts must be positive")
  p=.Package~new("oosockets.cls")
  socketClass=p~publicClasses["TCPSOCKET"]
  profile="oosockets.tcp"
  if socketClass==.nil then do
    socketClass=p~publicClasses["SOCKET"]
    profile="oosockets.legacy"
    if localAddress<>"" then raise syntax 88.900 array("local bind requires P21 ooSockets")
  end
  if socketClass==.nil then raise syntax 88.900 array("native ooSockets TCP class unavailable")
::attribute profile get
::method connect
  expose connectTimeout readTimeout writeTimeout localAddress socketClass profile
  use strict arg hop
  signal on any name failed
  if profile="oosockets.legacy" then socket=socketClass~new(hop~connectAddress,hop~port,connectTimeout)
  else socket=socketClass~new(hop~connectAddress,hop~port,connectTimeout,localAddress)
  socket~readTimeout=readTimeout; socket~writeTimeout=writeTimeout
  return .SmtpResult~success(.SmtpNativeTcpEndpoint~new(socket),"OOSOCKETS_CONNECTED")
failed:
  return .SmtpResult~failure("NEXT_HOP_CONNECT_FAILED",hop~host)

::class SmtpNativeTcpEndpoint public
::method init
  expose socket
  use strict arg socket
::method recv
  expose socket
  use strict arg maximum
  signal on notready name failed
  return socket~read(maximum)
failed:
  return .nil
::method send
  expose socket
  use strict arg bytes
  signal on notready name failed
  if socket~charOut(bytes)<>0 then return 0
  return bytes~length
failed:
  return 0
::method select
  expose socket
  use strict arg reads,writes,excepts,timeout
  /* The existing TLS helper only asks for one direction at a time. */
  mode="R"
  if writes~items>0 then mode="W"
  return socket~readable(timeout,mode)
::method close
  expose socket
  socket~close
  return .true
::method errno
  return 0

::requires "foreign.cls"
::requires "SmtpOutboundDispatcher.cls"

::requires "SmtpSocketProviderBinding.cls"
