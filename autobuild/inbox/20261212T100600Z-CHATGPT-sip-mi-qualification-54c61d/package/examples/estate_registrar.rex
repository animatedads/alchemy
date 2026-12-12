/* Estate host supplies a trusted local bootstrap Routine returning a Directory
 * with DIRECTORY, BROKER, CONFIG, DOMAIN, SURFACE_FACTORY, RESOLVER_FACTORY,
 * AUTH_RING, ACCESS_AUTHORITY, PERMISSION_AUTHORITY, GATEWAY_PACKAGES, and
 * optional LOG_SINK / SOCKET_PROVIDER. See docs/ZONAL_ADMISSION_DEV21.md.
 * This entry point intentionally defaults to loopback; no public deployment
 * is qualified. Bootstrap source is operator-controlled, never a SIP input. */
parse arg bootstrapFile bindAddress port realm
if bootstrapFile == "" | realm == "" then do
  say "Usage: rexx estate_registrar.rex bootstrap.rex bind-address port realm"
  exit 2
end
if bindAddress == "" then bindAddress = "127.0.0.1"
if port == "" then port = 5060
if bindAddress == "0.0.0.0" | bindAddress == "::" then do
  say "Explicit interface required for SIP/SDP advertisement"
  exit 2
end
/* Install the shared estate crypto runtime before loading keys or the config.
   SIP native/default and direct-FR/crypto modes remain selectable separately. */
installed = .SipEstateCryptoInstaller~install
mode = value("SIP_CRYPTO_BACKEND",,"ENVIRONMENT")
if mode == "foreign" | mode == "crypto" then do
  if \.local~hasIndex("SIP.CRYPTO.PROVIDER") then accelerator = .SipCryptoAccelerator~install(mode)
end
else if mode \== "" & mode \== "native" then raise syntax 88.900 array("Invalid SIP crypto backend")
configuration = .Routine~newFile(bootstrapFile)~call
provider = .SipZonalCredentialProvider~boot(configuration["DIRECTORY"],configuration["BROKER"],configuration["CONFIG"],configuration["DOMAIN"],configuration["SURFACE_FACTORY"],configuration["RESOLVER_FACTORY"],configuration["AUTH_RING"],configuration["ACCESS_AUTHORITY"],configuration["PERMISSION_AUTHORITY"],configuration["GATEWAY_PACKAGES"])
server = .SipServer~new(bindAddress,port,realm,"SHA-256",configuration["LOG_SINK"],configuration["SOCKET_PROVIDER"],provider)
service = .SipServiceLifecycle~new(server)
signal on halt name shutdown
say "SIP ready on" bindAddress || ":" || service~boundPort "realm" realm
do forever
  event = service~poll(1)
  if event[1] <> "timeout" then say "SIP EVENT" event[1]
end
shutdown:
if service~close then exit 0
exit 1
::requires "sip_zonal_admission.cls"
::requires "sip_crypto.cls"
::requires "sip_estate_crypto.cls"
::requires "sip_service_lifecycle.cls"
