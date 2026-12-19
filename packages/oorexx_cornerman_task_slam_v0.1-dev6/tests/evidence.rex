/* Evidence boundary tests. Transport, decoder and policy are controlled fixtures. */
numeric digits 24
installed = .TskCrypto~install
transport = .FixtureTransport~new
decoder = .FixtureDecoder~new
policy = .FixturePolicy~new
store = .FixtureStore~new
reader = .TskAlchemyEvidence~new(transport, decoder, policy, store)
n = 0
call check reader~artifactExists("a"~copies(64)), .true, "stored artifact"
call check reader~artifactExists("bad"), .false, "invalid artifact"
ev = reader~readVerified("proof")
call check ev["VERDICT"], "PASS", "pass"
call check ev["TASK"], "task1", "task"
call check ev["BUILD_SHA256"], "a"~copies(64), "build"
call check ev["RESULT_SHA256"], .TskData~hash("original bytes"), "original bytes"
transport~source = "WORKER"
call check reader~readVerified("proof"), .nil, "untrusted source"
transport~source = "ALCHEMYTEST"
transport~bytes = "changed bytes"
call check reader~readVerified("proof"), .nil, "tamper"
transport~bytes = "original bytes"
policy~answer = "FAIL"
call check reader~readVerified("proof"), .nil, "missing stage"
policy~answer = "PASS"
decoder~schema = "wrong"
call check reader~readVerified("proof"), .nil, "contradictory schema"
decoder~schema = .nil
call check reader~readVerified("proof")["VERDICT"], "PASS", "trailer-only schema"
decoder~badIdentity = .true
call check reader~readVerified("proof"), .nil, "identity"
decoder~badIdentity = .false
decoder~verdict = "INCOMPLETE"
ev = reader~readVerified("proof")
call check ev["VERDICT"], "INCOMPLETE", "incomplete retained"
call check reader~readVerified("../proof"), .nil, "invalid reference"
say "PASS" n "evidence boundary checks"
exit 0

check: procedure expose n
  use arg actual, expected, label
  n += 1
  if actual \== expected then do
    say "FAIL" label actual expected
    exit 1
  end
  return

::requires "AlchemyTestEvidence.cls"
::class FixtureTransport
::attribute source
::attribute bytes
::method init
  self~source = "ALCHEMYTEST"
  self~bytes = "original bytes"
::method fetchAuthenticated
  use arg ref
  if ref \== "proof" then return .nil
  r = .Directory~new
  r["SCHEMA"] = "alchemytest.testbox.result/1"
  r["SOURCE"] = self~source
  r["BYTES"] = self~bytes
  r["SHA256"] = .TskData~hash("original bytes")
  return r

::class FixtureDecoder
::attribute schema
::attribute badIdentity
::attribute verdict
::method init
  self~schema = .nil
  self~badIdentity = .false
  self~verdict = "PASS"
::method decodeStrict
  use arg bytes
  if bytes \== "original bytes" then return .nil
  r = .Directory~new
  if self~schema \== .nil then r["schema"] = self~schema
  r["identity"] = .Directory~new
  r["identity"]["task"] = "task1"
  r["identity"]["step"] = "s1"
  r["identity"]["revision"] = "r1"
  r["identity"]["attempt"] = "a1"
  if self~badIdentity then r["identity"]["attempt"] = ""
  r["build_identity"] = .Directory~new
  r["build_identity"]["sha256"] = "a"~copies(64)
  r["form_sha256"] = "b"~copies(64)
  r["verdict"] = self~verdict
  return r

::class FixturePolicy
::attribute answer
::method init
  self~answer = "PASS"
::method checkStages
  use arg result
  return self~answer

::class FixtureStore
::method containsVerified
  use arg digest
  return digest == "a"~copies(64)
