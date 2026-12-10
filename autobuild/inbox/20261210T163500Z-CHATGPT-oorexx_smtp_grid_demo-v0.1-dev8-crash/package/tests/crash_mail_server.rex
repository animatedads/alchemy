/* Trusted resident SMTP service MI: fixture auth and SMTP stack from accepted
 * dev6. Commissioned identity/zone binding is test-only; not LDAP XTP enrolment. */
parse arg name mu loc incarnation .
if name<>"MI-SMTP" | loc<>"uk-manchester" | (incarnation<>1 & incarnation<>2) then exit 2
phase=value("SMTP_CRASH_PHASE",,"ENVIRONMENT")
if wordpos(phase,"PENDING REMOTE_ACCEPTED LOCAL_COMMIT")=0 then exit 2
.SmtpCryptoProfile~install
work=value("SMTP_FIXTURE_ROOT",,"ENVIRONMENT")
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
if incarnation=2 then storage~load(root||"/catalogue.tsv")
store=.SmtpCrashStore~new(root,storage,"smtp-test","smtp-domain",root||"/catalogue.tsv",zoneGate,phase,incarnation)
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
.SmtpCryptoProfile~requireAcceleration
dns=.DemoMailDns~new
relay=.SmtpInternetRelay~new(svc,store,"mail.rasenfalcon.test",value("SMTP_TEST_CA",,"ENVIRONMENT"),"rasenfalcon.test","fixture",value("SMTP_SECURED_DKIM_TEST_KEY",,"ENVIRONMENT"),"bridge",estateConnector(),,dns,value("SMTP_TEST_PORT",,"ENVIRONMENT"))
/* Incarnation 2: original caller does not re-submit, and this recovery
 * path opens only the surviving local disk. Not a replicated site failover. */
if incarnation=2 then do
  call check store~spoolIds~items=1 & storage~count=1,"one recovered spool and catalogue object"
  spoolId=store~spoolIds[1]
  barrier=linein(work||"/crash.barrier"); call stream work||"/crash.barrier","c","close"
  call check barrier==(phase spoolId),"same acknowledged spool identity"
  prior=store~loadSpool(spoolId)
  call check prior~ok,"recover durable spool journal"
  spool=prior~value
  before=spool~state
  states=store~recipientStates(spoolId,spool~recipients)
  if phase=="PENDING" then call check before=="PENDING" & spool~attempts=0,"pre-dispatch admission survived"
  if phase=="REMOTE_ACCEPTED" then do
    call check before=="DISPATCHING","remote result not locally committed"
    do recipient over spool~recipients
      call check states[recipient]["state"]=="DISPATCHING","recipient outcome ambiguous"
    end
  end
  if phase=="LOCAL_COMMIT" then call check before=="DELIVERED","local delivery commit survived"
  recovered=store~loadMessage(spool~objectId)
  call check recovered~ok & recovered~value~content==draftContent,"immutable signed message recovered byte exact"
  tick=relay~tick
  after=store~loadSpool(spoolId)~value
  expected="DELIVERED"
  if phase=="REMOTE_ACCEPTED" then expected="UNCERTAIN"
  call check after~state==expected,"recovery state" expected
  select
    when phase=="PENDING" then call check tick[spoolId]=="DELIVERED" & dns~calls=1,"missed wakeup recovered by owning tick"
    when phase=="REMOTE_ACCEPTED" then call check tick[spoolId]=="UNCERTAIN" & dns~calls=0,"ambiguous acceptance never retransmitted"
    when phase=="LOCAL_COMMIT" then call check tick~items=0 & dns~calls=0,"known delivery skipped by owning tick"
  end
  replay=relay~dispatcher~dispatch(spoolId)
  if expected=="DELIVERED" then call check replay~ok & replay~code=="DISPATCH_REPLAY_DELIVERED","known outcome replay"
  else call check \replay~ok & replay~code=="UNCERTAIN","uncertain outcome retained"
  if phase=="PENDING" then call check dns~calls=1,"no second network attempt"
  else call check dns~calls=0,"no network attempt on restart"
  call check drafts~calls=0 & store~spoolIds~items=1,"no application re-submission"
  relay~close; nativeVerifier~close
  say "SMTP_MI_CRASH_RECOVERED" phase expected
  return 0
end
/* Initial incarnation uses actual protected XTP submission. */
keys=.SmtpXtpFixture~keys(work||"/smtp.keys",2)
sp=.SmtpXtpFixture~provider("",.true)
listener=sp~listener(.SmtpXtpFixture~ALIAS)
call check listener<>.nil,"native named service listener"
call lineout work||"/smtp.ready","READY"; call lineout work||"/smtp.ready"
call check listener~waitReady(20000),"application native XTP session arrived"
sock=listener~tryAccept; ses=sock~session
call check .SmtpXtpFixture~bound(ses,"acceptor",.SmtpXtpFixture~ALICE,.SmtpXtpFixture~ALICE_KEY),"bound encrypted Alice session"
call check .SmtpXtpFixture~receive(ses)=="SUBMIT|demo-001|D1|R1|GLOBAL","exact draft reference"
admission=aliceIngress~invoke("SEND",detail)
call check admission~ok & admission~value["ok"],"actual protected durable admission"
spoolId=admission~value["spoolId"]
call check store~loadSpool(spoolId)~ok & store~spoolIds~items=1,"one durable admission"
call check .SmtpXtpFixture~transmit(ses,"SMTP.ACCEPTED|demo-001|"||spoolId||"|"||admission~value["code"]),"admission receipt over native XTP"
call check .SmtpXtpFixture~finish(ses),"admission session closed"
ignore=listener~close
if phase=="PENDING" then .SmtpCrashBarrier~pause(phase,spoolId)
/* Other boundaries use a real persistent Queue Fabric notification and
 * claim. The store subclass pauses at the actual dispatcher transition. */
call SysMkDir root||"/queue"
queue="SMTP.RELAY.REQUEST"; principal="smtp-worker"
manager=.ObjectQueueManager~new(root||"/queue",.nil,principal)
call check manager~createQueue(queue,"PERMANENT",.SmtpQueueContract~SECURITY_DOMAIN,0,principal)~ok,"real permanent SMTP queue"
worker=.SmtpQueueFabricWorker~new(manager,queue,principal,relay~dispatcher)
opts=.table~new; opts["persistent"]=.true; opts["securityDomain"]=.SmtpQueueContract~SECURITY_DOMAIN
notice=.directory~new; notice["schema"]="smtp.relay.request/1"; notice["spool_id"]=spoolId
call check manager~put(queue,notice,opts,principal)~ok,"real durable notification"
outcome=worker~poll
say "FAIL crash boundary was not reached" phase outcome~code
return 1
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

::requires "SmtpXtpFixture.cls"
::requires "SmtpXtpDemoMailbox.cls"

::requires "SmtpCrashStore.cls"
