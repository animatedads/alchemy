/* Internet destination routing. DNS answers are evidence, never release authority.
 * Native ooSockets P21 DNS lookup; no shell, external MTA or DNS subprocess.
 */
::class SmtpMxDns public
::method lookup
  use strict arg domain
  signal on syntax name unavailable
  records=.Network~lookup(domain,"MX",15)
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
  expose connectTimeout readTimeout writeTimeout localAddress
  use strict arg connectTimeout=30,readTimeout=300,writeTimeout=300,localAddress=""
  if connectTimeout<=0 | readTimeout<=0 | writeTimeout<=0 then raise syntax 88.900 array("SMTP socket timeouts must be positive")
::method connect
  expose connectTimeout readTimeout writeTimeout localAddress
  use strict arg hop
  signal on any name failed
  socket=.TCPSocket~new(hop~host,hop~port,connectTimeout,localAddress)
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

::requires "oosockets.cls"
::requires "SmtpOutboundDispatcher.cls"

::requires "SmtpSocketProviderBinding.cls"
