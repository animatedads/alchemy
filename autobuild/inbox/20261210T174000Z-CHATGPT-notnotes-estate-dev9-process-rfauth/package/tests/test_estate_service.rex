/* End-to-end native SecurityManager and Grid service-name witness.
 * Fixture identity/zone evidence is explicitly NOT deployable. */
root = value("MININOTES_DB_ROOT",,"ENVIRONMENT")
if root == "" then raise syntax 88.900 array("MININOTES_DB_ROOT required")
app = .MiniNotesApp~new(root)
app~seedFive
now = .DateTime~new
earlier = now - .TimeSpan~new(0,0,0,0,2)
ring = .CryptoMacKeyRing~new
ring~addKey("auth","00112233445566778899aabbccddeeff")
proofRing = .CryptoMacKeyRing~new
proofRing~addKey("access","102132435465768798a9bacbdcedfe0f")
accessAuthority = .AccessControlAuthority~new(.AccessPermissionsSigner~new(proofRing,"access"),.AuthenticationVerifier~new(ring))
permissionAuthority = .PermissionAuthority~new
zone = .NotesTestZoneAuthority~new
call rejectMissingZone
call rejectWiderZone zone
cfg = .NotNotesEstateService~configuration(zone,"STORE:UK1","GB")
call check cfg~bindRole("B1","ALICE","READER","STORE:UK1",earlier,.nil,"SERVICE","GB"),"trusted zonal reader role binding"
call check \cfg~bindRole("B2","BOB","READER","STORE:UK1",earlier,.nil,"SERVICE","US"),"role binding cannot widen zone"
identities = .NotesTestIdentity~new
gatewayPackage = .Package~new("NotesGateway",.Array~of("::class Gateway public","::method spoof"," use strict arg target"," return target~readDocument('PR-1001')"))
service = .NotNotesEstateService~start(cfg,app,"STORE:UK1",identities,.NotesTestResolverFactory~new,ring,accessAuthority,permissionAuthority,.Array~of(gatewayPackage))
alice = service~session("alice","mi")
bob = service~session("bob","mi")
invalid = service~session("invalid","mi")
detail = .Table~new
detail["start"] = "0"; detail["count"] = "2"
r = alice~invoke("list",detail)
if \r~ok then say "LIST_REFUSED" r~code
call check r~ok,"protected list on actual application"
call check r~value["ROWS"]~items == 2,"bounded list"
item = .Table~new
item["key"] = "PR-1001"
r = alice~invoke("read",item)
call check r~ok & r~value["KEY"] == "PR-1001","protected document read"
call check \bob~invoke("read",item)~ok,"no role denies"
call check invalid~invoke("read",item)~code == "AUTHENTICATION_REQUIRED","invalid session denied"
call check alice~invoke("approve",item)~code == "UNKNOWN_ACTION","mutation not exposed"
call check alice~invoke("READDOCUMENT",item)~code == "UNKNOWN_ACTION","raw method never a route"
item["principal"] = "BOB"; item["roles"] = "ADMIN"
call check alice~invoke("read",item)~ok,"client identity claims cannot affect central permission"
zone~route("US")
call check alice~query("read",item)~code == "ZONE_DENIED","foreign route rejected on query"
call check alice~invoke("read",item)~code == "ZONE_DENIED","foreign route rejected on method"
zone~route("GB")
identities~suspend
call check \alice~invoke("read",item)~ok,"suspended actor refused"
identities~resume
call check alice~invoke("read",item)~ok,"restored active account allowed"
grid = .Grid~new(root || "/grid.events", "foreign.openssl.crypto",1)
grid~addMu("LON","uk-london")
grid~addMu("MAN","uk-manchester")
grid~addMu("NYC","us-newyork")
grid~addMi("MI-NOTES","LON")
grid~addClient("ALICE-CLIENT","MAN")
grid~addClient("BOB-CLIENT","MAN")
grid~addClient("US-CLIENT","NYC")
grid~link("MAN","LON")
grid~link("NYC","LON")
grid~publish("NOTNOTES.READ","MI-NOTES",7)
call check grid~resolve("NOTNOTES.READ") == "MI-NOTES","published logical service name"
credentials = .Table~new
credentials["ALICE-CLIENT"] = "alice"
credentials["BOB-CLIENT"] = "bob"
credentials["US-CLIENT"] = "alice"
host = .NotNotesGridServiceHost~new(grid,"MI-NOTES",service,credentials)
m = .Directory~new
m["type"] = "NOTNOTES.CALL"
m["schema"] = "notnotes.request/1"
m["requestId"] = "READ1"
m["label"] = "UK-RESIDENT"
m["action"] = "read"
m["detail"] = item
call check grid~send("ALICE-CLIENT","NOTNOTES.READ",m),"UK client to logical MI service"
grid~tick
answer = host~poll
call check answer \== .nil & answer["ok"],"MI service protected invocation"
grid~tick
got = grid~recv("ALICE-CLIENT")
call check got["value"]["KEY"] == "PR-1001","MI reply via grid service routing"
m["requestId"] = "READ2"
call check grid~send("BOB-CLIENT","NOTNOTES.READ",m),"unprivileged source reaches service"
grid~tick
denied = host~poll
call check \denied["ok"],"service refuses unprivileged origin using server bound identity"
grid~tick
ignore = grid~recv("BOB-CLIENT")
m["requestId"] = "READ3"
m["principal"] = "ALICE"
call check grid~send("ALICE-CLIENT","NOTNOTES.READ",m),"forged principal reaches boundary"
grid~tick
spoof = host~poll
call check \spoof["ok"],"message principal injection refused"
grid~tick
ignore = grid~recv("ALICE-CLIENT")
m~remove("principal")
m["requestId"] = "READ4"
call check grid~send("US-CLIENT","NOTNOTES.READ",m),"US client reaches modeled UK boundary"
grid~tick
call check host~poll == .nil,"foreign client rejected by trusted origin geography"
grid~publish("NOTNOTES.READ","US-CLIENT",6)
call check grid~resolve("NOTNOTES.READ") == "MI-NOTES","older service incarnation fenced"
call check cfg~revokeRole("B1",.DateTime~new,"SERVICE"),"role revocation"
call check alice~invoke("read",item)~code == "METHOD_DENIED","next call rechecks role epoch"
grid~stop
say "NOTNOTES_ESTATE_SERVICE_NATIVE_PASS"
exit 0

check: procedure
  use strict arg allowed,label
  if \allowed then raise syntax 88.900 array("FAIL " || label)
  say "PASS " || label
  return
rejectMissingZone: procedure
  signal on syntax name denied
  cfg = .NotNotesEstateService~configuration(.nil,"STORE:UK1","GB")
  signal off syntax
  raise syntax 88.900 array("FAIL missing zone authority accepted")
denied:
  if condition("O")["CODE"] \== "88.900" then raise propagate
  say "PASS missing zone authority refused"
  return

rejectWiderZone: procedure
  use strict arg zone
  signal on syntax name deniedWider
  config = .NotNotesEstateService~configuration(zone,"STORE:UK1","GLOBAL")
  signal off syntax
  raise syntax 88.900 array("FAIL global zone permitted on UK service")
deniedWider:
  if condition("O")["CODE"] \== "88.900" then raise propagate
  say "PASS UK-only service cannot be configured as GLOBAL"
  return

::requires "NotNotesEstateService.cls"
::requires "NotNotesGridServiceHost.cls"
::requires "MiniNotesApp.cls"
::requires "GridEmulator.cls"
::requires "NotesEstateTestFixtures.cls"
