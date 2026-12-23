/* Trusted service bootstrap only. The estate's ApplicationAuthorization
 * owns route admission, role compilation and the actual METHOD checkpoint.
 * Hand the gateway only service~session(verifiedCredential, frontDoor).
 * Configuration and raw SMTP service references never cross that boundary. */
::class SmtpApplicationAuthorization public
::method start class
  use strict arg configuration,authenticator,service,drafts,sealer,capAuthority,resolverFactory,authRing,accessAuthority,permissionAuthority,gatewayPackages,zoneGate
  if configuration==.nil | service==.nil | drafts==.nil | zoneGate==.nil then
    raise syntax 88.900 array("SMTP application configuration required")
  factory=.SmtpSecuredSurfaceFactory~new(service,drafts,sealer,capAuthority,zoneGate)
  return configuration~start("SMTP:MAIL",authenticator,factory,resolverFactory,authRing,accessAuthority,permissionAuthority,gatewayPackages)

::requires "ApplicationAuthorization.cls"
::requires "SmtpSecuredSubmission.cls"

::requires "SmtpPublicZoneGate.cls"
