/* Approved host composition for public SMTP egress. The internal/private CA
 * remains separate: public MX certificate trust is OUTBOUND ONLY.
 * The caller supplies trusted service, durable store and secret references.
 */
::class SmtpInternetRelay public
::attribute dispatcher get
::method init
  expose dispatcher tls store dkimCrypto
  use strict arg service,store,heloName,publicCaBundle,dkimDomain,dkimSelector,dkimKeyFile,bridgeDirectory,socketConnector=.nil,dkimCrypto=.nil
  if service==.nil | store==.nil then raise syntax 88.900 array("SMTP durable service required")
  if publicCaBundle="" | dkimKeyFile="" | bridgeDirectory="" then raise syntax 88.900 array("Explicit outbound CA and DKIM secret required")
  if \.File~new(publicCaBundle)~exists | \.File~new(dkimKeyFile)~exists then raise syntax 88.900 array("Outbound TLS/DKIM file absent")
  config=.SecureSocketClientConfig~new
  config~caFile=publicCaBundle; config~bridgeDirectory=bridgeDirectory; config~verifyPeer=.true
  config~readTimeout=300; config~writeTimeout=300
  tls=.OpenSslSecureSocketClientProvider~new(config)
  if \tls~available then raise syntax 88.900 array("Outbound TLS provider unavailable")
  if socketConnector==.nil then socketConnector=.SmtpNativeTcpConnector~new
  plain=.RxSockStartTlsSmtpRelayTransport~new(tls,socketConnector)
  routed=.MxFailoverSmtpRelayTransport~new(plain)
  if dkimCrypto==.nil then dkimCrypto=.SmtpDkimCrypto~new(bridgeDirectory||"/openssl_dkim.bridge.json")
  signer=.SmtpDkimSigner~new(dkimDomain,dkimSelector,dkimKeyFile,dkimCrypto)
  transport=.SmtpDkimRelayTransport~new(signer,routed)
  resolver=.DnsSmtpNextHopResolver~new(heloName)
  dispatcher=.SmtpOutboundDispatcher~new(service,store,resolver,transport)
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
    if wordpos(r~value~state,"PENDING DEFERRED DISPATCHING UNCERTAIN")=0 then iterate
    outcome=dispatcher~dispatch(id,.true,now)
    if outcome~code="NOT_DUE" then iterate
    if outcome~code="UNCERTAIN" & r~value~state="UNCERTAIN" then iterate
    results[id]=outcome~code
  end
  return results
::method close
  expose tls dkimCrypto
  if tls<>.nil then do; tls~close; tls=.nil; end
  if dkimCrypto<>.nil then do; dkimCrypto~close; dkimCrypto=.nil; end
::requires "SmtpMxRouting.cls"
::requires "SmtpDkimSigning.cls"
::requires "SecureSocketOpenSslClient.cls"
