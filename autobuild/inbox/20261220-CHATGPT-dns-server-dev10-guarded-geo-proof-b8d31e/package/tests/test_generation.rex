/* These two adapters are test doubles only. They confer no real authority. */
file = .stream~new("fixtures/lab.zone")
file~open("READ")
zone = strip(file~linein)
records = .array~new
do while file~lines > 0
  records~append(strip(file~linein))
end
file~close
v = .TestVerifier~new
store = .TestEmergency~new
view = .DnsActiveView~new(zone,v,store)
query = "43210100000100000000000003577757074578616d706c6504546573740000010001"x
checks = 0
call check view~answer(query) == .nil,"no startup authority"
call check view~amplification == .nil,"no active report before authority"
offer = .directory~new
offer["zone"] = zone
offer["epoch"] = 1
offer["holder"] = "main"
offer["revision"] = 10
offer["digest"] = copies("A",64)
offer["records"] = records
call check view~install(offer) == "UNVERIFIED","no verification"
v~allow = .true
call check view~install(offer) == "INSTALLED","verified generation"
first = view~answer(query)
call check first <> .nil,"serving begins"
call check view~amplification~items = 3,"active generation risk report"
call check view~install(offer) == "DUPLICATE","duplicate"
call check store~writes = 1,"no re-write for duplicate"
offer["holder"] = "other"
call check view~install(offer) == "FENCED","same epoch wrong holder"
offer["holder"] = "main"
offer["digest"] = copies("B",64)
call check view~install(offer) == "CONFLICT","same revision different bytes"
offer["digest"] = copies("A",64)
offer["revision"] = 9
call check view~install(offer) == "STALE","revision regression"
offer["revision"] = 11
offer["digest"] = copies("B",64)
offer["records"] = records~copy
changed = offer["records"]
changed[5] = "www.example.test. 1 120 c0000214"
store~allowed = .false
call check view~install(offer) == "PERSIST_FAILED","disk rejected"
call check view~answer(query) == first,"old snapshot persists"
store~allowed = .true
call check view~install(offer) == "INSTALLED","new revision"
call check view~answer(query) <> first,"actual response changed"
offer["epoch"] = 2
offer["holder"] = "spare"
call check view~install(offer) == "INSTALLED","new fenced epoch"
offer["epoch"] = 1
offer["holder"] = "main"
offer["revision"] = 12
call check view~install(offer) == "STALE","old writer despite newer revision"
call check view~withdraw,"withdrawal"
call check view~answer(query) == .nil,"no answers from withdrawn view"
call check view~install(offer) == "STALE","floor retained after withdrawal"
say "PASS 20 generation/write-before-memory and active audit assertions"
exit 0
check: procedure
  use strict arg ok, label
  if \ok then do
    say "FAIL" label
    exit 1
  end
  return
::class TestVerifier
::attribute allow
::method init
  expose allow
  allow = .false
::method verifyCommitted
  expose allow
  use strict arg envelope
  if \allow then return .nil
  return envelope
::class TestEmergency
::attribute allowed
::attribute writes get
::method init
  expose allowed writes
  allowed = .true
  writes = 0
::method persistVerified
  expose allowed writes
  use strict arg verified
  if \allowed then return .false
  writes += 1
  return .true
::requires "DnsActiveView.cls"
