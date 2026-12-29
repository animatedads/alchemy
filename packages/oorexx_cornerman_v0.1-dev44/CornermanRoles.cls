/* CornermanRoles.cls -- Cornerman's roles: catalogue, scope ceilings and a
 * durable role-binding store
 *
 *  Architecture: Tom Dyer (7 Dec 2026): the Security Manager knows the user,
 *                the roles and the application scope; method-by-method
 *                lock-down; the only route is the approved route.
 *  Code:         Claude (Opus 5.5), 2026-12-07
 *  Kit:          oorexx_access_roles_v0.1-dev2 (ChatGPT): RoleGrant,
 *                RoleDefinition, RoleCatalogue, RoleBinding, ScopeCeiling,
 *                RoleAuthority. This file supplies the durable store the kit
 *                asks deployments for ("Deployment must supply durable
 *                single-authority state ... to the same interface").
 *  Expectations: tests/secured/expected.txt (sealed, REQ-00008323);
 *                dev9: tests/doors/expected.txt DZ13 (REQ-00008609)
 *
 *  Bindings live in <state root>/roles.sqlite, so they are snapshotted,
 *  shipped and restored with the rest of the state (contracts C1, C3).
 *  A tenant moved out of this node is purged here entirely (dev3 T05).
 */

::requires "AccessRoles.cls"
::requires "RexxSqlBackend.cls"

::class CmRoles public
::constant module_version "0.1-dev9"
::constant module_lastChanged "2026-12-08"
::constant USER "CORNERMAN.USER"
::constant READONLY "CORNERMAN.USER.READONLY"
::constant MCP "CORNERMAN.MCP"
::constant WEB "CORNERMAN.WEB"
::constant TENANT_CLASS "CMTENANTSURFACE"
::constant USER_CLASS "CMUSERSURFACE"

::method catalogue class
  c = .RoleCatalogue~new("CORNERMAN", "1")
  u = .RoleDefinition~new(self~USER, "1", "everything on the account's own tenant: hold, slots, opinions, policy, Fronted, and the user channel")
  u~addGrant(.RoleGrant~new("TENANT_ALL", 100, "ALLOW", self~TENANT_CLASS, "*", "TENANT:{TENANT}")~seal)
  u~addGrant(.RoleGrant~new("USER_ALL", 100, "ALLOW", self~USER_CLASS, "*", "TENANT:{TENANT}")~seal)
  c~addRole(u~seal)
  r = .RoleDefinition~new(self~READONLY, "1", "searches, recalls, statements and status on the account's own tenant")
  do m over .array~of("SLOTSEARCH", "SLOTRECALL", "POLICYSTATEMENT", "OPINIONSTATUS", "FRONTEDSTATUS")
    r~addGrant(.RoleGrant~new("READ_" || m, 100, "ALLOW", self~TENANT_CLASS, m, "TENANT:{TENANT}")~seal)
  end
  c~addRole(r~seal)
  return c~seal

::method ceilings class
  mcp = .ScopeCeiling~new(self~MCP)~allow(self~TENANT_CLASS, "*")~seal
  web = .ScopeCeiling~new(self~WEB)~allow(self~TENANT_CLASS, "*")~allow(self~USER_CLASS, "*")~seal
  return .array~of(mcp, web)

::method scopeOf class
  use strict arg tenant
  return "TENANT:" || tenant~upper

/* ------------------------------------------------------------------ */
::class CmRoleBindingStore public
::constant module_version "0.1-dev9"
::constant module_lastChanged "2026-12-08"
/* The RoleBindingStore interface (bind, revoke, inForce, epoch, advanceEpoch,
   snapshot) over SQLite, plus purgePrincipal for a tenant leaving the node. */
::method init
  expose session
  use strict arg dbPath
  session = .RexxSqlSqliteSession~open(dbPath)
  do d over .array~of( -
    "CREATE TABLE IF NOT EXISTS role_binding (id TEXT PRIMARY KEY, principal TEXT, role TEXT, scope TEXT, valid_from TEXT, valid_until TEXT, granted_by TEXT, revoked_at TEXT, revoked_by TEXT)", -
    "CREATE TABLE IF NOT EXISTS role_epoch (principal TEXT PRIMARY KEY, epoch TEXT)")
    r = session~execute(d)
    if r~status = "ERROR" then raise syntax 88.900 array("roles DDL failed:" r~message)
  end
  /* dev8: a binding's zone countries (access roles dev3); "" is unzoned */
  if session~execute("SELECT zone FROM role_binding LIMIT 0")~status = "ERROR" then x = session~execute("ALTER TABLE role_binding ADD COLUMN zone TEXT DEFAULT ''")

::method close
  expose session
  if session \== .nil then session~close
  session = .nil

::method q private
  expose session
  use strict arg sql, values = (.array~new)
  binds = .array~new
  do v over values
    binds~append(.array~of("TEXT", v~string))
  end
  if binds~items = 0 then r = session~execute(sql)
  else r = session~executeBound(sql, binds)
  if r~status = "ERROR" then raise syntax 88.900 array("roles store:" r~message)
  return r

::method bind
  use strict arg b
  if \b~sealed then return .false
  if self~q("SELECT id FROM role_binding WHERE id = ?", .array~of(b~bindingId))~rowCount > 0 then return .false
  until = ""
  if b~validUntil \== .nil then until = b~validUntil~utcIsoDate
  zone = ""
  if b~zoneCountries \== .nil then zone = b~zoneCountries
  self~q("INSERT INTO role_binding (id, principal, role, scope, valid_from, valid_until, granted_by, revoked_at, revoked_by, zone) VALUES (?,?,?,?,?,?,?,'','',?)", -
    .array~of(b~bindingId, b~principalId, b~roleId, b~scope, b~validFrom~utcIsoDate, until, b~grantedBy, zone))
  self~advanceEpoch(b~principalId, "BIND")
  return .true

::method revoke
  use strict arg id, at, by
  id = id~upper
  if \at~isA(.DateTime) then return .false
  r = self~q("SELECT principal, revoked_at FROM role_binding WHERE id = ?", .array~of(id))
  if r~rowCount = 0 then return .false
  if r~rows[1]["REVOKED_AT"] <> "" then return .false
  self~q("UPDATE role_binding SET revoked_at = ?, revoked_by = ? WHERE id = ?", .array~of(at~utcIsoDate, by~upper, id))
  self~advanceEpoch(r~rows[1]["PRINCIPAL"], "REVOKE")
  return .true

::method inForce
  use strict arg principal, at
  out = .array~new
  do row over self~q("SELECT * FROM role_binding WHERE principal = ? AND revoked_at = '' ORDER BY id", .array~of(principal~upper))~rows
    until = .nil
    if row["VALID_UNTIL"] <> "" then until = .DateTime~fromUtcIsoDate(row["VALID_UNTIL"])
    zone = .nil
    if row["ZONE"] <> "" then zone = row["ZONE"]
    b = .RoleBinding~new(row["ID"], row["PRINCIPAL"], row["ROLE"], row["SCOPE"], .DateTime~fromUtcIsoDate(row["VALID_FROM"]), until, row["GRANTED_BY"], zone)~seal
    if b~activeAt(at) then out~append(b)
  end
  return out

::method epoch
  use strict arg principal
  r = self~q("SELECT epoch FROM role_epoch WHERE principal = ?", .array~of(principal~upper))
  if r~rowCount = 0 then return 0
  return r~rows[1]["EPOCH"] + 0

::method advanceEpoch
  use strict arg principal, reason
  n = self~epoch(principal) + 1
  self~q("INSERT OR REPLACE INTO role_epoch (principal, epoch) VALUES (?,?)", .array~of(principal~upper, n))
  return n

::method snapshot
  /* the kit's snapshot shape, for inspection; durability is the file itself */
  out = .directory~new
  out["SCHEMA"] = "rasenfalcon.roles.snapshot/1"
  recs = .array~new
  do row over self~q("SELECT * FROM role_binding ORDER BY id")~rows
    d = .directory~new
    d["ID"] = row["ID"]; d["PRINCIPAL"] = row["PRINCIPAL"]; d["ROLE"] = row["ROLE"]; d["SCOPE"] = row["SCOPE"]
    d["FROM"] = row["VALID_FROM"]; d["UNTIL"] = row["VALID_UNTIL"]; d["BY"] = row["GRANTED_BY"]
    d["REVOKED_AT"] = row["REVOKED_AT"]; d["REVOKED_BY"] = row["REVOKED_BY"]
    if row["ZONE"] <> "" then d["ZONE_COUNTRIES"] = row["ZONE"]
    recs~append(d)
  end
  out["BINDINGS"] = recs
  ep = .directory~new
  do row over self~q("SELECT * FROM role_epoch")~rows
    ep[row["PRINCIPAL"]] = row["EPOCH"]
  end
  out["EPOCHS"] = ep
  return out

::method unzoned
  /* dev9 (DZ13): bindings in force made before the doors were zonal */
  return self~q("SELECT * FROM role_binding WHERE revoked_at = '' AND (zone = '' OR zone IS NULL) ORDER BY id")~rows

::method bindingsOf
  use strict arg principal
  return self~q("SELECT * FROM role_binding WHERE principal = ? ORDER BY id", .array~of(principal~upper))~rows

::method revokeAll
  use strict arg principal, at, by
  n = 0
  do row over self~q("SELECT id FROM role_binding WHERE principal = ? AND revoked_at = ''", .array~of(principal~upper))~rows
    if self~revoke(row["ID"], at, by) then n = n + 1
  end
  return n

::method purgePrincipal
  /* a tenant moved into its zone: nothing of its roles stays on this node */
  use strict arg principal
  self~q("DELETE FROM role_binding WHERE principal = ?", .array~of(principal~upper))
  self~q("DELETE FROM role_epoch WHERE principal = ?", .array~of(principal~upper))
  self~q("VACUUM")
  self~q("PRAGMA wal_checkpoint(TRUNCATE)")
  return .true
