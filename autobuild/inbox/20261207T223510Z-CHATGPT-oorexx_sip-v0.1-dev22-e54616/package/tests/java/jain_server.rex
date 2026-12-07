/* Isolated real service. Optional test carrier drops four replies exactly once. */
parse arg mode
provider = .SipSocketFactory~defaultProvider
if mode == "loss" then provider = .LossProvider~new(provider)
admission = value("SIP_TEST_ADMISSION",,"ENVIRONMENT")
if admission == "zonal" then do
  installed = .SipEstateCryptoInstaller~install
  f = sip_zonal_fixture("fixture-only",.true)
  credentials = .SipZonalCredentialProvider~boot(f["DIRECTORY"],f["BROKER"],f["CONFIG"],f["DOMAIN"],f["SURFACE_FACTORY"],f["RESOLVER_FACTORY"],f["AUTH_RING"],f["ACCESS_AUTHORITY"],f["PERMISSION_AUTHORITY"],f["GATEWAY_PACKAGES"])
  server = .SipServer~new("127.0.0.1",0,"jain-sip-test","SHA-256",.nil,provider,credentials)
end
else do
  server = .SipServer~new("127.0.0.1",0,"jain-sip-test","SHA-256",.nil,provider)
  rc = server~credential("1001","fixture-only")
end
say "READY" server~port
created = 0
ended = 0
replayed = 0
active = .nil; media = .nil
numeric digits 20
deadline=sip_monotonic_millis()+60000
do while sip_monotonic_millis()<deadline
  waitSeconds=2
  if media\==.nil then if media~state=="OPEN" then waitSeconds=0.02
  event = server~poll(waitSeconds)
  if event[1]\=="timeout" then say "EVENT" event[1]
  if event[1] == "transaction-retransmission" then replayed += 1
  if event[1] == "invite" then do
    created += 1
    active = server~call(event[2])
  end
  if event[1]=="ack" then if active\==.nil then if active~confirmed & media==.nil then do
    media=active~openAudioStream(16,16)
    if \media~startReceive | \media~startTransmit then exit 9
  end
  if media\==.nil then if media~state=="OPEN" then do
    do i=1 to 8
      frame=media~readFrame
      if frame==.nil then leave
      if \media~writeFrame(frame) then exit 10
    end
  end
  if event[1] == "bye" then do
    ended += 1
    if server~activeCalls~items <> 0 then exit 2
    if active~rtpEndpoint~state <> "CLOSED" then exit 3
    if media==.nil then exit 11
    if media~state\=="CLOSED" then exit 12
    stats=media~stats
    if stats["RX_FRAMES"]\==3 | stats["TX_FRAMES"]\==3 then exit 13
    say "PASS JAIN peer media stream joined on BYE"
  end
  if event[1] == "unregistered" then leave
end
registrations = server~activeRegistrations~items
backend = value("SIP_CRYPTO_BACKEND",,"ENVIRONMENT")
if backend == "crypto" | backend == "foreign" then do
  crypto = .local["SIP.CRYPTO.PROVIDER"]
  op = "foreign.SHA-256"
  if backend == "crypto" then op = "crypto.sha256.digest/1"
  if crypto~count(op) < 10 | crypto~count("foreign.random") < 5 | crypto~count("foreign.equal") < 3 then exit 6
  say "PASS live SIP cryptographic dispatch" backend
end
if admission == "zonal" then do
  if f["STATE"]["REG"] \== 2 | f["STATE"]["INV"] \== 1 | f["BROKER"]~activeLeaseCount \== 0 then exit 7
  if credentials~auditEvents~items \== 3 then exit 8
  say "PASS JAIN peer used canonical zonal METHOD permission three times"
end
server~close
if created <> 1 | ended <> 1 | registrations <> 0 then exit 4
if mode == "loss" then do
  if replayed <> 3 then exit 5
  say "PASS three actual JAIN retransmissions and server INVITE timer; no duplicated application state"
end
say "PASS independent peer server state and RTP release"
exit 0

::class LossProvider
::method init
  expose inner first
  use strict arg inner
  first = .true
::method listenerAt
  expose inner first
  use strict arg address
  endpoint = inner~listenerAt(address)
  if first then do
    first = .false
    return .LossEndpoint~new(endpoint)
  end
  return endpoint

::class LossEndpoint
::method init
  expose inner drops
  use strict arg inner
  drops = .set~of("REGISTER 401","REGISTER 200","INVITE 200","BYE 200")
::method address
  expose inner
  return inner~address
::method localPort
  expose inner
  return inner~localPort
::method sendTo
  expose inner drops
  use strict arg data, peer, port
  key = sip_message_header(data,"CSeq")~word(2) sip_message_status(data)
  if drops~hasIndex(key) then do
    drops~remove(key)
    say "TEST DROP" key
    return data~length
  end
  return inner~sendTo(data,peer,port)
::method recvFrom
  expose inner
  use strict arg size, seconds
  return inner~recvFrom(size,seconds)
::method close
  expose inner
  return inner~close
::requires "sip.cls"

::requires "zonal_fixture.cls"
::requires "sip_zonal_admission.cls"
::requires "sip_estate_crypto.cls"
