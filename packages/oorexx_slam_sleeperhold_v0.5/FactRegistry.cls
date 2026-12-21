/* FactRegistry.cls -- registered fact set for Sleeper Hold.
 * Architecture: Tom Dyer (slot, fact node and text, reference, datum,
 * reliability, scope, provider, model, version, hash).
 * Coding: Claude (Opus 5.5), 2026-11-29.
 *
 * Storage: Rexx/SQL + SQLite through oorexx_rexxsql_backend (indexed, the
 * estate's high-speed database route). Hashing: crypto.cls SHA-256 bound to
 * system libcrypto through Foreign Runtime (FactHasher reports the provider
 * that actually produced each digest).
 *
 * Corroboration is counted by reference, not by who cited it: the same URL
 * cited by three models is one corroboration.
 *
 * v0.3 (Sleeper Hold, 2026-12-05), three changes, nothing else touched:
 *  - a session accessor, so the theme register shares this SQLite
 *    connection (a second connection running DDL on the same file made
 *    this one's next INSERT fail);
 *  - readAll on open, so a reopened store sees its facts and aliases
 *    (they were held in memory only, filled by seeding);
 *  - loadAliases ends with readAll, so aliases already on file are kept.
 */

::class FactHasher public
::constant module_version "0.1"
::constant module_lastChanged "2026-11-29"
::attribute provider get
::attribute installed get

::method init
  expose provider installed
  use strict arg bridge = ""
  provider = "native-oorexx"
  installed = .false
  if bridge <> "" then do
    .CryptoForeignRuntimeInstaller~install(bridge)
    installed = .true
  end

::method digest
  expose provider
  use strict arg text
  hex = .SHA256~new(text)~digest
  evidence = .nil
  broker = .RuntimeImplementationSwitch~broker
  if broker <> .nil then evidence = broker~lastEvidence
  if evidence <> .nil then provider = evidence~providerId
  return hex~lower


::class FactRegistry public
::constant module_version "0.1"
::constant module_lastChanged "2026-11-29"
::attribute dbPath get
::attribute facts get
::attribute aliases get

::method init
  expose dbPath logging hasher session facts aliases
  use strict arg dbPath, logging, hasher
  session = .nil
  facts = .table~new
  aliases = .array~new

::method open
  expose dbPath logging session
  log = logging~loggerFor(self, "OPEN")
  session = .RexxSqlSqliteSession~open(dbPath)
  ddl = .array~new
  ddl~append("CREATE TABLE IF NOT EXISTS fact (slot TEXT PRIMARY KEY, subject TEXT, predicate TEXT, object TEXT, fact_text TEXT, reference TEXT, datum TEXT, grade TEXT, scope TEXT, status TEXT, supersedes TEXT, provider TEXT, model TEXT, version TEXT, hash TEXT)")
  ddl~append("CREATE INDEX IF NOT EXISTS fact_subject ON fact(subject)")
  ddl~append("CREATE TABLE IF NOT EXISTS alias (kind TEXT, alias TEXT, target TEXT, PRIMARY KEY (kind, alias))")
  ddl~append("CREATE TABLE IF NOT EXISTS corroboration (slot TEXT, ref_hash TEXT, reference TEXT, PRIMARY KEY (slot, ref_hash))")
  do statement over ddl
    r = session~execute(statement)
    if r~status = "ERROR" then raise syntax 88.900 array("FactRegistry DDL failed:" r~message)
  end
  self~readAll
  log~log(.Log~INFO, "opened" dbPath "(Rexx/SQL SQLite):" self~facts~items "fact slot(s)," self~aliases~items "alias(es) on file")
  return self

/* v0.3: rebuild the in-memory facts and aliases from the database, so a
   store reopened by a later session (or each MCP call) sees what an
   earlier one registered. Seeding is no longer the only way in.        */
::method readAll
  expose session facts aliases
  facts = .table~new
  r = session~execute("SELECT slot, subject, predicate, object, fact_text, reference, datum, grade, scope, status, supersedes, provider, model, version, hash FROM fact")
  if r~status = "ERROR" then raise syntax 88.900 array("FactRegistry read failed:" r~message)
  do row over r~rows
    fact = .directory~new
    do field over .array~of("SLOT", "SUBJECT", "PREDICATE", "OBJECT", "REFERENCE", "DATUM", "GRADE", "SCOPE", "STATUS", "SUPERSEDES", "PROVIDER", "MODEL", "VERSION", "HASH")
      fact[field] = row[field]
    end
    fact["TEXT"] = row["FACT_TEXT"]
    facts[fact["SLOT"]] = fact
  end
  r = session~execute("SELECT kind, alias, target FROM alias")
  if r~status = "ERROR" then raise syntax 88.900 array("FactRegistry alias read failed:" r~message)
  loaded = .array~new
  do row over r~rows
    entry = .directory~new
    entry["KIND"] = row["KIND"]
    entry["ALIAS"] = row["ALIAS"]
    entry["TARGET"] = row["TARGET"]
    loaded~append(entry)
  end
  aliases = loaded~sortWith(.FactAliasLengthComparator~new)
  return facts~items

::method session
  expose session
  return session

::method close
  expose session
  if session <> .nil then session~close
  session = .nil
  return .true

/* Canonical row text for the hash: slot|subject|predicate|object|reference|datum */
::method canonical
  use strict arg fact
  return fact["SLOT"] || "|" || fact["SUBJECT"] || "|" || fact["PREDICATE"] || "|" || fact["OBJECT"] || "|" || fact["REFERENCE"] || "|" || fact["DATUM"]

::method register
  expose logging hasher session facts
  use strict arg fact
  log = logging~loggerFor(self, "REGISTER")
  fact["HASH"] = hasher~digest(self~canonical(fact))
  binds = .array~new
  do field over .array~of("SLOT", "SUBJECT", "PREDICATE", "OBJECT", "TEXT", "REFERENCE", "DATUM", "GRADE", "SCOPE", "STATUS", "SUPERSEDES", "PROVIDER", "MODEL", "VERSION", "HASH")
    binds~append(.array~of("TEXT", fact[field]))
  end
  sql = "INSERT OR REPLACE INTO fact (slot, subject, predicate, object, fact_text, reference, datum, grade, scope, status, supersedes, provider, model, version, hash) VALUES (?,?,?,?,?,?,?,?,?,?,?,?,?,?,?)"
  r = session~executeBound(sql, binds)
  if r~status = "ERROR" then raise syntax 88.900 array("FactRegistry insert failed:" r~message)
  facts[fact["SLOT"]] = fact
  isNew = self~corroborate(fact["SLOT"], fact["REFERENCE"])
  log~log(.Log~INFO, fact["SLOT"] fact["SUBJECT"] fact["OBJECT"] "grade" fact["GRADE"] "hash" fact["HASH"]~left(12) "via" hasher~provider)
  return fact["HASH"]

/* Returns .true when the reference is a new, distinct corroboration. */
::method corroborate
  expose logging hasher session
  use strict arg slot, reference
  log = logging~loggerFor(self, "CORROBORATE")
  refHash = hasher~digest(reference)~left(16)
  r = session~executeBound("SELECT count(*) AS n FROM corroboration WHERE slot = ? AND ref_hash = ?", .array~of(.array~of("TEXT", slot), .array~of("TEXT", refHash)))
  row = r~rows[1]
  if row["N"] > 0 then do
    log~log(.Log~INFO, slot "corroboration not counted: same reference" refHash)
    return .false
  end
  r = session~executeBound("INSERT INTO corroboration (slot, ref_hash, reference) VALUES (?,?,?)", .array~of(.array~of("TEXT", slot), .array~of("TEXT", refHash), .array~of("TEXT", reference)))
  log~log(.Log~INFO, slot "corroboration counted" refHash)
  return .true

::method corroborationCount
  expose session
  use strict arg slot
  r = session~executeBound("SELECT count(*) AS n FROM corroboration WHERE slot = ?", .array~of(.array~of("TEXT", slot)))
  return r~rows[1]["N"]

::method verifyHash
  expose hasher session
  use strict arg slot
  r = session~executeBound("SELECT slot, subject, predicate, object, reference, datum, hash FROM fact WHERE slot = ?", .array~of(.array~of("TEXT", slot)))
  if r~rowCount = 0 then return .false
  row = r~rows[1]
  stored = .directory~new
  do field over .array~of("SLOT", "SUBJECT", "PREDICATE", "OBJECT", "REFERENCE", "DATUM")
    stored[field] = row[field]
  end
  return hasher~digest(self~canonical(stored)) == row["HASH"]

::method loadSeed
  use strict arg fileName
  count = 0
  do while lines(fileName) > 0
    line = linein(fileName)
    if line~strip = "" then iterate
    if line~strip~left(1) = "#" then iterate
    parse var line slot "|" subject "|" predicate "|" object "|" text "|" reference "|" datum "|" grade "|" scope "|" status "|" supersedes "|" provider "|" model "|" version
    fact = .directory~new
    fact["SLOT"] = slot~strip
    fact["SUBJECT"] = subject~strip
    fact["PREDICATE"] = predicate~strip
    fact["OBJECT"] = object~strip
    fact["TEXT"] = text~strip
    fact["REFERENCE"] = reference~strip
    fact["DATUM"] = datum~strip
    fact["GRADE"] = grade~strip
    fact["SCOPE"] = scope~strip
    fact["STATUS"] = status~strip
    fact["SUPERSEDES"] = supersedes~strip
    fact["PROVIDER"] = provider~strip
    fact["MODEL"] = model~strip
    fact["VERSION"] = version~strip
    self~register(fact)
    count = count + 1
  end
  call stream fileName, "C", "CLOSE"
  return count

::method loadAliases
  expose logging session aliases
  use strict arg fileName
  log = logging~loggerFor(self, "LOADALIASES")
  loaded = .array~new
  do while lines(fileName) > 0
    line = linein(fileName)
    if line~strip = "" then iterate
    if line~strip~left(1) = "#" then iterate
    parse var line kind "|" alias "|" target
    entry = .directory~new
    entry["KIND"] = kind~strip~upper
    entry["ALIAS"] = alias~strip~lower
    entry["TARGET"] = target~strip
    r = session~executeBound("INSERT OR REPLACE INTO alias (kind, alias, target) VALUES (?,?,?)", .array~of(.array~of("TEXT", entry["KIND"]), .array~of("TEXT", entry["ALIAS"]), .array~of("TEXT", entry["TARGET"])))
    loaded~append(entry)
  end
  call stream fileName, "C", "CLOSE"
  /* Longest alias first, so "highly unlikely" is taken before "unlikely". */
  aliases = .array~new
  remaining = loaded
  do while remaining~items > 0
    best = .nil
    do entry over remaining
      if best == .nil then best = entry
      else if entry["ALIAS"]~length > best["ALIAS"]~length then best = entry
    end
    aliases~append(best)
    rest = .array~new
    do entry over remaining
      if entry \== best then rest~append(entry)
    end
    remaining = rest
  end
  log~log(.Log~INFO, aliases~items "aliases loaded")
  self~readAll
  return loaded~items

::method fact
  expose facts
  use strict arg slot
  return facts[slot]

::method bySubject
  expose session facts
  use strict arg subject
  r = session~executeBound("SELECT slot FROM fact WHERE subject = ? AND status <> 'withdrawn'", .array~of(.array~of("TEXT", subject)))
  if r~rowCount = 0 then return .nil
  return facts[r~rows[1]["SLOT"]]

/* Facts for the same term in other schemes: the confusable siblings. */
::method siblings
  expose session facts
  use strict arg term, excludeSubject
  found = .array~new
  r = session~executeBound("SELECT slot FROM fact WHERE subject LIKE ? AND subject <> ? AND status <> 'withdrawn' ORDER BY slot", .array~of(.array~of("TEXT", "%." || term), .array~of("TEXT", excludeSubject)))
  do row over r~rows
    found~append(facts[row["SLOT"]])
  end
  return found

::method schemeFacts
  expose session facts
  use strict arg scheme
  found = .array~new
  r = session~executeBound("SELECT slot FROM fact WHERE subject LIKE ? AND status <> 'withdrawn' ORDER BY object", .array~of(.array~of("TEXT", scheme || ".%")))
  do row over r~rows
    found~append(facts[row["SLOT"]])
  end
  return found

::class FactAliasLengthComparator public
/* longest alias first, so "highly unlikely" is taken before "unlikely" */
::method compare
  use strict arg a, b
  if a["ALIAS"]~length <> b["ALIAS"]~length then return sign(b["ALIAS"]~length - a["ALIAS"]~length)
  return a["ALIAS"]~compareTo(b["ALIAS"])

::requires "FactGuardLog.cls"
::requires "RexxSqlBackend.cls"
::requires "CryptoForeignRuntimeProvider.cls"
