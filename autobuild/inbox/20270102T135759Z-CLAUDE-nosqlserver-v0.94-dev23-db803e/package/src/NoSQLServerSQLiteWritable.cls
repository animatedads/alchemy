/* NoSQLServer v0.91: coherent WAL-capable writable SQLite engine.
 * Semantics: NoSQLServer parses SQL and evaluates predicates; this adapter
 * generates ONLY quoted/parameterized storage DML. Native SQLite supplies
 * WAL-aware consistent snapshot files for the ooRexx read parser and
 * transactional mutation batches. Existing read-only and GeoPackage engines
 * remain untouched. This is not an SQLite SQL interpreter. */

::class SQLiteNativeWriteBridge
::method apply external "LIBRARY nosqlsqlitewriter sqliteApplyBatch"
::method applyGuarded external "LIBRARY nosqlsqlitewriter sqliteApplyBatchGuarded"
::method createFile external "LIBRARY nosqlsqlitewriter sqliteCreateFile"
::method createSnapshot external "LIBRARY nosqlsqlitewriter sqliteCreateSnapshot"
::method deleteSnapshot external "LIBRARY nosqlsqlitewriter sqliteDeleteSnapshot"

::class SQLiteWritableDatabaseEngine subclass SQLiteDatabaseEngine public

::method create class
  -- Explicit new-database operation; ordinary NEW never creates files.
  use arg path, alchemySealer = .nil, alchemyAuthority = .nil
  outcome = .SQLiteNativeWriteBridge~new~createFile(path)
  if outcome["STATUS"] \= "SUCCESS" then raise syntax 93.900 additional(outcome["MESSAGE"])
  return self~new(path, alchemySealer, alchemyAuthority)

::method init
  use arg path, alchemySealer = .nil, alchemyAuthority = .nil
  outcome = .SQLiteNativeWriteBridge~new~createSnapshot(path)
  if outcome["STATUS"] \= "SUCCESS" then raise syntax 93.900 additional(outcome["MESSAGE"])
  snapshot = outcome["PATH"]
  -- Bootstrap the inherited native parser against the complete stable image.
  self~init:super(snapshot, alchemySealer, alchemyAuthority)
  self~path = path
  self~snapshotPath = snapshot
  self~inSQLStatement = .false
  self~collectOps = .nil
  self~collectScratch = .nil
  self~collectAffectedAdjust = 0
  self~collectTrackedTables = .nil
  self~registerNoSQLMethod("INSERT", "append SQLite relation rows", "MUTATE")
  self~registerNoSQLMethod("INSERTMANY", "atomically append SQLite rows", "MUTATE")
  self~registerNoSQLMethod("UPDATEWHERE", "atomically mutate selected SQLite rows", "MUTATE")
  self~registerNoSQLMethod("DELETEWHERE", "atomically delete selected SQLite rows", "MUTATE")
  self~registerNoSQLMethod("CREATETABLE", "create SQLite table through NoSQL schema", "MUTATE")
  self~registerNoSQLMethod("DROPTABLE", "remove SQLite table through NoSQL schema", "MUTATE")
  self~registerNoSQLMethod("GENERATION", "current change-journal generation for a table, .nil if untracked", "READ")
  self~registerNoSQLMethod("CHANGEDSINCE", "rowids changed since a generation, or SCAN if history is unavailable; installs tracking if absent", "MUTATE")
  self~registerNoSQLMethod("ENSURECHANGETRACKING", "install in-file change journal triggers for a table", "MUTATE")
  self~registerNoSQLMethod("PRUNECHANGEJOURNAL", "prune old change-journal entries, forcing SCAN for older baselines", "MUTATE")

::method version
  v = self~version:super
  v~storage = "SQLITE_NATIVE_READWRITE"
  v~features = .array~of("SQLITE_CONSISTENT_BACKUP_READ", "SQLITE_WAL_READ_WRITE", "SQLITE_PREPARED_ATOMIC_WRITE", "SQLITE_TABLE_SERIALIZABILITY_GUARD", "SQLITE_NATIVE_RELATION_PROVIDER", "DATABASE_CORE_V034_RELATIONAL_SOURCE", "MUTATION_RESULTS", "SQLITE_CHANGE_JOURNAL")
  return v


::attribute snapshotPath
::attribute inSQLStatement
::attribute collectOps
::attribute collectScratch
::attribute collectAffectedAdjust
::attribute collectTrackedTables

::method selectWhere
  -- A direct engine selection gets a fresh snapshot. SQL executor selects
  -- reuse the single image acquired at its statement boundary (even joins).
  use arg tableName, predicate
  if \self~inSQLStatement then do
    refreshed = self~refreshNative
    if refreshed~isA(.DatabaseResult) then return refreshed
  end
  return self~selectWhere:super(tableName, predicate)

::method endSQLStatement
  self~inSQLStatement = .false

::method beginSQLStatement
  -- Construct one coherent image immediately before NoSQL parses and executes
  -- the statement. All joins and subqueries in it use the same image.
  outcome = self~refreshNative
  if outcome~isA(.DatabaseResult) then return outcome
  self~inSQLStatement = .true
  return .nil

::method refreshNative
  -- Unlike the inherited direct-file refresh, this does not touch the live
  -- SQLite file's bytes; WAL frames are applied by SQLite's backup API.
  bridge = .SQLiteNativeWriteBridge~new
  sourcePath = self~path
  if self~collectScratch \= .nil then sourcePath = self~collectScratch
  outcome = bridge~createSnapshot(sourcePath)
  if outcome["STATUS"] \= "SUCCESS" then return self~failWrite(.DatabaseOperationType~SELECT, .Error~STORAGEERROR, outcome["MESSAGE"])
  fresh = outcome["PATH"]
  old = self~snapshotPath
  originalPath = self~path
  self~path = fresh
  -- SQLiteDatabaseEngine already implements schema discovery and native rows.
  count = self~refreshNative:super
  self~path = originalPath
  self~snapshotPath = fresh
  if old \= .nil then do
    ignored = stream(old,"c","close")
    ignoreResult = bridge~deleteSnapshot(old)
  end
  return count

::method uninit
  if self~snapshotPath \= .nil then do
    old = self~snapshotPath
    self~snapshotPath = .nil
    ignored = stream(old,"c","close")
    outcome = .SQLiteNativeWriteBridge~new~deleteSnapshot(old)
  end

::method quoteName private
  use arg name
  return '"' || changestr('"', name~string, '""') || '"'

::method bind private
  use arg value, column
  if value == .nil then return .array~of("NULL", "")
  if value~isA(.SQLiteNativeBlob) then return .array~of("BLOB", value~bytes)
  type = "TEXT"
  if column  \= .nil then do
    if column~type = "INTEGER" then type = "INTEGER"
    if column~type = "DECIMAL" then type = "DECIMAL"
    if column~type = "BLOB" then type = "BLOB"
  end
  return .array~of(type, value~string)

::method failWrite private
  use arg op, code, message
  return .DatabaseResult~new(op)~fail(code, message)

::method apply private
  use arg operationType, ops, guardTable = .nil
  if self~collectOps \= .nil then return self~applyCollect(operationType, ops)
  rs = .DatabaseResult~new(operationType)
  if ops~items = 0 & guardTable == .nil then do
    rs~affectedRows = 0
    return rs
  end
  bridge = .SQLiteNativeWriteBridge~new
  if guardTable == .nil then outcome = bridge~apply(self~path, ops)
  else outcome = bridge~applyGuarded(self~path, ops, self~snapshotPath, guardTable)
  if outcome["STATUS"]  \= "SUCCESS" then return rs~fail(self~writeFault(outcome["MESSAGE"]), outcome["MESSAGE"])
  rs~affectedRows = outcome["AFFECTED"]
  rs~accessPath = "SQLITE_NATIVE_PREPARED_WRITE"
  -- Refresh only following durable successful commit; never on failure.
  refreshed = self~refreshNative
  if refreshed~isA(.DatabaseResult) then do
    -- Durable commit already happened: report success, never a fake rollback.
    rs~accessPath = "SQLITE_NATIVE_PREPARED_WRITE_SNAPSHOT_REFRESH_FAILED"
    rs~message = "SQLite write committed, but local read snapshot refresh failed: " || refreshed~message
  end
  return rs

/* Atomic transaction commit (dev3, Claude review 27 Dec 2026):
   queued statements execute against a scratch copy so later
   statements see earlier ones, while every native write op is
   collected. The real file is touched exactly once, by one native
   applyBatch = BEGIN IMMEDIATE ... COMMIT, ROLLBACK on first
   error. Failure or kill -9 before that batch leaves the real
   file untouched; during it, SQLite journal recovery gives
   all-or-none. */
/* Not while a transaction is collected: the generation read then is that of the scratch copy. After a
   rollback it is gone, and a provider that had noted it would miss the next changes. */
::method providerIndexUsable
  return self~collectOps == .nil

::method beginCollect
  if self~collectOps \= .nil then return self~failWrite(.DatabaseOperationType~EXECUTE, .Error~INVALIDSTATE, "Already collecting")
  outcome = .SQLiteNativeWriteBridge~new~createSnapshot(self~path)
  if outcome["STATUS"] \= "SUCCESS" then return self~failWrite(.DatabaseOperationType~EXECUTE, .Error~STORAGEERROR, outcome["MESSAGE"])
  self~collectScratch = outcome["PATH"]
  self~collectOps = .array~new
  self~collectAffectedAdjust = 0
  self~collectTrackedTables = .table~new
  return .nil

::method applyCollect private
  use arg operationType, ops
  rs = .DatabaseResult~new(operationType)
  if ops~items = 0 then do; rs~affectedRows = 0; return rs; end
  bridge = .SQLiteNativeWriteBridge~new
  outcome = bridge~apply(self~collectScratch, ops)
  if outcome["STATUS"] \= "SUCCESS" then return rs~fail(self~writeFault(outcome["MESSAGE"]), outcome["MESSAGE"])
  do op over ops; self~collectOps~append(op); end
  rs~affectedRows = outcome["AFFECTED"]
  rs~accessPath = "SQLITE_COLLECT_SCRATCH"
  realPath = self~path
  self~path = self~collectScratch
  signal on syntax name applyCollectRestore
  refreshed = self~refreshNative
  signal off syntax
  self~path = realPath
  signal applyCollectDone
applyCollectRestore:
  self~path = realPath
  signal on syntax
  raise propagate
applyCollectDone:
  if refreshed~isA(.DatabaseResult) then return refreshed
  return rs

::method endCollect
  use arg commitIt
  ops = self~collectOps; scratch = self~collectScratch
  adjust = self~collectAffectedAdjust
  self~collectOps = .nil; self~collectScratch = .nil; self~collectAffectedAdjust = 0; self~collectTrackedTables = .nil
  bridge = .SQLiteNativeWriteBridge~new
  if scratch \= .nil then do
    ignored = stream(scratch,"c","close")
    ignored = bridge~deleteSnapshot(scratch)
  end
  rs = .DatabaseResult~new(.DatabaseOperationType~EXECUTE)
  if commitIt, ops \= .nil, ops~items > 0 then do
    outcome = bridge~apply(self~path, ops)
    if outcome["STATUS"] \= "SUCCESS" then do
      refreshed = self~refreshNative
      return rs~fail(.Error~STORAGEERROR, outcome["MESSAGE"])
    end
    rs~affectedRows = max(0, outcome["AFFECTED"] - adjust)
  end
  refreshed = self~refreshNative
  if refreshed~isA(.DatabaseResult) then do
    rs~message = "Transaction applied; snapshot refresh failed: " || refreshed~message
  end
  rs~status = .Error~SUCCESS
  return rs

/* Change journal (dev5, Claude REQ-00016149, Tom direction): a
   generation counter and changed-rowid journal INSIDE the database
   file, changed in the same transaction as the rows they describe.
   Per-table AFTER INSERT/UPDATE/DELETE triggers bump the generation
   and append the journal row, so an outside writer using raw
   sqlite3 is caught in its own transaction, and rollback / kill -9
   leaves journal and rows atomic together (SQLite journal recovery
   gives all-or-none for both). Generation advances once per changed
   row. Tracking is installed lazily: in the same native batch as
   the first engine write to a table (and re-installed idempotently
   on every engine write, which also repairs triggers lost to an
   outside DROP/recreate), on createTable, or explicitly via
   ensureChangeTracking / changedSince. Opening or reading a file
   never modifies it, so read-only fixtures stay byte-identical.
   __nosql_* tables are hidden from tableNames/readCatalog.
   Limits: an outside DROP TABLE, ALTER TABLE RENAME, or REPLACE
   that changes rowid with recursive_triggers off is not journalled
   (the triggers go with the table / do not fire); a table with a
   column literally named rowid journals that column's value.
   WITHOUT ROWID tables cannot be tracked (no rowid to journal). */
::method tableNames
  names = .array~new
  do name over self~tableNames:super
    if \self~isMetaName(name) then names~append(name)
  end
  return names

::method isMetaName private
  use arg name
  return name~string~translate~left(8) = "__NOSQL_"

::method quoteLiteral private
  use arg value
  return "'" || changestr("'", value~string, "''") || "'"

::method rowValue private
  use arg row, name
  do key over row~values~allIndexes
    if key~caselessEquals(name) then return row~values[key]
  end
  return .nil

::method genRow private
  -- Current snapshot's __nosql_gen row for a table, or .nil if the
  -- table is untracked (or the meta tables do not exist yet).
  use arg canonical
  meta = self~table("__nosql_gen")
  if meta == .nil then return .nil
  do row over meta~readRows
    tableName = self~rowValue(row, "table_name")
    if tableName \= .nil, tableName~string~caselessEquals(canonical) then do
      found = .directory~new
      found["generation"] = self~rowValue(row, "generation")
      found["trimmedThrough"] = self~rowValue(row, "trimmed_through")
      return found
    end
  end
  return .nil

::method journalCount private
  use arg canonical
  meta = self~table("__nosql_journal")
  if meta == .nil then return 0
  count = 0
  do row over self~journalRows(meta, canonical)
    tableName = self~rowValue(row, "table_name")
    if tableName \= .nil, tableName~string~caselessEquals(canonical) then count += 1
  end
  return count

::method trackingOps private
  -- Idempotent install batch for one table: meta tables, generation
  -- row, and the three triggers (dropped and recreated so a damaged
  -- or stale trigger is repaired, never silently trusted).
  use arg canonical
  lit = self~quoteLiteral(canonical)
  quoted = self~quoteName(canonical)
  hexName = c2x(canonical)
  ops = .array~new
  ops~append(.array~of('CREATE TABLE IF NOT EXISTS "__nosql_gen" ("table_name" TEXT NOT NULL PRIMARY KEY, "generation" INTEGER NOT NULL, "trimmed_through" INTEGER NOT NULL)', .array~new, -1))
  ops~append(.array~of('CREATE TABLE IF NOT EXISTS "__nosql_journal" ("generation" INTEGER NOT NULL, "table_name" TEXT NOT NULL, "rowid_value" INTEGER NOT NULL, "op" TEXT NOT NULL)', .array~new, -1))
  ops~append(.array~of('CREATE INDEX IF NOT EXISTS "__nosql_journal_by_table" ON "__nosql_journal" ("table_name", "generation")', .array~new, -1))
  ops~append(.array~of('INSERT OR IGNORE INTO "__nosql_gen" ("table_name", "generation", "trimmed_through") VALUES (?, 0, 0)', .array~of(.array~of("TEXT", canonical)), -1))
  do spec over .array~of(.array~of("ai", "INSERT", "NEW"), .array~of("au", "UPDATE", "OLD"), .array~of("ad", "DELETE", "OLD"))
    triggerName = '"__nosql_' || spec[1] || '_' || hexName || '"'
    /* dev23: no OR IGNORE here: a trigger that runs because of ON DELETE CASCADE has the conflict rule of that statement, and failed */
    body = 'BEGIN INSERT INTO "__nosql_gen" ("table_name", "generation", "trimmed_through") SELECT ' || lit || ', 0, 0 WHERE NOT EXISTS (SELECT 1 FROM "__nosql_gen" WHERE "table_name" = ' || lit || ');' ,
      || ' UPDATE "__nosql_gen" SET "generation" = "generation" + 1 WHERE "table_name" = ' || lit || ';' ,
      || ' INSERT INTO "__nosql_journal" ("generation", "table_name", "rowid_value", "op") SELECT "generation", ' || lit || ', ' || spec[3] || '.rowid, ' || self~quoteLiteral(spec[2]) || ' FROM "__nosql_gen" WHERE "table_name" = ' || lit || ';'
    if spec[2] = "UPDATE" then ,
      body ||= ' INSERT INTO "__nosql_journal" ("generation", "table_name", "rowid_value", "op") SELECT "generation", ' || lit || ', NEW.rowid, ''UPDATE'' FROM "__nosql_gen" WHERE "table_name" = ' || lit || ' AND OLD.rowid <> NEW.rowid;'
    body ||= ' END'
    ops~append(.array~of('DROP TRIGGER IF EXISTS ' || triggerName, .array~new, -1))
    ops~append(.array~of('CREATE TRIGGER ' || triggerName || ' AFTER ' || spec[2] || ' ON ' || quoted || ' ' || body, .array~new, -1))
  end
  return ops

::method applyAdjusted private
  -- apply, correcting affectedRows for bookkeeping rows the batch
  -- itself inserted/deleted (generation row, pruned journal rows
  -- are the caller's to count). In collect mode the correction is
  -- accumulated for endCollect, whose replay touches the real file.
  use arg operationType, ops, guardTable, adjust
  collecting = self~collectOps \= .nil
  rs = self~apply(operationType, ops, guardTable)
  if rs~status = .Error~SUCCESS then do
    if collecting then self~collectAffectedAdjust += adjust
    else rs~affectedRows = max(0, rs~affectedRows - adjust)
  end
  return rs

::method applyTracked private
  -- One engine write batch with tracking installed in the same
  -- native transaction, before the row operations.
  use arg operationType, ops, guardTable, canonical
  -- In collect mode install once per table per transaction: the
  -- triggers are already on the scratch copy, and the collected
  -- install ops replay once onto the real file at commit. Direct
  -- writes reinstall every time, repairing lost triggers.
  if self~collectOps \= .nil, self~collectTrackedTables~hasIndex(canonical) then ,
    return self~applyAdjusted(operationType, ops, guardTable, 0)
  wasTracked = self~genRow(canonical) \= .nil
  allOps = self~trackingOps(canonical)
  do op over ops; allOps~append(op); end
  adjust = 0
  if \wasTracked then adjust = 1
  rs = self~applyAdjusted(operationType, allOps, guardTable, adjust)
  if rs~status = .Error~SUCCESS, self~collectOps \= .nil then self~collectTrackedTables[canonical] = .true
  return rs

::method refreshForTracking private
  if self~inSQLStatement then return .nil
  refreshed = self~refreshNative
  if refreshed~isA(.DatabaseResult) then return refreshed
  return .nil

::method generation
  -- Current generation for a table, or .nil if untracked / unknown.
  -- Refreshes the snapshot first so outside writers are seen.
  use arg tableName
  if self~isMetaName(tableName) then return .nil
  failed = self~refreshForTracking
  if failed \= .nil then return .nil
  t = self~table(tableName)
  if t == .nil then return .nil
  gen = self~genRow(t~definition~name)
  if gen == .nil then return .nil
  return gen["generation"]

::method ensureChangeTracking
  -- Install (or repair) tracking now. Returns a DatabaseResult;
  -- generation(table) afterwards is the baseline to record.
  use arg tableName
  if self~isMetaName(tableName) then return self~failWrite(.DatabaseOperationType~EXECUTE, .Error~SCHEMAERROR, "__nosql_* table names are reserved for change tracking")
  failed = self~refreshForTracking
  if failed \= .nil then return failed
  t = self~table(tableName)
  if t == .nil then return self~failWrite(.DatabaseOperationType~EXECUTE, .Error~NOTFOUND, "SQLite table not found")
  if t~nativeTable~withoutRowid then return self~failWrite(.DatabaseOperationType~EXECUTE, .Error~SQLUNSUPPORTED, "WITHOUT ROWID tables cannot be change-tracked")
  canonical = t~definition~name
  wasTracked = self~genRow(canonical) \= .nil
  adjust = 0
  if \wasTracked then adjust = 1
  rs = self~applyAdjusted(.DatabaseOperationType~EXECUTE, self~trackingOps(canonical), .nil, adjust)
  if rs~status = .Error~SUCCESS, self~collectOps \= .nil then self~collectTrackedTables[canonical] = .true
  return rs

::method changedSince
  -- Directory: status OK with distinct rowids (and entries) changed
  -- after baseline generation N, or status SCAN when exact history
  -- is unavailable: no baseline, table newly tracked by this call
  -- (tracking is installed, then SCAN: no history exists), baseline
  -- ahead of current, or journal pruned past the baseline. The
  -- caller records generation from the reply as its next baseline
  -- after a SCAN or after applying the rowids.
  use arg tableName, since = .nil
  out = .directory~new
  out["table"] = tableName
  out["status"] = "SCAN"
  out["generation"] = .nil
  out["trimmedThrough"] = .nil
  out["rowids"] = .array~new
  out["entries"] = .array~new
  out["reason"] = ""
  if self~isMetaName(tableName) then do; out["reason"] = "RESERVED_NAME"; return out; end
  failed = self~refreshForTracking
  if failed \= .nil then do; out["reason"] = "REFRESH_FAILED"; return out; end
  t = self~table(tableName)
  if t == .nil then do; out["reason"] = "TABLE_NOT_FOUND"; return out; end
  if t~nativeTable~withoutRowid then do; out["reason"] = "WITHOUT_ROWID"; return out; end
  canonical = t~definition~name
  out["table"] = canonical
  gen = self~genRow(canonical)
  if gen == .nil then do
    installed = self~ensureChangeTracking(canonical)
    if installed~status \= .Error~SUCCESS then do; out["reason"] = "INSTALL_FAILED"; return out; end
    gen = self~genRow(canonical)
    if gen \= .nil then do
      out["generation"] = gen["generation"]
      out["trimmedThrough"] = gen["trimmedThrough"]
    end
    out["reason"] = "NEWLY_TRACKED"
    return out
  end
  out["generation"] = gen["generation"]
  out["trimmedThrough"] = gen["trimmedThrough"]
  if since == .nil then do; out["reason"] = "NO_BASELINE"; return out; end
  if \datatype(since~string~strip, "W") then do; out["reason"] = "INVALID_BASELINE"; return out; end
  since = since~string~strip
  if since > gen["generation"] then do; out["reason"] = "BASELINE_AHEAD"; return out; end
  if since < gen["trimmedThrough"] then do; out["reason"] = "JOURNAL_TRIMMED"; return out; end
  meta = self~table("__nosql_journal")
  if meta == .nil then do; out["reason"] = "JOURNAL_MISSING"; return out; end
  seen = .table~new
  do row over self~journalRows(meta, canonical, since)
    tableNameValue = self~rowValue(row, "table_name")
    if tableNameValue == .nil then iterate
    if \tableNameValue~string~caselessEquals(canonical) then iterate
    entryGeneration = self~rowValue(row, "generation")
    if entryGeneration <= since then iterate
    rowidValue = self~rowValue(row, "rowid_value")
    entry = .directory~new
    entry["generation"] = entryGeneration
    entry["rowid"] = rowidValue
    entry["op"] = self~rowValue(row, "op")
    out["entries"]~append(entry)
    if \seen~hasIndex(rowidValue) then do
      seen[rowidValue] = .true
      out["rowids"]~append(rowidValue)
    end
  end
  out["status"] = "OK"
  return out

::method pruneChangeJournal
  -- Delete journal entries older than the newest keepGenerations
  -- generations and record trimmed_through in the same batch, so a
  -- later changedSince with an older baseline reports SCAN instead
  -- of a silently incomplete rowid set.
  use arg tableName, keepGenerations
  if self~isMetaName(tableName) then return self~failWrite(.DatabaseOperationType~EXECUTE, .Error~SCHEMAERROR, "__nosql_* table names are reserved for change tracking")
  if keepGenerations == .nil then return self~failWrite(.DatabaseOperationType~EXECUTE, .Error~INVALIDARGUMENT, "keepGenerations must be a non-negative integer")
  if \datatype(keepGenerations~string~strip, "W") then return self~failWrite(.DatabaseOperationType~EXECUTE, .Error~INVALIDARGUMENT, "keepGenerations must be a non-negative integer")
  if keepGenerations < 0 then return self~failWrite(.DatabaseOperationType~EXECUTE, .Error~INVALIDARGUMENT, "keepGenerations must be a non-negative integer")
  failed = self~refreshForTracking
  if failed \= .nil then return failed
  t = self~table(tableName)
  if t == .nil then return self~failWrite(.DatabaseOperationType~EXECUTE, .Error~NOTFOUND, "SQLite table not found")
  canonical = t~definition~name
  gen = self~genRow(canonical)
  if gen == .nil then return self~failWrite(.DatabaseOperationType~EXECUTE, .Error~INVALIDSTATE, "Table is not change-tracked")
  cutoff = gen["generation"] - keepGenerations
  rs = .DatabaseResult~new(.DatabaseOperationType~EXECUTE)
  if cutoff <= gen["trimmedThrough"] then do; rs~affectedRows = 0; return rs; end
  ops = .array~new
  ops~append(.array~of('DELETE FROM "__nosql_journal" WHERE "table_name" = ? AND "generation" <= ?', .array~of(.array~of("TEXT", canonical), .array~of("INTEGER", cutoff)), -1))
  ops~append(.array~of('UPDATE "__nosql_gen" SET "trimmed_through" = ? WHERE "table_name" = ? AND "trimmed_through" < ?', .array~of(.array~of("INTEGER", cutoff), .array~of("TEXT", canonical), .array~of("INTEGER", cutoff)), -1))
  return self~applyAdjusted(.DatabaseOperationType~EXECUTE, ops, .nil, 1)

::method insert
  use arg tableName, row
  return self~insertMany(tableName, .array~of(row))

::method insertMany
  use arg tableName, rows
  if self~isMetaName(tableName) then return self~failWrite(.DatabaseOperationType~INSERT, .Error~SCHEMAERROR, "__nosql_* table names are reserved for change tracking")
  t = self~table(tableName)
  if t == .nil then return self~failWrite(.DatabaseOperationType~INSERT, .Error~NOTFOUND, "SQLite table not found")
  if t~nativeTable~withoutRowid then return self~failWrite(.DatabaseOperationType~INSERT, .Error~SQLUNSUPPORTED, "WITHOUT ROWID unsupported by native read path")
  def = t~definition
  ops = .array~new
  do row over rows
    rawValues = row
    if row~isA(.DatabaseRow) then rawValues = row~values
    -- Canonicalize SQL identifiers before building any native statement.
    values = .table~new
    do suppliedName over rawValues~allIndexes
      canonical = def~canonicalColumn(suppliedName)
      if canonical == .nil then return self~failWrite(.DatabaseOperationType~INSERT, .Error~SCHEMAERROR, "Unknown INSERT column:" suppliedName)
      if values~hasIndex(canonical) then return self~failWrite(.DatabaseOperationType~INSERT, .Error~SCHEMAERROR, "Duplicate INSERT column:" canonical)
      values[canonical] = rawValues[suppliedName]
    end
    cols = .array~new
    do colName over def~columnNames
      if values~hasIndex(colName) then cols~append(colName)
    end
    bindings = .array~new
    if cols~items = 0 then sql = "INSERT INTO " || self~quoteName(t~definition~name) || " DEFAULT VALUES"
    else do
      names = ""
      markers = ""
      do name over cols
        if names  \= "" then do
          names ||= ","
          markers ||= ","
        end
        names ||= self~quoteName(name)
        markers ||= "?"
        bindings~append(self~bind(values[name], def~column(name)))
      end
      sql = "INSERT INTO " || self~quoteName(def~name) || " (" || names || ") VALUES (" || markers || ")"
    end
    ops~append(.array~of(sql, bindings, 1))
  end
  return self~applyTracked(.DatabaseOperationType~INSERT, ops, .nil, def~name)

::method buildGuard private
  use arg def, old, params
  -- A row is identified by its declared PK, AND guarded by ALL original
  -- columns to reject stale mutation snapshots (including NULL and BLOBs).
  guard = ""
  do name over def~primaryKey
    if guard  \= "" then guard ||= " AND "
    guard ||= self~quoteName(name) || " IS ?"
    params~append(self~bind(old[name], def~column(name)))
  end
  do name over def~columnNames
    if guard  \= "" then guard ||= " AND "
    guard ||= self~quoteName(name) || " IS ?"
    params~append(self~bind(old[name], def~column(name)))
  end
  return guard

/* the rows an UPDATE or DELETE must look at: those an index names, or all */
::method rowsToTest private
  use strict arg t, predicate
  planned = self~rowidPlan(t, predicate)
  if planned == .nil then return t~readRows
  return t~readRowsByRowids(self~inScanOrder(planned[1]))

/* the journal rows of a table after a generation, in the order they were written, by the journal's index */
::method journalRows private
  use strict arg meta, canonical, since = .nil
  do index over meta~nativeTable~indexes
    if index~name \== "__nosql_journal_by_table" | index~columns~items < 2 then iterate
    rowids = meta~nativeDatabase~indexRowids(index, .SQLiteIndexRange~new(1, since, 1, .nil, canonical))
    return meta~readRowsByRowids(self~inScanOrder(rowids))
  end
  return meta~readRows

::method updateWhere
  use arg tableName, predicate, assignments
  if self~isMetaName(tableName) then return self~failWrite(.DatabaseOperationType~UPDATE, .Error~SCHEMAERROR, "__nosql_* table names are reserved for change tracking")
  t = self~table(tableName)
  if t == .nil then return self~failWrite(.DatabaseOperationType~UPDATE, .Error~NOTFOUND, "SQLite table not found")
  def = t~definition
  if def~primaryKey~items = 0 | t~nativeTable~withoutRowid then return self~failWrite(.DatabaseOperationType~UPDATE, .Error~SQLUNSUPPORTED, "Writable UPDATE requires supported declared PRIMARY KEY")
  if assignments~items = 0 then return self~failWrite(.DatabaseOperationType~UPDATE, .Error~INVALIDARGUMENT, "UPDATE needs assignments")
  normalized = .table~new
  do name over assignments~allIndexes
    canonical = def~canonicalColumn(name)
    if canonical == .nil then return self~failWrite(.DatabaseOperationType~UPDATE, .Error~SCHEMAERROR, "Unknown UPDATE column:" name)
    if normalized~hasIndex(canonical) then return self~failWrite(.DatabaseOperationType~UPDATE, .Error~SCHEMAERROR, "Duplicate UPDATE column:" canonical)
    normalized[canonical] = assignments[name]
  end
  assignments = normalized
  ops = .array~new
  do old over self~rowsToTest(t, predicate)
    if predicate  \= .nil then do
      if predicate~evaluate(old, def) \== .true then iterate
    end
    params = .array~new
    setter = ""
    do name over def~columnNames
      if assignments~hasIndex(name) then do
        if setter  \= "" then setter ||= ","
        setter ||= self~quoteName(name) || "=?"
        params~append(self~bind(assignments[name],def~column(name)))
      end
    end
    guard = self~buildGuard(def, old, params)
    sql = "UPDATE " || self~quoteName(def~name) || " SET " || setter || " WHERE " || guard
    ops~append(.array~of(sql, params, 1))
  end
  return self~applyTracked(.DatabaseOperationType~UPDATE, ops, def~name, def~name)

/* dev23: an UPDATE with computed values is one batch.  Before, each row was a write of its own, and a row that was refused left those before it changed. */
::method updateComputed
  use strict arg tableName, computer
  if self~isMetaName(tableName) then return self~failWrite(.DatabaseOperationType~UPDATE, .Error~SCHEMAERROR, "__nosql_* table names are reserved for change tracking")
  t = self~table(tableName); if t == .nil then return self~failWrite(.DatabaseOperationType~UPDATE, .Error~NOTFOUND, "SQLite table not found"); def = t~definition
  if def~primaryKey~items = 0 | t~nativeTable~withoutRowid then return self~failWrite(.DatabaseOperationType~UPDATE, .Error~SQLUNSUPPORTED, "Writable UPDATE requires supported declared PRIMARY KEY")
  ops = .array~new; keys = .array~new; moves = .false; signal on syntax
  do old over t~readRows
    given = computer~valuesFor(old); if given == .nil then iterate
    values = .table~new; do name over given~allIndexes; c = def~canonicalColumn(name); if c == .nil then return self~failWrite(.DatabaseOperationType~UPDATE, .Error~SCHEMAERROR, "Unknown UPDATE column:" name); values[c] = given[name]; end
    params = .array~new; setter = ""; do name over def~columnNames; if \values~hasIndex(name) then iterate; if setter \== "" then setter ||= ","; setter ||= self~quoteName(name) || "=?"; params~append(self~bind(values[name], def~column(name))); end; if setter == "" then iterate
    was = ""; is = ""; do name over def~primaryKey; was ||= old[name]~string || "0"x; if values~hasIndex(name) then is ||= values[name]~string || "0"x; else is ||= old[name]~string || "0"x; end; if was \== is then moves = .true
    guard = self~buildGuard(def, old, params); ops~append(.array~of("UPDATE" self~quoteName(def~name) "SET" setter "WHERE" guard, params, 1)); keys~append(.array~of(was, is))
  end
  if moves then ops = self~inKeyOrder(ops, keys); signal off syntax
  return self~applyTracked(.DatabaseOperationType~UPDATE, ops, def~name, def~name)
syntax:
  co = condition("O"); m = co["ADDITIONAL"]; if m \== .nil then if m~isA(.Array) then if m~items > 0 then m = m[1]; if m == .nil then m = co["MESSAGE"]; return self~failWrite(.DatabaseOperationType~UPDATE, .Error~CONSTRAINT, m~string)
::method inKeyOrder private                  /* ID = ID + 1: SQLite looks at the key after each row, so the last row goes first */
  use strict arg ops, keys
  held = .directory~new; do k over keys; held[k[1]] = .true; end; out = .array~new; left = .array~new; do i = 1 to ops~items; left~append(i); end
  do until out~items = ops~items
    rest = .array~new; do j = left~items to 1 by -1; i = left[j]; if keys[i][1] \== keys[i][2] & held~hasIndex(keys[i][2]) then do; rest~insert(i, .nil); iterate; end; out~append(ops[i]); held~remove(keys[i][1]); end
    if rest~items = left~items then do; do i over rest; out~append(ops[i]); end; leave; end; left = rest
  end
  return out
::method writeFault private                  /* dev23: a constraint is told as one, as in the other engine */
  use strict arg text
  if text~string~pos("constraint failed") > 0 then return .Error~CONSTRAINT; return .Error~STORAGEERROR
::method deleteWhere
  use arg tableName, predicate
  if self~isMetaName(tableName) then return self~failWrite(.DatabaseOperationType~DELETE, .Error~SCHEMAERROR, "__nosql_* table names are reserved for change tracking")
  t = self~table(tableName)
  if t == .nil then return self~failWrite(.DatabaseOperationType~DELETE, .Error~NOTFOUND, "SQLite table not found")
  def = t~definition
  if def~primaryKey~items = 0 | t~nativeTable~withoutRowid then return self~failWrite(.DatabaseOperationType~DELETE, .Error~SQLUNSUPPORTED, "Writable DELETE requires supported declared PRIMARY KEY")
  ops = .array~new
  do old over self~rowsToTest(t, predicate)
    if predicate  \= .nil then do
      if predicate~evaluate(old, def) \== .true then iterate
    end
    params = .array~new
    guard = self~buildGuard(def,old,params)
    sql = "DELETE FROM " || self~quoteName(def~name) || " WHERE " || guard
    ops~append(.array~of(sql, params, 1))
  end
  return self~applyTracked(.DatabaseOperationType~DELETE, ops, def~name, def~name)

::method createTable
  use arg name, columns, primaryKey = .nil, uniques = .nil, separator = ",", nullToken = "\\N", foreignKeys = .nil
  if self~isMetaName(name) then return self~failWrite(.DatabaseOperationType~CREATE, .Error~SCHEMAERROR, "__nosql_* table names are reserved for change tracking")
  if self~table(name)  \= .nil then return self~failWrite(.DatabaseOperationType~CREATE, .Error~ALREADYEXISTS, "Table exists")
  if columns == .nil | columns~items = 0 then return self~failWrite(.DatabaseOperationType~CREATE, .Error~SCHEMAERROR, "Columns required")
  if primaryKey == .nil then primaryKey = .array~new
  if uniques == .nil then uniques = .array~new
  if foreignKeys == .nil then foreignKeys = .array~new
  parts = .array~new
  do col over columns
    t = col~type
    -- Never interpolate unvalidated arbitrary type tokens into native DDL.
    if t \= "INTEGER" & t \= "DECIMAL" & t \= "VARCHAR" & ,
       t \= "TEXT" & t \= "BLOB" & t \= "DATE" & t \= "DATETIME" then ,
       return self~failWrite(.DatabaseOperationType~CREATE, .Error~SQLUNSUPPORTED, "SQLite DDL type unsupported:" t)
    if t = "DECIMAL" then if col~precision \== .nil then t = "DECIMAL(" || col~precision || "," || col~scale || ")"; else t = "REAL"      /* dev23 */
    if t = "VARCHAR" & col~length \== .nil then do
      t = word("VARCHAR CHAR", 1 + (col~fixed == .true)) || "(" || col~length || ")"
      if col~fixed == .true | col~padded == .true then t ||= " COLLATE RTRIM"
    end
    if t = "VARCHAR" | t = "DATE" | t = "DATETIME" then t = "TEXT"
    fragment = self~quoteName(col~name) || " " || t
    if \col~nullable then fragment ||= " NOT NULL"
    if col~unique then fragment ||= " UNIQUE"
    if col~default \== .nil then fragment ||= " DEFAULT (" || col~default || ")"; if col~checks \== .nil then do x over col~checks; fragment ||= " CHECK (" || x || ")"; end      /* dev23 */
    parts~append(fragment)
  end
  if primaryKey~items > 0 then do
    names = ""
    do n over primaryKey
      if names  \= "" then names ||= ","
      names ||= self~quoteName(n)
    end
    parts~append("PRIMARY KEY (" || names || ")")
  end
  do u over uniques
    names = ""
    do n over u
      if names  \= "" then names ||= ","
      names ||= self~quoteName(n)
    end
    parts~append("UNIQUE (" || names || ")")
  end
  do fk over foreignKeys
    if \fk~referencesTable~caselessEquals(name) then if self~table(fk~referencesTable) == .nil then return self~failWrite(.DatabaseOperationType~CREATE, .Error~CONSTRAINT, "FOREIGN KEY parent table not found:" fk~referencesTable)      /* dev23 */
    parts~append("FOREIGN KEY (" || self~quoteName(fk~column) || ") REFERENCES " || self~quoteName(fk~referencesTable) || copies("(" || self~quoteName(fk~referencesColumn) || ")", fk~referencesColumn \== "") || " ON DELETE " || fk~onDelete~changeStr("RESTRICT", "NO ACTION") || " ON UPDATE " || fk~onUpdate~changeStr("RESTRICT", "NO ACTION"))
  end
  body = ""
  do fragment over parts
    if body  \= "" then body ||= ","
    body ||= fragment
  end
  ops = .array~of(.array~of("CREATE TABLE " || self~quoteName(name) || " (" || body || ")", .array~new, 0))
  -- Tracking installed in the same batch as the CREATE, so the new
  -- table is journalled from its first row, whoever writes it.
  wasTracked = self~genRow(name) \= .nil
  do op over self~trackingOps(name); ops~append(op); end
  adjust = 0
  if \wasTracked then adjust = 1
  rs = self~applyAdjusted(.DatabaseOperationType~CREATE, ops, .nil, adjust); if rs~status = .Error~SUCCESS then rs~affectedRows = 0
  if rs~status = .Error~SUCCESS, self~collectOps \= .nil then self~collectTrackedTables[name] = .true
  return rs

::method dropTable
  use arg name
  if self~isMetaName(name) then return self~failWrite(.DatabaseOperationType~DROP, .Error~SCHEMAERROR, "__nosql_* table names are reserved for change tracking")
  t = self~table(name)
  if t == .nil then return self~failWrite(.DatabaseOperationType~DROP, .Error~NOTFOUND, "Table not found")
  canonical = t~definition~name
  -- Dropping the table drops its triggers with it; its journal rows go in
  -- the same batch. Its generation never goes back (dev9): it is raised by
  -- one, and the journal is marked as trimmed up to there. So a baseline of
  -- the old table is JOURNAL_TRIMMED for ever, not taken for one of a new
  -- table of the same name once that has as many changes.
  adjust = self~journalCount(canonical)
  if self~genRow(canonical) \= .nil then adjust += 1
  ops = .array~new
  ops~append(.array~of('CREATE TABLE IF NOT EXISTS "__nosql_gen" ("table_name" TEXT NOT NULL PRIMARY KEY, "generation" INTEGER NOT NULL, "trimmed_through" INTEGER NOT NULL)', .array~new, -1))
  ops~append(.array~of('CREATE TABLE IF NOT EXISTS "__nosql_journal" ("generation" INTEGER NOT NULL, "table_name" TEXT NOT NULL, "rowid_value" INTEGER NOT NULL, "op" TEXT NOT NULL)', .array~new, -1))
  ops~append(.array~of("DROP TABLE " || self~quoteName(canonical), .array~new, 0))
  ops~append(.array~of('DELETE FROM "__nosql_journal" WHERE "table_name" = ?', .array~of(.array~of("TEXT", canonical)), -1))
  ops~append(.array~of('UPDATE "__nosql_gen" SET "generation" = "generation" + 1, "trimmed_through" = "generation" + 1 WHERE "table_name" = ?', .array~of(.array~of("TEXT", canonical)), -1))
  rs = self~applyAdjusted(.DatabaseOperationType~DROP, ops, .nil, adjust)
  if rs~status = .Error~SUCCESS, self~collectOps \= .nil then self~collectTrackedTables~remove(canonical)
  return rs

/* A plain SQLite index (dev12), for CREATE INDEX through the Db2 personality. SQLite keeps it up to date,
   and other programs that open the file use it. The reader of this engine does not: it seeks by rowid. */
::method createNativeIndex
  use strict arg indexName, tableName, columnName
  if self~isMetaName(tableName) | self~isMetaName(indexName) then return self~failWrite(.DatabaseOperationType~CREATE, .Error~SCHEMAERROR, "__nosql_* names are reserved for change tracking")
  t = self~table(tableName)
  if t == .nil then return self~failWrite(.DatabaseOperationType~CREATE, .Error~NOTFOUND, "Table not found:" tableName)
  column = t~definition~canonicalColumn(columnName)
  if column == .nil then return self~failWrite(.DatabaseOperationType~CREATE, .Error~SCHEMAERROR, "Unknown index column:" columnName)
  sql = "CREATE INDEX" self~quoteName(indexName) "ON" self~quoteName(t~definition~name) "(" || self~quoteName(column) || ")"
  return self~apply(.DatabaseOperationType~CREATE, .array~of(.array~of(sql, .array~new, 0)))
::method dropNativeIndex
  use strict arg indexName
  return self~apply(.DatabaseOperationType~DROP, .array~of(.array~of("DROP INDEX" self~quoteName(indexName), .array~new, 0)))

::requires "NoSQLServer.cls"
::options digits 20      /* rowids and generations are 64-bit */

/* Muse fix 27 Dec 2026 (Tom Dyer direction): DB2 personality over
   SQLite. NoSQLServerDB2Personality was written against
   FileDatabaseEngine and calls engine~root (metadata path),
   engine~transaction, and the catalog overlay forwards
   events/runtime/indexSnapshot/startIndexBuild. The SQLite engine
   answered none of these, so personality~execute died with
   Error 97 ROOT on the first statement. Answer them here. */
::method root
  slash = self~path~lastPos("/")
  if slash <= 1 then return "."
  return self~path~left(slash - 1)
::method events
  return .array~new
::method runtime
  return .nil
::method indexSnapshot
  return .nil
::method startIndexBuild
  return "SQLite engine: indexes are SQLite's own; no build started"
::method transaction
  return .SQLiteQueuedTransaction~new(self)

::class SQLiteQueuedTransaction public
::attribute engine
::attribute state
::attribute token
::attribute operations
::attribute lastMutationResults
::method init
  use arg engine
  self~engine = engine
  self~state = "OPEN"
  self~token = .DateTime~new~string || "-" || random(100000,999999)
  self~operations = .array~new
  self~lastMutationResults = .array~new
::method execute
  use arg sqlText
  if self~state \= "OPEN" then return .DatabaseResult~new(.DatabaseOperationType~EXECUTE)~fail(.Error~INVALIDSTATE, "Transaction is not open")
  self~operations~append(sqlText)
  rs = .DatabaseResult~new(.DatabaseOperationType~EXECUTE)
  rs~status = .Error~NOTEXECUTED
  rs~error = .Error~SUCCESS
  rs~message = "QUEUED"
  return rs
::method query
  use arg sqlText
  return .NoSQLServerSQL~new(self~engine)~execute(sqlText)
::method commit
  if self~state \= "OPEN" then return .DatabaseResult~new(.DatabaseOperationType~EXECUTE)~fail(.Error~INVALIDSTATE, "Transaction is not open")
  begun = self~engine~beginCollect
  if begun \= .nil then do; self~state = "FAILED"; return begun; end
  sql = .NoSQLServerSQL~new(self~engine)
  signal on syntax name commitSyntax
  do stmt over self~operations
    r = sql~execute(stmt)
    self~lastMutationResults~append(r)
    if r~status \= .Error~SUCCESS then do
      self~state = "FAILED"
      discarded = self~discardCollect
      return r
    end
  end
  signal off syntax
  signal on syntax name commitApplySyntax
  applied = self~engine~endCollect(.true)
  signal off syntax
  if applied~status \= .Error~SUCCESS then do
    self~state = "FAILED"
    return applied
  end
  self~state = "COMMITTED"
  rs = .DatabaseResult~new(.DatabaseOperationType~EXECUTE)
  rs~status = "COMMITTED"
  rs~message = "COMMITTED"
  return rs
commitSyntax:
  -- State first, and endCollect guarded in discardCollect, so a
  -- syntax error while discarding cannot leave the transaction
  -- OPEN or mask the original condition (REQ-00016167).
  self~state = "FAILED"
  discarded = self~discardCollect
  signal on syntax
  raise propagate
commitApplySyntax:
  self~state = "FAILED"
  signal on syntax
  raise propagate
::method discardCollect private
  signal on syntax name discardCollectFailed
  discarded = self~engine~endCollect(.false)
  signal off syntax
  return discarded
discardCollectFailed:
  signal off syntax
  return .nil
::method rollback
  self~operations = .array~new
  self~state = "ROLLED BACK"
  rs = .DatabaseResult~new(.DatabaseOperationType~EXECUTE)
  rs~status = "ROLLED BACK"
  rs~message = "ROLLED BACK"
  return rs
::method savepoint
  use arg name
  return .DatabaseResult~new(.DatabaseOperationType~EXECUTE)~fail(.Error~SQLUNSUPPORTED, "Savepoints not implemented for SQLite queued transaction")
::method rollbackTo
  use arg savepoint
  return .DatabaseResult~new(.DatabaseOperationType~EXECUTE)~fail(.Error~SQLUNSUPPORTED, "Savepoints not implemented for SQLite queued transaction")
