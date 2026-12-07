/* Estate host supplies a trusted local bootstrap Routine returning a Directory
 * with DIRECTORY, BROKER, ROLES, and optional LOG_SINK / SOCKET_PROVIDER.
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
configuration = .Routine~newFile(bootstrapFile)~call
provider = .SipEstateCredentialProvider~new(configuration["DIRECTORY"],configuration["BROKER"],configuration["ROLES"])
server = .SipServer~new(bindAddress,port,realm,"SHA-256",configuration["LOG_SINK"],configuration["SOCKET_PROVIDER"],provider)
signal on halt name shutdown
say "SIP ready on" bindAddress || ":" || server~port "realm" realm
do forever
  event = server~poll(1)
  if event[1] <> "timeout" then say "SIP EVENT" event[1]
end
shutdown:
server~close
exit 0
::requires "sip_ldap_identity.cls"
