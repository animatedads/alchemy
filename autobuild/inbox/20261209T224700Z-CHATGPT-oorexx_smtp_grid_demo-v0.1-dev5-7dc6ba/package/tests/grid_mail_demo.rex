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
draftFile=.stream~new(value("SMTP_SECURED_SIGNED",,"ENVIRONMENT")); draftFile~open("read binary"); draftContent=draftFile~charin(,draftFile~chars); draftFile~close
drafts=.FixtureDrafts~new(draftContent)
zone=.FixtureSmtpZoneAuthority~new(drafts)
zoneGate=.SmtpPublicZoneGate~new(zone,.array~of("NODE:GB","PROVIDER:GB","WORKSPACE:GB"))
storage=.StorageCatalogue~new
store=.StorageFabricSmtpStore~new(root,storage,"smtp-test","smtp-domain",root||"/catalogue.tsv",zoneGate)
delivery=.StorageFabricSmtpDeliveryProvider~new(store,.array~of("rasenfalcon.test"))
permission=.TestEmailSend~new
identityBinding=.FixtureIdentityBinding~new
inspector=.FixturePolicy~new
nativeVerifier=.OpenSslSmimeMessageSignatureVerifier~new(value("SMTP_SECURED_CA",,"ENVIRONMENT"))
signature=.TestSignature~new(nativeVerifier)
svc=.SmtpSecuredServiceFactory~create(roleSource,permission,identityBinding,signature,delivery,inspector)
cfg=.AuthorizationConfiguration~new("MAIL","1","SERVICE","SERVICE",earlier,.nil,.nil,zone)
cfg~defineDomain("SMTP:MAIL","GB")
cfg~allowSurface("SMTP:MAIL","SMTPSECUREDMAILSURFACE","SUBMITDRAFT")
cfg~defineRole("MAIL_SEND","1","submit signed draft","GB")
cfg~grant("MAIL_SEND","SEND",100,"ALLOW","SMTPSECUREDMAILSURFACE","SUBMITDRAFT","SMTP:MAIL")
cfg~entryRule("SMTP:MAIL","MAIL:ACTIVE",100,"ALLOW")
cfg~action("SMTP:MAIL","wire","SEND","MAIL","SUBMITDRAFT",.array~of("draftId","revision"))
cfg~seal
call check cfg~bindRole("A1","ALICE","MAIL_SEND","SMTP:MAIL",earlier,.nil,"SERVICE","GB"),"explicit method grant"
gateway=.Package~new("SmtpGatewayFixture",.array~of("::class Gateway public","::method direct"," use strict arg target"," return target~submitDraft('D1','R1')"))
dispatch=.SmtpApplicationAuthorization~start(cfg,auth,svc,drafts,sealer,capAuthority,.FixtureResolverFactory~new,ring,accessAuthority,permissionAuthority,.array~of(gateway),zoneGate)
aliceIngress=dispatch~session(alice,"wire")
bobIngress=dispatch~session(bob,"wire")
detail=.table~new
detail["draftId"]="D1"; detail["revision"]="R1"
/* Run the real secured SMTP fixture from a different logical MI. */
.SmtpCryptoProfile~requireAcceleration
grid=.Grid~new("","foreign.openssl.crypto",.false)
grid~addMu("MU-APP","uk-london")
grid~addMu("MU-MAIL","uk-manchester")
appMi=grid~addMi("APP1","MU-APP")
badMi=grid~addMi("APP2","MU-APP")
mailMi=grid~addMi("SMTP1","MU-MAIL")
grid~link("MU-APP","MU-MAIL")
grid~publish("SMTP.SUBMIT","SMTP1")
call check grid~resolve("SMTP.SUBMIT")=="SMTP1" & appMi~context["mu"]<>mailMi~context["mu"],"two distinct emulated MUs; named SMTP service"
call SysMkDir root||"/queue"
queue="SMTP.RELAY.REQUEST"; principal="smtp-worker"
manager=.ObjectQueueManager~new(root||"/queue",.nil,principal)
call check manager~createQueue(queue,"PERMANENT",.SmtpQueueContract~SECURITY_DOMAIN,0,principal)~ok,"permanent Queue Fabric relay queue"
dns=.DemoMailDns~new
relay=.SmtpInternetRelay~new(svc,store,"mail.rasenfalcon.test",value("SMTP_TEST_CA",,"ENVIRONMENT"),"rasenfalcon.test","fixture",value("SMTP_SECURED_DKIM_TEST_KEY",,"ENVIRONMENT"),"bridge",estateConnector(),,dns,value("SMTP_TEST_PORT",,"ENVIRONMENT"))
worker=.SmtpQueueFabricWorker~new(manager,queue,principal,relay~dispatcher)
server=.GridMailDemoHost~new(grid,mailMi~context,"APP1",appMi~context["incarnation"],aliceIngress,manager,worker,store,queue,principal)
bad=.directory~new; bad["type"]="SMTP.SUBMIT"; bad["schema"]="smtp.submit.demo/1"; bad["draftId"]="D1"; bad["revision"]="R1"; bad["requestId"]="forged"; bad["label"]="ANY"; bad["principal"]="ALICE"
call check grid~send("APP2","SMTP.SUBMIT",bad),"forged submission enters emulated link"
grid~tick
call check server~poll & server~refused=1 & drafts~calls=0 & store~spoolIds~items=0,"unbound origin refused before draft read"
app=.GridMailExampleClient~new(grid,appMi~context)
app~start
do 600
 grid~tick
 ignore=server~poll
 if app~done then leave
 call SysSleep 0.05
end
grid~stop
call check app~done & app~accepted<>.nil & app~delivered<>.nil,"separate app MI received admission and delivery responses"
call check app~accepted["spoolId"]==app~delivered["spoolId"] & app~delivered["spoolId"]==server~spoolId,"one durable spool ID end to end"
call check server~outcome=="DELIVERED" & server~replay=="DISPATCH_REPLAY_DELIVERED" & store~spoolIds~items=1,"one delivery with real Queue Fabric duplicate-wakeup replay"
call check store~loadSpool(server~spoolId)~value~state=="DELIVERED","durable spool confirms delivered"
call check nativeVerifier~verifiedOperations>0,"actual in-process S/MIME verification"
call check dns~calls=1,"one DNS lookup, no duplicate remote dispatch"
relay~close; nativeVerifier~close
say "SMTP_GRID_DEMO PASS"
return 0

check: procedure
  use strict arg ok,description
  if \ok then do; say "FAIL:" description; exit 1; end
  say "PASS" description
  return
::class DemoMailDns
::attribute calls get
::method init
 expose calls
 calls=0
::method lookup
 expose calls
 use strict arg domain
 calls+=1
 return .SmtpResult~success(.array~of(.SmtpMxDnsRecord~new(10,"localhost")))
::class FixtureDrafts
::attribute calls get
::attribute tamper
::method init
  expose calls content refs tamper
  use strict arg content
  calls=0; tamper=.false; refs=.directory~new
  do id over .array~of("D1","SPOOF","RESTRICTED")
    refs[id]=.SmtpZoneDraftRef~new("DRAFT:ALICE:"||id||":R1",.SmtpZoneDraftIdentity~digest(self~messageFor(id)))
  end
::method zoneReferenceFor
  expose refs
  use strict arg principal,draftId,revision
  if principal<>"ALICE" | revision<>"R1" then return .nil
  return refs[draftId]
::method loadFor
  expose calls refs
  use strict arg principal,draftId,revision
  calls+=1
  if self~zoneReferenceFor(principal,draftId,revision)==.nil then return .SmtpResult~failure("DRAFT_NOT_AVAILABLE")
  return .SmtpResult~success(self~messageFor(draftId))
::method messageFor private
  expose content tamper
  use strict arg draftId
  env=.SmtpEnvelope~new("<alice@rasenfalcon.test>")
  env~addRecipient("<someone@example.test>")
  raw=content
  if draftId="SPOOF" then raw=changestr("From: alice@rasenfalcon.test",raw,"From: bob@rasenfalcon.test")
  if tamper then raw||="tampered"
  return .SmtpMessage~new(env,raw)
::class FixtureSmtpZoneAuthority
::attribute zoneBook get
::attribute routeCountry
::attribute routeCurrent
::method init
  expose zoneBook drafts routeCountry routeCurrent
  use strict arg drafts
  numeric digits 30
  zoneBook=.StorageZoneBook~new
  routeCountry="GB"; routeCurrent=.true
  expiry=.DateTime~new~ticks+600000000
  do country over .array~of("GB","US")
    do kind over .array~of("NODE","PROVIDER","WORKSPACE","RECIPIENT","ROUTE","DNS")
      zoneBook~putEndpoint(.StorageZoneEndpoint~new(kind||":"||country,country,"fixture",expiry))
    end
  end
  do id over .array~of("D1","SPOOF","RESTRICTED")
    ref=drafts~zoneReferenceFor("ALICE",id,"R1")
    country="GLOBAL"; if id="RESTRICTED" then country="GB"
    zoneBook~putPolicy(.StorageZonePolicy~new(ref~objectId,ref~digest,country,"fixture"))
  end
::method contextFor
  expose drafts routeCountry
  use strict arg credential,principal,domain,door,action,target,methodName,args
  e=.directory~new; now=.DateTime~new
  e["VERIFIED"]=.true; e["FROM"]=now-.TimeSpan~new(0,0,0,5); e["UNTIL"]=now+.TimeSpan~new(0,0,0,5)
  e["PRINCIPAL"]=principal; e["DOMAIN"]=domain; e["FRONT_DOOR"]=door; e["ACTION"]=action
  e["OBJECT_ID"]=target~alchemyObjectId; e["METHOD"]=methodName
  e["REVISION"]="1"; e["WORKGROUP"]="WORKGROUP:MAIL"; e["PROFILE"]="PROFILE:MAIL"
  c=routeCountry; node="NODE:"||c; ingress="RECIPIENT:"||c
  e["INGRESS_ENDPOINT"]=ingress; e["EXECUTION_ENDPOINT"]=node
  e["INGRESS_FOOTPRINT"]=.array~of(ingress)
  e["EXECUTION_FOOTPRINT"]=.array~of(node,"PROVIDER:"||c,"WORKSPACE:"||c)
  e["FORWARD_ROUTE"]=.array~of(ingress,"ROUTE:"||c,node)
  e["REVERSE_ROUTE"]=.array~of(node,"ROUTE:"||c,ingress)
  e["DATA"]=.array~new
  ref=drafts~zoneReferenceFor("ALICE",args[1],args[2])
  if ref==.nil then return e
  r=.directory~new; r["REF"]=ref; r["SOURCE_ENDPOINT"]="NODE:GB"
  r["SOURCE_FOOTPRINT"]=.array~of("NODE:GB","PROVIDER:GB","WORKSPACE:GB")
  r["FORWARD_ROUTE"]=.array~of("NODE:GB","ROUTE:"||c,node)
  r["REVERSE_ROUTE"]=.array~of(node,"ROUTE:"||c,"NODE:GB")
  e["DATA"]~append(r)
  return e
::method publicDnsEvidence
  use strict arg ref,recipient
  e=self~routeEvidence(ref,"DNS:GB")
  e["RECIPIENT"]=recipient
  return e
::method publicMxEvidence
  use strict arg ref,host,port,recipients
  e=self~routeEvidence(ref,"RECIPIENT:US")
  e["HOST"]=host; e["PORT"]=port; e["RECIPIENTS"]=recipients; e["ADDRESS"]="127.0.0.1"
  return e
::method routeEvidence private
  use strict arg ref,destination
  e=.directory~new
  e["VERIFIED"]=.true; e["OBJECT_ID"]=ref~objectId; e["DIGEST"]=ref~digest; e["REVISION"]="1"
  e["FORWARD"]=.array~of("NODE:GB","PROVIDER:GB","WORKSPACE:GB","ROUTE:GB",destination)
  e["REVERSE"]=.array~of(destination,"ROUTE:GB","WORKSPACE:GB","PROVIDER:GB","NODE:GB")
  return e
::method publicEvidenceCurrent
  expose routeCurrent
  use strict arg evidence
  return routeCurrent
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
::class FixtureRelayDns
::attribute calls get
::attribute closed get
::attribute fail
::method init
  expose calls closed fail
  calls=0; closed=.false; fail=.true
::method lookup
  expose calls fail
  use strict arg domain
  calls+=1
  if fail then return .SmtpResult~failure("DNS_TEMPORARY")
  return .SmtpResult~success(.array~of(.SmtpMxDnsRecord~new(10,"mx.example.test")))
::method close
  expose closed
  closed=.true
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
/* Use the estate socket provider, as qualified by Claude, REQ-00009379. */
::routine estateConnector
  sp=.SocketProvider~new(.RegisteredSocketAddressProvider~new)
  sp~registerBinding(.SocketTransportKind~TCP,.RxSockTcpBinding~new)
  return .SmtpPlatformSocketConnector~new(sp)
::requires "SmtpApplicationAuthorization.cls"
::requires "SmtpOutboundDispatcher.cls"
::requires "RasenFalconAuth.cls"
::requires "IdentityDirectory.cls"
::requires "LdapSecretBrokerAdapter.cls"

::requires "SmtpOpenSslSmimeVerifier.cls"

::requires "SmtpInternetRelay.cls"

::requires "SmtpPublicZoneGate.cls"

::requires "GridEmulator.cls"
::requires "GridMailExampleClient.cls"
::requires "GridMailDemoHost.cls"
::requires "ObjectQueueFabric.cls"

::requires "SmtpCryptoProfile.cls"
::requires "SmtpQueueRexxDispatch.cls"
::requires "SmtpQueueFabricWorker.cls"

::requires "SmtpSocketProviderBinding.cls"
::requires "RxSockSocketBinding.cls"
