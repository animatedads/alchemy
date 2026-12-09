/* Durable outbound SMTP release/dispatch.
 * Spool state schedules work only. Every dispatch re-loads the immutable
 * Storage Fabric object and re-enters SmtpService~validateRelayRelease.
 */
::class SmtpOutboundBuild public
::constant API "smtp.outbound.dispatch/0.1"

::class SmtpNextHop public
::attribute host get
::attribute port get
::attribute heloName get
::attribute requireStartTls get
::attribute connectAddress get
::attribute zonePermit get
::method init
  expose host port heloName requireStartTls connectAddress zonePermit
  use strict arg hostArg,portArg=25,heloArg="oorexx-smtpd",requireStartTlsArg=.true,connectAddressArg="",zonePermit=.nil
  host=hostArg~string; port=portArg; heloName=heloArg~string; requireStartTls=requireStartTlsArg
  connectAddress=connectAddressArg; if connectAddress="" then connectAddress=host
::method key
  expose host port
  return host||":"||port

::class SmtpNextHopResolver public
::method resolve
  use strict arg recipient
  return .SmtpResult~failure("NEXT_HOP_NOT_CONFIGURED",recipient)

::class StaticSmtpNextHopResolver subclass SmtpNextHopResolver public
::method init
  expose routes defaultHop
  use strict arg defaultHopArg=.nil
  routes=.directory~new; defaultHop=defaultHopArg
::method put
  expose routes
  use strict arg domain,hop
  routes[domain~string~lower]=hop; return self
::method resolve
  expose routes defaultHop
  use strict arg recipient
  s=recipient~string~strip("B","<>"); p=lastpos("@",s)
  if p=0 then return .SmtpResult~failure("RECIPIENT_DOMAIN_REQUIRED",recipient)
  domain=s~substr(p+1)~lower
  hop=routes[domain]; if hop==.nil then hop=defaultHop
  if hop==.nil then return .SmtpResult~failure("NEXT_HOP_NOT_FOUND",domain)
  return .SmtpResult~success(hop,"NEXT_HOP_RESOLVED")

::class SmtpRemoteReply public
::attribute code get
::attribute lines get
::method init
  expose code lines
  use strict arg codeArg,linesArg
  code=codeArg; lines=linesArg
::method classCode
  expose code
  if code="" then return 0
  return code~left(1)
::method text
  expose lines
  out=""; do i=1 to lines~items; if i>1 then out||=" | "; out||=lines[i]; end
  return out

::class SmtpRelayAttempt public
::attribute recipientResults get
::attribute remoteHost get
::attribute tlsProtocol
::attribute tlsCipher
::attribute detail get
::method init
  expose recipientResults remoteHost tlsProtocol tlsCipher detail
  use strict arg hostArg=""
  recipientResults=.directory~new; remoteHost=hostArg; tlsProtocol=""; tlsCipher=""; detail=""
::method setRecipient
  expose recipientResults
  use strict arg recipient,state,code="",detail=""
  d=.directory~new; d["state"]=state; d["code"]=code; d["detail"]=detail
  recipientResults[recipient~string]=d; return .true

::class SmtpRelayTransport public
::method deliver
  use strict arg hop,message,recipients
  return .SmtpResult~failure("RELAY_TRANSPORT_NOT_CONFIGURED")

::class SmtpClientIo public
::method init
  expose transport buffer
  use strict arg transportArg
  transport=transportArg; buffer=""
::method replaceTransport
  expose transport buffer
  use strict arg transportArg
  transport=transportArg; buffer=""; return .true
::method sendRaw
  expose transport
  use strict arg data
  off=1
  do while off<=data~length
    n=transport~send(data~substr(off))
    if n==.nil then return .false
    if n<=0 | n>data~length-off+1 then return .false
    off+=n
  end
  return .true
::method sendLine
  use strict arg line
  return self~sendRaw(line||"0d0a"x)
::method readLine
  expose transport buffer
  use strict arg maxBytes=510
  do forever
    p=buffer~pos("0d0a"x)
    if p>0 then do
      if p-1>maxBytes then return .nil
      line=buffer~left(p-1); buffer=buffer~substr(p+2); return line
    end
    if buffer~length>maxBytes+1 then return .nil
    remaining=maxBytes+2-buffer~length
    if remaining<=0 then return .nil
    chunk=transport~recv(4096~min(remaining))
    if chunk==.nil then return .nil
    if chunk="" then return .nil
    buffer||=chunk
  end
::method readReply
  use strict arg maxLines=100,maxBytes=51000
  first=self~readLine
  if first==.nil then return .nil
  if first~length<3 then return .nil
  code=first~left(3)
  if verify(code,"0123456789")<>0 then return .nil
  if code~left(1)<2 | code~left(1)>5 then return .nil
  lines=.array~new; lines~append(first); totalBytes=first~length+2
  if first~length>=4 then do
    sep=first~substr(4,1)
    if sep<>" " then if sep<>"-" then return .nil
  end
  if first~length>=4 then do
    if first~substr(4,1)="-" then do
      do forever
        if lines~items>=maxLines then return .nil
        line=self~readLine
        if line==.nil then return .nil
        totalBytes+=line~length+2
        if totalBytes>maxBytes then return .nil
        if line~length<4 then return .nil
        if line~left(3)<>code then return .nil
        sep=line~substr(4,1)
        if sep<>" " then if sep<>"-" then return .nil
        lines~append(line)
        if sep=" " then leave
      end
    end
  end
  return .SmtpRemoteReply~new(code,lines)

::class RxSockStartTlsSmtpRelayTransport subclass SmtpRelayTransport public
::method init
  expose secureProvider socketConnector
  use strict arg secureProviderArg,socketConnectorArg=.nil
  secureProvider=secureProviderArg
  if socketConnectorArg==.nil then socketConnector=.SmtpRxSockConnector~new
  else socketConnector=socketConnectorArg
::method deliver
  expose secureProvider socketConnector
  use strict arg hop,message,recipients
  attempt=.SmtpRelayAttempt~new(hop~host)
  socket=.nil; transport=.nil; accepted=.array~new; dataInFlight=.false
  signal on syntax name connectFailure
  if hop~zonePermit<>.nil then if \hop~zonePermit~check then return .SmtpResult~failure("SMTP_ZONE_ROUTE_DENIED")
  connected=socketConnector~connect(hop)
  if connected==.nil then return .SmtpResult~failure("NEXT_HOP_CONNECT_FAILED","connector returned .nil")
  if \connected~ok then return connected
  socket=connected~value
  if socket==.nil then return .SmtpResult~failure("NEXT_HOP_CONNECT_FAILED","connector returned no endpoint")
  io=.SmtpClientIo~new(socket)
  signal on syntax name transportFailure
  r=io~readReply; if r==.nil then do; socket~close; return .SmtpResult~failure("NEXT_HOP_GREETING_FAILED",self~replyText(r)); end
  if r~code<>"220" then do; socket~close; return .SmtpResult~failure("NEXT_HOP_GREETING_FAILED",self~replyText(r)); end
  if \io~sendLine("EHLO "||hop~heloName) then do; socket~close; return .SmtpResult~failure("NEXT_HOP_WRITE_FAILED"); end
  ehlo=io~readReply; if ehlo==.nil then do; socket~close; return .SmtpResult~failure("NEXT_HOP_EHLO_FAILED",self~replyText(ehlo)); end
  if ehlo~code<>"250" then do; socket~close; return .SmtpResult~failure("NEXT_HOP_EHLO_FAILED",self~replyText(ehlo)); end

  if hop~requireStartTls then do
    if \self~hasCapability(ehlo,"STARTTLS") then do; socket~close; return .SmtpResult~failure("NEXT_HOP_STARTTLS_REQUIRED"); end
    if secureProvider==.nil then do; socket~close; return .SmtpResult~failure("NEXT_HOP_TLS_PROVIDER_UNAVAILABLE"); end
    if \secureProvider~available then do; socket~close; return .SmtpResult~failure("NEXT_HOP_TLS_PROVIDER_UNAVAILABLE"); end
    if \io~sendLine("STARTTLS") then do; socket~close; return .SmtpResult~failure("NEXT_HOP_WRITE_FAILED"); end
    tr=io~readReply; if tr==.nil then do; socket~close; return .SmtpResult~failure("NEXT_HOP_STARTTLS_REJECTED",self~replyText(tr)); end
    if tr~code<>"220" then do; socket~close; return .SmtpResult~failure("NEXT_HOP_STARTTLS_REJECTED",self~replyText(tr)); end
    rawSocket=socket
    if socket~hasMethod("RAW") then rawSocket=socket~raw
    up=secureProvider~upgradeClient(rawSocket,hop~host)
    if \up~ok then do; socket~close; return .SmtpResult~failure("NEXT_HOP_TLS_FAILED",up~detail); end
    tlsSession=up~value; transport=.SecureSocketTransport~new(rawSocket,tlsSession); io~replaceTransport(transport)
    attempt~tlsProtocol=tlsSession~protocol; attempt~tlsCipher=tlsSession~cipher
    if \io~sendLine("EHLO "||hop~heloName) then do; transport~close; return .SmtpResult~failure("NEXT_HOP_WRITE_FAILED"); end
    ehlo=io~readReply; if ehlo==.nil then do; transport~close; return .SmtpResult~failure("NEXT_HOP_TLS_EHLO_FAILED",self~replyText(ehlo)); end
    if ehlo~code<>"250" then do; transport~close; return .SmtpResult~failure("NEXT_HOP_TLS_EHLO_FAILED",self~replyText(ehlo)); end
  end
  else transport=socket

  /* Preserve signed RFC5322 bytes. Negotiate the ESMTP features needed for
     those bytes, never silently downgrade or rewrite the signed message. */
  reverse=self~smtpPath(message~envelope~mailFrom,.true)
  if reverse==.nil then do; self~safeClose(transport); return self~rejectAll(attempt,recipients,"553","5.1.7 invalid reverse path"); end
  needsUtf8=self~highBytes(reverse)
  do rcpt over recipients
    forward=self~smtpPath(rcpt,.false)
    if forward==.nil then do; self~safeClose(transport); return self~rejectAll(attempt,recipients,"553","5.1.3 invalid forward path"); end
    if self~highBytes(forward) then needsUtf8=.true
  end
  content=message~content
  wireCheck=self~validateData(content)
  if \wireCheck~ok then do; self~safeClose(transport); return self~rejectAll(attempt,recipients,"554",wireCheck~detail); end
  headerEnd=content~pos("0d0a0d0a"x)
  if headerEnd>0 then if self~highBytes(content~left(headerEnd-1)) then needsUtf8=.true
  needs8bit=self~highBytes(content)
  params=""
  sizeCap=self~sizeCapability(ehlo)
  if sizeCap<>.nil then do
    if sizeCap>0 & content~length>sizeCap then do; self~safeClose(transport); return self~rejectAll(attempt,recipients,"552","5.3.4 remote SIZE limit exceeded"); end
    params||=" SIZE="||content~length
  end
  if needsUtf8 then do
    if \self~hasCapability(ehlo,"SMTPUTF8") then do; self~safeClose(transport); return self~rejectAll(attempt,recipients,"553","5.6.7 SMTPUTF8 unavailable"); end
    params||=" SMTPUTF8"
  end
  if needs8bit then do
    if \self~hasCapability(ehlo,"8BITMIME") then do; self~safeClose(transport); return self~rejectAll(attempt,recipients,"554","5.6.3 8BITMIME unavailable"); end
    params||=" BODY=8BITMIME"
  end
  if hop~zonePermit<>.nil then if \hop~zonePermit~check then do; self~safeClose(transport); return .SmtpResult~failure("SMTP_ZONE_ROUTE_DENIED"); end
  if \io~sendLine("MAIL FROM:"||reverse||params) then do; transport~close; return .SmtpResult~failure("NEXT_HOP_WRITE_FAILED"); end
  mr=io~readReply; if mr==.nil then do; transport~close; return .SmtpResult~failure("NEXT_HOP_MAIL_REPLY_MISSING"); end
  if mr~classCode<>2 then do
    state=self~replyState(mr)
    do rcpt over recipients
      attempt~setRecipient(rcpt,state,mr~code,mr~text)
    end
    ignore=self~cleanupAfterFinalReply(io,transport); return .SmtpResult~success(attempt,"REMOTE_ATTEMPT")
  end

  do rcpt over recipients
    if hop~zonePermit<>.nil then if \hop~zonePermit~check then do; self~safeClose(transport); return .SmtpResult~failure("SMTP_ZONE_ROUTE_DENIED"); end
    if \io~sendLine("RCPT TO:"||self~smtpPath(rcpt,.false)) then do; transport~close; return .SmtpResult~failure("NEXT_HOP_WRITE_FAILED"); end
    rr=io~readReply; if rr==.nil then do; transport~close; return .SmtpResult~failure("NEXT_HOP_RCPT_REPLY_MISSING"); end
    if rr~classCode=2 then accepted~append(rcpt)
    else attempt~setRecipient(rcpt,self~replyState(rr),rr~code,rr~text)
  end
  if accepted~items=0 then do; ignore=self~cleanupAfterFinalReply(io,transport); return .SmtpResult~success(attempt,"REMOTE_ATTEMPT"); end

  if hop~zonePermit<>.nil then if \hop~zonePermit~check then do; self~safeClose(transport); return .SmtpResult~failure("SMTP_ZONE_ROUTE_DENIED"); end
  if \io~sendLine("DATA") then do; transport~close; return .SmtpResult~failure("NEXT_HOP_WRITE_FAILED"); end
  dr=io~readReply; if dr==.nil then do
    do rcpt over accepted
      attempt~setRecipient(rcpt,.SmtpSpoolState~DEFERRED,"","no DATA reply")
    end
    transport~close; return .SmtpResult~success(attempt,"REMOTE_ATTEMPT")
  end
  if dr~code<>"354" then do
    state=self~replyState(dr); code=""; detail=self~replyText(dr); if dr<>.nil then code=dr~code
    do rcpt over accepted
      attempt~setRecipient(rcpt,state,code,detail)
    end
    transport~close; return .SmtpResult~success(attempt,"REMOTE_ATTEMPT")
  end
  if hop~zonePermit<>.nil then if \hop~zonePermit~check then do; self~safeClose(transport); return .SmtpResult~failure("SMTP_ZONE_ROUTE_DENIED"); end
  wire=self~dotStuff(content)
  /* The body can be retried only while the terminator has not been attempted.
     After the terminator, loss of the reply means remote acceptance is UNKNOWN. */
  if \io~sendRaw(wire) then do; self~safeClose(transport); return .SmtpResult~failure("NEXT_HOP_DATA_WRITE_FAILED"); end
  dataInFlight=.true
  if \io~sendRaw("."||"0d0a"x) then return self~uncertain(attempt,accepted,transport,"DATA terminator write failed")
  final=io~readReply
  if final==.nil then return self~uncertain(attempt,accepted,transport,"final DATA reply missing")
  if final~classCode<>2 & final~classCode<>4 & final~classCode<>5 then
    return self~uncertain(attempt,accepted,transport,"invalid final DATA reply")
  dataInFlight=.false
  state=self~replyState(final)
  do rcpt over accepted
    attempt~setRecipient(rcpt,state,final~code,final~text)
  end
  /* Final DATA reply is the transaction result. QUIT and close are cleanup
   * only.  Run them behind a local exception boundary so a cleanup exception
   * cannot replace a definitive 2xx/4xx/5xx transaction result with a generic
   * transport failure and thereby manufacture an unsafe retry. */
  ignore=self~cleanupAfterFinalReply(io,transport)
  return .SmtpResult~success(attempt,"REMOTE_ATTEMPT")
transportFailure:
  detail=condition("D")
  if dataInFlight then return self~uncertain(attempt,accepted,transport,detail)
  if transport==.nil then transport=socket
  self~safeClose(transport)
  return .SmtpResult~failure("NEXT_HOP_TRANSPORT_EXCEPTION",detail)
connectFailure:
  detail=condition("D")
  self~safeClose(socket)
  return .SmtpResult~failure("NEXT_HOP_CONNECT_FAILED",detail)
::method cleanupAfterFinalReply private
  use strict arg io,transport
  signal on syntax name cleanupFailure
  ignore=io~sendLine("QUIT")
  signal off syntax
  return self~safeClose(transport)
cleanupFailure:
  /* Remote transaction outcome is already known. Cleanup failure is
   * operational evidence only and must not change delivery semantics. */
  signal off syntax
  self~safeClose(transport)
  return .false

::method safeClose private
  use strict arg transport
  signal on syntax name failed
  if transport<>.nil then transport~close
  return .true
failed:
  return .false

::method uncertain private
  use strict arg attempt,recipients,transport,detail
  do rcpt over recipients
    attempt~setRecipient(rcpt,.SmtpSpoolState~UNCERTAIN,"DATA_OUTCOME_UNKNOWN",detail)
  end
  self~safeClose(transport)
  return .SmtpResult~success(attempt,"REMOTE_ATTEMPT")

::method rejectAll private
  use strict arg attempt,recipients,code,detail
  do rcpt over recipients
    attempt~setRecipient(rcpt,.SmtpSpoolState~FAILED,code,detail)
  end
  return .SmtpResult~success(attempt,"REMOTE_ATTEMPT")

::method smtpPath private
  use strict arg address,allowEmpty
  path=address~string
  if path="" & allowEmpty then return "<>"
  if path~left(1)="<" & path~right(1)=">" then path=path~substr(2,path~length-2)
  if path="" then do
    if allowEmpty then return "<>"
    return .nil
  end
  if path~length>254 then return .nil
  /* Disallow command/control injection. Quoted local parts with whitespace
     are not supported by this submission profile. */
  if path~pos("@")=0 then return .nil
  do i=1 to path~length
    c=path~substr(i,1)
    if c~c2d<=32 | c~c2d=127 | c="<" | c=">" then return .nil
  end
  return "<"||path||">"

::method validateData private
  use strict arg content
  if content~pos("00"x)>0 then return .SmtpResult~failure("INVALID_DATA","5.6.0 binary DATA requires BINARYMIME")
  stripped=changestr("0d0a"x,content,"")
  if stripped~pos("0a"x)>0 | stripped~pos("0d"x)>0 then return .SmtpResult~failure("INVALID_DATA","5.6.0 noncanonical DATA line endings")
  do line over content~makeArray("0d0a"x)
    if line~length>998 then return .SmtpResult~failure("INVALID_DATA","5.6.0 DATA line exceeds 998 octets")
  end
  return .SmtpResult~success
::method sizeCapability private
  use strict arg reply
  do i=2 to reply~lines~items
    if reply~lines[i]~length<8 then iterate
    text=reply~lines[i]~substr(5)~strip~upper
    if text~word(1)<>"SIZE" then iterate
    if text~words=1 then return 0
    limit=text~word(2)
    if limit~datatype("W") then if limit>=0 then return limit
  end
  return .nil
::method highBytes private
  use strict arg data
  do i=1 to data~length
    if data~substr(i,1)~c2d>127 then return .true
  end
  return .false

::method replyState private
  use strict arg reply
  if reply==.nil then return .SmtpSpoolState~DEFERRED
  if reply~classCode=2 then return .SmtpSpoolState~DELIVERED
  if reply~classCode=5 then return .SmtpSpoolState~FAILED
  return .SmtpSpoolState~DEFERRED
::method replyText private
  use strict arg reply
  if reply==.nil then return "no reply"
  return reply~text
::method hasCapability private
  use strict arg reply,name
  target=name~upper
  do i=2 to reply~lines~items
    line=reply~lines[i]
    if line~length>4 then do
      text=line~substr(5)~strip~upper
      if text=target | text~left(target~length+1)=target||" " then return .true
    end
  end
  return .false
::method dotStuff private
  use strict arg content
  data=content
  if data~left(1)="." then data="."||data
  data=changestr("0d0a2e"x,data,"0d0a2e2e"x)
  if data~right(2)<>"0d0a"x then data||="0d0a"x
  return data

::class SmtpRetryPolicy public
::attribute maxAttempts get
::method init
  expose maxAttempts
  use strict arg maxAttemptsArg=27
  maxAttempts=maxAttemptsArg
::method nextDelay
  use strict arg attempt
  select
    when attempt<=1 then return 1800
    when attempt=2 then return 3600
    when attempt=3 then return 7200
    otherwise return 14400
  end

::class SmtpOutboundDispatcher public
::method init
  expose service store resolver transport retryPolicy fence zoneGate
  use strict arg serviceArg,storeArg,resolverArg,transportArg,retryPolicyArg=.nil,fence=.nil,zoneGate=.nil
  service=serviceArg; store=storeArg; resolver=resolverArg; transport=transportArg
  if retryPolicyArg==.nil then retryPolicy=.SmtpRetryPolicy~new; else retryPolicy=retryPolicyArg
::method fenced
  expose fence
  return fence<>.nil
::method dispatch
  expose fence
  use strict arg spoolId,respectDue=.true,now=(.DateTime~new)
  if fence==.nil then return self~dispatchOwned(spoolId,respectDue,now)
  lease=.nil
  signal on any name interrupted
  guardResult=fence~acquire
  if \guardResult~ok then return guardResult
  lease=guardResult~value
  result=self~dispatchOwned(spoolId,respectDue,now)
  if \lease~release then return .SmtpResult~failure("DISPATCH_FENCE_RELEASE_FAILED")
  return result
interrupted:
  if lease<>.nil then ignore=lease~release
  /* Any handoff in progress is already journaled DISPATCHING. The next
     owner must reconcile it as UNCERTAIN, never assume a failed send. */
  return .SmtpResult~failure("DISPATCH_INTERRUPTED")
::method dispatchOwned private
  expose service store resolver transport retryPolicy zoneGate
  use strict arg spoolId,respectDue,now
  sr=store~loadSpool(spoolId); if \sr~ok then return sr
  spool=sr~value
  if spool~state=.SmtpSpoolState~DELIVERED then return .SmtpResult~success(spool,"DISPATCH_REPLAY_DELIVERED")

  states=store~recipientStates(spoolId,spool~recipients)
  pending=.array~new; waiting=.false; recovered=.false
  do rcpt over spool~recipients
    state=self~stateOf(states[rcpt~string])
    if state=.SmtpSpoolState~DISPATCHING then do
      wr=store~transitionRecipient(spoolId,rcpt,.SmtpSpoolState~UNCERTAIN,spool~attempts,"RECOVERY_IN_FLIGHT","interrupted dispatch; operator reconciliation required","")
      if \wr~ok then return .SmtpResult~failure("DURABLE_STATE_WRITE_FAILED",wr~detail)
      states[rcpt~string]=.SmtpSpoolState~UNCERTAIN; recovered=.true
      state=.SmtpSpoolState~UNCERTAIN
    end
    if state=.SmtpSpoolState~DEFERRED & respectDue then do
      if \self~isDue(states[rcpt~string],now) then do; waiting=.true; iterate; end
    end
    if state=.SmtpSpoolState~HELD & respectDue then iterate
    if state<>.SmtpSpoolState~DELIVERED & state<>.SmtpSpoolState~FAILED & state<>.SmtpSpoolState~UNCERTAIN then pending~append(rcpt)
  end
  if pending~items=0 then do
    if waiting & \recovered then return .SmtpResult~failure("NOT_DUE","recipient retry is scheduled")
    if \recovered & spool~state=.SmtpSpoolState~HELD then return .SmtpResult~failure("HELD","operator release required")
    if \recovered & spool~state=.SmtpSpoolState~UNCERTAIN then return .SmtpResult~failure("UNCERTAIN","operator reconciliation required")
    if \recovered & spool~state=.SmtpSpoolState~FAILED then return .SmtpResult~failure("FAILED","completed previously")
    return self~finalizeFromStates(spool,states)
  end

  if zoneGate<>.nil then do
    gate=store~publicZoneCheckFor(spool~objectId)
    if \gate~ok then do
      attempt=spool~attempts+1
      do rcpt over pending
        wr=store~transitionRecipient(spoolId,rcpt,.SmtpSpoolState~HELD,attempt,gate~code,gate~detail,"")
        if \wr~ok then return .SmtpResult~failure("DURABLE_STATE_WRITE_FAILED",wr~detail)
      end
      wr=store~transitionSpool(spoolId,.SmtpSpoolState~HELD,attempt,gate~code,gate~detail,"")
      if \wr~ok then return wr
      return .SmtpResult~failure("DISPATCH_RELEASE_DENIED",gate~code)
    end
  end
  mr=store~loadMessage(spool~objectId); if \mr~ok then return mr
  message=mr~value
  authenticated=self~asLogical(message~metadata["authenticated"])
  tlsActive=self~asLogical(message~metadata["tlsActive"])
  session=.SmtpSession~new("dispatch:"||spoolId,"",spool~principalId,authenticated,tlsActive)
  gate=.SmtpResult~success
  if zoneGate<>.nil then gate=zoneGate~checkMessage(message)
  if gate~ok then gate=service~validateRelayRelease(session,message,pending)
  if \gate~ok then do
    attempt=spool~attempts+1
    do rcpt over pending
      wr=store~transitionRecipient(spoolId,rcpt,.SmtpSpoolState~HELD,attempt,gate~code,gate~detail,"")
      if \wr~ok then return .SmtpResult~failure("DURABLE_STATE_WRITE_FAILED",wr~code||":"||wr~detail)
    end
    wr=store~transitionSpool(spoolId,.SmtpSpoolState~HELD,attempt,gate~code,gate~detail,"")
    if \wr~ok then return .SmtpResult~failure("DURABLE_STATE_WRITE_FAILED",wr~code||":"||wr~detail)
    message~metadata["spool.id"]=spoolId; message~metadata["spool.state"]=.SmtpSpoolState~HELD
    service~emitEvent("egress.dispatch.held",session,message,gate~code)
    return .SmtpResult~failure("DISPATCH_RELEASE_DENIED",gate~code||":"||gate~detail)
  end

  attemptNo=spool~attempts+1
  wr=store~transitionSpool(spoolId,.SmtpSpoolState~DISPATCHING,attemptNo,"","","")
  if \wr~ok then return .SmtpResult~failure("DURABLE_STATE_WRITE_FAILED",wr~code||":"||wr~detail)
  groups=.directory~new
  do rcpt over pending
    rr=.SmtpResult~success
    if zoneGate<>.nil then if \zoneGate~dnsAllowed(message,rcpt) then rr=.SmtpResult~failure("SMTP_ZONE_ROUTE_DENIED")
    if rr~ok then rr=resolver~resolve(rcpt)
    if \rr~ok then do
      state=.SmtpSpoolState~DEFERRED
      permanent="DNS_NXDOMAIN DNS_NULL_MX RECIPIENT_DOMAIN_REQUIRED RECIPIENT_DOMAIN_INVALID"
      if wordpos(rr~code,permanent)>0 | attemptNo>=retryPolicy~maxAttempts then state=.SmtpSpoolState~FAILED
      if rr~code="SMTP_ZONE_ROUTE_DENIED" then state=.SmtpSpoolState~HELD
      next=""; if state=.SmtpSpoolState~DEFERRED then next=(now+.TimeSpan~fromSeconds(retryPolicy~nextDelay(attemptNo)))~utcIsoDate
      wr=store~transitionRecipient(spoolId,rcpt,state,attemptNo,rr~code,rr~detail,next)
      if \wr~ok then return .SmtpResult~failure("DURABLE_STATE_WRITE_FAILED",wr~code||":"||wr~detail)
      if state=.SmtpSpoolState~FAILED then do
        wr=store~recordBounce(spoolId,spool~objectId,rcpt,rr~code,rr~detail)
        if \wr~ok then return .SmtpResult~failure("BOUNCE_EVIDENCE_WRITE_FAILED",wr~code||":"||wr~detail)
      end
      iterate
    end
    hop=rr~value; key=hop~key; g=groups[key]
    if g==.nil then do; g=.directory~new; g["hop"]=hop; g["recipients"]=.array~new; groups[key]=g; end
    g["recipients"]~append(rcpt)
  end

  do key over groups~allIndexes
    g=groups[key]; hop=g["hop"]; recipients=g["recipients"]
    /* Journal BEFORE handing bytes to the network. A crash/failed result
       journal cannot turn a potentially accepted transmission into a retry. */
    do rcpt over recipients
      wr=store~transitionRecipient(spoolId,rcpt,.SmtpSpoolState~DISPATCHING,attemptNo,"DISPATCHING","","")
      if \wr~ok then return .SmtpResult~failure("DURABLE_STATE_WRITE_FAILED",wr~code||":"||wr~detail)
    end
    ar=transport~deliver(hop,message,recipients)
    if \ar~ok then do
      state=.SmtpSpoolState~DEFERRED
      if attemptNo>=retryPolicy~maxAttempts then state=.SmtpSpoolState~FAILED
      if ar~code="SMTP_ZONE_ROUTE_DENIED" then state=.SmtpSpoolState~HELD
      next=""; if state=.SmtpSpoolState~DEFERRED then next=(now+.TimeSpan~fromSeconds(retryPolicy~nextDelay(attemptNo)))~utcIsoDate
      do rcpt over recipients
        wr=store~transitionRecipient(spoolId,rcpt,state,attemptNo,ar~code,ar~detail,next)
        if \wr~ok then return .SmtpResult~failure("DURABLE_STATE_WRITE_FAILED",wr~code||":"||wr~detail)
        if state=.SmtpSpoolState~FAILED then do
          wr=store~recordBounce(spoolId,spool~objectId,rcpt,ar~code,ar~detail)
          if \wr~ok then return .SmtpResult~failure("BOUNCE_EVIDENCE_WRITE_FAILED",wr~code||":"||wr~detail)
        end
      end
      iterate
    end
    a=ar~value
    message~metadata["relay.remoteHost"]=a~remoteHost; message~metadata["relay.tlsProtocol"]=a~tlsProtocol; message~metadata["relay.tlsCipher"]=a~tlsCipher
    do rcpt over recipients
      d=a~recipientResults[rcpt~string]
      if d==.nil then do
        state=.SmtpSpoolState~UNCERTAIN; code="REMOTE_RESULT_MISSING"; detail="no per-recipient result after transport handoff"
      end
      else do; state=d["state"]; code=d["code"]; detail=d["detail"]; end
      if state=.SmtpSpoolState~DEFERRED then if attemptNo>=retryPolicy~maxAttempts then state=.SmtpSpoolState~FAILED
      next=""; if state=.SmtpSpoolState~DEFERRED then next=(now+.TimeSpan~fromSeconds(retryPolicy~nextDelay(attemptNo)))~utcIsoDate
      wr=store~transitionRecipient(spoolId,rcpt,state,attemptNo,code,detail,next)
      if \wr~ok then do
        if state=.SmtpSpoolState~DELIVERED then return .SmtpResult~failure("DELIVERY_STATE_UNCERTAIN",wr~code||":"||wr~detail)
        return .SmtpResult~failure("DURABLE_STATE_WRITE_FAILED",wr~code||":"||wr~detail)
      end
      if state=.SmtpSpoolState~FAILED then do
        wr=store~recordBounce(spoolId,spool~objectId,rcpt,code,detail)
        if \wr~ok then return .SmtpResult~failure("BOUNCE_EVIDENCE_WRITE_FAILED",wr~code||":"||wr~detail)
      end
    end
  end

  states=store~recipientStates(spoolId,spool~recipients)
  outcome=self~finalizeFromStates(spool,states,attemptNo)
  message~metadata["spool.id"]=spoolId; message~metadata["spool.state"]=outcome~code
  if outcome~ok then service~emitEvent("egress.dispatch.delivered",session,message,outcome~code)
  else service~emitEvent("egress.dispatch.incomplete",session,message,outcome~code)
  return outcome
::method finalizeFromStates private
  expose store
  use strict arg spool,states,attemptNo=0
  if attemptNo=0 then attemptNo=spool~attempts
  delivered=0; failed=0; deferred=0; held=0; uncertain=0
  do rcpt over spool~recipients
    state=self~stateOf(states[rcpt~string])
    select
      when state=.SmtpSpoolState~DELIVERED then delivered+=1
      when state=.SmtpSpoolState~FAILED then failed+=1
      when state=.SmtpSpoolState~HELD then held+=1
      when state=.SmtpSpoolState~UNCERTAIN then uncertain+=1
      otherwise deferred+=1
    end
  end
  if delivered=spool~recipients~items then do
    wr=store~transitionSpool(spool~spoolId,.SmtpSpoolState~DELIVERED,attemptNo,"250","all recipients delivered","")
    if \wr~ok then return .SmtpResult~failure("DURABLE_STATE_WRITE_FAILED",wr~code||":"||wr~detail)
    return .SmtpResult~success(spool,"DELIVERED")
  end
  if uncertain>0 then do
    wr=store~transitionSpool(spool~spoolId,.SmtpSpoolState~UNCERTAIN,attemptNo,"UNCERTAIN",uncertain||" recipient(s) require reconciliation","")
    if \wr~ok then return .SmtpResult~failure("DURABLE_STATE_WRITE_FAILED",wr~code||":"||wr~detail)
    return .SmtpResult~failure("UNCERTAIN","remote outcome not confirmed; not automatically retransmitted")
  end
  /* A held recipient must not suppress an unrelated due retry. */
  if deferred>0 then do
    wr=store~transitionSpool(spool~spoolId,.SmtpSpoolState~DEFERRED,attemptNo,"DEFERRED","recipient retry pending","")
    if \wr~ok then return .SmtpResult~failure("DURABLE_STATE_WRITE_FAILED",wr~code||":"||wr~detail)
    return .SmtpResult~failure("DEFERRED","recipient retry pending")
  end
  if held>0 then do
    wr=store~transitionSpool(spool~spoolId,.SmtpSpoolState~HELD,attemptNo,"HELD","release authority denied","")
    if \wr~ok then return .SmtpResult~failure("DURABLE_STATE_WRITE_FAILED",wr~code||":"||wr~detail)
    return .SmtpResult~failure("HELD","release authority denied")
  end
  wr=store~transitionSpool(spool~spoolId,.SmtpSpoolState~FAILED,attemptNo,"FAILED",failed||" recipient(s) permanently failed","")
  if \wr~ok then return .SmtpResult~failure("DURABLE_STATE_WRITE_FAILED",wr~code||":"||wr~detail)
  return .SmtpResult~failure("FAILED",failed||" recipient(s) permanently failed")
::method isDue private
  use strict arg info,now
  signal on any name invalid
  if \info~isA(.Directory) then return .false
  stamp=info["nextAttemptAt"]
  if stamp==.nil | stamp="" then return .false
  /* Prior dev7 entries used relative +seconds. Resolve against ledger time. */
  if stamp~left(1)="+" & stamp~right(1)="s" then do
    seconds=stamp~substr(2,stamp~length-2)
    whenWritten=info["recordedAt"]
    if whenWritten==.nil then return .false
    y=whenWritten~left(4); m=whenWritten~substr(5,2); d=whenWritten~substr(7,2)
    base=.DateTime~fromIsoDate(y||"-"||m||"-"||d||whenWritten~substr(9)||".000000")
    due=base+.TimeSpan~fromSeconds(seconds)
  end
  else due=.DateTime~fromUtcIsoDate(stamp)
  return now>=due
invalid:
  return .false

::method stateOf private
  use strict arg value
  if value==.nil then return .SmtpSpoolState~PENDING
  if value~isA(.Directory) then return value["state"]
  return value~string
::method asLogical private
  use strict arg value
  if value==.nil then return .false
  s=value~string~lower
  return s="1" | s="true" | s="yes"

::requires "socket.cls"
::requires "src/SmtpCore.cls"
::requires "src/SmtpDurableDelivery.cls"
::requires "src/SecureSocket.cls"

::requires "SmtpSocketProviderBinding.cls"
