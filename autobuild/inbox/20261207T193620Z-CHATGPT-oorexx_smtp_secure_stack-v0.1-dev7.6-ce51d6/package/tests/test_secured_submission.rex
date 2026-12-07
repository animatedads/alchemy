/* Real estate SessionDispatcher -> protected SMTP method + live directory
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
factory=.SmtpSecuredSurfaceFactory~new(svc,drafts,sealer,capAuthority)
catalogue=.RoleCatalogue~new("MAIL","1")
role=.RoleDefinition~new("MAIL_SEND","1","submit signed draft")
role~addGrant(.RoleGrant~new("SEND",100,"ALLOW","SMTPSECUREDMAILSURFACE","SUBMITDRAFT","SMTP:MAIL")~seal)
catalogue~addRole(role~seal)~seal
bindings=.RoleBindingStore~new
call check bindings~bind(.RoleBinding~new("A1","ALICE","MAIL_SEND","SMTP:MAIL",earlier,.nil,"SERVICE")~seal),"explicit method grant"
ceiling=.ScopeCeiling~new("SMTP:MAIL")~allow("SMTPSECUREDMAILSURFACE","SUBMITDRAFT")~seal
roles=.RoleAuthority~new(catalogue,bindings,.array~of(ceiling))
actions=.ActionMap~new~add("wire","SEND","MAIL","SUBMITDRAFT")~seal
policy=.AccessControlPolicy~new("SMTP:ENTRY","1","DENY",earlier,.nil,"SERVICE","SERVICE")
do p over .array~of("ALICE","BOB")
  rule=.AccessControlRule~new(p,100,"ALLOW",p,"SMTP:MAIL","FRONT_DOOR")
  rule~requireAttribute("ACCOUNT_STATE","ACTIVE")
  policy~addRule(rule~seal)
end
policy~seal
gateway=.Package~new("SmtpGatewayFixture",.array~of("::class Gateway public","::method direct"," use strict arg target"," return target~submitDraft('D1','R1')"))
dispatch=.SessionDispatcher~new("SMTP:MAIL",auth,roles,actions,factory,.FixtureResolverFactory~new,ring,policy,accessAuthority,permissionAuthority,.array~of(gateway))
call check dispatch~dispatch(bob,"wire","SEND",.array~of("D1","R1"))~code="METHOD_DENIED","authentication alone cannot submit"
call check drafts~calls=0,"denied method body not executed"
call check dispatch~dispatch(alice,"wire","SUBMITDRAFT",.array~of("D1","R1"))~code="UNKNOWN_ACTION","raw methods unavailable"
r=dispatch~dispatch(alice,"wire","SEND",.array~of("D1","wrong"))
call check r~ok & \r~value["ok"],"stale draft revision denied"
call check drafts~calls=1,"only admitted request reached provider"
permission~allowed=.false
r=dispatch~dispatch(alice,"wire","SEND",.array~of("D1","R1"))
call check r~ok & \r~value["ok"] & r~value["code"]="EMAIL_SEND_NOT_AUTHORIZED","method role does not replace EMAIL_SEND"
permission~allowed=.true
r=dispatch~dispatch(alice,"wire","SEND",.array~of("SPOOF","R1"))
call check r~ok & \r~value["ok"] & r~value["code"]="EMAIL_SEND_NOT_AUTHORIZED","authorized role and signer cannot impersonate another From address"
signature~signer="ALICE"
r=dispatch~dispatch(alice,"wire","SEND",.array~of("D1","R1"))
call check r~ok & \r~value["ok"],"certificate identity must match trusted mapping even when signer string equals principal"
signature~signer="alice@rasenfalcon.test"
inspector~action="defer"
r=dispatch~dispatch(alice,"wire","SEND",.array~of("D1","R1"))
call check r~ok & \r~value["ok"] & r~value["code"]="POLICY_NOT_APPROVED","policy deferral cannot authorize send"
inspector~action="allow"
r=dispatch~dispatch(alice,"wire","SEND",.array~of("D1","R1"))
if \r~ok then say "dispatch failed" r~code
if r~ok then say "submit" r~value["code"]
call check r~ok & r~value["ok"],"signed draft submitted under actual protected METHOD checkpoint"
spool=r~value["spoolId"]
call check dispatch~auditEvents~items>=4,"checkpoint audit exists"
call check directory~removeGroupMember("senders","ALICE")~ok,"role revoked before network release"
transport=.NoNetwork~new
out=.SmtpOutboundDispatcher~new(svc,store,.StaticSmtpNextHopResolver~new(.SmtpNextHop~new("example.test")),transport)~dispatch(spool)
call check out~code="DISPATCH_RELEASE_DENIED" & transport~calls=0,"current directory role required at queued egress"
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
::class NoNetwork subclass SmtpRelayTransport
::attribute calls get
::method init
  expose calls
  calls=0
::method deliver
  expose calls
  use strict arg hop,message,recipients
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
::requires "SmtpSecuredSubmission.cls"
::requires "SmtpOutboundDispatcher.cls"
::requires "RasenFalconAuth.cls"
::requires "IdentityDirectory.cls"
::requires "LdapSecretBrokerAdapter.cls"

::requires "SmtpOpenSslSmimeVerifier.cls"
