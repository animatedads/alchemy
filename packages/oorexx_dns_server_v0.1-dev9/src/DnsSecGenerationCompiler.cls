/* Host composition root supplies independently configured key/mode/crypto
   and trusted clock bounds. Existing DnsActiveView verifier performs Auth,
   quorum/epoch, zone and digest checks before this compiler runs. */
::class DnsSecGenerationCompiler public
::method init
  expose mode key crypto clock
  use strict arg mode,key,crypto,clock
  if mode<>"NSEC" & mode<>"NSEC3" then raise syntax 88.900 array("Signed mode required")
  if length(key)<>68 | crypto==.nil | clock==.nil then raise syntax 88.900 array("Signed configuration required")
::method compile
  expose mode key crypto clock
  use strict arg zone,verified
  signal on syntax name invalid
  bounds=clock~bounds
  if bounds==.nil then return .nil
  if bounds~items<>2 then return .nil
  return .DnsSecSnapshot~new(zone,verified["records"],mode,key,crypto,bounds[1],bounds[2])
invalid:
  return .nil
::requires "DnsSecSnapshot.cls"
