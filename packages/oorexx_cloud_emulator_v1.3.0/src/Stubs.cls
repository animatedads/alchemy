/* Stubs.cls - behavioural stubs + adapter hook, v1.1.1.
   Architecture: Tom Dyer. Code: Muse, 28 Dec 2026.
   Plug own work: subclass CloudBehaviour, override answer(), then
   cloud~registerBehaviour("mine", .Mine~new) and
   cloud~setBehaviour(instance, "mine"). Stubs answer tokens, not
   real protocol bytes - named limit. */

::class CloudBehaviour public
::method answer
  use arg cloud, instance, proto, port, payload
  return "behaviour-not-modelled" instance["name"] proto port

::class InstanceStub public subclass CloudBehaviour
::method answer
  use arg cloud, instance, proto, port, payload
  if proto = "icmp" then return "echo-reply" instance["name"]
  if port = 22 then return "ssh: OpenSSH stub" instance["name"] "login:"
  if port = 3389 then return "rdp: stub logon" instance["name"]
  if port = 80 | port = 443 then -
    return "http 200" instance["name"] "stub-page"
  return "tcp-open" instance["name"] port

::class DatabaseStub public subclass CloudBehaviour
::method init; expose rows
  rows = .directory~new
  rows["orders"] = 3
::method answer
  expose rows
  use arg cloud, instance, proto, port, payload
  if payload~left(6) = "SELECT" then do
    parse var payload . . . table
    n = rows[table~lower]
    if n = .nil then return "sqlcode -204 unknown table" table
    return "rows" n "from" table "(stub)"
  end
  if payload~left(6) = "INSERT" then do
    parse var payload . . table
    if rows[table~lower] = .nil then rows[table~lower] = 0
    rows[table~lower] = rows[table~lower] + 1
    return "inserted 1 into" table "rows now" rows[table~lower]
  end
  return "db-stub ready" instance["name"] port

::class IbmiStub public subclass CloudBehaviour
::method answer
  use arg cloud, instance, proto, port, payload
  if port = 23 | port = 992 then -
    return "5250 Sign On system" instance["name"] -
      "user . . . password . . . (stub)"
  if payload~left(6) = "WRKACT" then -
    return "WRKACTJOB QINTER active (stub)" instance["name"]
  if payload~left(4) = "PING" then return "PING successful (stub)"
  return "ibmi-stub" instance["name"] "CPF9898 not modelled:" payload

::requires "Cloud.cls"
