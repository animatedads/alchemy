/* CicsRegion.cls - the CICS personality, host side ("offworld").
 *
 * MVS 3.8j never had CICS. This gives the guest the shape of one, the
 * way a later MVS machine presents CICS TS: transactions and programs,
 * EXEC CICS file control over VSAM-shaped KSDS files, BMS maps and a
 * 24x80 text screen, TS/TD queues, LINK/XCTL/RETURN TRANSID
 * pseudo-conversational state, HANDLE ABEND, an EIB, and CEMT/CEDA
 * subsets. The guest talks to CicsGateway over the MAS wire
 * (mvs.alchemy/1, ops 4608-4630); this class is the region itself and
 * knows nothing about frames.
 *
 * Programs are ooRexx objects: register an object with a run(task)
 * method (see registerProgram). The task object is the EXEC CICS
 * surface: task~read/write/rewrite/delete/startbr/readnext/endbr,
 * task~writeqts/readqts/deleteqts, task~writeqtd/readqtd,
 * task~sendMap/receiveFields, task~link/xctl/returnTransid,
 * task~syncpoint/rollback, task~handleAbendProgram/Label,
 * task~abend(code), task~commarea, task~fields (map input),
 * task~eibtrnid/eibtaskn/eibcalen/eibresp/eibresp2/eibaid.
 * Each EXEC-style call returns a directory: resp, resp2, data, and
 * where relevant item/numitems/screen. RESP is DFHRESP numbering:
 * NORMAL 0, NOTFND 13, DUPREC 14, INVREQ 16, IOERR 17, NOTOPEN 19,
 * ENDFILE 20, LENGERR 22, PGMIDERR 27, TRANSIDERR 28, MAPFAIL 36,
 * QIDERR 44, ITEMERR 47. RESP2 is a documented detail code (see
 * README.md). Refusals are by name in the returned data where the
 * real thing would just give a code, e.g. REFUSED UNKNOWN_COMMAND.
 *
 * Durable store (no SQLite; own files, documented in README):
 *   storeRoot/defs.txt        CEDA definitions, replayed at startup
 *   storeRoot/files/<NAME>.dat  KSDS records, length-prefixed, sorted
 *   storeRoot/tsq/<NAME>.dat    auxiliary TS queues, length-prefixed
 * File updates are journalled in the session unit of work: writes,
 * rewrites and deletes are buffered, reads see the session's own
 * writes, SYNCPOINT applies the buffer to the durable store
 * (write-temp-then-rename per file), ROLLBACK discards it. Task
 * termination (RETURN, program end) syncpoints, as on the real
 * thing; an abend rolls back. TS/TD queues are not recoverable and
 * are not part of the unit of work.
 *
 * Architecture: Tom Dyer. Code: Muse.
 */

::class CicsRegion public
::constant RESP_NORMAL 0
::constant RESP_NOTFND 13
::constant RESP_DUPREC 14
::constant RESP_INVREQ 16
::constant RESP_IOERR 17
::constant RESP_NOTOPEN 19
::constant RESP_ENDFILE 20
::constant RESP_LENGERR 22
::constant RESP_PGMIDERR 27
::constant RESP_TRANSIDERR 28
::constant RESP_MAPFAIL 36
::constant RESP_QIDERR 44
::constant RESP_ITEMERR 47
::constant MAX_COMMAREA 8192
::constant MAX_ITEM 8192

::method init public
  expose storeRoot regionName files trans progs maps tsq tdq sessions nextTask loading
  use strict arg storeRootArg = '/tmp/mas-cics', regionNameArg = 'CICS'
  storeRoot = storeRootArg
  regionName = regionNameArg~translate~strip
  files = .directory~new; trans = .directory~new; progs = .directory~new
  maps = .directory~new; tsq = .directory~new; tdq = .directory~new
  sessions = .directory~new; nextTask = 0; loading = 0
  call SysMkDir storeRoot
  call SysMkDir storeRoot'/files'
  call SysMkDir storeRoot'/tsq'
  firstInit = \self~_exists(storeRoot'/defs.txt')
  self~_builtins
  self~_loadDefs
  if firstInit then self~_seedCust
::attribute regionName get
::attribute storeRoot get

/* ---------- small helpers ---------- */

::method _exists private
  use strict arg path
  return SysFileExists(path) = 1

::method _validName private
  /* CICS names: 1-8 (queues 16) chars, A-Z 0-9 @ # $ */
  use strict arg name, maxLen = 8
  if name = '' | name~length > maxLen then return 0
  return verify(name, 'ABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789@#$') = 0

::method _out private
  use strict arg resp, resp2 = 0, data = ''
  d = .directory~new
  d['resp'] = resp; d['resp2'] = resp2; d['data'] = data
  return d

::method _session private
  expose sessions
  use strict arg sid
  key = sid~string
  if \sessions~hasIndex(key) then do
    s = .directory~new
    s['id'] = sid; s['connected'] = 0; s['trnid'] = ''; s['taskn'] = 0
    s['calen'] = 0; s['resp'] = 0; s['resp2'] = 0; s['aid'] = 'ENTER'
    s['pendingTrans'] = ''; s['pendingComm'] = ''
    s['screen'] = copies(' ', 1920); s['lastMap'] = ''
    s['uow'] = .directory~new       /* file -> key -> .array(deleted, data) */
    s['browse'] = .directory~new    /* file -> last key returned ('' = before first) */
    s['tsCursor'] = .directory~new  /* queue -> last item read sequentially */
    s['abendHandler'] = .nil        /* .array('PROGRAM'|'LABEL', name) */
    s['inAbendHandler'] = 0
    sessions[key] = s
  end
  return sessions[key]

::method isConnected public
  use strict arg sid
  return self~_session(sid)['connected'] = 1

::method _note private
  /* Record EIB-visible state from an operation outcome. */
  use strict arg s, out
  s['resp'] = out['resp']; s['resp2'] = out['resp2']
  return out

::method eib public
  use strict arg sid, fn = 0
  s = self~_session(sid)
  return 'EIBTRNID='s['trnid'] || '0A'x || 'EIBTASKN='s['taskn'] || '0A'x || -
         'EIBCALEN='s['calen'] || '0A'x || 'EIBRESP='s['resp'] || '0A'x || -
         'EIBRESP2='s['resp2'] || '0A'x || 'EIBFN='fn || '0A'x || -
         'EIBAID='s['aid'] || '0A'x || 'EIBDATE='date('S') || '0A'x || -
         'EIBTIME='time('N') || '0A'x

::method screen public
  use strict arg sid
  return self~_session(sid)['screen']

/* ---------- built-ins and definitions ---------- */

::method _builtins private
  expose files trans progs maps tdq
  self~_defineFile('CUST', 6, 80, 0, 0)
  progs['INQ1'] = self~_progDef(.CicsInq1Program~new)
  progs['CEMT'] = self~_progDef(.CicsAdminProgram~new('CEMT'))
  progs['CEDA'] = self~_progDef(.CicsAdminProgram~new('CEDA'))
  trans['INQ1'] = self~_transDef('INQ1')
  trans['CEMT'] = self~_transDef('CEMT')
  trans['CEDA'] = self~_transDef('CEDA')
  maps['INQMAP'] = self~_inqMap
  tdq['CSMT'] = self~_tdDef
  tdq['CSSL'] = self~_tdDef

::method _progDef private
  use strict arg obj
  d = .directory~new; d['object'] = obj; d['enabled'] = 1
  return d

::method _transDef private
  use strict arg pgm
  d = .directory~new; d['program'] = pgm; d['enabled'] = 1
  return d

::method _tdDef private
  d = .directory~new; d['items'] = .array~new
  return d

::method _inqMap private
  fields = .array~new
  fields~append(self~_field('', 1, 2, 30, 'PROT BRT', 'CUSTOMER INQUIRY/UPDATE'))
  fields~append(self~_field('', 3, 2, 8, 'PROT', 'CUSTNO:'))
  fields~append(self~_field('CUSTNO', 3, 11, 6, 'UNPROT'))
  fields~append(self~_field('', 4, 2, 8, 'PROT', 'ACTION:'))
  fields~append(self~_field('ACTION', 4, 11, 1, 'UNPROT', 'I'))
  fields~append(self~_field('', 4, 14, 24, 'PROT', '(I=INQUIRE U=UPDATE)'))
  fields~append(self~_field('', 5, 2, 8, 'PROT', 'NAME:'))
  fields~append(self~_field('NAME', 5, 11, 20, 'UNPROT'))
  fields~append(self~_field('', 6, 2, 8, 'PROT', 'BALANCE:'))
  fields~append(self~_field('BALANCE', 6, 11, 10, 'UNPROT'))
  fields~append(self~_field('MSG', 8, 2, 60, 'PROT BRT'))
  fields~append(self~_field('', 10, 2, 40, 'PROT', 'ENTER=PROCESS PF3=END'))
  m = .directory~new; m['name'] = 'INQMAP'; m['fields'] = fields
  return m

::method _field private
  use strict arg name, row, col, len, attr, initial = ''
  f = .directory~new
  f['name'] = name; f['row'] = row; f['col'] = col; f['len'] = len
  f['attr'] = attr; f['initial'] = initial
  return f

::method _seedCust private
  expose files
  recs = files['CUST']['records']
  if recs~items > 0 then return
  recs['000001'] = '000001' || 'ALICE EXAMPLE'~left(20) || '    125.50'
  recs['000002'] = '000002' || 'BOB SAMPLE'~left(20) || '     42.00'
  self~_saveFile('CUST')

::method registerProgram public
  /* The ooRexx program hook: obj must answer run(task). */
  expose progs
  use strict arg name, obj
  name = name~translate~strip
  if \self~_validName(name) then return self~_out(16, 3, 'REFUSED BAD_PROGRAM_NAME 'name)
  progs[name] = self~_progDef(obj)
  return self~_out(0, 0, 'PROGRAM='name)

::method registerTransaction public
  expose trans
  use strict arg name, pgm
  name = name~translate~strip; pgm = pgm~translate~strip
  if \self~_validName(name) then return self~_out(16, 3, 'REFUSED BAD_TRANSACTION_NAME 'name)
  trans[name] = self~_transDef(pgm)
  return self~_out(0, 0, 'TRANSACTION='name' PROGRAM='pgm)

::method defineMap public
  /* fields: array of directories name/row/col/len/attr/initial */
  expose maps
  use strict arg name, fields
  name = name~translate~strip
  if \self~_validName(name) then return self~_out(16, 3, 'REFUSED BAD_MAP_NAME 'name)
  m = .directory~new; m['name'] = name; m['fields'] = fields
  maps[name] = m
  return self~_out(0, 0, 'MAP='name)

/* ---------- durable store ---------- */

::method _filePath private
  expose storeRoot
  use strict arg name
  return storeRoot'/files/'name'.dat'

::method _defineFile private
  expose files
  use strict arg name, keylen, reclen, readonly, persist
  if files~hasIndex(name) then do
    f = files[name]
    f['keylen'] = keylen; f['reclen'] = reclen; f['readonly'] = readonly
    return f
  end
  f = .directory~new
  f['name'] = name; f['keylen'] = keylen; f['reclen'] = reclen
  f['readonly'] = readonly; f['enabled'] = 1; f['open'] = 1
  f['records'] = self~_loadRecords(name)
  files[name] = f
  return f

::method _loadRecords private
  use strict arg name
  recs = .directory~new
  path = self~_filePath(name)
  if \self~_exists(path) then return recs
  st = .stream~new(path)
  st~open('READ')
  blob = st~charin(, st~chars)
  st~close
  p = 1
  do while p + 8 <= blob~length + 1 & p <= blob~length
    klen = c2d(substr(blob, p, 4)); dlen = c2d(substr(blob, p + 4, 4)); p += 8
    if p + klen + dlen - 1 > blob~length then leave /* torn tail ignored */
    key = substr(blob, p, klen); p += klen
    recs[key] = substr(blob, p, dlen); p += dlen
  end
  return recs

::method _saveFile private
  expose files
  use strict arg name
  recs = files[name]['records']
  keys = recs~allIndexes~sort
  blob = ''
  do k over keys
    blob ||= d2c(k~length, 4) || d2c(recs[k]~length, 4) || k || recs[k]
  end
  self~_writeAtomic(self~_filePath(name), blob)

::method _writeAtomic private
  use strict arg path, blob
  tmp = path'.tmp'
  st = .stream~new(tmp)
  st~open('WRITE REPLACE')
  if blob <> '' then st~charout(blob)
  st~close
  address system 'mv -f' tmp path

::method _loadDefs private
  expose storeRoot loading
  path = storeRoot'/defs.txt'
  if \self~_exists(path) then return
  loading = 1
  st = .stream~new(path)
  st~open('READ')
  do while st~lines > 0
    line = st~linein~strip
    if line <> '' & left(line, 1) <> '*' then self~define(.nil, line)
  end
  st~close
  loading = 0

::method _persistDef private
  expose storeRoot loading
  use strict arg line
  if loading = 1 then return
  st = .stream~new(storeRoot'/defs.txt')
  st~open('WRITE APPEND')
  st~lineout(line)
  st~close

/* ---------- unit of work ---------- */

::method _merged private
  /* Committed records overlaid with the session's own writes. */
  expose files
  use strict arg s, name
  recs = .directory~new
  do k over files[name]['records']~allIndexes
    recs[k] = files[name]['records'][k]
  end
  if s['uow']~hasIndex(name) then do
    overlay = s['uow'][name]
    do k over overlay~allIndexes
      if overlay[k][1] = 1 then do
        if recs~hasIndex(k) then recs~remove(k)
      end
      else recs[k] = overlay[k][2]
    end
  end
  return recs

::method _uowPut private
  use strict arg s, name, key, deleted, data
  if \s['uow']~hasIndex(name) then s['uow'][name] = .directory~new
  s['uow'][name][key] = .array~of(deleted, data)

::method syncpoint public
  expose files
  use strict arg sid
  s = self~_session(sid)
  do name over s['uow']~allIndexes
    if files~hasIndex(name) then do
      overlay = s['uow'][name]
      do k over overlay~allIndexes
        if overlay[k][1] = 1 then do
          if files[name]['records']~hasIndex(k) then files[name]['records']~remove(k)
        end
        else files[name]['records'][k] = overlay[k][2]
      end
      self~_saveFile(name)
    end
  end
  s['uow'] = .directory~new
  return self~_note(s, self~_out(0, 0, 'SYNCPOINT'))

::method rollback public
  use strict arg sid
  s = self~_session(sid)
  s['uow'] = .directory~new
  s['browse'] = .directory~new
  return self~_note(s, self~_out(0, 0, 'ROLLBACK'))

/* ---------- session / task control ---------- */


::method _runLabelHandler private
  expose progs
  use strict arg s, pgm, label, code
  htask = .CicsTask~new(self, s, pgm, 'ABEND='code, .directory~new)
  signal on syntax name handlerTrap
  progs[pgm]['object']~send(label, htask)
  signal off syntax
  return htask~dataOut
  handlerTrap:
  signal off syntax
  return 'HANDLER_FAULTED 'condition('O')~message

::method connect public
  expose regionName
  use strict arg sid, name
  s = self~_session(sid)
  name = name~translate~strip
  if name <> '' & name <> regionName then
    return self~_note(s, self~_out(16, 98, 'REFUSED UNKNOWN_REGION 'name' REGION='regionName))
  s['connected'] = 1
  return self~_note(s, self~_out(0, 0, 'REGION='regionName' APPLID='regionName' CICS=ALCHEMY/1'))

::method disconnect public
  use strict arg sid
  s = self~_session(sid)
  self~rollback(sid)          /* uncommitted work does not survive */
  s['connected'] = 0; s['pendingTrans'] = ''; s['pendingComm'] = ''
  return self~_note(s, self~_out(0, 0, 'DISCONNECTED'))

::method start public
  /* START TRANSID(name) FROM(commarea). Synchronous: the program runs
     now; pseudo-conversational continuation is via RETURN TRANSID. */
  expose trans progs nextTask
  use strict arg sid, name, commarea = '', options = 0
  s = self~_session(sid)
  name = name~translate~strip
  if options <> 0 then
    return self~_note(s, self~_out(16, 6, 'REFUSED START_OPTIONS_'options' SYNCHRONOUS_ONLY'))
  if \trans~hasIndex(name) then
    return self~_note(s, self~_out(28, 0, 'REFUSED TRANSIDERR 'name))
  if trans[name]['enabled'] = 0 then
    return self~_note(s, self~_out(16, 5, 'REFUSED TRANSACTION_DISABLED 'name))
  if commarea~length > self~MAX_COMMAREA then
    return self~_note(s, self~_out(22, 2, 'REFUSED COMMAREA_TOO_LONG 'commarea~length))
  nextTask += 1
  s['trnid'] = name; s['taskn'] = nextTask; s['calen'] = commarea~length
  s['pendingTrans'] = ''; s['pendingComm'] = ''
  out = self~_runProgram(s, trans[name]['program'], commarea, .directory~new)
  return self~_note(s, out)

::method _runProgram private
  /* Run a program object, following XCTL transfers. Task termination
     syncpoints; an abend rolls back and invokes HANDLE ABEND. */
  use strict arg s, pgm, commarea, fields, commit = 1
  pgm = pgm~translate~strip
  do forever
    out = self~_runOnce(s, pgm, commarea, fields, commit)
    if \out~hasIndex('xctl') then return out
    pgm = out['xctl']; commarea = out['xctlComm']
  end

::method _runOnce private
  expose progs
  use strict arg s, pgm, commarea, fields, commit
  if \progs~hasIndex(pgm) then
    return self~_out(27, 0, 'REFUSED PGMIDERR 'pgm)
  if progs[pgm]['object'] == .nil then
    return self~_out(27, 2, 'REFUSED PROGRAM_DEFINED_BUT_NOT_LOADED 'pgm)
  if progs[pgm]['enabled'] = 0 then
    return self~_out(27, 3, 'REFUSED PROGRAM_DISABLED 'pgm)
  s['calen'] = commarea~length
  task = .CicsTask~new(self, s, pgm, commarea, fields)
  signal on syntax name progTrap
  ret = progs[pgm]['object']~run(task)
  signal off syntax
  if ret~isA(.directory) then do
    if ret~hasIndex('data') then task~dataOut = ret['data']
    if ret~hasIndex('resp') then do
      r2 = 0
      if ret~hasIndex('resp2') then r2 = ret['resp2']
      task~setResp(ret['resp'], r2)
    end
    if ret~hasIndex('nextTrans') then do
      nc = ''
      if ret~hasIndex('nextComm') then nc = ret['nextComm']
      task~returnTransid(ret['nextTrans'], nc)
    end
  end
  /* normal termination: only the outermost program syncpoints and
     arms RETURN TRANSID; a LINKed program does neither */
  if commit = 1 then do
    if task~nextTrans <> '' then do
      s['pendingTrans'] = task~nextTrans
      s['pendingComm'] = task~nextComm
    end
    self~syncpoint(s['id'])
  end
  out = self~_out(task~resp, task~resp2, task~dataOut)
  if commit = 1 & task~nextTrans <> '' then
    out['data'] ||= '0A'x'NEXTTRANS='task~nextTrans
  return out
  progTrap:
  cond = condition('O')
  signal off syntax
  if cond~code = '88.902' then do          /* XCTL */
    out = self~_out(0, 0, '')
    out['xctl'] = task~xctlProgram
    out['xctlComm'] = task~xctlComm
    return out
  end
  if cond~code = '88.901' then              /* ABEND */
    return self~_abend(s, task~abendCode, '', pgm)
  /* any other fault is an ASRA-style abend, named, not hidden */
  return self~_abend(s, 'ASRA', cond~code' 'cond~message, pgm)

::method _abend private
  expose progs
  use strict arg s, code, detail = '', pgm = ''
  if code = '' then code = 'ASRA'
  self~rollback(s['id'])
  s['pendingTrans'] = ''; s['pendingComm'] = ''
  data = 'ABEND='code
  if detail <> '' then data ||= '0A'x'DETAIL='detail
  handler = s['abendHandler']
  if handler <> .nil & s['inAbendHandler'] = 0 then do
    s['inAbendHandler'] = 1
    if handler[1] = 'PROGRAM' & progs~hasIndex(handler[2]) then do
      hout = self~_runProgram(s, handler[2], 'ABEND='code, .directory~new)
      data ||= '0A'x'HANDLER='handler[2]'0A'x || hout['data']
    end
    else if handler[1] = 'LABEL' & pgm <> '' & progs~hasIndex(pgm) & -
            progs[pgm]['object'] <> .nil & -
            progs[pgm]['object']~hasMethod(handler[2]) then
      data ||= '0A'x'HANDLER_LABEL='handler[2]'0A'x || -
              self~_runLabelHandler(s, pgm, handler[2], code)
    else data ||= '0A'x'HANDLER='handler[2]' NOT_RUN'
    s['inAbendHandler'] = 0
    s['abendHandler'] = .nil
  end
  return self~_out(16, 7, data)

::method link public
  /* EXEC CICS LINK PROGRAM(name) COMMAREA(data): run, return commarea. */
  use strict arg sid, pgm, commarea = ''
  s = self~_session(sid)
  if commarea~length > self~MAX_COMMAREA then
    return self~_note(s, self~_out(22, 2, 'REFUSED COMMAREA_TOO_LONG 'commarea~length))
  out = self~_runProgram(s, pgm, commarea, .directory~new)
  return self~_note(s, out)

::method linkFromTask public
  /* LINK from inside a host program: no syncpoint on return, the
     caller's unit of work continues. */
  use strict arg sid, pgm, commarea = ''
  s = self~_session(sid)
  if commarea~length > self~MAX_COMMAREA then
    return self~_note(s, self~_out(22, 2, 'REFUSED COMMAREA_TOO_LONG 'commarea~length))
  out = self~_runProgram(s, pgm, commarea, .directory~new, 0)
  return self~_note(s, out)

::method xctl public
  /* Wire-level XCTL: transfer to a program and end the task with it.
     (Inside a host program, task~xctl truly replaces the caller.) */
  use strict arg sid, pgm, commarea = ''
  return self~link(sid, pgm, commarea)

::method returnTransid public
  /* EXEC CICS RETURN TRANSID(name) COMMAREA(data): end task (syncpoint,
     or rollback if options bit0), arm pseudo-conversational next. */
  expose trans
  use strict arg sid, name = '', commarea = '', options = 0
  s = self~_session(sid)
  name = name~translate~strip
  if name <> '' & \trans~hasIndex(name) then
    return self~_note(s, self~_out(28, 0, 'REFUSED TRANSIDERR 'name))
  if commarea~length > self~MAX_COMMAREA then
    return self~_note(s, self~_out(22, 2, 'REFUSED COMMAREA_TOO_LONG 'commarea~length))
  if options // 2 = 1 then self~rollback(sid)
  else self~syncpoint(sid)
  s['pendingTrans'] = name; s['pendingComm'] = commarea
  s['trnid'] = ''; s['calen'] = commarea~length
  data = 'RETURNED'
  if name <> '' then data ||= ' NEXTTRANS='name
  return self~_note(s, self~_out(0, 0, data))

::method handleAbend public
  /* HANDLE ABEND PROGRAM(name) | LABEL(name) | RESET (wire via ADMIN,
     host programs via the task object). */
  use strict arg sid, kind, name = ''
  s = self~_session(sid)
  kind = kind~translate~strip; name = name~translate~strip
  if kind = 'RESET' | kind = 'CANCEL' then s['abendHandler'] = .nil
  else if kind = 'PROGRAM' | kind = 'LABEL' then
    s['abendHandler'] = .array~of(kind, name)
  else return self~_note(s, self~_out(16, 8, 'REFUSED HANDLE_ABEND_'kind))
  return self~_note(s, self~_out(0, 0, 'HANDLE_ABEND='kind' 'name))

::method abendNow public
  use strict arg sid, code = 'ASRA'
  s = self~_session(sid)
  return self~_note(s, self~_abend(s, code~translate~strip))

/* ---------- file control (VSAM-shaped KSDS) ---------- */

::method _fileGate private
  /* .nil if usable, else the refusal directory. */
  expose files
  use strict arg name, forUpdate
  if \files~hasIndex(name) then
    return self~_out(19, 1, 'REFUSED FILE_NOT_DEFINED 'name)
  f = files[name]
  if f['open'] = 0 then return self~_out(19, 2, 'REFUSED FILE_CLOSED 'name)
  if f['enabled'] = 0 then return self~_out(19, 3, 'REFUSED FILE_DISABLED 'name)
  if forUpdate & f['readonly'] = 1 then
    return self~_out(16, 4, 'REFUSED FILE_READONLY 'name)
  return .nil

::method fileRead public
  expose files
  use strict arg sid, name, key
  s = self~_session(sid); name = name~translate~strip
  gate = self~_fileGate(name, 0)
  if gate <> .nil then return self~_note(s, gate)
  if key = '' | key~length > files[name]['keylen'] then
    return self~_note(s, self~_out(22, 3, 'REFUSED KEY_LENGTH 'key~length' KEYLEN='files[name]['keylen']))
  recs = self~_merged(s, name)
  if \recs~hasIndex(key) then
    return self~_note(s, self~_out(13, 0, ''))
  return self~_note(s, self~_out(0, 0, recs[key]))

::method fileWrite public
  expose files
  use strict arg sid, name, key, data
  s = self~_session(sid); name = name~translate~strip
  gate = self~_fileGate(name, 1)
  if gate <> .nil then return self~_note(s, gate)
  bad = self~_checkKeyData(name, key, data)
  if bad <> .nil then return self~_note(s, bad)
  recs = self~_merged(s, name)
  if recs~hasIndex(key) then
    return self~_note(s, self~_out(14, 0, 'REFUSED DUPREC 'name))
  self~_uowPut(s, name, key, 0, data)
  return self~_note(s, self~_out(0, 0, data))

::method fileRewrite public
  use strict arg sid, name, key, data
  s = self~_session(sid); name = name~translate~strip
  gate = self~_fileGate(name, 1)
  if gate <> .nil then return self~_note(s, gate)
  bad = self~_checkKeyData(name, key, data)
  if bad <> .nil then return self~_note(s, bad)
  recs = self~_merged(s, name)
  if \recs~hasIndex(key) then
    return self~_note(s, self~_out(13, 0, ''))
  self~_uowPut(s, name, key, 0, data)
  return self~_note(s, self~_out(0, 0, data))

::method fileDelete public
  use strict arg sid, name, key
  s = self~_session(sid); name = name~translate~strip
  gate = self~_fileGate(name, 1)
  if gate <> .nil then return self~_note(s, gate)
  recs = self~_merged(s, name)
  if \recs~hasIndex(key) then
    return self~_note(s, self~_out(13, 0, ''))
  self~_uowPut(s, name, key, 1, '')
  return self~_note(s, self~_out(0, 0, ''))

::method _checkKeyData private
  expose files
  use strict arg name, key, data
  if key = '' | key~length > files[name]['keylen'] then
    return self~_out(22, 3, 'REFUSED KEY_LENGTH 'key~length' KEYLEN='files[name]['keylen'])
  if data = '' then return self~_out(22, 4, 'REFUSED EMPTY_RECORD')
  if data~length > files[name]['reclen'] then
    return self~_out(22, 1, 'REFUSED RECORD_TOO_LONG 'data~length' RECLEN='files[name]['reclen'])
  return .nil

::method startBrowse public
  use strict arg sid, name, key = ''
  s = self~_session(sid); name = name~translate~strip
  gate = self~_fileGate(name, 0)
  if gate <> .nil then return self~_note(s, gate)
  /* cursor holds the last key returned; seed it just below start key
     by storing start key with a marker via browseFrom */
  s['browse'][name] = ''
  s['browseFrom:'name] = key
  return self~_note(s, self~_out(0, 0, 'BROWSE='name))

::method readNext public
  use strict arg sid, name
  s = self~_session(sid); name = name~translate~strip
  gate = self~_fileGate(name, 0)
  if gate <> .nil then return self~_note(s, gate)
  if \s['browse']~hasIndex(name) then
    return self~_note(s, self~_out(16, 9, 'REFUSED BROWSE_NOT_STARTED 'name))
  recs = self~_merged(s, name)
  keys = recs~allIndexes~sort
  last = s['browse'][name]
  from = ''
  if s~hasIndex('browseFrom:'name) then from = s['browseFrom:'name]
  do k over keys
    if last = '' & from <> '' & k << from then iterate
    if last <> '' & k <<= last then iterate
    s['browse'][name] = k
    out = self~_out(0, 0, recs[k])
    out['key'] = k
    return self~_note(s, out)
  end
  return self~_note(s, self~_out(20, 0, ''))

::method endBrowse public
  use strict arg sid, name
  s = self~_session(sid); name = name~translate~strip
  if s['browse']~hasIndex(name) then s['browse']~remove(name)
  if s~hasIndex('browseFrom:'name) then s~remove('browseFrom:'name)
  return self~_note(s, self~_out(0, 0, 'ENDBR='name))

/* ---------- TS queues (main volatile, auxiliary durable) ---------- */

::method _tsQueue private
  expose tsq storeRoot
  use strict arg name, create
  if tsq~hasIndex(name) then return tsq[name]
  if \create then return .nil
  q = .directory~new
  q['storage'] = 'MAIN'; q['items'] = .array~new
  auxPath = storeRoot'/tsq/'name'.dat'
  if self~_exists(auxPath) then do
    q['storage'] = 'AUXILIARY'
    q['items'] = self~_loadItems(auxPath)
  end
  tsq[name] = q
  return q

::method _loadItems private
  use strict arg path
  items = .array~new
  st = .stream~new(path)
  st~open('READ')
  blob = st~charin(, st~chars)
  st~close
  p = 1
  do while p <= blob~length
    if p + 3 > blob~length then leave
    dlen = c2d(substr(blob, p, 4)); p += 4
    if p + dlen - 1 > blob~length then leave
    items~append(substr(blob, p, dlen)); p += dlen
  end
  return items

::method _saveTs private
  expose storeRoot
  use strict arg name, q
  if q['storage'] <> 'AUXILIARY' then return
  blob = ''
  do item over q['items']
    blob ||= d2c(item~length, 4) || item
  end
  self~_writeAtomic(storeRoot'/tsq/'name'.dat', blob)

::method writeqts public
  /* OPTIONS item: 0 = append, n>0 = rewrite item n (n = numitems+1
     appends, beyond that ITEMERR). Returns ITEM and NUMITEMS. */
  use strict arg sid, name, data, item = 0
  s = self~_session(sid); name = name~translate~strip
  if \self~_validName(name, 16) then
    return self~_note(s, self~_out(44, 1, 'REFUSED BAD_QUEUE_NAME 'name))
  if data~length > self~MAX_ITEM then
    return self~_note(s, self~_out(22, 5, 'REFUSED ITEM_TOO_LONG 'data~length))
  q = self~_tsQueue(name, 1)
  n = q['items']~items
  if item = 0 | item = n + 1 then do
    q['items']~append(data); item = n + 1
  end
  else if item >= 1 & item <= n then q['items'][item] = data
  else return self~_note(s, self~_out(47, 0, 'REFUSED ITEMERR 'name' ITEM='item' NUMITEMS='n))
  self~_saveTs(name, q)
  out = self~_out(0, 0, data)
  out['item'] = item; out['numitems'] = q['items']~items
  return self~_note(s, out)

::method readqts public
  /* OPTIONS item: n>0 reads item n; 0 reads the next item in sequence
     for this session (wrapping is ITEMERR at the end, not silent). */
  use strict arg sid, name, item = 0
  s = self~_session(sid); name = name~translate~strip
  q = self~_tsQueue(name, 0)
  if q == .nil then
    return self~_note(s, self~_out(44, 0, 'REFUSED QIDERR 'name))
  n = q['items']~items
  sequential = (item = 0)
  if sequential then do
    item = 1
    if s['tsCursor']~hasIndex(name) then item = s['tsCursor'][name] + 1
  end
  if item < 1 | item > n then
    return self~_note(s, self~_out(47, 0, 'REFUSED ITEMERR 'name' ITEM='item' NUMITEMS='n))
  if sequential then s['tsCursor'][name] = item
  out = self~_out(0, 0, q['items'][item])
  out['item'] = item; out['numitems'] = n
  return self~_note(s, out)

::method deleteqts public
  expose tsq storeRoot
  use strict arg sid, name
  s = self~_session(sid); name = name~translate~strip
  q = self~_tsQueue(name, 0)
  if q == .nil then
    return self~_note(s, self~_out(44, 0, 'REFUSED QIDERR 'name))
  tsq~remove(name)
  if s['tsCursor']~hasIndex(name) then s['tsCursor']~remove(name)
  auxPath = storeRoot'/tsq/'name'.dat'
  if self~_exists(auxPath) then call SysFileDelete auxPath
  return self~_note(s, self~_out(0, 0, 'DELETED='name))

/* ---------- TD queues (intrapartition, must be defined) ---------- */

::method writeqtd public
  expose tdq
  use strict arg sid, name, data
  s = self~_session(sid); name = name~translate~strip
  if \tdq~hasIndex(name) then
    return self~_note(s, self~_out(44, 0, 'REFUSED QIDERR 'name))
  if data~length > self~MAX_ITEM then
    return self~_note(s, self~_out(22, 5, 'REFUSED ITEM_TOO_LONG 'data~length))
  tdq[name]['items']~append(data)
  out = self~_out(0, 0, data)
  out['numitems'] = tdq[name]['items']~items
  return self~_note(s, out)

::method readqtd public
  /* Destructive FIFO read. Empty queue: QZERO 23. */
  expose tdq
  use strict arg sid, name
  s = self~_session(sid); name = name~translate~strip
  if \tdq~hasIndex(name) then
    return self~_note(s, self~_out(44, 0, 'REFUSED QIDERR 'name))
  items = tdq[name]['items']
  if items~items = 0 then
    return self~_note(s, self~_out(23, 0, 'REFUSED QZERO 'name))
  data = items[1]
  items~delete(1)
  out = self~_out(0, 0, data)
  out['numitems'] = items~items
  return self~_note(s, out)

/* ---------- BMS maps and the 24x80 screen ---------- */

::method _parseFields private
  /* 'K=V' lines -> directory. Values keep case; keys uppercased. */
  use strict arg text
  d = .directory~new
  rest = text
  do while rest <> ''
    parse var rest line '0A'x rest
    line = line~strip('T', '0D'x)
    if line~pos('=') > 0 then do
      parse var line k '=' v
      d[k~translate~strip] = v
    end
  end
  return d

::method _fieldsText private
  use strict arg d
  text = ''
  do k over d~allIndexes~sort
    text ||= k'='d[k]'0A'x
  end
  return text

::method sendMap public
  /* SEND MAP(name) FROM(fields): fields as k=v lines or a directory.
     Builds the 24x80 screen (1920 bytes, no newlines), stores it as
     the session screen. Unknown map: MAPFAIL resp2=1. */
  expose maps
  use strict arg sid, name, fields = ''
  s = self~_session(sid); name = name~translate~strip
  if \maps~hasIndex(name) then
    return self~_note(s, self~_out(36, 1, 'REFUSED MAP_NOT_DEFINED 'name))
  if fields~isA(.directory) then vals = fields
  else vals = self~_parseFields(fields)
  lines = .array~new
  do r = 1 to 24
    lines[r] = copies(' ', 80)
  end
  do f over maps[name]['fields']
    value = f['initial']
    if f['name'] <> '' & vals~hasIndex(f['name']) then value = vals[f['name']]
    if value <> '' then do
      text = left(value, f['len'])
      row = f['row']; col = f['col']
      if row >= 1 & row <= 24 & col >= 1 & col <= 80 then
        lines[row] = overlay(text, lines[row], col)
    end
  end
  scr = ''
  do r = 1 to 24
    scr ||= lines[r]
  end
  s['screen'] = scr; s['lastMap'] = name
  out = self~_out(0, 0, self~_fieldsText(vals))
  out['screen'] = scr
  return self~_note(s, out)

::method receiveMap public
  /* RECEIVE MAP: DATA is k=v field lines, or a full 1920-byte screen
     to extract fields from by position. OPTIONS is the AID:
     0=ENTER, 1-12=PF1-PF12, 13=CLEAR. If a RETURN TRANSID is armed,
     that transaction runs with these fields (pseudo-conversational);
     otherwise the parsed fields come back as DATA k=v lines.
     All input blank: MAPFAIL. */
  expose maps trans nextTask
  use strict arg sid, data = '', options = 0, mapName = ''
  s = self~_session(sid)
  select
    when options = 0 then s['aid'] = 'ENTER'
    when options >= 1 & options <= 12 then s['aid'] = 'PF'options
    when options = 13 then s['aid'] = 'CLEAR'
    otherwise s['aid'] = 'AID'options
  end
  name = mapName~translate~strip
  if name = '' then name = s['lastMap']
  if data~length = 1920 & data~pos('=') = 0 then do
    if name = '' | \maps~hasIndex(name) then
      return self~_note(s, self~_out(36, 1, 'REFUSED MAP_NOT_DEFINED 'name))
    vals = .directory~new
    do f over maps[name]['fields']
      if f['name'] <> '' then do
        at = (f['row'] - 1) * 80 + f['col']
        vals[f['name']] = substr(data, at, f['len'])~strip
      end
    end
    s['screen'] = data
  end
  else vals = self~_parseFields(data)
  anyInput = 0
  do k over vals~allIndexes
    if vals[k]~strip <> '' then anyInput = 1
  end
  if s['pendingTrans'] <> '' then do
    trn = s['pendingTrans']; comm = s['pendingComm']
    s['pendingTrans'] = ''; s['pendingComm'] = ''
    if \trans~hasIndex(trn) then
      return self~_note(s, self~_out(28, 0, 'REFUSED TRANSIDERR 'trn))
    nextTask += 1
    s['trnid'] = trn; s['taskn'] = nextTask; s['calen'] = comm~length
    out = self~_runProgram(s, trans[trn]['program'], comm, vals)
    return self~_note(s, out)
  end
  if \anyInput then
    return self~_note(s, self~_out(36, 0, 'REFUSED MAPFAIL_NO_INPUT'))
  return self~_note(s, self~_out(0, 0, self~_fieldsText(vals)))

/* ---------- CEMT / CEDA / ADMIN ---------- */

::method _paren private
  /* Value inside KEYWORD(...) in uppercased text, '' if absent. */
  use strict arg text, keyword
  at = text~pos(keyword'(')
  if at = 0 then return ''
  rest = substr(text, at + keyword~length + 1)
  parse var rest value ')'
  return value~strip

::method admin public
  /* ADMIN text: CEMT/CEDA subsets plus HANDLE ABEND and ABEND.
     Bare INQUIRE/SET are treated as CEMT, bare DEFINE/DELETE as CEDA. */
  use strict arg sid, text
  s = self~_session(sid)
  text = text~strip
  upper = text~translate
  select
    when upper~left(5) = 'CEMT ' then
      return self~_note(s, self~_cemt(s, substr(text, 6)~strip))
    when upper~left(5) = 'CEDA ' then
      return self~_note(s, self~define(sid, substr(text, 6)~strip))
    when upper~left(7) = 'DEFINE ' | upper~left(7) = 'DELETE ' then
      return self~_note(s, self~define(sid, text))
    when upper~left(8) = 'INQUIRE ' | upper~left(4) = 'SET ' | upper~left(8) = 'PERFORM ' then
      return self~_note(s, self~_cemt(s, text))
    when upper~left(12) = 'HANDLE ABEND' then do
      pgm = self~_paren(upper, 'PROGRAM')
      lbl = self~_paren(upper, 'LABEL')
      if pgm <> '' then return self~handleAbend(sid, 'PROGRAM', pgm)
      if lbl <> '' then return self~handleAbend(sid, 'LABEL', lbl)
      if upper~pos('RESET') > 0 | upper~pos('CANCEL') > 0 then
        return self~handleAbend(sid, 'RESET')
      return self~_note(s, self~_out(16, 8, 'REFUSED HANDLE_ABEND_SYNTAX'))
    end
    when upper~left(6) = 'ABEND ' then
      return self~abendNow(sid, word(upper, 2))
    otherwise
      return self~_note(s, self~_out(16, 10, 'REFUSED UNKNOWN_COMMAND 'word(upper, 1)))
  end

::method _cemt private
  expose files trans progs regionName
  use strict arg s, text
  upper = text~translate
  verb = word(upper, 1); kind = word(upper, 2)
  parse var kind kind '(' .
  if verb = 'PERFORM' then
    return self~_out(16, 10, 'REFUSED PERFORM_'kind' NOT_SUPPORTED')
  if verb = 'INQUIRE' & kind = 'SYSTEM' then
    return self~_out(0, 0, 'REGION='regionName' FILES='files~items || -
      ' TRANSACTIONS='trans~items' PROGRAMS='progs~items)
  if verb = 'INQUIRE' & kind = 'TASK' then
    return self~_out(0, 0, 'TASKN='s['taskn']' TRNID='s['trnid'] || -
      ' NEXTTRANS='s['pendingTrans'])
  name = self~_paren(upper, kind)
  if verb = 'INQUIRE' then do
    select
      when kind = 'FILE' then do
        if name = '' | name = 'ALL' then do
          text = ''
          do n over files~allIndexes~sort
            text ||= self~_fileLine(n)'0A'x
          end
          return self~_out(0, 0, text)
        end
        if \files~hasIndex(name) then return self~_out(19, 1, 'REFUSED FILE_NOT_DEFINED 'name)
        return self~_out(0, 0, self~_fileLine(name))
      end
      when kind = 'TRANSACTION' then do
        if \trans~hasIndex(name) then return self~_out(28, 0, 'REFUSED TRANSIDERR 'name)
        return self~_out(0, 0, 'TRANSACTION='name' PROGRAM='trans[name]['program'] || -
          ' STATUS='self~_enabledWord(trans[name]['enabled']))
      end
      when kind = 'PROGRAM' then do
        if \progs~hasIndex(name) then return self~_out(27, 0, 'REFUSED PGMIDERR 'name)
        loaded = 'LOADED'
        if progs[name]['object'] == .nil then loaded = 'NOT_LOADED'
        return self~_out(0, 0, 'PROGRAM='name' STATUS='self~_enabledWord(progs[name]['enabled'])' 'loaded)
      end
      otherwise return self~_out(16, 10, 'REFUSED INQUIRE_'kind' NOT_SUPPORTED')
    end
  end
  if verb = 'SET' then do
    select
      when kind = 'FILE' then do
        if \files~hasIndex(name) then return self~_out(19, 1, 'REFUSED FILE_NOT_DEFINED 'name)
        if upper~pos(' CLOSED') > 0 then files[name]['open'] = 0
        if upper~pos(' OPEN') > 0 then files[name]['open'] = 1
        if upper~pos('DISABLED') > 0 then files[name]['enabled'] = 0
        else if upper~pos('ENABLED') > 0 then files[name]['enabled'] = 1
        return self~_out(0, 0, self~_fileLine(name))
      end
      when kind = 'TRANSACTION' then do
        if \trans~hasIndex(name) then return self~_out(28, 0, 'REFUSED TRANSIDERR 'name)
        if upper~pos('DISABLED') > 0 then trans[name]['enabled'] = 0
        else if upper~pos('ENABLED') > 0 then trans[name]['enabled'] = 1
        else return self~_out(16, 10, 'REFUSED SET_TRANSACTION_NEEDS_ENABLED_OR_DISABLED')
        return self~_out(0, 0, 'TRANSACTION='name' STATUS='self~_enabledWord(trans[name]['enabled']))
      end
      when kind = 'PROGRAM' then do
        if \progs~hasIndex(name) then return self~_out(27, 0, 'REFUSED PGMIDERR 'name)
        if upper~pos('DISABLED') > 0 then progs[name]['enabled'] = 0
        else if upper~pos('ENABLED') > 0 then progs[name]['enabled'] = 1
        else return self~_out(16, 10, 'REFUSED SET_PROGRAM_NEEDS_ENABLED_OR_DISABLED')
        return self~_out(0, 0, 'PROGRAM='name' STATUS='self~_enabledWord(progs[name]['enabled']))
      end
      otherwise return self~_out(16, 10, 'REFUSED SET_'kind' NOT_SUPPORTED')
    end
  end
  return self~_out(16, 10, 'REFUSED UNKNOWN_COMMAND 'verb)

::method _enabledWord private
  use strict arg flag
  if flag = 1 then return 'ENABLED'
  return 'DISABLED'

::method _fileLine private
  expose files
  use strict arg name
  f = files[name]
  openWord = 'OPEN'; if f['open'] = 0 then openWord = 'CLOSED'
  roWord = 'UPDATE'; if f['readonly'] = 1 then roWord = 'READONLY'
  return 'FILE='name' KEYLEN='f['keylen']' RECLEN='f['reclen']' RECORDS=' || -
    f['records']~items' 'openWord' 'self~_enabledWord(f['enabled'])' 'roWord

::method define public
  /* CEDA subset. Text examples:
       DEFINE FILE(CUST2) KEYLEN(4) RECLEN(100) [READONLY]
       DEFINE TRANSACTION(AB12) PROGRAM(AB12PGM)
       DEFINE PROGRAM(AB12PGM)
       DEFINE MAP(M1) FIELD(NAME,3,2,20,UNPROT) FIELD(T,1,2,10,PROT,Title)
       DEFINE TSQUEUE(Q1) STORAGE(AUXILIARY|MAIN)
       DEFINE TDQUEUE(Q2)
       DELETE FILE(CUST2)   (definition only; data file retained)
     Definitions persist in storeRoot/defs.txt and replay at startup.
     A DEFINE PROGRAM with no registered ooRexx object is a placeholder:
     LINK/START to it is PGMIDERR resp2=2 until registerProgram. */
  expose files trans progs maps tsq tdq
  use strict arg sid, text
  if sid == .nil then sid = 0
  s = self~_session(sid)
  text = text~strip
  upper = text~translate
  /* Guest bare form: FILE CUSTFILE KEYLEN(4) REPLACE */
  if word(upper,1) <> 'DEFINE' & word(upper,1) <> 'DELETE' then do
    if word(upper,2) <> '' & pos('(', word(upper,2)) = 0 then
      text = 'DEFINE' word(upper,1)'('word(upper,2)')' subword(text,3)
    upper = text~translate
  end
  verb = word(upper, 1); kind = word(upper, 2)
  parse var kind kind '(' .
  name = self~_paren(upper, kind)
  if verb <> 'DEFINE' & verb <> 'DELETE' then
    return self~_note(s, self~_out(16, 11, 'REFUSED BAD_DEFINE 'verb))
  if name = '' | \self~_validName(name, 16) then
    return self~_note(s, self~_out(16, 11, 'REFUSED BAD_DEFINE_NAME 'name))
  if verb = 'DELETE' then do
    select
      when kind = 'FILE' & files~hasIndex(name) then files~remove(name)
      when kind = 'TRANSACTION' & trans~hasIndex(name) then trans~remove(name)
      when kind = 'PROGRAM' & progs~hasIndex(name) then progs~remove(name)
      when kind = 'MAP' & maps~hasIndex(name) then maps~remove(name)
      when kind = 'TSQUEUE' then self~deleteqts(sid, name)
      when kind = 'TDQUEUE' & tdq~hasIndex(name) then tdq~remove(name)
      otherwise return self~_note(s, self~_out(16, 11, 'REFUSED DELETE_'kind' 'name' NOT_DEFINED'))
    end
    self~_persistDef(text)
    return self~_note(s, self~_out(0, 0, 'DELETED 'kind'('name')'))
  end
  select
    when kind = 'FILE' then do
      keylen = self~_paren(upper, 'KEYLEN')
      reclen = self~_paren(upper, 'RECLEN')
      if keylen = '' then keylen = 8
      if reclen = '' then reclen = 256
      if \datatype(keylen, 'W') | \datatype(reclen, 'W') | keylen < 1 | reclen < keylen then
        return self~_note(s, self~_out(16, 11, 'REFUSED BAD_DEFINE_FILE 'name))
      readonly = 0
      if upper~pos('READONLY') > 0 then readonly = 1
      self~_defineFile(name, keylen, reclen, readonly, 1)
    end
    when kind = 'TRANSACTION' then do
      pgm = self~_paren(upper, 'PROGRAM')
      if pgm = '' then pgm = name
      trans[name] = self~_transDef(pgm)
    end
    when kind = 'PROGRAM' then do
      if \progs~hasIndex(name) then progs[name] = self~_progDef(.nil)
    end
    when kind = 'MAP' then do
      fields = .array~new
      rest = text
      do forever
        at = rest~translate~pos('FIELD(')
        if at = 0 then leave
        rest = substr(rest, at + 6)
        parse var rest spec ')' rest
        parse var spec fname ',' row ',' col ',' len ',' attr ',' initial
        if \datatype(row~strip, 'W') | \datatype(col~strip, 'W') | \datatype(len~strip, 'W') then
          return self~_note(s, self~_out(16, 11, 'REFUSED BAD_DEFINE_MAP_FIELD 'spec))
        fields~append(self~_field(fname~translate~strip, row~strip, col~strip, -
          len~strip, attr~translate~strip, initial~strip))
      end
      if fields~items = 0 then
        return self~_note(s, self~_out(16, 11, 'REFUSED DEFINE_MAP_NO_FIELDS 'name))
      m = .directory~new; m['name'] = name; m['fields'] = fields
      maps[name] = m
    end
    when kind = 'TSQUEUE' then do
      storage = self~_paren(upper, 'STORAGE')
      if storage = '' then storage = 'MAIN'
      if storage <> 'MAIN' & storage <> 'AUXILIARY' then
        return self~_note(s, self~_out(16, 11, 'REFUSED BAD_STORAGE 'storage))
      q = self~_tsQueue(name, 1)
      q['storage'] = storage
      self~_saveTs(name, q)
    end
    when kind = 'TDQUEUE' then do
      if \tdq~hasIndex(name) then tdq[name] = self~_tdDef
    end
    otherwise
      return self~_note(s, self~_out(16, 11, 'REFUSED DEFINE_'kind' NOT_SUPPORTED'))
  end
  self~_persistDef(text)
  return self~_note(s, self~_out(0, 0, 'DEFINED'))

/* ---------- the task object: EXEC CICS for host programs ---------- */

::class CicsTask public
::method init public
  expose region s pgm commarea fields dataOut resp resp2 nextTrans nextComm -
         xctlProgram xctlComm abendCode
  use strict arg regionArg, sArg, pgmArg, commareaArg, fieldsArg
  region = regionArg; s = sArg; pgm = pgmArg
  commarea = commareaArg; fields = fieldsArg
  dataOut = ''; resp = 0; resp2 = 0
  nextTrans = ''; nextComm = ''; xctlProgram = ''; xctlComm = ''; abendCode = ''
::attribute commarea get
::attribute fields get
::attribute dataOut
::attribute resp
::attribute resp2
::attribute nextTrans get
::attribute nextComm get
::attribute xctlProgram get
::attribute xctlComm get
::attribute abendCode get
::attribute program get
  expose pgm
  return pgm

::method eibtrnid public
  expose s
  return s['trnid']
::method eibtaskn public
  expose s
  return s['taskn']
::method eibcalen public
  expose commarea
  return commarea~length
::method eibaid public
  expose s
  return s['aid']
::method eibresp public
  expose resp
  return resp
::method eibresp2 public
  expose resp2
  return resp2

::method _track private
  expose resp resp2
  use strict arg out
  resp = out['resp']; resp2 = out['resp2']
  return out

::method read public
  expose region s
  use strict arg file, key
  return self~_track(region~fileRead(s['id'], file, key))
::method write public
  expose region s
  use strict arg file, key, data
  return self~_track(region~fileWrite(s['id'], file, key, data))
::method rewrite public
  expose region s
  use strict arg file, key, data
  return self~_track(region~fileRewrite(s['id'], file, key, data))
::method delete public
  expose region s
  use strict arg file, key
  return self~_track(region~fileDelete(s['id'], file, key))
::method startbr public
  expose region s
  use strict arg file, key = ''
  return self~_track(region~startBrowse(s['id'], file, key))
::method readnext public
  expose region s
  use strict arg file
  return self~_track(region~readNext(s['id'], file))
::method endbr public
  expose region s
  use strict arg file
  return self~_track(region~endBrowse(s['id'], file))
::method writeqts public
  expose region s
  use strict arg queue, data, item = 0
  return self~_track(region~writeqts(s['id'], queue, data, item))
::method readqts public
  expose region s
  use strict arg queue, item = 0
  return self~_track(region~readqts(s['id'], queue, item))
::method deleteqts public
  expose region s
  use strict arg queue
  return self~_track(region~deleteqts(s['id'], queue))
::method writeqtd public
  expose region s
  use strict arg queue, data
  return self~_track(region~writeqtd(s['id'], queue, data))
::method readqtd public
  expose region s
  use strict arg queue
  return self~_track(region~readqtd(s['id'], queue))
::method sendMap public
  expose region s
  use strict arg map, fieldsArg = ''
  return self~_track(region~sendMap(s['id'], map, fieldsArg))
::method link public
  expose region s
  use strict arg pgmArg, comm = ''
  return self~_track(region~linkFromTask(s['id'], pgmArg, comm))
::method xctl public
  expose xctlProgram xctlComm
  use strict arg pgmArg, comm = ''
  xctlProgram = pgmArg~translate~strip; xctlComm = comm
  raise syntax 88.902 array('XCTL 'xctlProgram)
::method returnTransid public
  expose nextTrans nextComm
  use strict arg name, comm = ''
  nextTrans = name~translate~strip; nextComm = comm
::method syncpoint public
  expose region s
  return self~_track(region~syncpoint(s['id']))
::method rollback public
  expose region s
  return self~_track(region~rollback(s['id']))
::method handleAbendProgram public
  expose region s
  use strict arg name
  return self~_track(region~handleAbend(s['id'], 'PROGRAM', name))
::method handleAbendLabel public
  expose region s
  use strict arg name
  return self~_track(region~handleAbend(s['id'], 'LABEL', name))
::method handleAbendReset public
  expose region s
  return self~_track(region~handleAbend(s['id'], 'RESET'))
::method abend public
  expose abendCode
  use strict arg code = 'ASRA'
  abendCode = code~translate~strip
  raise syntax 88.901 array('ABEND 'abendCode)
::method admin public
  expose region s
  use strict arg text
  return self~_track(region~admin(s['id'], text))
::method setResp public
  expose resp resp2
  use strict arg respArg, resp2Arg = 0
  resp = respArg; resp2 = resp2Arg

/* ---------- built-in programs ---------- */

::class CicsInq1Program public
/* INQ1: customer inquiry/update over file CUST, map INQMAP.
   Record layout: CUSTNO 6 | NAME 20 | BALANCE 10 (right-justified).
   Pseudo-conversational: RETURN TRANSID INQ1 after every screen. */
::method run public
  use strict arg task
  fields = task~fields
  if task~eibaid = 'PF3' then do
    vals = .directory~new; vals['MSG'] = 'SESSION ENDED'
    task~sendMap('INQMAP', vals)
    task~dataOut = 'MSG=SESSION ENDED' || '0A'x
    task~setResp(0, 0)
    return ''
  end
  custno = ''; action = 'I'; nameIn = ''; balIn = ''
  if fields~hasIndex('CUSTNO') then custno = fields['CUSTNO']~strip
  if fields~hasIndex('ACTION') then do
    if fields['ACTION']~strip <> '' then action = fields['ACTION']~strip~translate
  end
  if fields~hasIndex('NAME') then nameIn = fields['NAME']~strip
  if fields~hasIndex('BALANCE') then balIn = fields['BALANCE']~strip
  vals = .directory~new
  vals['CUSTNO'] = custno; vals['ACTION'] = action
  vals['NAME'] = nameIn; vals['BALANCE'] = balIn
  if custno = '' then do
    vals['MSG'] = 'ENTER CUSTNO, ACTION I=INQUIRE U=UPDATE'
    task~sendMap('INQMAP', vals)
    task~dataOut = 'MSG='vals['MSG'] || '0A'x
    if task~commarea = '' then task~setResp(0, 0)
    else task~setResp(36, 0)   /* came back with no input: MAPFAIL */
    task~returnTransid('INQ1', 'INQ1')
    return ''
  end
  if custno~length <> 6 | \datatype(custno, 'W') then do
    vals['MSG'] = 'CUSTNO MUST BE 6 DIGITS'
    task~sendMap('INQMAP', vals)
    task~dataOut = 'MSG='vals['MSG'] || '0A'x
    task~setResp(16, 12)
    task~returnTransid('INQ1', 'INQ1')
    return ''
  end
  if action = 'U' then do
    if nameIn = '' then do
      vals['MSG'] = 'NAME REQUIRED FOR UPDATE'
      task~sendMap('INQMAP', vals)
      task~dataOut = 'MSG='vals['MSG'] || '0A'x
      task~setResp(16, 13)
      task~returnTransid('INQ1', 'INQ1')
      return ''
    end
    record = custno || nameIn~left(20) || balIn~right(10)
    got = task~read('CUST', custno)
    if got['resp'] = 0 then do
      done = task~rewrite('CUST', custno, record)
      vals['MSG'] = 'CUSTOMER 'custno' UPDATED'
    end
    else do
      done = task~write('CUST', custno, record)
      vals['MSG'] = 'CUSTOMER 'custno' CREATED'
    end
    task~sendMap('INQMAP', vals)
    task~dataOut = 'CUSTNO='custno'0A'x'NAME='nameIn'0A'x'BALANCE='balIn || -
      '0A'x'MSG='vals['MSG']'0A'x
    task~setResp(done['resp'], done['resp2'])
    task~returnTransid('INQ1', 'INQ1')
    return ''
  end
  if action <> 'I' then do
    vals['MSG'] = 'ACTION MUST BE I OR U'
    task~sendMap('INQMAP', vals)
    task~dataOut = 'MSG='vals['MSG'] || '0A'x
    task~setResp(16, 14)
    task~returnTransid('INQ1', 'INQ1')
    return ''
  end
  got = task~read('CUST', custno)
  if got['resp'] <> 0 then do
    vals['MSG'] = 'CUSTOMER 'custno' NOT FOUND'
    vals['NAME'] = ''; vals['BALANCE'] = ''
    task~sendMap('INQMAP', vals)
    task~dataOut = 'CUSTNO='custno'0A'x'MSG='vals['MSG']'0A'x
    task~setResp(13, 0)
    task~returnTransid('INQ1', 'INQ1')
    return ''
  end
  vals['NAME'] = substr(got['data'], 7, 20)~strip
  vals['BALANCE'] = substr(got['data'], 27, 10)~strip
  vals['MSG'] = 'INQUIRY COMPLETE'
  task~sendMap('INQMAP', vals)
  task~dataOut = 'CUSTNO='custno'0A'x'NAME='vals['NAME']'0A'x'BALANCE=' || -
    vals['BALANCE']'0A'x'MSG=INQUIRY COMPLETE' || '0A'x
  task~setResp(0, 0)
  task~returnTransid('INQ1', 'INQ1')
  return ''

::class CicsAdminProgram public
/* CEMT/CEDA as transactions: commarea carries the command text. */
::method init public
  expose flavour
  use strict arg flavourArg
  flavour = flavourArg
::method run public
  expose flavour
  use strict arg task
  text = task~commarea~strip
  if text = '' then do
    task~dataOut = flavour' READY: SEND COMMAND AS COMMAREA' || '0A'x
    task~setResp(0, 0)
    return ''
  end
  upper = text~translate
  if upper~left(5) <> 'CEMT ' & upper~left(5) <> 'CEDA ' then
    text = flavour' 'text
  out = task~admin(text)
  task~dataOut = out['data']
  task~setResp(out['resp'], out['resp2'])
  return ''
