/* Actual IdentityDirectory, SecretBroker, RFDirectoryRoles, native Digest,
 * SocketProvider UDP. Isolated fixture identities; no production secrets. */
directory = .IdentityDirectory~new("SIP-TEST")
call check directory~createPrincipal("alice","uid=alice,dc=example","PERSON","Alice","1001")~ok,"principal"
call check directory~createCredential("alice-sip","cn=sip,uid=alice,dc=example","alice","SIP_DIGEST_SECRET","secret://alice/sip",.nil,.nil,"ACTIVE")~ok,"SIP credential"
call check directory~createGroup("registrars","cn=registrars,dc=example")~ok,"registrar group"
call check directory~createGroup("callers","cn=callers,dc=example")~ok,"caller group"
call check directory~addGroupMember("registrars","alice")~ok,"registrar membership"
secretProvider = .TestSecretProvider~new
secretProvider~put("secret://alice/sip","fixture-sip-password")
broker = .SecretBroker~new(secretProvider)
roles = .RFDirectoryRoles~new(directory,"SIP")
roles~bindRole("SIP_REGISTER","registrars")
roles~bindRole("SIP_INVITE","callers")
provider = .SipEstateCredentialProvider~new(directory,broker,roles)
sink = .CaptureSink~new
server = .SipServer~new("127.0.0.1",0,"estate-test","SHA-256",sink,.nil,provider)
client = .SipUdpTransport~new("127.0.0.1",0)
uri = "sip:127.0.0.1"
challenge = transact(server,client,request("REGISTER",uri,"unknown",1,"",client~bindPort))
call check challenge[1][1] == "register-challenge" & sip_message_status(challenge[2]) == 401,"unknown REGISTER challenged"
call check server~activeRegistrations~items == 0,"no unknown binding"
challenge = transact(server,client,request("REGISTER",uri,"1001",2,"",client~bindPort))
nonceHeader = sip_message_header(challenge[2],"WWW-Authenticate")
other = transact(server,client,request("REGISTER",uri,"unknown",3,"",client~bindPort))
auth = sip_digest_authorization(nonceHeader,"1001","fixture-sip-password","REGISTER",uri)
otherPeer = .SipUdpTransport~new("127.0.0.1",0)
crossPeer = transact(server,otherPeer,request("REGISTER",uri,"1001",4,auth,otherPeer~bindPort))
call check crossPeer[1][5] == "nonce-context-mismatch","challenge cannot cross UDP endpoint"
otherPeer~close
req = request("REGISTER",uri,"1001",4,auth,client~bindPort)
outcome = transact(server,client,req)
call check outcome[1][1] == "registered" & sip_message_status(outcome[2]) == 200,"valid REGISTER despite concurrent challenge"
call check broker~activeLeaseCount == 0,"lease retired"
call check server~activeRegistrations~items == 1,"one binding"
outcome = transact(server,client,request("REGISTER",uri,"1001",5,auth,client~bindPort))
call check outcome[1][1] == "register-challenge","replay rejected"
call check server~registrationForUser("1001")~revision == 1,"replay did not refresh binding"
nonceHeader = sip_message_header(outcome[2],"WWW-Authenticate")
wrong = sip_digest_authorization(nonceHeader,"1001","bad-password","REGISTER",uri)
outcome = transact(server,client,request("REGISTER",uri,"1001",6,wrong,client~bindPort))
call check sip_message_status(outcome[2]) == 401,"bad password rejected"
call check directory~removeGroupMember("registrars","alice")~ok,"revoke REGISTER role"
nonceHeader = sip_message_header(outcome[2],"WWW-Authenticate")
auth = sip_digest_authorization(nonceHeader,"1001","fixture-sip-password","REGISTER",uri)
outcome = transact(server,client,request("REGISTER",uri,"1001",7,auth,client~bindPort))
call check sip_message_status(outcome[2]) == 401,"revoked registration role fails closed"
call check server~registrationForUser("1001")~revision == 1,"denial did not change binding"
inviteUri = "sip:service@127.0.0.1"
outcome = transact(server,client,request("INVITE",inviteUri,"1001",1,"",client~bindPort))
call check sip_message_status(outcome[2]) == 401,"anonymous INVITE challenged"
auth = sip_digest_authorization(sip_message_header(outcome[2],"WWW-Authenticate"),"1001","fixture-sip-password","INVITE",inviteUri)
outcome = transact(server,client,request("INVITE",inviteUri,"1001",2,auth,client~bindPort))
call check sip_message_status(outcome[2]) == 401,"no INVITE role denies valid credential"
call check server~activeCalls~items == 0,"no unauthorized call or RTP endpoint"
call check directory~addGroupMember("callers","alice")~ok,"grant INVITE role"
auth = sip_digest_authorization(sip_message_header(outcome[2],"WWW-Authenticate"),"1001","fixture-sip-password","INVITE",inviteUri)
outcome = transact(server,client,request("INVITE",inviteUri,"1001",3,auth,client~bindPort))
call check outcome[1][1] == "invite" & sip_message_status(outcome[2]) == 100,"authenticated call accepted"
ok = client~receive(2)
call check sip_message_status(ok[1]) == 200,"INVITE 200 with SDP"
call check server~activeCalls~items == 1,"one authorized call"
callObject = server~call("INVITE-estate-fixture")
crlf = "0d0a"x
bye = "BYE" inviteUri "SIP/2.0" || crlf
bye ||= "Via: SIP/2.0/UDP 127.0.0.1;branch=z9hG4bKbye" || crlf
bye ||= "From: <sip:1001@127.0.0.1>;tag=fixture" || crlf
bye ||= "To:" sip_message_header(ok[1],"To") || crlf
bye ||= "Call-ID: INVITE-estate-fixture" || crlf
bye ||= "CSeq: 4 BYE" || crlf || "Content-Length: 0" || crlf || crlf
otherPeer = .SipUdpTransport~new("127.0.0.1",0)
spoof = transact(server,otherPeer,bye)
call check sip_message_status(spoof[2]) == 481,"foreign endpoint BYE refused"
call check server~activeCalls~items == 1,"spoof did not terminate call"
otherPeer~close
ended = transact(server,client,bye)
call check ended[1][1] == "bye" & sip_message_status(ended[2]) == 200,"valid BYE accepted"
call check callObject~rtpEndpoint~state == "CLOSED","BYE released RTP endpoint"
call check directory~updatePrincipal("alice",.nil,.nil,"SUSPENDED")~ok,"suspend principal"
outcome = transact(server,client,request("INVITE",inviteUri,"1001",5,"",client~bindPort))
auth = sip_digest_authorization(sip_message_header(outcome[2],"WWW-Authenticate"),"1001","fixture-sip-password","INVITE",inviteUri)
outcome = transact(server,client,request("INVITE",inviteUri,"1001",6,auth,client~bindPort))
call check sip_message_status(outcome[2]) == 401,"suspended principal denied"
sent = client~sendTo("invalid non-SIP packet","127.0.0.1",server~port)
malformed = server~poll(2)
call check malformed[1] == "malformed","malformed packet dropped without terminating service"

call check broker~activeLeaseCount == 0,"all leases retired"
call check \sink~leaked,"no Digest/secret/wireText in events"
client~close
server~close
say "PASS ESTATE AUTH UDP"
exit 0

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
::class CaptureSink
::attribute leaked get
::method init
  expose leaked
  leaked = .false
::method recordEvent
  expose leaked
  use strict arg data
  do name over data~allIndexes
    if name~caselessEquals("wireText") then leaked = .true
    value = data[name]~string
    if value~pos("fixture-sip-password") > 0 | value~pos("Digest username=") > 0 then leaked = .true
  end
::requires "sip_ldap_identity.cls"
::requires "IdentityDirectory.cls"
::requires "SecretBroker.cls"
::requires "RasenFalconAuth.cls"
