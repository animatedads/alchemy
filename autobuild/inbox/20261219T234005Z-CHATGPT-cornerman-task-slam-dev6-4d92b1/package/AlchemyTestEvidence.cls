/* Task SLAM AlchemyTest evidence boundary. Architecture Tom Dyer, code CHATGPT.
 * Transport, strict JSON decoding, stage policy and storage are host adapters.
 * The transport must authenticate the source and tenant before returning bytes.
 */
::requires "TaskSlam.cls"

::class TskAlchemyEvidence public
::method init
  expose transport decoder policy artifacts
  use strict arg transport, decoder, policy, artifacts

::method artifactExists
  expose artifacts
  use strict arg digest
  if \.TskData~hashOK(digest) then return .false
  return artifacts~containsVerified(digest)

::method readVerified
  expose transport decoder policy
  use strict arg reference
  if \.TskData~idOK(reference) then return .nil
  /* fetchAuthenticated must reject unauthorised or cross-tenant references.
     It returns BYTES, SHA256 and SOURCE from the authenticated receipt. */
  receipt = transport~fetchAuthenticated(reference)
  if receipt == .nil then return .nil
  if receipt["SOURCE"] \== "ALCHEMYTEST" then return .nil
  bytes = receipt["BYTES"]
  digest = receipt["SHA256"]
  if bytes == .nil then return .nil
  if \bytes~isA(.String) then return .nil
  if \self~validHash(digest) then return .nil
  if .TskData~hash(bytes) \== digest then return .nil
  /* Decoder rejects duplicate keys, malformed UTF-8, oversized input and
     invalid JSON. It must parse these exact bytes, returning nil on error. */
  doc = decoder~decodeStrict(bytes)
  if doc == .nil then return .nil
  if \doc~isA(.Directory) then return .nil
  schema = receipt["SCHEMA"]
  if schema \== "alchemytest.testbox.result/1" then return .nil
  if doc["schema"] \== .nil then if doc["schema"] \== schema then return .nil
  ident = doc["identity"]
  build = doc["build_identity"]
  if ident == .nil | build == .nil then return .nil
  if \ident~isA(.Directory) | \build~isA(.Directory) then return .nil
  ev = .Directory~new
  ev["SCHEMA"] = schema
  do field over .Array~of("task", "step", "revision", "attempt")
    value = ident[field]
    if value == .nil then return .nil
    if \value~isA(.String) then return .nil
    if \.TskData~idOK(value) then return .nil
    ev[field~upper] = ident[field]
  end
  if \self~validHash(build["sha256"]) then return .nil
  if \self~validHash(doc["form_sha256"]) then return .nil
  ev["BUILD_SHA256"] = build["sha256"]
  ev["FORM_SHA256"] = doc["form_sha256"]
  ev["RESULT_SHA256"] = digest
  verdict = doc["verdict"]
  if verdict == .nil then return .nil
  if \verdict~isA(.String) then return .nil
  /* Policy validates the pinned required stages, outcomes and any estate
     commit/tree requirements for this exact form. A reported PASS alone is
     insufficient. The policy is provisioned by the host, never by a worker. */
  if verdict == "PASS" | verdict == "FAIL" then do
    checked = policy~checkStages(doc)
    if checked \== verdict then return .nil
  end
  else if verdict \== "NOT RUN" & verdict \== "INCOMPLETE" & ,
          verdict \== "NOT AVAILABLE" & verdict \== "REFUSED" then return .nil
  ev["VERDICT"] = verdict
  return ev

::method validHash
  use strict arg value
  if value == .nil then return .false
  if \value~isA(.String) then return .false
  return .TskData~hashOK(value)
