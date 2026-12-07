/* Real estate ApplicationAuthorization -> protected SMTP method + live directory
 * release-role and EMAIL_SEND gate. No dummy method authorization manager. */
root=value("SMTP_TEST_TMP",,"ENVIRONMENT")
if root="" then root="/tmp/rf-smtp-secured-submission"
call SysMkDir root
directory=.IdentityDirectory~new("SMTP")
do p over .array~of("ALICE","BOB")
  call check directory~createPrincipal(p,"uid="||p||",dc=test","PERSON")~ok,"directory "||p
  call check directory~createCredential(p||":bind","cn=bind,uid="||p||",dc=test",p,"LDAP_SIMPLE_BIND_SECRET","secret://"||p,.nil,.nil,"ACTIVE")~ok,"credential "||p
end
call check directory~createGroup("senders","cn=senders,dc=test")~ok,"send group"
call check directory~addGroupMember("senders","ALICE")~ok,"Alice group"
provider=.TestSecretProvider~new
provider~put("secret://ALICE","fixture-alice")
provider~put("secret://BOB","fixture-bob")
broker=.SecretBroker~new(provider)
verifier=.SecretBrokerSimpleBindAuthenticator~new(directory,broker)
roleSource=.RFDirectoryRoles~new(directory,"SMTP:MAIL")~bindRole("MAIL_SEND","senders")
auth=.RFAuthentication~new(verifier,roleSource,"SMTP:MAIL")
alice=auth~login("uid=ALICE,dc=test","fixture-alice")
bob=auth~login("uid=BOB,dc=test","fixture-bob")
call check alice<>.nil & bob<>.nil,"LDAP authentication; independent roles"

now=.DateTime~new; earlier=now-.TimeSpan~new(0,0,0,0,2)
ring=.CryptoMacKeyRing~new
ring~addKey("attribution","00112233445566778899aabbccddeeff")
proofRing=.CryptoMacKeyRing~new
proofRing~addKey("access","102132435465768798a9bacbdcedfe0f")
accessAuthority=.AccessControlAuthority~new(.AccessPermissionsSigner~new(proofRing,"access"),.AuthenticationVerifier~new(ring))
permissionAuthority=.PermissionAuthority~new
sealer=.AlchemyMacSealer~new(ring)
capAuthority=.AlchemyCapabilityAuthority~new(ring)
storage=.StorageCatalogue~new
store=.StorageFabricSmtpStore~new(root,storage,"smtp-test","smtp-domain",root||"/catalogue.tsv")
delivery=.StorageFabricSmtpDeliveryProvider~new(store,.array~of("rasenfalcon.test"))
permission=.TestEmailSend~new
identityBinding=.FixtureIdentityBinding~new
inspector=.FixturePolicy~new
nativeVerifier=.OpenSslSmimeMessageSignatureVerifier~new(value("SMTP_SECURED_CA",,"ENVIRONMENT"))
signature=.TestSignature~new(nativeVerifier)
svc=.SmtpSecuredServiceFactory~create(roleSource,permission,identityBinding,signature,delivery,inspector)
draftFile=.stream~new(value("SMTP_SECURED_SIGNED",,"ENVIRONMENT")); draftFile~open("read binary"); draftContent=draftFile~charin(,draftFile~chars); draftFile~close
drafts=.FixtureDrafts~new(draftContent)
cfg=.AuthorizationConfiguration~new("MAIL","1","SERVICE","SERVICE",earlier)
cfg~defineDomain("SMTP:MAIL")
cfg~allowSurface("SMTP:MAIL","SMTPSECUREDMAILSURFACE","SUBMITDRAFT")
cfg~defineRole("MAIL_SEND","1","submit signed draft")
cfg~grant("MAIL_SEND","SEND",100,"ALLOW","SMTPSECUREDMAILSURFACE","SUBMITDRAFT","SMTP:MAIL")
cfg~entryRule("SMTP:MAIL","MAIL:ACTIVE",100,"ALLOW")
cfg~action("SMTP:MAIL","wire","SEND","MAIL","SUBMITDRAFT",.array~of("draftId","revision"))
cfg~seal
call check cfg~bindRole("A1","ALICE","MAIL_SEND","SMTP:MAIL",earlier,.nil,"SERVICE"),"explicit method grant"
gateway=.Package~new("SmtpGatewayFixture",.array~of("::class Gateway public","::method direct"," use strict arg target"," return target~submitDraft('D1','R1')"))
dispatch=.SmtpApplicationAuthorization~start(cfg,auth,svc,drafts,sealer,capAuthority,.FixtureResolverFactory~new,ring,accessAuthority,permissionAuthority,.array~of(gateway))
aliceIngress=dispatch~session(alice,"wire")
bobIngress=dispatch~session(bob,"wire")
detail=.table~new
detail["draftId"]="D1"; detail["revision"]="R1"
call check aliceIngress~query("SEND",detail)~ok & aliceIngress~available("SEND",detail),"central advisory path"
call check bobIngress~query("SEND",detail)~code="ADVISORY_DENY","authenticated Bob denied by central query"
call check drafts~calls=0,"advisory query has no draft/provider side effects"
call check bobIngress~invoke("SEND",detail)~code="METHOD_DENIED","authentication alone cannot submit"
call check drafts~calls=0,"denied method body not executed"
call check aliceIngress~invoke("SUBMITDRAFT",detail)~code="UNKNOWN_ACTION","raw methods unavailable"
detail["revision"]="wrong"
r=aliceIngress~invoke("SEND",detail)
detail["revision"]="R1"
call check r~ok & \r~value["ok"],"stale draft revision denied"
call check drafts~calls=1,"only admitted request reached provider"
permission~allowed=.false
r=aliceIngress~invoke("SEND",detail)
call check r~ok & \r~value["ok"] & r~value["code"]="EMAIL_SEND_NOT_AUTHORIZED","method role does not replace EMAIL_SEND"
permission~allowed=.true
detail["draftId"]="SPOOF"
r=aliceIngress~invoke("SEND",detail)
detail["draftId"]="D1"
call check r~ok & \r~value["ok"] & r~value["code"]="EMAIL_SEND_NOT_AUTHORIZED","authorized role and signer cannot impersonate another From address"
signature~signer="ALICE"
r=aliceIngress~invoke("SEND",detail)
call check r~ok & \r~value["ok"],"certificate identity must match trusted mapping even when signer string equals principal"
signature~signer="alice@rasenfalcon.test"
inspector~action="defer"
r=aliceIngress~invoke("SEND",detail)
call check r~ok & \r~value["ok"] & r~value["code"]="POLICY_NOT_APPROVED","policy deferral cannot authorize send"
inspector~action="allow"
r=aliceIngress~invoke("SEND",detail)
if \r~ok then say "dispatch failed" r~code
if r~ok then say "submit" r~value["code"]
call check r~ok & r~value["ok"],"signed draft submitted under actual protected METHOD checkpoint"
spool=r~value["spoolId"]
call check dispatch~auditEvents~items>=4,"checkpoint audit exists"
call check aliceIngress~query("SEND",detail)~ok,"can query before binding revocation"
call check cfg~revokeRole("A1",.DateTime~new,"SERVICE"),"trusted role binding revoked"
call check aliceIngress~invoke("SEND",detail)~code="METHOD_DENIED","query cannot authorize after binding revocation"
call check aliceIngress~query("SEND",detail)~code="ADVISORY_DENY","revoked binding changes advisory result"
call check directory~removeGroupMember("senders","ALICE")~ok,"role revoked before network release"
connector=.NoNetwork~new
relay=.SmtpInternetRelay~new(svc,store,"mail.rasenfalcon.test",value("SMTP_SECURED_CA",,"ENVIRONMENT"),"rasenfalcon.test","fixture",value("SMTP_SECURED_DKIM_TEST_KEY",,"ENVIRONMENT"),"bridge",connector)
out=relay~tick
call check out[spool]="DISPATCH_RELEASE_DENIED" & connector~calls=0,"owning worker tick requires current directory role before queued egress"
relay~close
call check nativeVerifier~verifiedOperations>0,"actual CMS verified in protected submission and release"
nativeVerifier~close
say "test_secured_submission: PASS"
exit 0

check: procedure
  use strict arg ok,description
  if \ok then do; say "FAIL:" description; exit 1; end
  say "PASS" description
  return
::class FixtureDrafts
::attribute calls get
::method init
  expose calls content
  use strict arg content
  calls=0
::method loadFor
  expose calls content
  use strict arg principal,draftId,revision
  calls+=1
  if principal<>"ALICE" | (draftId<>"D1" & draftId<>"SPOOF") | revision<>"R1" then return .SmtpResult~failure("DRAFT_NOT_AVAILABLE")
  env=.SmtpEnvelope~new("<alice@rasenfalcon.test>")
  env~addRecipient("<someone@example.test>")
  raw=content
  if draftId="SPOOF" then raw=changestr("From: alice@rasenfalcon.test",raw,"From: bob@rasenfalcon.test")
  return .SmtpResult~success(.SmtpMessage~new(env,raw))
::class FixturePolicy subclass SmtpPolicyInspector
::attribute action
::method init
  expose action
  action="allow"
::method inspect
  expose action
  use strict arg direction,session,message,context=.nil
  return .SmtpInspection~new(direction,action)
::class TestEmailSend subclass SmtpAccessAuthority
::attribute allowed
::method init
  expose allowed
  allowed=.true
::method authorize
  expose allowed
  use strict arg session,action,resource,message=.nil
  if allowed & action="EMAIL_SEND" & session~principalId="ALICE" then return .SmtpResult~success
  return .SmtpResult~failure("DENIED")
::class FixtureIdentityBinding
::method certificateIdentityFor
  use strict arg principal
  if principal="ALICE" then return "alice@rasenfalcon.test"
  return .nil
::method allowsSender
  use strict arg principal,headerFrom,reversePath
  return principal="ALICE" & headerFrom="alice@rasenfalcon.test" & reversePath="alice@rasenfalcon.test"
::class TestSignature subclass SmtpMessageSignatureVerifier
::attribute signer
::method init
  expose signer nativeVerifier
  use strict arg nativeVerifier
  signer="alice@rasenfalcon.test"
::method inspect
  expose signer nativeVerifier
  use strict arg message,expectedIdentity=""
  /* An explicit wrong identity fixture exercises the adapter hardening.
     Normal requests use actual in-process CMS verification. */
  if signer="ALICE" then return .SmtpResult~success(.SmtpMessageSignatureEvidence~new(.true,.true,signer,"fixture","smime/cms","fixture negative"))
  return nativeVerifier~inspect(message,expectedIdentity)
::class NoNetwork subclass SmtpSocketConnector
::attribute calls get
::method init
  expose calls
  calls=0
::method connect
  expose calls
  use strict arg hop
  calls+=1
  return .SmtpResult~failure("UNEXPECTED_NETWORK")
::class FixtureResolverFactory
::method forPrincipal
  use strict arg p,d
  now=.DateTime~new
  snapshot=.SecuritySnapshot~new("SNAP",p,now)~seal
  framework=.SecurityPolicyFramework~new("SECURITY","1",now-.TimeSpan~new(0,0,0,0,2),.nil,"SERVICE","SERVICE")~seal
  return .FixtureResolver~new(p,snapshot,framework)
::class FixtureResolver
::method init
  expose p snapshot framework
  use strict arg p,snapshot,framework
::method assessmentFor
  expose p snapshot framework
  use strict arg principal,obj,methodName,args,info
  if p<>principal then return .SecurityResult~failure("SUBJECT_MISMATCH")
  action=.SecurityActionSurface~new("INVOKE",p,"METHOD_INVOCATION",.DateTime~new,"NORMAL",methodName)
  action~putAttribute("OBJECT_ID",obj~alchemyObjectId)
  action~putAttribute("METHOD",methodName)
  return .SecurityEffectEngine~new~evaluate(action~seal,snapshot,framework)
::requires "SmtpApplicationAuthorization.cls"
::requires "SmtpOutboundDispatcher.cls"
::requires "RasenFalconAuth.cls"
::requires "IdentityDirectory.cls"
::requires "LdapSecretBrokerAdapter.cls"

::requires "SmtpOpenSslSmimeVerifier.cls"

::requires "SmtpInternetRelay.cls"
