/* DNS for outbound mail: MX and A, by the system's own resolver (libc res_query, /etc/resolv.conf) through Foreign Runtime.
 * No helper library to compile and no ooSockets: an MI has neither.  The answer is parsed here.
 * Results as SmtpMxDns gives them: DNS_NXDOMAIN (final), DNS_TEMPORARY, or the records (none: the name has no such record).
 * Architecture: Tom Dyer.  Code: Claude (Opus 5.6), 23 Dec 2026, dev9. */
::class SmtpResolver public
::constant SIZE 65535
::method init
  expose lib
  use strict arg bridgeDirectory
  lib=.foreign~load(bridgeDirectory||"/libc_resolver.bridge.json")
/* the MX records of a domain: objects with PREFERENCE and HOST */
::method lookup unguarded
  use strict arg domain
  return self~query(domain,15)
/* the IPv4 addresses of a host: strings */
::method addresses unguarded
  use strict arg host
  return self~query(host,1)
::method query private unguarded
  expose lib
  use strict arg name,type
  answer=.nil
  signal on any name failed
  answer=.foreign~buffer(self~SIZE)
  ignore=lib~res_query(name,1,type,answer,self~SIZE)
  raw=answer~bytes; answer~close; answer=.nil
  /* res_query says -1 for "no such name", "no such record" and "no reply" alike; the reply's own header tells them apart.
     A buffer that is still empty is no reply. */
  if raw~substr(3,1)~bitAnd("80"x)\=="80"x then return .SmtpResult~failure("DNS_TEMPORARY",name)
  rcode=raw~substr(4,1)~bitAnd("0f"x)~c2d
  if rcode=3 then return .SmtpResult~failure("DNS_NXDOMAIN",name)
  if rcode<>0 | raw~substr(3,1)~bitAnd("02"x)=="02"x then return .SmtpResult~failure("DNS_TEMPORARY",name)
  return .SmtpResult~success(self~records(raw,type),"DNS_ANSWER")
failed:
  if answer<>.nil then answer~close
  return .SmtpResult~failure("DNS_TEMPORARY",name)
::method records class
  use strict arg raw,type
  records=.array~new; at=13
  do raw~substr(5,2)~c2d; at=self~nameAt(raw,at)[2]+4; end
  do raw~substr(7,2)~c2d
    at=self~nameAt(raw,at)[2]
    if at+9>raw~length then raise syntax 88.900 array("DNS answer cut short")
    kind=raw~substr(at,2)~c2d; class=raw~substr(at+2,2)~c2d; size=raw~substr(at+8,2)~c2d; at+=10
    if at+size-1>raw~length then raise syntax 88.900 array("DNS answer cut short")
    if kind=type & class=1 then select
      when type=15 & size>2 then records~append(.SmtpMxDnsRecord~new(raw~substr(at,2)~c2d,self~nameAt(raw,at+2)[1]))
      when type=1 & size=4 then records~append(raw~substr(at,1)~c2d"."raw~substr(at+1,1)~c2d"."raw~substr(at+2,1)~c2d"."raw~substr(at+3,1)~c2d)
      otherwise raise syntax 88.900 array("DNS record malformed")
    end
    at+=size
  end
  return records
::method records unguarded
  forward to (self~class)
/* the name at a position and the position after it; the root is "." */
::method nameAt class
  use strict arg raw,at
  name=""; after=0; jumps=0
  do forever
    n=raw~substr(at,1)~c2d
    if at>raw~length then raise syntax 88.900 array("DNS name malformed")
    if n=0 then do; at+=1; leave; end
    if n>=192 then do
      jumps+=1; if jumps>32 then raise syntax 88.900 array("DNS name malformed")
      if after=0 then after=at+2
      at=raw~substr(at,2)~c2d-49152+1; iterate
    end
    if n>63 then raise syntax 88.900 array("DNS name malformed")
    if name\=="" then name||="."
    name||=raw~substr(at+1,n); at+=n+1
    if name~length>255 then raise syntax 88.900 array("DNS name malformed")
  end
  if after=0 then after=at
  if name=="" then name="."
  return .array~of(name,after)
/* An address that mail may be sent to: a public one.  Whoever owns a domain chooses its MX, also "127.0.0.1" or an address
 * inside our own network. */
::method isPublic class
  use strict arg address
  parse var address a "." b "." c "." d
  do part over .array~of(a,b,c,d); if \part~datatype("W") then return .false; if part<0 | part>255 | part\==part+0 then return .false; end
  if a=0 | a=10 | a=127 | a>=224 then return .false
  if a=100 & b>=64 & b<=127 then return .false
  if a=169 & b=254 then return .false
  if a=172 & b>=16 & b<=31 then return .false
  if a=192 & (b=168 | (b=0 & (c=0 | c=2)) | (b=88 & c=99)) then return .false
  if a=198 & (b=18 | b=19 | (b=51 & c=100)) then return .false
  if a=203 & b=0 & c=113 then return .false
  return .true
::method close
  expose lib
  if lib<>.nil then do; lib~close; lib=.nil; end

/* TCP to the next mail server, with a limit on connecting and on each wait for a line. */
::class SmtpTimedTcpConnector subclass SmtpSocketConnector public
::method init
  expose connectSeconds idleSeconds
  use strict arg connectSeconds=20,idleSeconds=120
::method connect unguarded
  expose connectSeconds idleSeconds
  use strict arg hop
  socket=.Socket~new
  signal on any name failed
  socket~ioctl("FIONBIO",1)
  rc=socket~connect(.InetAddress~new(hop~connectAddress,hop~port))
  if rc<0 then do
    if wordpos(socket~errno~string~upper,"EINPROGRESS EWOULDBLOCK EAGAIN")=0 then signal failed
    n=socket~select(.array~new,.array~of(socket),.array~of(socket),connectSeconds)
    if n==.nil then signal failed
    if n<=0 then signal failed
    if socket~getOption("SO_ERROR")<>0 then signal failed
  end
  socket~ioctl("FIONBIO",0)
  return .SmtpResult~success(.SmtpTimedTcpEndpoint~new(socket,idleSeconds),"TCP_CONNECTED")
failed:
  socket~close
  return .SmtpResult~failure("NEXT_HOP_CONNECT_FAILED",hop~host)
::class SmtpTimedTcpEndpoint
::attribute raw get
::method init
  expose raw idleSeconds
  use strict arg raw,idleSeconds
::method recv
  expose raw idleSeconds
  use strict arg n
  ready=raw~select(.array~of(raw),.array~new,.array~of(raw),idleSeconds)
  if ready==.nil then return .nil
  if ready<=0 then return .nil
  return raw~recv(n)
::method send
  expose raw
  use strict arg data
  return raw~send(data)
::method close
  expose raw
  return raw~close

::requires "SmtpMxRouting.cls"
::requires "SmtpSocketProviderBinding.cls"
::requires "socket.cls"
::requires "foreign.cls"
