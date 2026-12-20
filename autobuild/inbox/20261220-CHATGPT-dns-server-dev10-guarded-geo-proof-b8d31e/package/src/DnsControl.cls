/* Nudge and bootstrap adapters. None of these objects is reachable from DNS
   query processing. The LDAP client is injected after estate TLS and Bind. */
::class DnsLdapSource public
::method init
  expose client generationDn
  use strict arg clientArg, generationDnArg
  if clientArg == .nil | generationDnArg == "" then raise syntax 88.900 array("LDAP client and explicit generation DN required")
  client = clientArg
  generationDn = generationDnArg
::method fetch
  expose client generationDn
  if \client~connected then return .array~of("UNAVAILABLE",.nil)
  if \client~tlsActive then return .array~of("UNTRUSTED_TRANSPORT",.nil)
  /* Do not search for zone records individually. One exact BASE request. */
  result = client~search(generationDn,"BASE","(objectClass=oorexxDnsGeneration)",.array~of("oorexxDnsEnvelope"))
  if \result~ok then do
    if wordpos(result~code,"LDAP_NOT_CONNECTED LDAP_SEND_FAILED LDAP_CONNECTION_CLOSED") > 0 then return .array~of("UNAVAILABLE",.nil)
    return .array~of("LDAP_ERROR",.nil)
  end
  entries = result~value
  if entries~items <> 1 then return .array~of("INVALID_GENERATION",.nil)
  values = entries[1]~attributes~get("oorexxDnsEnvelope")
  if values~items <> 1 then return .array~of("INVALID_GENERATION",.nil)
  if length(values[1]) = 0 | length(values[1]) > 16777216 then return .array~of("INVALID_GENERATION",.nil)
  return .array~of("OK",values[1])

::class DnsEmergencyFiles public
::method init
  expose path writer
  use strict arg pathArg, writerArg
  if pathArg == "" | writerArg == .nil then raise syntax 88.900 array("Explicit emergency path and durable writer required")
  path = pathArg
  writer = writerArg
::method readCandidate
  expose path
  file = .stream~new(path)
  if file~open("READ") \== "READY:" then return .nil
  bytes = file~chars
  if bytes < 1 | bytes > 16777216 then do
    file~close
    return .nil
  end
  envelope = file~charin(1,bytes)
  file~close
  if length(envelope) <> bytes then return .nil
  /* Not trusted until the same estate verifier revalidates it. */
  return envelope
::method persistVerified
  expose path writer
  use strict arg verified
  /* writer commits exact signed bytes and rollback floor in one durable
     compare-and-replace transaction. Must fsync data AND parent directory or
     use an equivalent estate durable commit. No unsigned fallback. */
  envelope = verified["envelope"]
  if envelope == .nil then return .false
  if length(envelope) < 1 | length(envelope) > 16777216 then return .false
  return writer~commitGeneration(path,envelope,verified["epoch"],verified["revision"],verified["holder"],verified["digest"])

::class DnsNudgeController public
::method init
  expose source emergency view
  use strict arg sourceArg, emergencyArg, viewArg
  source = sourceArg
  emergency = emergencyArg
  view = viewArg
::method boot
  expose source emergency view
  result = source~fetch
  if result[1] == "OK" then return view~install(result[2])
  /* An invalid fresh response is not proof of transport unavailability.
     Fail closed rather than conceal directory corruption. */
  if result[1] \== "UNAVAILABLE" then return result[1]
  candidate = emergency~readCandidate
  if candidate == .nil then return "NO_EMERGENCY_GENERATION"
  return view~install(candidate)
::method onNudge
  expose source view
  /* Queue Fabric delivers an authenticated nudge; it does not authorise
     a generation. Always fetch the committed LDAP generation. */
  result = source~fetch
  if result[1] \== "OK" then return result[1]
  return view~install(result[2])
::method expire
  expose view
  /* Invoked by trusted control timer/lease monitor, not a query handler. */
  return view~withdraw

::method expireTicket
  expose view
  use strict arg ticket,clock
  return view~expireTicket(ticket,clock)
