/* Production method-authorization boundary: compose, do not duplicate, the
 * estate's AlchemyObject + SecuredDispatch and RFAuthentication contracts.
 * Gateway package(s) must be guarded by SessionDispatcher at composition time.
 */
::class SmtpRoleReleaseAuthority subclass SmtpAccessAuthority public
::method init
  expose directoryRoles accessAuthority identityBinding scope sendRole
  use strict arg directoryRoles,accessAuthority,identityBinding,scope="SMTP:MAIL",sendRole="MAIL_SEND"
  if directoryRoles==.nil | accessAuthority==.nil | identityBinding==.nil then raise syntax 88.900 array("live directory roles and Access Permissions required")
::method authorize
  expose directoryRoles accessAuthority identityBinding scope sendRole
  use strict arg session,action,resource,message=.nil
  signal on any name denied
  if action<>"EMAIL_SEND" | resource<>"SMTP:RELAY" then return .SmtpResult~failure("ROLE_SCOPE_DENIED")
  if session==.nil then return .SmtpResult~failure("SMTP_PRINCIPAL_REQUIRED")
  if \session~authenticated | session~principalId="" then return .SmtpResult~failure("SMTP_PRINCIPAL_REQUIRED")
  principal=session~principalId
  if \directoryRoles~active(principal,scope) then return .SmtpResult~failure("SMTP_PRINCIPAL_INACTIVE")
  roles=directoryRoles~rolesFor(principal,scope)
  if roles==.nil then return .SmtpResult~failure("SMTP_ROLE_REQUIRED")
  if roles[sendRole]<>.true then return .SmtpResult~failure("SMTP_ROLE_REQUIRED",sendRole)
  if message==.nil then return .SmtpResult~failure("SMTP_MESSAGE_REQUIRED")
  from=.SmtpMailAddress~fromHeader(message~content)
  reverse=.SmtpMailAddress~mailbox(message~envelope~mailFrom)
  if from==.nil | reverse==.nil then return .SmtpResult~failure("SMTP_SENDER_INVALID")
  if \identityBinding~allowsSender(principal,from,reverse) then return .SmtpResult~failure("SMTP_SENDER_NOT_AUTHORIZED")
  /* The live directory role and sender-address binding are additional checks,
     not EMAIL_SEND authority. */
  return accessAuthority~authorize(session,action,resource,message)
denied:
  return .SmtpResult~failure("SMTP_ROLE_AUTHORITY_UNAVAILABLE")

/* A server-provisioned identity provider (not a caller-supplied attribute)
 * resolves certificate email and authorized sender/return-path addresses.
 * The verified certificate identity is retained in metadata; principal ID
 * remains the stack's identity used for authorization. */
::class SmtpAttributedSignatureVerifier subclass SmtpMessageSignatureVerifier public
::method init
  expose underlying identityBinding
  use strict arg underlying,identityBinding
  if underlying==.nil | identityBinding==.nil then raise syntax 88.900 array("signature identity binding required")
::method inspect
  expose underlying identityBinding
  use strict arg message,expectedPrincipal=""
  signal on any name failed
  if expectedPrincipal="" then return underlying~inspect(message,"")
  expectedEmail=identityBinding~certificateIdentityFor(expectedPrincipal)
  if expectedEmail==.nil then return .SmtpResult~failure("SIGNER_IDENTITY_NOT_BOUND")
  if expectedEmail="" then return .SmtpResult~failure("SIGNER_IDENTITY_NOT_BOUND")
  result=underlying~inspect(message,expectedEmail)
  if \result~ok then return result
  evidence=result~value
  if evidence==.nil then return .SmtpResult~failure("SIGNATURE_EVIDENCE_MISSING")
  if \evidence~validFor(expectedEmail) then return .SmtpResult~failure("SIGNER_IDENTITY_NOT_BOUND",evidence~detail)
  message~metadata["signature.certificateIdentity"]=evidence~signerIdentity
  return .SmtpResult~success(.SmtpMessageSignatureEvidence~new(.true,.true,expectedPrincipal,evidence~certificateId,evidence~profile,evidence~detail),"SIGNER_PRINCIPAL_BOUND")
failed:
  return .SmtpResult~failure("SIGNER_IDENTITY_AUTHORITY_UNAVAILABLE")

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
  if found<>1 | body~pos(",")>0 then return .nil
  if body~pos("<")>0 then do
    if body~countStr("<")<>1 | body~countStr(">")<>1 | body~right(1)<>">" then return .nil
    p=body~pos("<")
    body=body~substr(p+1,body~length-p-1)
  end
  return self~mailbox(body)

/* Trusted composition helper. Neither the signature verifier nor the role
 * source can be substituted by request data. The resulting service must stay
 * inside the host; the only public submission entry is SessionDispatcher. */
::class SmtpSecuredServiceFactory public
::method create class
  use strict arg directoryRoles,accessAuthority,identityBinding,signatureVerifier,delivery,inspector,modelAdvisor=.nil,events=.nil,config=.nil
  if delivery==.nil | inspector==.nil then raise syntax 88.900 array("durable delivery and egress policy inspector required")
  .SmtpCryptoProfile~requireAcceleration
  authority=.SmtpRoleReleaseAuthority~new(directoryRoles,accessAuthority,identityBinding)
  attributed=.SmtpAttributedSignatureVerifier~new(signatureVerifier,identityBinding)
  return .SmtpService~new(config,.nil,authority,inspector,modelAdvisor,attributed,delivery,events)

::class SmtpSecuredMailSurface subclass AlchemyObject public
::method init
  expose service drafts principal zoneGate
  use strict arg sealer,capAuthority,service,drafts,principal,zoneGate
  if service==.nil | drafts==.nil | principal="" | zoneGate==.nil then raise syntax 88.900 array("SMTP surface configuration incomplete")
  m=.directory~new
  m["PURPOSE"]="Submit an owned explicitly revision-bound signed draft"
  m["PACKAGE_VERSION"]="0.1-dev7.8"
  m["AUTHORSHIP"]=.array~of("CHATGPT")
  m["STANDARDS"]=.array~of("SMTP","ALCHEMY_SECURITY_MANAGER")
  m["DESIGN_LIMITATIONS"]=.array~of("Server-owned draft provider performs ownership and revision check")
  self~init:super(m,sealer,capAuthority)
::method submitDraft protected
  expose service drafts principal zoneGate
  use strict arg draftId,revision
  if draftId="" | revision="" then return self~result(.false,"DRAFT_REVISION_REQUIRED","")
  /* Draft provider must resolve the exact revision and enforce ownership from
     the HOST-bound principal. No client principal, envelope or role claims. */
  ref=drafts~zoneReferenceFor(principal,draftId,revision)
  r=zoneGate~admitReference(ref)
  if \r~ok then return self~result(.false,r~code,"")
  d=drafts~loadFor(principal,draftId,revision)
  if d==.nil then return self~result(.false,"DRAFT_NOT_AVAILABLE","")
  if \d~ok then return self~result(.false,d~code,"")
  message=d~value
  if \message~isA(.SmtpMessage) then return self~result(.false,"DRAFT_TYPE_INVALID","")
  admission=zoneGate~bindDraft(ref,message)
  if \admission~ok then return self~result(.false,admission~code,"")
  /* This protected method is reached only after SessionDispatcher's actual
     interpreter METHOD checkpoint, not by replaying a caller-supplied flag. */
  session=.SmtpSession~new("secured:"||principal||":"||date("S")||":"||time("L"),"",principal,.true,.true)
  answer=service~relayOutbound(session,message)
  if \answer~ok then return self~result(.false,answer~code,"")
  return self~result(.true,answer~code,answer~value~string)
::method result private
  use strict arg ok,code,spoolId
  d=.directory~new
  d["ok"]=ok; d["code"]=code; d["spoolId"]=spoolId
  return d

::class SmtpSecuredSurfaceFactory public
::method init
  expose service drafts sealer capAuthority zoneGate domain logicalScope
  use strict arg service,drafts,sealer,capAuthority,zoneGate,domain="SMTP:MAIL",logicalScope="SMTP:MAIL"
::method forPrincipal
  expose service drafts sealer capAuthority zoneGate domain logicalScope
  use strict arg principal,application
  if application<>domain then return .nil
  surface=.SmtpSecuredMailSurface~new(sealer,capAuthority,service,drafts,principal,zoneGate)
  return .SecuredSurfaceRegistry~new~admit("MAIL",surface,logicalScope,.array~of("SUBMITDRAFT"))~seal

::requires "SmtpCore.cls"
::requires "SecuredDispatch.cls"
::requires "AlchemyObject.cls"

::requires "SmtpCryptoProfile.cls"
