/* Real estate authentication, role compilation and interpreter checkpoints.
 * Keys/passwords below are deliberately disposable fixture data. */
dir = .IdentityDirectory~new("IMAP-TEST")
dn = "uid=alice,dc=example"
call check dir~createPrincipal("ALICE",dn,"PERSON")~ok,"directory principal"
call check dir~createCredential("alice:bind","cn=bind,"dn,"ALICE","LDAP_SIMPLE_BIND_SECRET","secret://alice/bind",.nil,.nil,"ACTIVE")~ok,"credential record"
call check dir~createGroup("readers","cn=readers,dc=example")~ok,"read group"
call check dir~createGroup("writers","cn=writers,dc=example")~ok,"write group"
call check dir~createGroup("senders","cn=senders,dc=example")~ok,"send group"
call check dir~addGroupMember("readers","ALICE")~ok,"read membership"
call check dir~addGroupMember("senders","ALICE")~ok,"send membership"
secretProvider = .TestSecretProvider~new
secretProvider~put("secret://alice/bind","fixture-password")
broker = .SecretBroker~new(secretProvider)
verifier = .SecretBrokerSimpleBindAuthenticator~new(dir,broker)
directoryRoles = .RFDirectoryRoles~new(dir,.ImapRFAction~DOMAIN)~bindRole("MAIL_READ","readers")~bindRole("MAIL_MUTATE","writers")~bindRole("EMAIL_SEND","senders")
rfAuth = .RFAuthentication~new(verifier,directoryRoles,.ImapRFAction~DOMAIN)
auth = .ImapRFIdentityAuthority~new(rfAuth)
now = .DateTime~new
earlier = now - .TimeSpan~new(0,0,0,0,2)
ring = .CryptoMacKeyRing~new
ring~addKey("attribution","00112233445566778899aabbccddeeff")
proofRing = .CryptoMacKeyRing~new
proofRing~addKey("access","102132435465768798a9bacbdcedfe0f")
accessAuthority = .AccessControlAuthority~new(.AccessPermissionsSigner~new(proofRing,"access"),.AuthenticationVerifier~new(ring))
permissionAuthority = .PermissionAuthority~new(.AccessPermissionsSigner~new(proofRing,"access"))
sealer = .AlchemyMacSealer~new(ring)
capAuthority = .AlchemyCapabilityAuthority~new(ring)
resource = .FixtureMailboxAuthority~new
surface = .ImapMailboxAccessSurface~new(sealer,capAuthority,"ALICE",resource)
reg = .SecuredSurfaceRegistry~new~admit("MAILBOX",surface,"TENANT:ALICE",.ImapRFAction~allActions)~seal
store = .ImapRFDirectoryBindingStore~new(.RoleBindingStore~new,directoryRoles)
zone = .FixtureImapZoneAuthority~new
config = .ImapRFConfiguration~new("IMAP-ENTRY","1","SERVICE","SERVICE",earlier,.nil,store,zone,"GB")
config~defineRole("MAIL_READ","1","mail reads","GB")
do action over .ImapRFAction~readActions
  config~grant("MAIL_READ",action,100,"ALLOW","IMAPMAILBOXACCESSSURFACE",action,"TENANT:{TENANT}")
end
config~defineRole("MAIL_MUTATE","1","mail mutation","GB")
do action over .ImapRFAction~mutationActions
  config~grant("MAIL_MUTATE",action,100,"ALLOW","IMAPMAILBOXACCESSSURFACE",action,"TENANT:{TENANT}")
end
config~entryRule(.ImapRFAction~DOMAIN,"ALICE-IMAP",100,"ALLOW","ALICE")
config~seal
call check config~bindRole("A1","ALICE","MAIL_READ","TENANT:ALICE",earlier,.nil,"SERVICE","GB"),"read permission binding"
factory = .FixtureSurfaceFactory~new(reg)
resolverFactory = .FixtureResolverFactory~new
gatewayPackage = .ImapRFConnection~package
dispatch = .ImapRFService~new(config,auth,factory,resolverFactory,ring,accessAuthority,permissionAuthority,.array~of(gatewayPackage))
provider = .ImapMemoryMailboxProvider~new
providers = .FixtureProviderFactory~new(provider)
if value("IMAP_IMAPS_TEST_PORT",,"ENVIRONMENT") <> "" then do
  mailroot=value("IMAP_TEST_STORE",,"ENVIRONMENT")
  catalog=.StorageCatalogue~new
  mailstore=.StorageFabricSmtpStore~new(mailroot,catalog,"imaps-fixture","smtp-mail",mailroot||"/catalogue.tsv")
  call seedMail mailstore,"alice@example.test","INBOX","Subject: signed fixture"||'0d0a0d0a'x||"Alice signed body"
  call seedMail mailstore,"alice@example.test","INBOX-UNSIGNED","Subject: unsigned fixture"||'0d0a0d0a'x||"Alice unsigned body"
  call seedMail mailstore,"bob@example.test","INBOX","Subject: private"||'0d0a0d0a'x||"Bob confidential"
  mapping=.table~new; mapping["ALICE"]="alice@example.test"
  writable=(value("IMAP_TEST_WRITABLE",,"ENVIRONMENT")=="1")
  if writable then do
    metadata=mailroot||"/imap-metadata"; call SysMkDir metadata
    mutationFactory=.ImapSmtpWritableFactory~new(mailstore,mapping,12345,metadata,"bridge/posix_imap_metadata.bridge.json")
    call check mutationFactory~provisionMailbox("ALICE","INBOX")~ok,"provision signed metadata"
    call check mutationFactory~provisionMailbox("ALICE","INBOX-UNSIGNED")~ok,"provision unsigned metadata"
    providers=.CountingSmtpFactory~new(mutationFactory)
  end
  else providers=.CountingSmtpFactory~new(.ImapSmtpMailboxFactory~new(mailstore,mapping,12345))
  cfg=.SecureSocketServerConfig~new
  cfg~certificateFile=value("IMAP_TEST_CERT",,"ENVIRONMENT")
  cfg~privateKeyFile=value("IMAP_TEST_KEY",,"ENVIRONMENT")
  cfg~bridgeDirectory=value("IMAP_TLS_BRIDGE",,"ENVIRONMENT")
  cfg~readTimeout=3; cfg~writeTimeout=3
  ctx=.SecureSocketServerContext~new(cfg)
  registry=.RegisteredSocketAddressProvider~new
  registry~register("imaps",.SocketAddresses~tcp("127.0.0.1",value("IMAP_IMAPS_TEST_PORT",,"ENVIRONMENT")))
  sockets=.SocketProvider~new(registry)~registerBinding("TCP",.RxSockTcpBinding~new)
  host=.ImapRFImapsListener~new(sockets,"imaps",ctx,auth,dispatch,providers)
  listener=host~listener
  call check listener <> .nil,"native IMAPS listening"
  call lineout value("IMAP_TEST_READY",,"ENVIRONMENT"),"ready"
  call stream value("IMAP_TEST_READY",,"ENVIRONMENT"),"C","CLOSE"
  outcome=host~serveOne(listener)
  call check \outcome~ok,"plaintext refused before greeting"
  call check providers~calls == 0,"no provider before native handshake"
  do i=1 to 2
    outcome=host~serveOne(listener)
    call check outcome~ok,"native IMAPS session completed"
    if writable & i==1 then do
      call check dir~addGroupMember("writers","ALICE")~ok,"live writer group grant"
      call check config~bindRole("A2","ALICE","MAIL_MUTATE","TENANT:ALICE",earlier,.nil,"SERVICE","GB"),"live mutation method binding"
    end
  end
  if writable then do
    p=mutationFactory~forPrincipal("ALICE","MAIL.IMAP")
    r=p~status("INBOX"); call check r~ok & r~value~messageCount==0 & r~value~uidNext==2,"durable wire expunge and UIDNEXT"
    call check mailstore~mailboxCount("alice@example.test","INBOX")==1,"original SMTP membership retained"
    call check mailstore~loadMailboxMessage("alice@example.test",1,"INBOX")~ok,"original immutable body retained"
  end
  call check providers~calls == 2,"exact principal provider per authenticated connection"
  listener~close
  ctx~close
  return 0
end
connection = .ImapRFConnection~new(auth,dispatch,providers)
s = connection~newSession(.false)
call check s~processLine('A1 LOGIN "'dn'" fixture-password')~status == "NO","plaintext password rejected"
call check providers~calls == 0,"no preauth mailbox provider"
s~setTlsActive(.true)
call check s~processLine('A2 LOGIN "'dn'" wrong')~status == "NO","bad LDAP credential denied"
call check s~processLine('A3 LOGIN "'dn'" fixture-password')~status == "OK","LDAP plus protected IMAP_ENTER"
call check broker~activeLeaseCount == 0,"secret lease retired"
call check providers~calls == 1,"provider selected after attributed login"
call check s~identity~principalId == "ALICE","principal attributed"
call check s~processLine("A4 SELECT INBOX")~status == "OK","reader selects"
zone~mode = "FOREIGN"
call check s~processLine("Z1 STATUS INBOX (MESSAGES)")~status == "NO","foreign route denied by zone gate"
zone~mode = "MISSING"
call check s~processLine("Z2 STATUS INBOX (MESSAGES)")~status == "NO","missing exact data evidence denied"
zone~mode = "DIGEST"
call check s~processLine("Z3 STATUS INBOX (MESSAGES)")~status == "NO","incorrect data digest denied"
zone~mode = "NOFOOTPRINT"
call check s~processLine("ZFP STATUS INBOX (MESSAGES)")~status == "NO","missing provider and workspace footprint denied"
zone~mode = "OK"
zone~zoneBook~suspend
call check s~processLine("ZS STATUS INBOX (MESSAGES)")~status == "NO","suspended zone book denied"
zone~zoneBook~resume
oldEndpoint=zone~zoneBook~endpoint("WORKSPACE:GB")
zone~zoneBook~putEndpoint(.StorageZoneEndpoint~new("WORKSPACE:GB","GB","expired fixture",1))
call check s~processLine("ZE STATUS INBOX (MESSAGES)")~status == "NO","expired workspace evidence denied"
zone~zoneBook~putEndpoint(oldEndpoint)
call check s~processLine("Z4 STATUS INBOX (MESSAGES)")~status == "OK","restored verified route and data allowed"

/* Optional timing, identical fixture and requests in both isolated runtimes.
 * Test warm-up and loop are outside the timed startup and login. */
bench = value("RF_BENCH",,"ENVIRONMENT")
if bench~datatype("W") & bench > 0 then do
  do i = 1 to 3
    if s~processLine("W"||i||" STATUS INBOX (MESSAGES)")~status \== "OK" then raise syntax 88.900 array("FAIL benchmark warmup")
  end
  call time "R"
  do i = 1 to bench
    if s~processLine("B"||i||" STATUS INBOX (MESSAGES)")~status \== "OK" then raise syntax 88.900 array("FAIL benchmark")
  end
  elapsed = time("E")
  say "BENCH protected STATUS count="bench "seconds="elapsed "ms/request="format(elapsed*1000/bench,6,3)
end

call check s~processLine("A5 SELECT OTHER")~status == "NO","cross-mailbox ownership denied"
call check s~processLine("A6 CREATE Folder")~status == "NO","EMAIL_SEND not MAIL_MUTATE"
call check \provider~status("Folder")~ok,"denied mutation has no side effects"
call check s~processLine("A7 UNSELECT")~status == "OK","UNSELECT without expunge"
call check s~state == "AUTHENTICATED","UNSELECT clears selection"
call check \connection~authorize(.ImapServerIdentity~new("ALICE"),"IMAP_SELECT","INBOX")~ok,"forged identity object rejected"
call check \connection~authorize(s~identity,"UNKNOWN","INBOX")~ok,"unknown action denied"
call check dir~addGroupMember("writers","ALICE")~ok,"group grant"
call check s~processLine("A8 CREATE Folder")~status == "NO","group alone does not grant method"
call check config~bindRole("A2","ALICE","MAIL_MUTATE","TENANT:ALICE",earlier,.nil,"SERVICE","GB"),"compiled mutation grant"
call check s~processLine("A9 CREATE Folder")~status == "OK","group plus exact method grant"
call check provider~status("Folder")~ok,"authorized mutation occurred"
call check dir~removeGroupMember("writers","ALICE")~ok,"mutation LDAP group revoked"
call check s~processLine("G1 CREATE NewFolder")~status == "NO","live group removal invalidates compiled grant"
call check \provider~status("NewFolder")~ok,"group revocation leaves storage unchanged"
call check dir~addGroupMember("writers","ALICE")~ok,"mutation LDAP group restored"

call check s~processLine("A10 RENAME Folder OTHER")~status == "NO","destination must also be authorized"
call check provider~status("Folder")~ok,"denied second leg leaves source"
call check config~revokeRole("A2",.DateTime~new,"SERVICE"),"role binding revoked"
call check s~processLine("A11 DELETE Folder")~status == "NO","revocation next protected call"
call check provider~status("Folder")~ok,"revoked method leaves mailbox"
call check s~processLine("A12 EXAMINE INBOX")~status == "OK","read-only selection"
call check dir~removeGroupMember("readers","ALICE")~ok,"LDAP read membership revoked"
call check s~processLine("A13 NOOP")~status == "BYE","selected session immediately closed on read revocation"
call check s~identity == .nil & \connection~sessionActive,"token and identity retired"
s2 = .ImapRFConnection~new(auth,dispatch,providers)~newSession(.true)
call check s2~processLine('A14 LOGIN "'dn'" fixture-password')~status == "NO","bind and EMAIL_SEND cannot admit IMAP"
call check dir~addGroupMember("readers","ALICE")~ok,"restore read membership"
connection = .ImapRFConnection~new(auth,dispatch,providers)
s3 = connection~newSession(.true)
call check s3~processLine('A15 LOGIN "'dn'" fixture-password')~status == "OK","fresh login"
call check s3~processLine("A16 LOGOUT")~status == "OK","logout"
call check \connection~sessionActive & s3~identity == .nil,"logout revokes bearer"
/* SASL PLAIN uses exactly the same directory and secured method admission. */
encoded = ('00'x||dn||'00'x||"fixture-password")~encodeBase64
delegated = ("another-user"||'00'x||dn||'00'x||"fixture-password")~encodeBase64
plainConn = .ImapRFConnection~new(auth,dispatch,providers)
plain = plainConn~newSession(.false)
call check plain~processLine("P1 AUTHENTICATE PLAIN "encoded)~status == "NO","SASL plaintext rejected"
plain~setTlsActive(.true)
call check plain~processLine("P2 AUTHENTICATE XOAUTH2")~status == "NO","unsupported mechanism rejected"
call check plain~processLine("P3 AUTHENTICATE PLAIN ***")~status == "BAD","malformed SASL rejected"
call check plain~processLine("P4 AUTHENTICATE PLAIN "delegated)~status == "NO","SASL authorization identity cannot impersonate"
call check plain~processLine("P5 AUTHENTICATE PLAIN "encoded)~status == "OK","SASL-IR uses verified admission"
call check plain~processLine("P6 SELECT INBOX")~status == "OK","SASL read permission"
call check dir~setEntityState("ALICE","SUSPENDED")~ok,"directory account suspended"
call check plain~processLine("P7 NOOP")~status == "BYE","account suspension ends SASL session"
call check dir~setEntityState("ALICE","ACTIVE")~ok,"account restored"
epConn = .ImapRFConnection~new(auth,dispatch,providers)
epSession = epConn~newSession(.true)
transport = .FixtureTransport~new("C1 AUTHENTICATE PLAIN"||'0d0a'x||"*"||'0d0a'x||"C2 AUTHENTICATE PLAIN"||'0d0a'x||encoded||'0d0a'x||"C3 SELECT INBOX"||'0d0a'x)
outcome = .ImapServerEndpoint~new(epSession,20)~serve(transport)
call check outcome~ok,"endpoint SASL continuation"
call check transport~written~pos("C1 BAD AUTHENTICATE cancelled") > 0,"SASL cancellation"
call check transport~written~pos("+ "||'0d0a'x) > 0,"single continuation emitted"
call check transport~written~pos("C2 OK AUTHENTICATE completed") > 0,"continuation admitted"
call check transport~written~pos("C3 OK") > 0,"continued login allows mailbox"
call check epSession~state == "LOGOUT" & \epConn~sessionActive,"EOF retires session"
call check transport~written~pos(encoded) == 0 & transport~written~pos("fixture-password") == 0,"no credentials echoed"
events = dispatch~auditEvents
call check events~items > 0,"real dispatcher audit exists"
do event over events
  if event~hasIndex("ARGUMENTS") then raise syntax 88.900 array("FAIL audit leaked arguments")
end
say "PASS audit no raw arguments"
call check events[1]["PRINCIPAL"] == "ALICE" & events[1]["METHOD"] == "IMAP_ENTER","attributed actual METHOD"
/* Failure injection in an isolated process, never during production operation. */
if value("RF_NATIVE_OUTAGE",,"ENVIRONMENT") == "1" then do
  broken = .ImapRFConnection~new(auth,dispatch,providers)
  lost = broken~newSession(.true)
  call check lost~processLine('F1 LOGIN "'dn'" fixture-password')~status == "OK","login before native outage"
  .ImapNativeCryptoSwitch~requireActive~broker~clear("crypto.sha256.digest/1")
  call check lost~processLine("F2 STATUS INBOX (MESSAGES)")~status == "BYE","native SHA256 outage closes session"
  call check lost~identity == .nil & \broken~sessionActive,"outage retires connection identity"
  next = .ImapRFConnection~new(auth,dispatch,providers)~newSession(.true)
  call check next~processLine('F3 LOGIN "'dn'" fixture-password')~status == "NO","native outage refuses new credentials"
end
say "PASS test_rasenfalcon_auth"
return 0
seedMail: procedure
  use strict arg store,recipient,mailbox,bytes
  env=.SmtpEnvelope~new("sender@example.test"); env~addRecipient(recipient)
  msg=.SmtpMessage~new(env,bytes)
  if mailbox=="INBOX" then msg~metadata["delivery.trust"]="SIGNED"; else msg~metadata["delivery.trust"]="UNTRUSTED"   /* as the gateway records it (SMTP dev8) */
  session=.SmtpSession~new("imaps-fixture","127.0.0.1","",.false,.true)
  r=.StorageFabricSmtpDeliveryProvider~new(store,.array~of("example.test"))~deliverLocal(session,msg,env~recipients,mailbox)
  call check r~ok,"seeded shared SMTP object"
  return
check: procedure
  use strict arg ok,label
  if \ok then raise syntax 88.900 array("FAIL "label)
  say "PASS "label
  return
::class FixtureMailboxAuthority subclass ImapMailboxAuthority
::method authorize
  use strict arg identity,action,mailbox="",context=.nil
  if identity~principalId \== "ALICE" then return .ImapServerResult~failure("DENIED")
  if mailbox \== "" & mailbox \== "INBOX" & mailbox \== "INBOX-UNSIGNED" & mailbox \== "Folder" then return .ImapServerResult~failure("DENIED")
  return .ImapServerResult~success(.true)
::class CountingSmtpFactory
::attribute calls get
::method init
  expose delegate calls
  use strict arg delegate
  calls=0
::method forPrincipal
  expose delegate calls
  use strict arg principal,domain
  calls+=1
  return delegate~forPrincipal(principal,domain)
::class FixtureProviderFactory
::attribute calls get
::method init
  expose provider calls
  use strict arg provider
  calls=0
::method forPrincipal
  expose provider calls
  use strict arg principal,domain
  calls+=1
  if principal \== "ALICE" | domain \== .ImapRFAction~DOMAIN then return .nil
  return provider
::class FixtureSurfaceFactory
::method init
  expose reg
  use strict arg reg
::method forPrincipal
  expose reg
  use strict arg p,d
  if p \== "ALICE" | d \== .ImapRFAction~DOMAIN then return .nil
  return reg
::class FixtureResolverFactory
::method forPrincipal
  use strict arg p,d
  now = .DateTime~new
  snapshot = .SecuritySnapshot~new("SNAP",p,now)~seal
  framework = .SecurityPolicyFramework~new("SECURITY","1",now - .TimeSpan~new(0,0,0,0,2),.nil,"SERVICE","SERVICE")~seal
  return .FixtureResolver~new(p,snapshot,framework)
::class FixtureResolver
::method init
  expose p snapshot framework
  use strict arg p,snapshot,framework
::method assessmentFor
  expose p snapshot framework
  use strict arg principal,obj,methodName,args,info
  if p \== principal then return .SecurityResult~failure("SUBJECT_MISMATCH")
  action = .SecurityActionSurface~new("INVOKE",p,"METHOD_INVOCATION",.DateTime~new,"NORMAL",methodName)
  action~putAttribute("OBJECT_ID",obj~alchemyObjectId)
  action~putAttribute("METHOD",methodName)
  return .SecurityEffectEngine~new~evaluate(action~seal,snapshot,framework)
::class FixtureTransport
::attribute written get
::method init
  expose incoming written
  use strict arg incoming
  written = ""
::method readLine
  expose incoming
  use strict arg maxBytes
  p = incoming~pos('0d0a'x)
  if p == 0 then return .nil
  if p-1 > maxBytes then raise syntax 88.900 array("fixture line too large")
  out = incoming~left(p-1)
  incoming = incoming~substr(p+2)
  return out
::method writeAll
  expose written
  use strict arg bytes
  written ||= bytes
  return .true
/* Disposable synthetic zone/route fixture. Real deployment must resolve
 * actual connection identity, provider data lineage, and full routes. */
::class FixtureImapZoneRef
::attribute objectId get
::attribute digest get
::method init
  expose objectId digest
  use strict arg objectId,digest
::class FixtureImapZoneAuthority
::attribute mode
::method init
  expose book digest mode
  mode = "OK"
  digest = .SHA256~new("disposable fixture mailbox data")~digest
  book = .StorageZoneBook~new
  expiry=(.DateTime~new + .TimeSpan~new(0,0,0,30))~ticks
  book~putEndpoint(.StorageZoneEndpoint~new("NODE:GB","GB","fixture local node",expiry))
  book~putEndpoint(.StorageZoneEndpoint~new("PROVIDER:GB","GB","fixture provider",expiry))
  book~putEndpoint(.StorageZoneEndpoint~new("WORKSPACE:GB","GB","fixture workspace",expiry))
  book~putEndpoint(.StorageZoneEndpoint~new("NODE:US","US","fixture foreign node",expiry))
  book~putPolicy(.StorageZonePolicy~new("OBJ:FIXTURE-MAIL",digest,"GB","fixture data policy"))
::method zoneBook
  expose book
  return book
::method contextFor
  expose book digest mode
  use strict arg credential,principal,domain,door,action,target,methodName,args
  if principal \== "ALICE" | domain \== "MAIL.IMAP" | door \== "imap" then return .nil
  endpoint = "NODE:GB"
  if mode == "FOREIGN" then endpoint = "NODE:US"
  e = .directory~new
  now = .DateTime~new
  e["VERIFIED"] = .true
  e["FROM"] = now - .TimeSpan~new(0,0,0,5)
  e["UNTIL"] = now + .TimeSpan~new(0,0,0,5)
  e["PRINCIPAL"] = principal; e["DOMAIN"] = domain; e["FRONT_DOOR"] = door; e["ACTION"] = action
  e["OBJECT_ID"] = target~alchemyObjectId; e["METHOD"] = methodName
  e["REVISION"] = "fixture-v1"; e["WORKGROUP"] = "fixture-workgroup"; e["PROFILE"] = "fixture-profile"
  e["INGRESS_ENDPOINT"] = endpoint; e["EXECUTION_ENDPOINT"] = endpoint
  e["FORWARD_ROUTE"] = .array~of(endpoint); e["REVERSE_ROUTE"] = .array~of(endpoint)
  e["EXECUTION_FOOTPRINT"] = .array~of(endpoint,"PROVIDER:GB","WORKSPACE:GB")
  e["INGRESS_FOOTPRINT"] = e["EXECUTION_FOOTPRINT"]~copy
  if mode == "NOFOOTPRINT" then e["EXECUTION_FOOTPRINT"] = .array~of(endpoint)
  e["DATA"] = .array~new
  if action == "IMAP_ENTER" | mode == "MISSING" then return e
  data = .directory~new
  refDigest = digest
  if mode == "DIGEST" then refDigest = "0"~copies(64)
  data["REF"] = .FixtureImapZoneRef~new("OBJ:FIXTURE-MAIL",refDigest)
  data["SOURCE_ENDPOINT"] = endpoint
  data["SOURCE_FOOTPRINT"] = .array~of(endpoint,"PROVIDER:GB","WORKSPACE:GB")
  data["FORWARD_ROUTE"] = .array~of(endpoint); data["REVERSE_ROUTE"] = .array~of(endpoint)
  e["DATA"]~append(data)
  return e
::requires "ImapRFAuthority.cls"
::requires "IdentityDirectory.cls"
::requires "LdapSecretBrokerAdapter.cls"

::requires "ImapRFImapsListener.cls"
::requires "RxSockSocketBinding.cls"

::requires "ImapSmtpMailboxProvider.cls"

::requires "ImapSmtpWritableProvider.cls"
