/* NotNotesDetachedSignature.cls -- NotNotes detached approval evidence/1.
 * Standalone cryptographic evidence, NOT approval state or authorisation.
 * The caller MUST first obtain the actor from trusted RFAuthentication and
 * authorise the exact action via the existing SecurityManager.  No key is
 * stored in a NotNotes document or included in the returned proof.
 *
 * Native-required service mode only permits the existing Crypto/Foreign
 * Runtime switch.  The separately selected REFERENCE_TEST mode permits
 * portable ooRexx for compatibility vectors; never use it on a live service.
 */
::class NotNotesDetachedSignature public
::attribute executionMode get

::method init
  expose executionMode
  use strict arg executionMode = "NATIVE_REQUIRED"
  executionMode = executionMode~string~upper
  if executionMode \= "NATIVE_REQUIRED" & executionMode \= "REFERENCE_TEST" then -
    raise syntax 88.900 array("unknown signing execution policy")

::method assertProvider private
  expose executionMode
  if executionMode = "NATIVE_REQUIRED" & .CryptoLibraryBuild~referenceSwitch == .nil then -
    raise syntax 88.900 array("foreign.openssl.crypto Runtime Reference provider required for NotNotes signing")
  return .true

/* Service mode checks per-call Runtime Reference evidence.  An installed
 * switch is not enough: broker/provider errors must NEVER permit a slow
 * portable fallback or an alternative network provider for signing. */
::method nativeOperation private
  use strict arg operation, request
  self~assertProvider
  attempt = .CryptoLibraryBuild~referenceSwitch~invokePure(operation, request)
  if attempt == .nil then raise syntax 88.900 array("native signing attempt missing: " || operation)
  if \attempt~handled then raise syntax 88.900 array("native signing provider failed closed: " || operation || ":" || attempt~code)
  evidence = attempt~evidence
  if evidence == .nil then raise syntax 88.900 array("native signing provider returned no evidence")
  if evidence~providerId \== "foreign.openssl.crypto" | evidence~outcomeCode \== "COMPLETED" then -
    raise syntax 88.900 array("native signing requires completed foreign.openssl.crypto operation: " || operation)
  return attempt~value

::method hashCanonical private
  expose executionMode
  use strict arg canonical
  if executionMode = "REFERENCE_TEST" then return .SHA256~new(canonical)~digest
  request = .Directory~new
  request["data_hex"] = "hex:" || canonical~c2x~lower
  digest = self~nativeOperation("crypto.sha256.digest/1", request)~string~lower
  if digest~length \= 64 | verify(digest,"0123456789abcdef") \= 0 then -
    raise syntax 88.900 array("native SHA-256 digest invalid")
  return digest

/* An unambiguous, versioned, byte-exact canonical representation.  Do not
 * change fields or order for evidence/1.  Values are hex encoded and length
 * delimited, so embedded NUL, newlines and delimiters cannot collide. */
::method canonical class
  use strict arg storeId, documentIdentity, revision, documentDigest, actorId, decision, issuedAt, keyId
  if storeId == "" | documentIdentity == "" | revision == "" | actorId == "" | issuedAt == "" | keyId == "" then -
    raise syntax 88.900 array("approval evidence identity fields required")
  decision = decision~string~upper
  if decision \= "APPROVE" & decision \= "REJECT" then -
    raise syntax 88.900 array("approval evidence decision must be APPROVE or REJECT")
  documentDigest = documentDigest~string~lower
  if documentDigest~length \= 64 | verify(documentDigest,"0123456789abcdef") \= 0 then -
    raise syntax 88.900 array("approval evidence requires SHA-256 document digest")
  line = "NOTNOTES/APPROVAL-EVIDENCE/1"
  do part over .Array~of(storeId,documentIdentity,revision,documentDigest,actorId,decision,issuedAt,keyId)
    part = part~string
    line = line || "0a"x || part~length || ":" || part~c2x~lower
  end
  return line

/* The documentDigest MUST be computed over the authoritative canonical
 * document revision by the NotNotes persistence domain, not UI text. */
::method sign
  expose executionMode
  use strict arg storeId, documentIdentity, revision, documentDigest, actorId, decision, issuedAt, keyId, privateSeedHex
  self~assertProvider
  canonical = .NotNotesDetachedSignature~canonical(storeId,documentIdentity,revision,documentDigest,actorId,decision,issuedAt,keyId)
  if executionMode = "REFERENCE_TEST" then sig = .Ed25519~sign(canonical, privateSeedHex)
  else do
    request = .Directory~new
    request["message"] = canonical
    request["private_hex"] = privateSeedHex
    sig = self~nativeOperation("crypto.ed25519.sign/1", request)~string
  end
  if sig~length \= 128 | verify(sig~lower,"0123456789abcdef") \= 0 then -
    raise syntax 88.900 array("Ed25519 provider returned invalid signature")
  proof = .Directory~new
  proof["CONTRACT"] = "NOTNOTES/APPROVAL-EVIDENCE/1"
  proof["ALGORITHM"] = "ED25519"
  proof["STORE_ID"] = storeId
  proof["DOCUMENT_ID"] = documentIdentity
  proof["REVISION"] = revision
  proof["DOCUMENT_SHA256"] = documentDigest~lower
  proof["ACTOR_ID"] = actorId
  proof["DECISION"] = decision~upper
  proof["ISSUED_AT"] = issuedAt
  proof["KEY_ID"] = keyId
  proof["CANONICAL_SHA256"] = self~hashCanonical(canonical)
  proof["SIGNATURE"] = sig~lower
  return proof

/* Key resolution and revocation are supplied by the trusted host, NOT by
 * proof fields.  Expected identity, digest and actor are independent inputs.
 * Never turn a successful crypto verification into a role grant. */
::method verify
  use strict arg proof, expectedStore, expectedDocument, expectedRevision, expectedDigest, expectedActor, trustedKeyId, trustedPublicHex
  self~assertProvider
  if proof == .nil then return .false
  if \proof~hasMethod("HASINDEX") then return .false
  required = "CONTRACT ALGORITHM STORE_ID DOCUMENT_ID REVISION DOCUMENT_SHA256 ACTOR_ID DECISION ISSUED_AT KEY_ID CANONICAL_SHA256 SIGNATURE"
  do i = 1 to required~words
    if \proof~hasIndex(required~word(i)) then return .false
  end
  if proof["CONTRACT"] \== "NOTNOTES/APPROVAL-EVIDENCE/1" | proof["ALGORITHM"] \== "ED25519" then return .false
  if proof["STORE_ID"] \== expectedStore | proof["DOCUMENT_ID"] \== expectedDocument then return .false
  if proof["REVISION"] \== expectedRevision | proof["DOCUMENT_SHA256"] \== expectedDigest~lower then return .false
  if proof["ACTOR_ID"] \== expectedActor | proof["KEY_ID"] \== trustedKeyId then return .false
  if trustedPublicHex~length \= 64 | verify(trustedPublicHex~lower,"0123456789abcdef") \= 0 then return .false
  if proof["SIGNATURE"]~length \= 128 | verify(proof["SIGNATURE"]~lower,"0123456789abcdef") \= 0 then return .false
  canonical = .NotNotesDetachedSignature~canonical(proof["STORE_ID"],proof["DOCUMENT_ID"],proof["REVISION"],proof["DOCUMENT_SHA256"],proof["ACTOR_ID"],proof["DECISION"],proof["ISSUED_AT"],proof["KEY_ID"])
  if self~hashCanonical(canonical) \== proof["CANONICAL_SHA256"] then return .false
  if self~executionMode = "REFERENCE_TEST" then -
    return .Ed25519~verify(canonical,proof["SIGNATURE"],trustedPublicHex)
  request = .Directory~new
  request["message"] = canonical
  request["signature_hex"] = proof["SIGNATURE"]
  request["public_hex"] = trustedPublicHex
  verified = self~nativeOperation("crypto.ed25519.verify/1", request)~string~lower
  if verified \= "true" & verified \= "false" then -
    raise syntax 88.900 array("native Ed25519 verify returned non-boolean value")
  return verified == "true"

::requires "crypto.cls"
