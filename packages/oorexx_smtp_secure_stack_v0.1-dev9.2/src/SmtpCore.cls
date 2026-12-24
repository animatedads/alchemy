/* SMTP semantic core: attribution, ingress/egress inspection and relay safety. */
::class SmtpBuild public
::constant RELEASE "0.1-dev9.2"
::constant API_VERSION "smtp.server/0.1"
::constant POLICY_API "smtp.policy/0.1"
::constant EVENT_API "smtp.event/0.1"

::class SmtpResult public
::attribute ok get
::attribute code get
::attribute value get
::attribute detail get
::method init
  expose ok code value detail
  use strict arg okArg,codeArg="OK",valueArg=.nil,detailArg=""
  ok=okArg; code=codeArg; value=valueArg; detail=detailArg
::method success class
  use strict arg value=.nil,code="OK"
  return self~new(.true,code,value,"")
::method failure class
  use strict arg code,detail=""
  return self~new(.false,code,.nil,detail)

::class SmtpSession public
::attribute sessionId get
::attribute remoteAddress get
::attribute principalId get
::attribute authenticated get
::attribute tlsActive get
::method init
  expose sessionId remoteAddress principalId authenticated tlsActive
  use strict arg sessionIdArg,remoteAddressArg="",principalIdArg="",authenticatedArg=.false,tlsActiveArg=.false
  sessionId=sessionIdArg; remoteAddress=remoteAddressArg; principalId=principalIdArg
  authenticated=authenticatedArg; tlsActive=tlsActiveArg

::class SmtpMailAddress public
::method mailbox class
  use strict arg input
  if input==.nil then return .nil
  m=input~string~strip
  if m~left(1)="<" & m~right(1)=">" then m=m~substr(2,m~length-2)
  if m~countStr("@")<>1 then return .nil
  p=m~pos("@")
  if p<=1 | p=m~length then return .nil
  do i=1 to m~length
    c=m~substr(i,1)
    if c~c2d<=32 | c~c2d=127 | c="<" | c=">" | c="," then return .nil
  end
  return m
::method fromHeader class
  use strict arg content
  crlf="0d0a"x; endAt=content~pos(crlf||crlf)
  if endAt=0 then return .nil
  found=0; body=""; current=""
  do line over content~left(endAt-1)~makeArray(crlf)
    if line~left(1)=" " | line~left(1)="09"x then do
      if current="FROM" then body||=" "||line~strip
      iterate
    end
    p=line~pos(":"); if p<2 then return .nil
    current=line~left(p-1)~upper
    if current="FROM" then do; found+=1; body=line~substr(p+1)~strip; end
  end
  if found<>1 then return .nil
  /* A quoted display name ("Dyer, Tom") may hold any character: take it away before looking for the address. */
  plain=""; quoted=.false; i=1
  do while i<=body~length
    c=body~substr(i,1)
    if quoted & c="\" then do; i+=2; iterate; end
    if c='"' then quoted=\quoted
    else if \quoted then plain||=c
    i+=1
  end
  if quoted then return .nil
  body=plain~strip
  if body~pos(",")>0 then return .nil
  if body~pos("<")>0 then do
    if body~countStr("<")<>1 | body~countStr(">")<>1 | body~right(1)<>">" then return .nil
    p=body~pos("<")
    body=body~substr(p+1,body~length-p-1)
  end
  return self~mailbox(body)
/* The path of MAIL FROM: or RCPT TO: -- "<a@b> SIZE=1".  Returns an array: the address ("" for <>) and the parameters, or .nil. */
::method path class
  use strict arg text
  t=text~strip
  if t~left(1)<>"<" then return .nil
  p=t~pos(">"); if p=0 then return .nil
  rest=t~substr(p+1); if rest<>"" & rest~left(1)\==" " then return .nil
  a=t~substr(2,p-2)
  if a\=="" then do; a=self~mailbox(a); if a==.nil then return .nil; end
  return .array~of(a,rest~strip)

/* THE MAIL DUALITY (Tom Dyer).  A mail is SIGNED or it is UNTRUSTED; there is nothing between and no way from one to
 * the other.  It is decided once, here, by the gateway, before the sending server is told 250, and it decides the mailbox.
 *   SIGNED     one From address, and a valid S/MIME signature by a certificate of the estate CA that names that address
 *   UNTRUSTED  everything else, whatever the mail says about itself, also when it claims to come from our own domain
 * Not evidence of trust: DKIM, SPF, TLS, the sending host, any header.  Code: Claude (Opus 5.6), 23 Dec 2026, dev8. */
::class SmtpMailClassification public
::constant SIGNED "SIGNED"
::constant UNTRUSTED "UNTRUSTED"
::attribute trust get
::attribute reason get
::attribute sender get
::method init
  expose trust reason sender
  use strict arg sender,evidence
  if sender==.nil then do; sender=""; trust=self~UNTRUSTED; reason="FROM_NOT_ONE_ADDRESS"; return; end
  trust=self~UNTRUSTED
  if evidence~present\==.true then reason="NOT_SIGNED"
  else if evidence~verified\==.true then do
    if evidence~signerIdentity="" then reason="SIGNATURE_NOT_VALID"; else reason="SIGNER_IS_NOT_SENDER"
  end
  else if \evidence~validFor(sender) then reason="SIGNER_IS_NOT_SENDER"
  else do; trust=self~SIGNED; reason="SIGNED_BY_SENDER"; end
::method mailbox
  expose trust
  return self~class~mailboxFor(trust)
::method mailboxFor class
  use strict arg trust
  if trust=="SIGNED" then return "INBOX"
  if trust=="UNTRUSTED" then return "INBOX-UNSIGNED"
  return .nil

::class SmtpEnvelope public
::attribute mailFrom
::attribute recipients get
::method init
  expose mailFrom recipients
  use strict arg mailFromArg=""
  mailFrom=mailFromArg; recipients=.array~new
::method addRecipient
  expose recipients
  use strict arg recipient
  recipients~append(recipient)

::class SmtpMessage public
::attribute envelope get
::attribute content get
::attribute headers get
::attribute metadata get
::method init
  expose envelope content headers metadata
  use strict arg envelopeArg,contentArg
  envelope=envelopeArg; content=contentArg; headers=.directory~new; metadata=.directory~new

::class SmtpInspection public
::attribute direction get
::attribute action get
::attribute reason get
::attribute score get
::attribute evidence get
::method init
  expose direction action reason score evidence
  use strict arg directionArg,actionArg="allow",reasonArg="",scoreArg=0,evidenceArg=.nil
  direction=directionArg~string~lower; action=actionArg~string~lower; reason=reasonArg; score=scoreArg
  if evidenceArg==.nil then evidence=.directory~new; else evidence=evidenceArg

::class SmtpAuthenticator public
::method mechanisms
  return .array~new
::method authenticate
  use strict arg mechanism,credentials,tlsActive=.false
  return .SmtpResult~failure("AUTHENTICATOR_NOT_CONFIGURED")

::class SmtpAccessAuthority public
::method authorize
  use strict arg session,action,resource,message=.nil
  return .SmtpResult~failure("AUTHORITY_NOT_CONFIGURED")

::class SmtpPolicyInspector public
::method inspect
  use strict arg direction,session,message,context=.nil
  return .SmtpInspection~new(direction,"allow")

::class SmtpModelAdvisor public
::method available; return .false
::method inspect
  use strict arg direction,session,message,context=.nil
  return .SmtpInspection~new(direction,"defer","MODEL_UNAVAILABLE")

::class SmtpMessageSignatureEvidence public
::attribute present get
::attribute verified get
::attribute signerIdentity get
::attribute certificateId get
::attribute profile get
::attribute detail get
::method init
  expose present verified signerIdentity certificateId profile detail
  use strict arg presentArg=.false,verifiedArg=.false,signerIdentityArg="",certificateIdArg="",profileArg="",detailArg=""
  present=presentArg; verified=verifiedArg; signerIdentity=signerIdentityArg
  certificateId=certificateIdArg; profile=profileArg; detail=detailArg
::method validFor
  expose present verified signerIdentity
  use strict arg principalId
  if \present then return .false
  if \verified then return .false
  if signerIdentity="" then return .false
  return signerIdentity~string~caselessEquals(principalId~string)

::class SmtpMessageSignatureVerifier public
::method inspect
  use strict arg message,expectedIdentity=""
  /* Absence is an ordinary result for ingress. Relay policy decides whether
   * absence is acceptable. Concrete providers verify S/MIME/CMS, PGP/MIME or
   * another approved user-bound message-signature profile. */
  return .SmtpResult~success(.SmtpMessageSignatureEvidence~new(.false,.false,"","","","signature verifier not configured"),"UNSIGNED")

::class SmtpDeliveryProvider public
::method classifyRecipients
  use strict arg message
  d=.directory~new; d["local"]=.array~new; d["relay"]=message~envelope~recipients; return d
::method deliverLocal
  use strict arg session,message,recipients,mailbox
  return .SmtpResult~failure("LOCAL_DELIVERY_NOT_CONFIGURED")
/* LOCAL, RELAY (not our domain) or UNKNOWN (our domain, no such mailbox) */
::method recipientStatus
  use strict arg address
  return "LOCAL"
::method relaySigned
  use strict arg session,message,recipients,signatureEvidence
  return .SmtpResult~failure("RELAY_NOT_CONFIGURED")
::method quarantine
  use strict arg session,message,reason
  return .SmtpResult~failure("QUARANTINE_NOT_CONFIGURED",reason)

::class SmtpEventSink public
::method emit
  use strict arg event
  return .true

::class SmtpPolicyConfig public
::attribute maxMessageBytes
::attribute maxRecipients
::attribute requireTlsForAuth
::attribute requireAuthenticationForRelay
::method requireVerifiedUserSignatureForRelay
  /* Compatibility getter only. Signed relay is a stack invariant in dev7. */
  return .true
::attribute modelRequiredIngress
::attribute modelRequiredEgress
::method init
  expose maxMessageBytes maxRecipients requireTlsForAuth requireAuthenticationForRelay modelRequiredIngress modelRequiredEgress
  maxMessageBytes=26214400; maxRecipients=100; requireTlsForAuth=.true; requireAuthenticationForRelay=.true
  modelRequiredIngress=.false; modelRequiredEgress=.false

::class SmtpService public
::method init
  expose config authenticator authority inspector modelAdvisor signatureVerifier delivery events
  use strict arg configArg=.nil,authenticatorArg=.nil,authorityArg=.nil,inspectorArg=.nil,modelAdvisorArg=.nil,signatureVerifierArg=.nil,deliveryArg=.nil,eventsArg=.nil
  if configArg==.nil then config=.SmtpPolicyConfig~new; else config=configArg
  authenticator=authenticatorArg; authority=authorityArg; inspector=inspectorArg; modelAdvisor=modelAdvisorArg
  signatureVerifier=signatureVerifierArg; delivery=deliveryArg; events=eventsArg
::method authenticate
  expose authenticator config
  use strict arg session,mechanism,credentials
  if authenticator==.nil then return .SmtpResult~failure("AUTHENTICATOR_NOT_CONFIGURED")
  if config~requireTlsForAuth then if \session~tlsActive then return .SmtpResult~failure("AUTH_TLS_REQUIRED")
  r=authenticator~authenticate(mechanism,credentials,session~tlsActive)
  if \r~ok then return r
  principal=r~value
  if principal==.nil then return .SmtpResult~failure("AUTHENTICATION_FAILED","missing principal")
  if principal~string="" then return .SmtpResult~failure("AUTHENTICATION_FAILED","missing principal")
  return .SmtpResult~success(.SmtpSession~new(session~sessionId,session~remoteAddress,principal~string,.true,session~tlsActive),"AUTHENTICATED")
::method inspectDirection private
  expose inspector modelAdvisor config
  use strict arg direction,session,message
  if message~content~length>config~maxMessageBytes then return .SmtpResult~failure("MESSAGE_TOO_LARGE")
  if message~envelope~recipients~items>config~maxRecipients then return .SmtpResult~failure("TOO_MANY_RECIPIENTS")
  if inspector<>.nil then do
    p=inspector~inspect(direction,session,message)
    message~metadata["policy."||direction||".action"]=p~action
    message~metadata["policy."||direction||".reason"]=p~reason
    message~metadata["policy."||direction||".score"]=p~score
    if p~action="reject" then return .SmtpResult~failure("POLICY_REJECT",p~reason)
    if p~action="quarantine" then return .SmtpResult~failure("POLICY_QUARANTINE",p~reason)
    if direction="egress" & p~action<>"allow" then return .SmtpResult~failure("POLICY_NOT_APPROVED",p~reason)
  end
  else message~metadata["policy."||direction||".action"]="not-configured"
  required=.false
  if direction="ingress" then required=config~modelRequiredIngress
  else required=config~modelRequiredEgress
  if modelAdvisor==.nil then do
    message~metadata["model."||direction||".action"]="not-configured"
    if required then return .SmtpResult~failure("MODEL_REQUIRED_UNAVAILABLE")
    return .SmtpResult~success
  end
  if \modelAdvisor~available then do
    message~metadata["model."||direction||".action"]="unavailable"
    if required then return .SmtpResult~failure("MODEL_REQUIRED_UNAVAILABLE")
    return .SmtpResult~success
  end
  m=modelAdvisor~inspect(direction,session,message)
  message~metadata["model."||direction||".action"]=m~action
  message~metadata["model."||direction||".reason"]=m~reason
  message~metadata["model."||direction||".score"]=m~score
  if m~action="reject" then return .SmtpResult~failure("MODEL_REJECT",m~reason)
  if m~action="quarantine" then return .SmtpResult~failure("MODEL_QUARANTINE",m~reason)
  if required & m~action<>"allow" then return .SmtpResult~failure("MODEL_NOT_APPROVED",m~reason)
  return .SmtpResult~success(m)
::method signatureEvidence private
  expose signatureVerifier
  use strict arg message,expectedIdentity=""
  if signatureVerifier==.nil then return .SmtpMessageSignatureEvidence~new(.false,.false,"","","","no verifier")
  r=signatureVerifier~inspect(message,expectedIdentity)
  if r~code=="SIGNATURE_PROVIDER_UNAVAILABLE" then return .nil
  if \r~ok then return .SmtpMessageSignatureEvidence~new(.false,.false,"","","",r~code||":"||r~detail)
  if r~value==.nil then return .SmtpMessageSignatureEvidence~new(.false,.false,"","","",r~code||":"||r~detail)
  return r~value
::method acceptInbound
  expose delivery events authority
  use strict arg session,message,allowRelay=.true

  /* Signature evidence is observation input, not an authority decision.  Put it
   * on the message before ingress policy/ML inspection so anti-abuse providers
   * can use signed/unsigned/invalid state without owning signature semantics. */
  sender=.SmtpMailAddress~fromHeader(message~content)
  if sender==.nil then sig=self~signatureEvidence(message); else sig=self~signatureEvidence(message,sender)
  /* We could not look: that is our fault and not the mail's.  The sender keeps it and tries again. */
  if sig==.nil then do
    self~event("ingress.denied",session,message,"SIGNATURE_PROVIDER_UNAVAILABLE")
    return .SmtpResult~failure("SIGNATURE_PROVIDER_UNAVAILABLE")
  end
  self~recordSignatureMetadata(message,sig)
  class=.SmtpMailClassification~new(sender,sig)

  gate=self~inspectDirection("ingress",session,message)
  if \gate~ok then do
    if delivery<>.nil then ignore=delivery~quarantine(session,message,gate~code||":"||gate~detail)
    self~event("ingress.denied",session,message,gate~code)
    return gate
  end
  if authority<>.nil then if session~authenticated then do
    a=authority~authorize(session,"SMTP_INGRESS","MAIL",message)
    if \a~ok then do; self~event("ingress.denied",session,message,a~code); return a; end
  end
  if delivery==.nil then return .SmtpResult~failure("DELIVERY_NOT_CONFIGURED")
  /* Written after the inspectors ran, so no inspector can change it. */
  mailbox=class~mailbox
  message~metadata["delivery.trust"]=class~trust
  message~metadata["delivery.reason"]=class~reason
  message~metadata["delivery.sender"]=class~sender
  message~metadata["delivery.mailbox"]=mailbox
  groups=delivery~classifyRecipients(message)
  local=groups["local"]; relay=groups["relay"]
  /* Do not commit local delivery and then discover that the same SMTP
   * transaction also requires relay authority. Until recipient routing is
   * split at RCPT time, mixed local/relay transactions fail before storage. */
  if relay~items>0 & \allowRelay then return .SmtpResult~failure("MX_RELAY_DENIED")
  if local~items>0 & relay~items>0 then do
    self~event("ingress.denied",session,message,"MIXED_LOCAL_RELAY_TRANSACTION")
    return .SmtpResult~failure("MIXED_LOCAL_RELAY_TRANSACTION","split local and relay recipients into separate SMTP transactions")
  end
  do r over local
    if delivery~recipientStatus(r)=="UNKNOWN" then return .SmtpResult~failure("MAILBOX_UNKNOWN")
  end
  if local~items>0 then do
    r=delivery~deliverLocal(session,message,local,mailbox)
    if \r~ok then return r
  end
  if relay~items>0 then return self~relayOutbound(session,message,relay)
  self~event("ingress.accepted."||mailbox~lower,session,message,"OK")
  return .SmtpResult~success(mailbox,"DELIVERED")

::method recipientStatus
  expose delivery
  use strict arg address
  if delivery==.nil then return "LOCAL"
  return delivery~recipientStatus(address)
::method recordSignatureMetadata private
  use strict arg message,sig
  message~metadata["signature.present"]=sig~present
  message~metadata["signature.verified"]=sig~verified
  message~metadata["signature.signerIdentity"]=sig~signerIdentity
  message~metadata["signature.certificateId"]=sig~certificateId
  message~metadata["signature.profile"]=sig~profile
  message~metadata["signature.detail"]=sig~detail
  return .true

::method validateRelayRelease
  expose config authority
  use strict arg session,message,recipients=.nil
  if recipients==.nil then recipients=message~envelope~recipients
  if config~requireAuthenticationForRelay then if \session~authenticated then return .SmtpResult~failure("RELAY_AUTHENTICATION_REQUIRED")
  if session~principalId="" then return .SmtpResult~failure("RELAY_PRINCIPAL_REQUIRED")

  /* Release authority is deliberately re-derived from the immutable message.
   * A durable spool record is scheduling evidence only, never permission. */
  sig=self~signatureEvidence(message,session~principalId)
  if sig==.nil then return .SmtpResult~failure("SIGNATURE_PROVIDER_UNAVAILABLE")
  self~recordSignatureMetadata(message,sig)
  /* Signed-user relay is a protocol-stack invariant, not a configuration
   * preference.  There is deliberately no unsigned-relay compatibility path. */
  if \sig~present then return .SmtpResult~failure("RELAY_MESSAGE_SIGNATURE_REQUIRED")
  if \sig~verified then return .SmtpResult~failure("RELAY_MESSAGE_SIGNATURE_INVALID",sig~detail)
  if \sig~validFor(session~principalId) then return .SmtpResult~failure("RELAY_SIGNATURE_IDENTITY_MISMATCH")

  if authority==.nil then return .SmtpResult~failure("EMAIL_SEND_AUTHORITY_REQUIRED")
  a=authority~authorize(session,"EMAIL_SEND","SMTP:RELAY",message)
  if \a~ok then return .SmtpResult~failure("EMAIL_SEND_NOT_AUTHORIZED",a~code||":"||a~detail)

  gate=self~inspectDirection("egress",session,message)
  if \gate~ok then do
    self~event("egress.denied",session,message,gate~code)
    return gate
  end
  message~metadata["release.validated"]="true"
  message~metadata["release.principalId"]=session~principalId
  return .SmtpResult~success(sig,"RELAY_RELEASE_VALIDATED")

::method relayOutbound
  expose delivery
  use strict arg session,message,recipients=.nil
  if recipients==.nil then recipients=message~envelope~recipients
  gate=self~validateRelayRelease(session,message,recipients)
  if \gate~ok then do
    if delivery<>.nil then if gate~code="POLICY_QUARANTINE" | gate~code="MODEL_QUARANTINE" then ignore=delivery~quarantine(session,message,gate~code||":"||gate~detail)
    return gate
  end
  if delivery==.nil then return .SmtpResult~failure("RELAY_NOT_CONFIGURED")
  sig=gate~value
  rr=delivery~relaySigned(session,message,recipients,sig)
  if rr~ok then self~event("egress.spooled",session,message,"OK")
  else self~event("egress.failed",session,message,rr~code)
  return rr

::method emitEvent
  use strict arg kind,session,message,code
  self~event(kind,session,message,code)
  return .true
::method event private
  expose events
  use strict arg kind,session,message,code
  if events==.nil then return
  e=.directory~new; e["schema"]=.SmtpBuild~EVENT_API; e["kind"]=kind; e["code"]=code
  e["sessionId"]=session~sessionId; e["principalId"]=session~principalId; e["authenticated"]=session~authenticated
  e["mailFrom"]=message~envelope~mailFrom; e["recipientCount"]=message~envelope~recipients~items; e["bytes"]=message~content~length
  do key over message~metadata~allIndexes
    if key~left(10)="signature." | key~left(7)="policy." | key~left(6)="model." | key~left(8)="storage." | key~left(6)="spool." | key~left(11)="quarantine." | key~left(8)="release." | key~left(6)="relay." | key~left(9)="delivery." & key<>"delivery.sender" then e[key]=message~metadata[key]
  end
  ignore=events~emit(e)
