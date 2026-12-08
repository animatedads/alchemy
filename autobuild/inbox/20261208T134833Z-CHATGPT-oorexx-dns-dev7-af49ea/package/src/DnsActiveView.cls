/* Control plane seam: production cannot use a lab file as authority.
   verifyCommitted and persistVerified are estate adapter contracts, not local
   substitutes for Auth, LDAP authority or the grid quorum. */
::class DnsActiveView public
::method init
  expose active epoch revision digest holder zoneName verifier emergency compiler
  use strict arg zoneNameArg, verifierArg, emergencyArg, compiler=.nil
  if verifierArg == .nil | emergencyArg == .nil then raise syntax 88.900 array("Authority and durable store required")
  zoneName = translate(zoneNameArg)
  verifier = verifierArg
  emergency = emergencyArg
  active = .nil
  epoch = -1
  revision = -1
  holder = ""
  digest = ""
::method install
  expose active epoch revision digest holder zoneName verifier emergency compiler
  numeric digits 20
  use strict arg envelope
  /* The control adapter verifies exact canonical bytes, authority/commit
     receipt, signatures, quorum policy, expiry and the persisted floor.
     It returns a detached verified record, not caller-controlled assertions. */
  verified = verifier~verifyCommitted(envelope)
  if verified == .nil then return "UNVERIFIED"
  if translate(verified["zone"]) \== zoneName then return "WRONG_ZONE"
  newEpoch = verified["epoch"]
  newRevision = verified["revision"]
  newHolder = verified["holder"]
  newDigest = verified["digest"]
  if \datatype(newEpoch,"W") | \datatype(newRevision,"W") then return "BAD_GENERATION"
  if newEpoch < 0 | newRevision < 0 | newHolder == "" | length(newDigest) <> 64 then return "BAD_GENERATION"
  if verify(translate(newDigest),"0123456789ABCDEF") > 0 then return "BAD_GENERATION"
  newDigest = translate(newDigest)
  if newEpoch < epoch | newRevision < revision then return "STALE"
  if newEpoch = epoch & newHolder \== holder then return "FENCED"
  if newRevision = revision & newDigest \== digest then return "CONFLICT"
  if newEpoch = epoch & newRevision = revision & active <> .nil then return "DUPLICATE"
  if compiler == .nil then nextSnapshot = .DnsSnapshot~new(zoneName,verified["records"])
  else do
    nextSnapshot = compiler~compile(zoneName,verified)
    if nextSnapshot == .nil then return "INVALID_GENERATION"
  end
  /* The durable adapter must atomically install the signed generation AND
     rollback floor before returning true. A torn or failed write leaves old
     serving snapshot untouched. Readers are unguarded and take one reference. */
  if \emergency~persistVerified(verified) then return "PERSIST_FAILED"
  epoch = newEpoch
  revision = newRevision
  holder = newHolder
  digest = newDigest
  active = nextSnapshot
  return "INSTALLED"
::method answer unguarded
  expose active
  use strict arg packet, tcp=.false
  snapshot = active
  if snapshot == .nil then return .nil
  return snapshot~answer(packet,tcp)
::method answerFrom unguarded
  expose active
  use strict arg packet,tcp,family,address
  snapshot=active
  if snapshot==.nil then return .nil
  if snapshot~hasMethod("ANSWERFROM") then return snapshot~answerFrom(packet,tcp,family,address)
  return snapshot~answer(packet,tcp)
::method answerRaw unguarded
  expose active
  use strict arg packet,tcp,family,raw
  snapshot=active
  if snapshot==.nil then return .nil
  if snapshot~hasMethod("ANSWERRAW") then return snapshot~answerRaw(packet,tcp,family,raw)
  return snapshot~answer(packet,tcp)
::method amplification unguarded
  expose active
  snapshot = active
  if snapshot == .nil then return .nil
  return snapshot~amplification
::method safeUntil unguarded
  expose active
  snapshot=active
  if snapshot==.nil then return .nil
  if \snapshot~hasMethod("EXPIRY") then return .nil
  return snapshot~expiry
::method expiryTicket
  expose active epoch revision digest
  /* A control timer captures the exact installed generation. It may not
     withdraw a later one merely because an older timer fired late. */
  if active==.nil then return .nil
  if \active~hasMethod("EXPIRY") then return .nil
  if active~expiry==.nil then return .nil
  return .array~of(epoch,revision,digest,active~expiry)
::method expireTicket
  expose active epoch revision digest
  numeric digits 20
  use strict arg ticket,clock
  if active==.nil then return "NO_ACTIVE"
  if ticket==.nil then return "INVALID_TICKET"
  if ticket~class\==.Array then return "INVALID_TICKET"
  if ticket~items<>4 | ticket~size<>4 then return "INVALID_TICKET"
  if ticket[1]\==epoch | ticket[2]\==revision | ticket[3]\==digest then return "SUPERSEDED"
  if \active~hasMethod("EXPIRY") then return "UNSIGNED"
  if active~expiry==.nil then return "UNSIGNED"
  if ticket[4]\==active~expiry then return "INVALID_TICKET"
  /* Clock uncertainty for the matching signed view fails closed. The
     controller must schedule a retry/withdrawal before the horizon. */
  signal on syntax name uncertain
  bounds=clock~bounds
  if bounds==.nil then signal uncertain
  if bounds~class\==.Array then signal uncertain
  if bounds~items<>2 | bounds~size<>2 then signal uncertain
  if \datatype(bounds[1],"W") | \datatype(bounds[2],"W") then signal uncertain
  if bounds[1]<0 | bounds[1]>bounds[2] | bounds[2]>=4294967296 then signal uncertain
  if bounds[2]<active~expiry then return "NOT_DUE"
  active=.nil
  return "WITHDRAWN"
uncertain:
  active=.nil
  return "CLOCK_UNCERTAIN"
::method withdraw
  expose active
  /* Invoked by the control plane on expiry, revocation or deliberate drain.
     The generation floor is intentionally retained. */
  active = .nil
  return .true
::method status
  expose active epoch revision holder digest
  return .array~of(active <> .nil,epoch,revision,holder,digest)

::requires "DnsSnapshot.cls"
