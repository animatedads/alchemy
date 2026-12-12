/* Estate GridEmulator v0.1-dev17 MI service probe for remote compute routing.
 * Test fixture ONLY. A real Remote Compute MU runs on an MU, not an MI.
 * This probe validates that authenticated grid clients can reach a UK-resident
 * service, survive failover, and cannot accidentally dispatch a provider.
 */
::class RemoteComputeGridProbe public
::method module_version class
  return '0.1-dev4'
::method module_lastChanged class
  return '2026-12-12'
::method init
  expose replies
  replies=0
::attribute state get
  expose replies
  return replies
::attribute state set
  expose replies
  use strict arg replies
::method effects
  use strict arg request
  return 'NONE'
::method handle
  expose replies
  use strict arg request, world
  replies+=1
  op=request~word(1)~upper
  if op=='PROBE' then return 'PROBE compute.remote/0.1 NO_PROVIDER_BOUND'
  if op=='STATUS' then return 'STATUS UNAVAILABLE_NO_AUTHORITY'
  if op=='DISPATCH' then return 'DENY NO_PLACEMENT_AUTHORITY'
  if op=='CANCEL' then return 'DENY NO_PROVIDER_SESSION'
  if op=='RECOVER' then return 'DENY NO_PROVIDER_EVIDENCE'
  return 'DENY UNSUPPORTED_OPERATION'
