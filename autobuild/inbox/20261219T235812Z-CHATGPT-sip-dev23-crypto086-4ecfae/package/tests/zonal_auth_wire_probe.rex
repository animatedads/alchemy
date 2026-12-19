/* Actual shared ApplicationAuthorization, RoleBindingStore, zone book,
 * METHOD checkpoint, Identity Directory, Secret Broker and native SIP UDP.
 * Route and data attestations are TEST ONLY, never production UK evidence.
 */
installed = .SipEstateCryptoInstaller~install
say "PASS shared Crypto SHA-256 and HMAC-SHA-512 native startup evidence"
fixture = sip_zonal_fixture("fixture-sip-password")
directory = fixture["DIRECTORY"]; broker = fixture["BROKER"]; identity = fixture["IDENTITY"]
config = fixture["CONFIG"]; factory = fixture["SURFACE_FACTORY"]; resolverFactory = fixture["RESOLVER_FACTORY"]
ring = fixture["AUTH_RING"]; accessAuthority = fixture["ACCESS_AUTHORITY"]; permissionAuthority = fixture["PERMISSION_AUTHORITY"]
gatewayPackage = fixture["GATEWAY"]; fields = fixture["FIELDS"]; surface = fixture["SURFACE"]
zone = fixture["ZONE"]; state = fixture["STATE"]; earlier = fixture["EARLIER"]
token = identity~activate("alice","1001")
call check identity~resolve(token,"SIP.TEST")["PRINCIPAL"] == "alice","opaque credential resolves exact principal"
call check identity~resolve(token,"OTHER.DOMAIN") == .nil,"opaque credential cannot cross domain"
identity~retire
call check identity~resolve(token,"SIP.TEST") == .nil,"retired opaque credential rejected"
testGateway = .Package~new("SipGatewayTokenFixture",.array~of("::class Gateway public","::method probe"," return 1"))
service = config~start("SIP.TEST",identity,factory,resolverFactory,ring,accessAuthority,permissionAuthority,.array~of(testGateway))
provider = .SipZonalCredentialProvider~boot(directory,broker,config,"SIP.TEST",factory,resolverFactory,ring,accessAuthority,permissionAuthority,.array~of(gatewayPackage))
server = .SipServer~new("127.0.0.1",0,"estate-test","SHA-256",.nil,.nil,provider)
call noZoneRejected
call providerReplacementRejected server
client = .SipUdpTransport~new("127.0.0.1",0)
uri = "sip:127.0.0.1"
inviteUri = "sip:service@127.0.0.1"
call check identity~resolve("1001","SIP.TEST") == .nil,"wire username is not a verified credential"
fake = .table~new
do field over fields
  fake[field] = "127.0.0.1"
end
call check service~session("1001","sip")~invoke("register",fake)~code == "AUTHENTICATION_REQUIRED","arbitrary session cannot authenticate"
attempt = transact(server,client,request("REGISTER",uri,"1001",1,"",client~bindPort))
call check sip_message_status(attempt[2]) == 401 & state["REG"] == 0,"challenge does not enter protected method"
wrong = sip_digest_authorization(sip_message_header(attempt[2],"WWW-Authenticate"),"1001","bad-password","REGISTER",uri)
attempt = transact(server,client,request("REGISTER",uri,"1001",2,wrong,client~bindPort))
call check sip_message_status(attempt[2]) == 401 & state["REG"] == 0,"bad Digest cannot invoke policy surface"
auth = sip_digest_authorization(sip_message_header(attempt[2],"WWW-Authenticate"),"1001","fixture-sip-password","REGISTER",uri)
req = request("REGISTER",uri,"1001",3,auth,client~bindPort)
t = time("R")
attempt = transact(server,client,req)
elapsed = time("E") * 1000
call check sip_message_status(attempt[2]) == 200,"verified REGISTER permitted"
say "BENCH zonal protected REGISTER (UDP, Digest, broker, shared policy)" elapsed "ms"
call check server~activeRegistrations~items == 1 & state["REG"] == 1,"one protected REGISTER and one binding"
attempt = transact(server,client,req)
call check sip_message_status(attempt[2]) == 200 & state["REG"] == 1,"identical retransmission does not re-invoke"
attempt = transact(server,client,request("REGISTER",uri,"1001",4,auth,client~bindPort))
call check sip_message_status(attempt[2]) == 401 & state["REG"] == 1,"nonce replay does not re-invoke"
call check config~revokeRole("B1",.DateTime~new,"SERVICE"),"live role revoked"
auth = sip_digest_authorization(sip_message_header(attempt[2],"WWW-Authenticate"),"1001","fixture-sip-password","REGISTER",uri)
req = request("REGISTER",uri,"1001",5,auth,client~bindPort)
attempt = transact(server,client,req)
call check sip_message_status(attempt[2]) == 403 & state["REG"] == 1,"valid Digest revoked grant returns forbidden"
call check server~registrationForUser("1001")~revision == 1,"denied refresh leaves existing binding unchanged"
attempt = transact(server,client,req)
call check sip_message_status(attempt[2]) == 403 & state["REG"] == 1,"denied transaction retransmission cached"
call check config~bindRole("B2","ALICE","REG","SERVICE:SIP",earlier,.nil,"SERVICE","GB"),"restore REGISTER binding"
zone~route("US")
attempt = authenticate(server,client,"REGISTER",uri,6)
call check sip_message_status(attempt[2]) == 403 & state["REG"] == 1,"foreign execution zone denies valid Digest"
zone~route("GB")
zone~dataMode("MISSING")
attempt = authenticate(server,client,"REGISTER",uri,8)
call check sip_message_status(attempt[2]) == 403 & state["REG"] == 1,"missing data policy denies register"
zone~dataMode("GB")
zone~endpointExpiry("EXPIRED")
attempt = authenticate(server,client,"REGISTER",uri,10)
call check sip_message_status(attempt[2]) == 403 & state["REG"] == 1,"expired endpoint evidence denies register"
zone~endpointExpiry("FRESH")
attempt = authenticate(server,client,"INVITE",inviteUri,12)
call check sip_message_status(attempt[2]) == 403 & state["INV"] == 0 & server~activeCalls~items == 0,"REGISTER role cannot allocate call or RTP"
call check config~bindRole("B3","ALICE","CALL","SERVICE:SIP",earlier,.nil,"SERVICE","GB"),"grant CALL role"
zone~changeAt(2)
attempt = authenticate(server,client,"INVITE",inviteUri,14)
call check sip_message_status(attempt[2]) == 403 & state["INV"] == 0 & server~activeCalls~items == 0,"zone evidence changes at METHOD checkpoint deny call"
zone~changeAt(0)
attempt = authenticate(server,client,"INVITE",inviteUri,16)
call check sip_message_status(attempt[2]) == 100 & state["INV"] == 1,"verified and authorized INVITE"
ok = client~receive(2)
call check sip_message_status(ok[1]) == 200 & server~activeCalls~items == 1,"only approved call allocates RTP"
call check directory~updatePrincipal("alice",.nil,.nil,"SUSPENDED")~ok,"suspend principal"
attempt = authenticate(server,client,"REGISTER",uri,18)
call check sip_message_status(attempt[2]) == 401 & state["REG"] == 1,"suspended principal cannot provision"
call check broker~activeLeaseCount == 0,"all secret leases retired"
call check provider~admitVerified("1001","REGISTER","127.0.0.1",client~bindPort~string,uri,"","", "0") == .false,"completed or failed transaction leaves no reusable provision"
audit = provider~auditEvents
call check audit~items >= 7,"canonical METHOD and zone admission audit observed"
call bypassDenied gatewayPackage~findClass("Gateway")~new,surface
client~close
server~close
say "PASS SIP ZONAL UDP"
exit 0

noZoneRejected: procedure
  signal on any name noZoneDenied
  config = .SipZonalAuthorizationConfiguration~new("SIP","1","SERVICE","APPROVER",.nil)
  signal off any
  raise syntax 88.900 array("FAIL unzoned configuration accepted")
noZoneDenied:
  say "PASS missing zone authority rejects configuration"
  return

providerReplacementRejected: procedure
  use strict arg server
  signal on any name providerReplacementDenied
  ignored = server~setCredentialProvider(.nil)
  signal off any
  raise syntax 88.900 array("FAIL zonal provider replaceable")
providerReplacementDenied:
  say "PASS zonal provider cannot be disabled after boot"
  return

bypassDenied: procedure
  use strict arg gateway,surface
  signal on any name bypassSendDenied
  ignored = gateway~bypass(surface)
  signal off any
  raise syntax 88.900 array("FAIL direct protected send")
bypassSendDenied:
  say "PASS direct protected send denied"
  return

authenticate: procedure
  use strict arg server,client,verb,uri,seq
  response = transact(server,client,request(verb,uri,"1001",seq,"",client~bindPort))
  call check sip_message_status(response[2]) == 401,"fresh challenge" verb seq
  auth = sip_digest_authorization(sip_message_header(response[2],"WWW-Authenticate"),"1001","fixture-sip-password",verb,uri)
  return transact(server,client,request(verb,uri,"1001",seq+1,auth,client~bindPort))

check: procedure
  use strict arg passed,label
  if \passed then raise syntax 88.900 array("FAIL" label)
  say "PASS" label
  return
transact: procedure
  use strict arg server,client,raw
  sent = client~sendTo(raw,"127.0.0.1",server~port)
  event = server~poll(2)
  reply = client~receive(2)
  if reply == .nil then raise syntax 88.900 array("missing response")
  return .array~of(event,reply[1])
request: procedure
  use strict arg verb,uri,user,seq,auth,port
  crlf = "0d0a"x
  body = ""
  if verb == "INVITE" then body = "v=0" || crlf || "o=test 1 1 IN IP4 127.0.0.1" || crlf || "s=test" || crlf || "c=IN IP4 127.0.0.1" || crlf || "t=0 0" || crlf || "m=audio 40000 RTP/AVP 0" || crlf
  raw = verb uri "SIP/2.0" || crlf
  raw ||= "Via: SIP/2.0/UDP 127.0.0.1:" || port || ";branch=z9hG4bK" || seq || ";rport" || crlf
  raw ||= "From: <sip:" || user || "@127.0.0.1>;tag=fixture" || crlf
  if verb == "REGISTER" then raw ||= "To: <sip:" || user || "@127.0.0.1>" || crlf
  else raw ||= "To: <" || uri || ">" || crlf
  raw ||= "CSeq:" seq verb || crlf
  raw ||= "Call-ID:" verb || "-estate-fixture" || crlf
  raw ||= "Contact: <sip:" || user || "@127.0.0.1:" || port || ">" || crlf
  raw ||= "Max-Forwards: 70" || crlf
  if auth <> "" then raw ||= "Authorization:" auth || crlf
  if body <> "" then raw ||= "Content-Type: application/sdp" || crlf
  raw ||= "Content-Length:" body~length || crlf || crlf || body
  return raw

::requires "zonal_fixture.cls"
::requires "sip_zonal_admission.cls"
::requires "IdentityDirectory.cls"
::requires "SecretBroker.cls"
::requires "ApplicationAuthorization.cls"

::requires "sip_estate_crypto.cls"
