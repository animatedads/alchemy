/* Contract tests only: no LDAP running, no fake estate authorisation. */
client = .TestClient~new
source = .DnsLdapSource~new(client,"CN=example,OU=DNS")
call check source~fetch[1] == "UNAVAILABLE","not connected"
client~connected = .true
call check source~fetch[1] == "UNTRUSTED_TRANSPORT","cleartext refused"
client~tlsActive = .true
call check source~fetch[1] == "OK","single envelope"
r = source~fetch
call check r[2] == "SIGNED-LAB-VECTOR","envelope bytes"
call check client~lastScope == "BASE","exact BASE search"
call check client~lastDn == "CN=example,OU=DNS","configured DN"
client~valid = .false
call check source~fetch[1] == "INVALID_GENERATION","missing generation"
client~connected = .false
emergency = .TestEmergencySource~new
view = .TestView~new
controller = .DnsNudgeController~new(source,emergency,view)
call check controller~boot == "INSTALLED","offline boot via file source"
call check view~last == "EMERGENCY","emergency passed to verification gate"
call check controller~onNudge == "UNAVAILABLE","nudge does not alter emergency state"
client~connected = .true
call check controller~boot == "INVALID_GENERATION","invalid LDAP does not trigger emergency fallback"
client~valid = .true
call check controller~onNudge == "INSTALLED","nudge loads LDAP generation"
call check view~last == "SIGNED-LAB-VECTOR","nudge does not itself supply data"
call check controller~expire,"expiry withdraws view"
writer = .TestFileWriter~new
path = "fixtures/emergency_test.bin"
file = .stream~new(path)
file~open("WRITE REPLACE")
file~charout("SIGNED" || "000aff"x)
file~close
files = .DnsEmergencyFiles~new(path,writer)
call check files~readCandidate == "SIGNED" || "000aff"x,"binary emergency read"
record = .directory~new
record["envelope"] = "SIGNED" || "000aff"x
record["epoch"] = 2
record["revision"] = 5
record["holder"] = "HTTP-TEST"
record["digest"] = copies("A",64)
call check files~persistVerified(record),"durable writer interface"
call check writer~last == record["envelope"],"exact signed bytes passed to writer"
call SysFileDelete path
say "PASS 17 control and file adapter assertions"
exit 0
check: procedure
  use strict arg ok,label
  if \ok then do; say "FAIL" label; exit 1; end
  return
::class TestClient
::attribute connected
::attribute tlsActive
::attribute valid
::attribute lastScope get
::attribute lastDn get
::method init
  expose connected tlsActive valid lastScope lastDn
  connected=.false; tlsActive=.false; valid=.true
  lastScope=""; lastDn=""
::method search
  expose valid lastScope lastDn
  use strict arg dn,scope,filter,attributes
  lastDn=dn; lastScope=scope
  values=.array~new
  if valid then values~append(.TestEntry~new)
  return .TestResult~new(values)
::class TestResult
::attribute ok get
::attribute value get
::method init
  expose ok value
  use strict arg valueArg
  ok=.true
  value=valueArg
::class TestEntry
::method attributes
  return .TestAttributes~new
::class TestAttributes
::method get
  use strict arg name
  return .array~of("SIGNED-LAB-VECTOR")
::class TestEmergencySource
::method readCandidate
  return "EMERGENCY"
::class TestView
::attribute last get
::method init
  expose last
  last=""
::method install
  expose last
  use strict arg envelope
  last=envelope
  return "INSTALLED"
::method withdraw
  return .true
::class TestFileWriter
::attribute last get
::method init
  expose last
  last=""
::method commitGeneration
  expose last
  use strict arg path,envelope,epoch,revision,holder,digest
  last=envelope
  return .true
::requires "DnsControl.cls"
