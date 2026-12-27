/* CornermanPrograms.cls -- keys for a customer's programs (Cornerman v0.1-dev34).
 * Architecture: Tom Dyer.  Code: Claude (Opus 5.6), Cornerman chat, 2026-12-23.
 * Sealed expectations: tests/programs/expected.txt (PK01-PK09, REQ-00014301).
 *
 *  A key is  cmk_<public part, 16 hex>_<secret, 48 hex>.  The store holds the SHA-256 of the whole key.
 *  A key acts for the person who made it, opens the HTTP doors of one plugin, and ends by itself. */

::requires "RexxSqlBackend.cls"
::requires "SleeperHoldVault.cls"
::requires "crypto.cls"

::class CmProgramKeys public
::constant module_version "0.1-dev34"
::constant module_lastChanged "2026-12-24"
::constant MAX_LIVE 20
::constant MAX_DAYS 365
::constant CALLS_PER_MINUTE 120
::constant PREFIX "cmk_"

::method init
  expose session clock windows
  use strict arg dbPath, clock
  session = .RexxSqlSqliteSession~open(dbPath)
  r = session~execute("CREATE TABLE IF NOT EXISTS program_key (id TEXT PRIMARY KEY, hash TEXT, account TEXT, name TEXT, plugin TEXT, created TEXT, ends TEXT, last_used TEXT, revoked TEXT)")
  if r~status = "ERROR" then raise syntax 88.900 array("program key DDL failed:" r~message)
  windows = .directory~new

::method close
  expose session
  if session \== .nil then session~close
  session = .nil

::method q private
  expose session
  use strict arg sql, values = (.array~new)
  binds = .array~new
  do v over values
    binds~append(.array~of("TEXT", v))
  end
  r = session~executeBound(sql, binds)
  if r~status = "ERROR" then raise syntax 88.900 array("program key store:" r~message)
  return r

::method looksLikeKey class
  use strict arg text
  if text~class \== .String then return .false
  return text~left(4) == "cmk_"

::method hasKeyIn class
  /* PK07: a key put into an address */
  use strict arg text
  t = text~lower
  return t~pos("cmk_") > 0 | t~pos("cmk%5f") > 0

::method iso private
  use strict arg dt
  return dt~isoDate~left(19) || "Z"

::method live private
  expose clock
  use strict arg account
  return self~q("SELECT * FROM program_key WHERE account = ? AND revoked = '' AND ends > ? ORDER BY created DESC, rowid DESC", .array~of(account, self~iso(clock~now)))~rows

::method nameProblem class
  use strict arg name
  if name~strip == "" | name~length > 60 then return .true
  return name~verify(xrange("20"x, "7e"x)) > 0

::method make
  /* .array~of(key, "") or .array~of("", why).  The caller has checked the plugin. */
  expose clock
  use strict arg account, name, plugin, days
  name = name~string~strip
  days = days~string~strip
  if self~class~nameProblem(name) then return .array~of("", "a key needs a name of 1 to 60 plain characters")
  if days == "" | days~length > 3 | days~verify("0123456789") > 0 then return .array~of("", "the days are a whole number from 1 to 365")
  if days < 1 | days > self~MAX_DAYS then return .array~of("", "the days are a whole number from 1 to 365")
  if self~live(account)~items >= self~MAX_LIVE then return .array~of("", "there are 20 live keys already; remove one first")
  id = .ShKeyVault~randomHex(8)~lower
  key = self~PREFIX || id || "_" || .ShKeyVault~randomHex(24)~lower
  now = clock~now
  self~q("INSERT INTO program_key (id, hash, account, name, plugin, created, ends, last_used, revoked) VALUES (?,?,?,?,?,?,?,'','')", -
    .array~of(id, .SHA256~new(key)~digest~lower, account, name, plugin, self~iso(now), self~iso(now + .TimeSpan~fromDays(days))))
  return .array~of(key, "")

::method find
  /* the live row of a key, or .nil; the reason is for nobody (PK07) */
  expose clock
  use strict arg key
  if key~class \== .String then return .nil
  if key~length \= 69 | key~left(4) \== self~PREFIX | key~substr(21, 1) \== "_" then return .nil
  if key~substr(5, 16)~verify("0123456789abcdef") > 0 | key~substr(22)~verify("0123456789abcdef") > 0 then return .nil
  r = self~q("SELECT * FROM program_key WHERE id = ?", .array~of(key~substr(5, 16)))
  if r~rowCount = 0 then return .nil
  row = r~rows[1]
  if row["HASH"] \== .SHA256~new(key)~digest~lower then return .nil
  if row["REVOKED"] \== "" then return .nil
  if row["ENDS"] <<= self~iso(clock~now) then return .nil
  return row

::method take
  /* PK09: count one call of a key; 0 when it may go on, else the seconds to wait */
  expose clock windows
  use strict arg id
  numeric digits 20
  now = clock~now
  minute = now~fullDate % 60000000
  w = windows[id]
  if w == .nil then w = .array~of(minute, 0)
  if w[1] \= minute then w = .array~of(minute, 0)
  if w[2] >= self~CALLS_PER_MINUTE then return 60 - now~seconds
  w[2] = w[2] + 1
  if windows~items > 10000 then windows~empty
  windows[id] = w
  if w[2] = 1 then self~q("UPDATE program_key SET last_used = ? WHERE id = ?", .array~of(self~iso(now), id))
  return 0

::method list
  /* the person's live keys, without anything that opens a door */
  use strict arg account
  out = .array~new
  do row over self~live(account)
    d = .directory~new
    do k over .array~of("id", "name", "plugin", "created", "ends")
      d[k] = row[k~upper]
    end
    d["lastUsed"] = row["LAST_USED"]
    out~append(d)
  end
  return out

::method revoke
  /* .true when it was this person's live key */
  expose clock windows
  use strict arg account, id
  id = id~string
  mine = .false
  do row over self~live(account)
    if row["ID"] == id then mine = .true
  end
  if \mine then return .false
  self~q("UPDATE program_key SET revoked = ? WHERE id = ? AND account = ?", .array~of(self~iso(clock~now), id, account))
  windows~remove(id)
  return .true

::method purge
  use strict arg account
  self~q("DELETE FROM program_key WHERE account = ?", .array~of(account))
  self~q("PRAGMA wal_checkpoint(TRUNCATE)")
  return .true
