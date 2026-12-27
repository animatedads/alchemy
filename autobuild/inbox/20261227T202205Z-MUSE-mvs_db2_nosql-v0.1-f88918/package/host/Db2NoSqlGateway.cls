/* Db2Gateway.cls - the DB2 personality on the MAS wire.
 *
 * MVS 3.8 never had DB2. This gives it the shape of a latest-MVS DB2:
 * CONNECT TO location, EXEC SQL, PREPARE/OPEN/FETCH/CLOSE cursors,
 * COMMIT/ROLLBACK, SQLCA SQLCODE (0, +100 no data, negative errors)
 * with SQLSTATE.
 *
 * NoSQLServer DB2 flavour over SQLite: .NoSQLServerDB2Personality
 * over .SQLiteWritableDatabaseEngine (nosqlserver v0.94-dev1 +
 * Muse fix for personality-over-SQLite), as AlchemyOS4 uses the
 * personality over its file engine. Direct Rexx/SQL gateway
 * (Db2Gateway) remains the fallback. Tables
 * persist in a SQLite file across gateway restarts and are
 * reachable from any ooRexx program on the host.
 *
 * This gateway subclasses MqGateway: MQ ops 4112-4121 and legacy
 * queue ops 4096-4100 are inherited unchanged. DB2 ops live in the
 * reserved MAS/DB2 range 1100-11FF, offset to leave ChatGPT's
 * generic DB ops 4352-4357 free:
 *   4368 DB2CONNECT    NAME=location        -> HANDLE
 *   4369 DB2EXEC       HANDLE, SQL          -> AFFECTED [, ROWDATA]
 *   4370 DB2PREPARE    HANDLE, SQL          -> HANDLE stmt
 *   4371 DB2OPEN       HANDLE stmt
 *   4372 DB2FETCH      HANDLE stmt          -> ROWDATA / +100
 *   4373 DB2CLOSE      HANDLE stmt
 *   4374 DB2COMMIT     HANDLE
 *   4375 DB2ROLLBACK   HANDLE
 *   4376 DB2DISCONNECT HANDLE
 * Header status: 0 ok, 1 warning (+100), 2 error. Header reason is
 * |SQLCODE|; payload SQLCODE is signed two's complement.
 * SQLSTATE and MESSAGE ride in the payload. ROWDATA is one row,
 * values separated by X'1F', NULL as X'1E', ASCII on the wire.
 * EXEC of a SELECT returns all rows in ROWDATA separated by X'1D'
 * (guest buffer limits apply); cursors are the row-at-a-time path.
 * EXEC 'BEGIN' opens a SQLite transaction; COMMIT/ROLLBACK end
 * it. Otherwise each statement is durable immediately (WAL).
 *
 * Architecture: Tom Dyer. Code: Muse. MAS origin: ChatGPT.
 */
::class Db2NoSqlGateway public subclass MqGateway
::constant OP_DB2CONNECT 4368
::constant OP_DB2EXEC 4369
::constant OP_DB2PREPARE 4370
::constant OP_DB2OPEN 4371
::constant OP_DB2FETCH 4372
::constant OP_DB2CLOSE 4373
::constant OP_DB2COMMIT 4374
::constant OP_DB2ROLLBACK 4375
::constant OP_DB2DISCONNECT 4376

::method init public
  expose db2 db2Handles db2Next locationName
  use strict arg portArg = 37075, storeRoot = '/tmp/mas-mq', qmgrNameArg = 'ALCH', dbRoot = '/tmp/mas-db2', locationArg = 'ALCH'
  self~init:super(portArg, storeRoot, qmgrNameArg)
  locationName = locationArg
  dbfile = dbRoot || '/alch.sqlite'
  if stream(dbfile, 'c', 'query exists') = '' then engine = .SQLiteWritableDatabaseEngine~create(dbfile)
  else engine = .SQLiteWritableDatabaseEngine~new(dbfile)
  db2 = .NoSQLServerDB2Personality~new(engine, 'MUSE', locationName, locationName)
  db2Handles = .directory~new; db2Next = 0

::method _newDbHandle private
  expose db2Handles db2Next
  use strict arg kind, value
  db2Next += 1
  db2Handles[db2Next] = .array~of(kind, value)
  return db2Next

::method _dbHandle private
  expose db2Handles
  use strict arg id, kind
  if \db2Handles~hasIndex(id) then return .nil
  if db2Handles[id][1] <> kind then return .nil
  return db2Handles[id][2]

::method _charV private
  use strict arg vals, tag
  v = .MasWire~findValue(vals, tag)
  if v == .nil then return ''
  return v~asChar~strip

::method _bytesV private
  use strict arg vals, tag
  v = .MasWire~findValue(vals, tag)
  if v == .nil then return ''
  return v~value

::method _u32V private
  use strict arg vals, tag
  v = .MasWire~findValue(vals, tag)
  if v == .nil then return 0
  return v~asUint32

::method _sint32 private
  use strict arg tag, n
  numeric digits 20
  if n < 0 then n = n + 4294967296
  return .MasWire~encodeValue(.MasWire~TYPE_SINT32, tag, d2x(n, 8)~x2c)

::method _sqlca private
  /* payload SQLCA fields for a SQLCODE/SQLSTATE/message triple */
  use strict arg code, state, msg
  return self~_sint32('SQLCODE', code) || .MasWire~char('SQLSTATE', state) || .MasWire~char('MESSAGE', msg~left(min(120, msg~length)))

::method _mapError private
  /* SQLite message -> DB2 SQLCODE/SQLSTATE */
  use strict arg msg
  m = msg~translate
  select
    when m~pos('NO SUCH TABLE') > 0 | m~pos('TABLE NOT FOUND') > 0 then return .array~of(-204, '42704')
    when m~pos('ALREADY EXISTS') > 0 then return .array~of(-601, '42710')
    when m~pos('CONSTRAINT') > 0 then return .array~of(-803, '23505')
    when m~pos('SYNTAX ERROR') > 0 then return .array~of(-104, '42601')
    when m~pos('NO SUCH COLUMN') > 0 then return .array~of(-206, '42703')
    otherwise return .array~of(-901, '58004')
  end

::method _rowData private
  use strict arg row
  out = ''; first = 1
  do k over row~values~allIndexes~sort
    if \first then out ||= '1F'x
    first = 0
    v = row~values[k]
    if v == .nil | v = '' then out ||= '1E'x
    else out ||= v~string
  end
  return out

::method _execute private
  expose db2
  use strict arg conn, sql
  upper = sql~strip~translate
  if upper = 'BEGIN' | upper = 'BEGIN WORK' then do
    if conn['txn'] then return .array~of(0, '00000', 'ALREADY IN TRANSACTION', 0, '')
    conn['txnobj'] = db2~transaction
    conn['txn'] = 1
    return .array~of(0, '00000', '', 0, '')
  end
  if conn['txn'] then do
    r = conn['txnobj']~execute(sql)
    if r~message = 'QUEUED' then return .array~of(0, '00000', 'QUEUED', 0, '')
    return self~_result(r, sql)
  end
  r = db2~execute(sql)
  return self~_result(r, sql)

::method _result private
  expose db2
  use strict arg r, sql
  if r~status = 'SUCCESS' then do
    rows = ''
    if r~rows~items > 0 then do
      first = 1
      do row over r~rows
        if \first then rows ||= '1D'x
        first = 0
        rows ||= self~_rowData(row)
      end
    end
    affected = r~affectedRows
    if affected == .nil then affected = r~rows~items
    return .array~of(0, '00000', '', affected, rows)
  end
  m = self~_mapError(r~message)
  return .array~of(m[1], m[2], r~message, 0, '')

::method dispatch public
  expose db2Handles locationName db2
  use strict arg h, payload
  numeric digits 20
  op = h['operation']
  if op < 4368 | op > 4376 then return self~dispatch:super(h, payload)
  status = 0; reason = 0; out = ''
  vals = .array~new
  if payload <> '' then vals = .MasWire~decodeValues(payload)
  select
    when op = self~OP_DB2CONNECT then do
      name = self~_charV(vals, 'NAME')
      if name <> '' & name~translate <> locationName~translate then do
        status = 2; reason = -30061 * -1
        out = self~_sqlca(-30061, '08004', 'LOCATION 'name' NOT FOUND')
      end
      else do
        conn = .directory~new; conn['txn'] = 0
        out = .MasWire~handle('HANDLE', self~_newDbHandle('DB2CONN', conn)) || self~_sqlca(0, '00000', '')
      end
    end
    when op = self~OP_DB2EXEC then do
      conn = self~_dbHandle(self~_u32V(vals, 'HANDLE'), 'DB2CONN')
      if conn == .nil then do
        status = 2; reason = -99999 * -1
        out = self~_sqlca(-99999, '08003', 'NO CONNECTION')
      end
      else do
        res = self~_execute(conn, self~_bytesV(vals, 'SQL'))
        if res[1] < 0 then do; status = 2; reason = -res[1]; end
        out = self~_sqlca(res[1], res[2], res[3]) || .MasWire~uint32('AFFECTED', res[4])
        if res[5] <> '' then out ||= .MasWire~bytes('ROWDATA', res[5])
      end
    end
    when op = self~OP_DB2PREPARE then do
      conn = self~_dbHandle(self~_u32V(vals, 'HANDLE'), 'DB2CONN')
      if conn == .nil then do
        status = 2; reason = -99999 * -1
        out = self~_sqlca(-99999, '08003', 'NO CONNECTION')
      end
      else do
        stmt = .directory~new
        stmt['conn'] = conn; stmt['sql'] = self~_bytesV(vals, 'SQL')
        stmt['rows'] = .nil; stmt['idx'] = 0
        out = .MasWire~handle('HANDLE', self~_newDbHandle('DB2STMT', stmt)) || self~_sqlca(0, '00000', '')
      end
    end
    when op = self~OP_DB2OPEN then do
      stmt = self~_dbHandle(self~_u32V(vals, 'HANDLE'), 'DB2STMT')
      if stmt == .nil then do
        status = 2; reason = -514 * -1
        out = self~_sqlca(-514, '26501', 'CURSOR NOT PREPARED')
      end
      else do
        res = self~_execute(stmt['conn'], stmt['sql'])
        if res[1] < 0 then do; status = 2; reason = -res[1]; end
        stmt['rows'] = res[5]; stmt['idx'] = 0
        out = self~_sqlca(res[1], res[2], res[3]) || .MasWire~uint32('AFFECTED', res[4])
      end
    end
    when op = self~OP_DB2FETCH then do
      stmt = self~_dbHandle(self~_u32V(vals, 'HANDLE'), 'DB2STMT')
      if stmt == .nil | stmt['rows'] == .nil then do
        status = 2; reason = -501 * -1
        out = self~_sqlca(-501, '24501', 'CURSOR NOT OPEN')
      end
      else do
        rows = stmt['rows']
        if rows = '' then do
          status = 1; reason = 100
          out = self~_sqlca(100, '02000', 'NO DATA')
        end
        else do
          p = rows~pos('1D'x)
          if p = 0 then do; row = rows; stmt['rows'] = ''; end
          else do; row = rows~left(p - 1); stmt['rows'] = rows~substr(p + 1); end
          out = self~_sqlca(0, '00000', '') || .MasWire~bytes('ROWDATA', row)
        end
      end
    end
    when op = self~OP_DB2CLOSE then do
      stmt = self~_dbHandle(self~_u32V(vals, 'HANDLE'), 'DB2STMT')
      if stmt == .nil then do
        status = 2; reason = -501 * -1
        out = self~_sqlca(-501, '24501', 'CURSOR NOT OPEN')
      end
      else do; stmt['rows'] = .nil; out = self~_sqlca(0, '00000', ''); end
    end
    when op = self~OP_DB2COMMIT | op = self~OP_DB2ROLLBACK then do
      conn = self~_dbHandle(self~_u32V(vals, 'HANDLE'), 'DB2CONN')
      if conn == .nil then do
        status = 2; reason = -99999 * -1
        out = self~_sqlca(-99999, '08003', 'NO CONNECTION')
      end
      else do
        if conn['txn'] then do
          if op = self~OP_DB2COMMIT then r = conn['txnobj']~commit
          else r = conn['txnobj']~rollback
          conn['txn'] = 0
          if r~status <> 'SUCCESS' & r~status <> 'COMMITTED' & r~status <> 'ROLLED BACK' then do
            m = self~_mapError(r~message); status = 2; reason = -m[1]
            out = self~_sqlca(m[1], m[2], r~message)
          end
          else out = self~_sqlca(0, '00000', '')
        end
        else out = self~_sqlca(0, '00000', '')
      end
    end
    when op = self~OP_DB2DISCONNECT then do
      id = self~_u32V(vals, 'HANDLE')
      if db2Handles~hasIndex(id) then db2Handles~remove(id)
      out = self~_sqlca(0, '00000', '')
    end
    otherwise nop
  end
  return .MasWire~encodeFrame(h['session_id'], h['request_id'], 0, op, 0, status, reason, out)

::requires 'MqGateway.cls'
::requires 'NoSQLServerDB2Personality.cls'
::requires 'NoSQLServerSQLiteWritable.cls'
