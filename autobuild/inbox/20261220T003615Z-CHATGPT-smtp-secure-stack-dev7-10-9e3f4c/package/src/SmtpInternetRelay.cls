/* Approved host composition for public SMTP egress. The internal/private CA
 * remains separate: public MX certificate trust is OUTBOUND ONLY.
 * The caller supplies trusted service, durable store and secret references.
 */
::class SmtpInternetRelay public
::attribute dispatcher get
::method init
  expose dispatcher tls store dkimCrypto dns fence ownsDns
  use strict arg service,store,heloName,publicCaBundle,dkimDomain,dkimSelector,dkimKeyFile,bridgeDirectory,socketConnector=.nil,dkimCrypto=.nil,dnsProvider=.nil,mxPort=25
  if \mxPort~datatype("W") then raise syntax 88.900 array("Invalid SMTP destination port")
  if mxPort<1 | mxPort>65535 then raise syntax 88.900 array("Invalid SMTP destination port")
  if service==.nil | store==.nil then raise syntax 88.900 array("SMTP durable service required")
  if publicCaBundle="" | dkimKeyFile="" | bridgeDirectory="" then raise syntax 88.900 array("Explicit outbound CA and DKIM secret required")
  if \.File~new(publicCaBundle)~exists | \.File~new(dkimKeyFile)~exists then raise syntax 88.900 array("Outbound TLS/DKIM file absent")
  zoneGate=store~publicZoneGate
  if zoneGate==.nil then raise syntax 88.900 array("Public SMTP requires shared zonal store admission")
  config=.SecureSocketClientConfig~new
  config~caFile=publicCaBundle; config~bridgeDirectory=bridgeDirectory; config~verifyPeer=.true
  config~readTimeout=300; config~writeTimeout=300
  tls=.OpenSslSecureSocketClientProvider~new(config)
  if \tls~available then raise syntax 88.900 array("Outbound TLS provider unavailable")
  /* Acquire TCP through the estate binding. The connector remains injectable
     for commissioned providers and route-specific policy. */
  if socketConnector==.nil then do
    sockets=.SocketProvider~new(.RegisteredSocketAddressProvider~new)
    sockets~registerBinding(.SocketTransportKind~TCP,.RxSockTcpBinding~new)
    socketConnector=.SmtpPlatformSocketConnector~new(sockets,"smtp.relay")
  end
  plain=.RxSockStartTlsSmtpRelayTransport~new(tls,socketConnector)
  if dkimCrypto==.nil then do
    .SmtpCryptoProfile~requireAcceleration
    dkimCrypto=.SmtpCryptoDkimProvider~new(bridgeDirectory||"/openssl_dkim.bridge.json")
  end
  signer=.SmtpDkimSigner~new(dkimDomain,dkimSelector,dkimKeyFile,dkimCrypto)
  signedHop=.SmtpDkimRelayTransport~new(signer,plain)
  transport=.MxFailoverSmtpRelayTransport~new(.SmtpZonedHopTransport~new(zoneGate,signedHop))
  ownsDns=(dnsProvider==.nil)
  if ownsDns then dns=.SmtpMxDns~new(bridgeDirectory)
  else dns=dnsProvider
  resolver=.DnsSmtpNextHopResolver~new(heloName,dns,mxPort)
  fence=.SmtpLocalSpoolFence~new(store~dispatchFenceRoot,bridgeDirectory)
  dispatcher=.SmtpOutboundDispatcher~new(service,store,resolver,transport,.nil,fence,zoneGate)
/* Single owning worker only. Queue Fabric remains the durable scheduler /
 * partition and lease authority. This tick also recovers missed wakeups
 * from the existing spool ledger. Never run parallel ticks across workers. */
::method tick
  expose dispatcher store
  use strict arg limit=100,now=(.DateTime~new)
  results=.directory~new
  do id over store~spoolIds
    if results~items>=limit then leave
    r=store~loadSpool(id)
    if \r~ok then iterate
    if r~value~state="HELD" then do
      if \self~retryableRecipient(r~value) then iterate
    end
    else if wordpos(r~value~state,"PENDING DEFERRED DISPATCHING UNCERTAIN")=0 then iterate
    outcome=dispatcher~dispatch(id,.true,now)
    if outcome~code="NOT_DUE" then iterate
    if outcome~code="UNCERTAIN" & r~value~state="UNCERTAIN" then iterate
    results[id]=outcome~code
  end
  return results
::method retryableRecipient private
  expose store
  use strict arg spool
  states=store~recipientStates(spool~spoolId,spool~recipients)
  do recipient over spool~recipients
    state=states[recipient~string]
    if state==.nil then return .true
    if state~isA(.Directory) then state=state["state"]
    if wordpos(state,"PENDING DEFERRED DISPATCHING")>0 then return .true
  end
  return .false
::method close
  expose tls dkimCrypto dns fence ownsDns
  if fence<>.nil then do; fence~close; fence=.nil; end
  if dns<>.nil then do
    if ownsDns then dns~close
    dns=.nil
  end
  if tls<>.nil then do; tls~close; tls=.nil; end
  if dkimCrypto<>.nil then do; dkimCrypto~close; dkimCrypto=.nil; end
::requires "SmtpMxRouting.cls"
::requires "SmtpCryptoDkimProvider.cls"
::requires "SmtpCryptoProfile.cls"
::requires "SecureSocketOpenSslClient.cls"

::requires "SmtpLocalSpoolFence.cls"

::requires "SmtpPublicZoneGate.cls"

::requires "RxSockSocketBinding.cls"
