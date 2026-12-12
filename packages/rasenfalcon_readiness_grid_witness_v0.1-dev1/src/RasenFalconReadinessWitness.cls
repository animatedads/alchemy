/* Architecture: Tom Dyer. Implementation: ChatGPT GPT-6.2.
 * Emulator consumer of the existing evidence-only readiness catalogue.
 * No receipt admission, deployment, network listener or external effect.
 */
::requires 'ArchitectureRasenFalconBaseline.cls'
::class RasenFalconReadinessWitness public
::method init
  expose catalogue count
  catalogue = .ArchitectureRasenFalconBaseline~build('rasenfalcon')
  count = 0
::attribute state get
  expose count
  return count~string
::attribute state set
  expose count
  use strict arg value
  if \value~datatype('W') then raise syntax 93.900 array('WITNESS_STATE')
  if value < 0 then raise syntax 93.900 array('WITNESS_STATE')
  count = value + 0
::method effects
  use strict arg request
  return 'NONE'
::method handle
  expose catalogue count
  use strict arg request, world
  count += 1
  parse var request verb service extra
  if verb \== 'CHECK' | extra \== '' then return count 'DENIED READ_ONLY'
  p = catalogue~projection
  if service == 'overall' then return count p['status'] p['evidenceCompleteServiceCount']'/'p['serviceCount']
  services = p['services']
  if \services~hasIndex(service) then return count 'DENIED UNKNOWN_SERVICE'
  s = services[service]
  reply = count service s['status'] s['verifiedGates']'/'s['totalGates']
  do id over s['missingGateIds']
    reply = reply id
  end
  return reply
