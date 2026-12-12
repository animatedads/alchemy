/* BundySlam: lossless physical JCL card memory + conservative MVS 3.8J statements.
 * A card reader, not a JES emulator; no automatic JCL submission or repair.
 * The immutable raw bytes are authoritative. Record orientation, context, and
 * continuation are maintained as observations; semantic qualification separate.
 */
::class BundySlam public
::attribute cards get
::attribute statements get
::attribute events get
::attribute diagnostics get
::attribute profile get
::attribute source get
::method init
  expose cards statements events diagnostics profile source raw job step dd ,
    pending inData delimiter dataMode jesMode program lastShape previousDD ended
  use strict arg profile = 'MVS-3.8J', source = '<memory>', jesMode = 'JES2'
  cards = .array~new
  statements = .array~new
  events = .array~new
  diagnostics = .array~new
  raw = ''
  job = ''
  step = ''
  dd = ''
  pending = .nil
  inData = .false
  delimiter = '/*'
  dataMode = ''
  program = ''
  lastShape = ''
  previousDD = ''
  ended = .false
::method bytes
  expose raw
  return raw
::method memory
  expose cards job step dd pending inData profile dataMode jesMode
  d = .directory~new
  d['CARD_COUNT'] = cards~items
  d['JOB'] = job
  d['STEP'] = step
  d['DD'] = dd
  d['PENDING'] = pending \== .nil
  d['INSTREAM'] = inData
  d['DATA_MODE'] = dataMode
  d['JES'] = jesMode
  d['PROFILE'] = profile
  return d
::method loadFile
  use strict arg file
  status = stream(file, 'C', 'OPEN READ')
  n = chars(file)
  body = charin(file, , n)
  status = stream(file, 'C', 'CLOSE')
  self~feedBytes(body)
::method feedBytes
  expose raw ended
  use strict arg bytes
  if ended then raise syntax 93.900 array('BundySlam deck already finished')
  raw = raw || bytes
  start = 1
  do forever
    at = pos('0a'x, bytes, start)
    if at = 0 then leave
    slice = substr(bytes, start, at - start)
    eol = '0a'x
    if right(slice, 1) == '0d'x then do
      slice = left(slice, length(slice) - 1)
      eol = '0d0a'x
    end
    self~card(slice, eol)
    start = at + 1
  end
  if start <= length(bytes) then self~card(substr(bytes, start), '')
  /* A feed is a whole byte sequence; use feedCard for streaming records. */
::method feedCard
  expose raw ended
  use strict arg bytes, eol = '0a'x
  if ended then raise syntax 93.900 array('BundySlam deck already finished')
  raw = raw || bytes || eol
  self~card(bytes, eol)
::method note
  expose diagnostics events
  use strict arg code, card, detail = ''
  d = .directory~new
  d['CODE'] = code
  d['CARD'] = card
  d['DETAIL'] = detail
  diagnostics~append(d)
  self~event('diagnostic.observed', card, code, detail)
::method event
  expose events
  use strict arg kind, card, value = '', detail = ''
  e = .directory~new
  e['KIND'] = kind
  e['CARD'] = card
  e['VALUE'] = value
  e['DETAIL'] = detail
  events~append(e)
::method card
  expose cards job step dd pending inData delimiter dataMode jesMode program previousDD lastShape profile
  use strict arg bytes, eol
  i = cards~items + 1
  c = .directory~new
  c['INDEX'] = i
  c['BYTES'] = bytes
  c['EOL'] = eol
  c['LENGTH'] = length(bytes)
  c['COL72'] = substr(bytes, 72, 1)
  c['KIND'] = 'UNKNOWN'
  c['JOB'] = job
  c['STEP'] = step
  c['DD'] = dd
  cards~append(c)
  self~event('card.observed', i, 'PHYSICAL', length(bytes))
  if length(bytes) > 80 then self~note('OVER_80_COLUMNS', i, length(bytes))

  if inData then do
    /* The ordinary DD * delimiter is slash-asterisk. A // statement or
       null statement can also end this stream; DLM processing needs its
       own release-specific rule rather than silent assumptions. */
    if left(bytes, length(delimiter)) == delimiter then do
      inData = .false
      dataMode = ''
      c['KIND'] = 'DATA_END'
      self~event('dd.instream.closed', i, dd, delimiter)
      self~edge(c)
      return
    end
    if dataMode == 'STAR' & jesMode == 'JES2' & left(bytes, 2) == '//' & left(bytes, 3) \== '//*' then do
      inData = .false
      dataMode = ''
      self~event('dd.instream.boundary', i, dd, '//')
    end
    else do
      c['KIND'] = 'DATA'
      self~event('dd.instream.card', i, dd)
      if translate(dd) == 'SYSIN' & translate(program) == 'IEHPROGM' then do
        cmd = translate(strip(bytes, 'L'))
        if word(cmd, 1) == 'SCRATCH' | word(cmd, 1) == 'UNCATLG' then ,
          self~event('effect.utility.control.candidate', i, cmd, 'REQUIRES_APPROVAL')
      end
      self~edge(c)
      return
    end
  end

  if left(bytes, 3) == '//*' then do
    c['KIND'] = 'COMMENT'
    self~edge(c)
      return
  end
  if left(bytes, 2) == '/*' then do
    c['KIND'] = 'JES_CONTROL'
    self~edge(c)
      return
  end
  if left(bytes, 2) \== '//' then do
    c['KIND'] = 'NON_JCL'
    if pending \== .nil then do
      self~note('CONTINUATION_INTERRUPTED', i, 'non-JCL card')
      self~complete
    end
    self~edge(c)
      return
  end
  if strip(substr(bytes, 3)) == '' then do
    c['KIND'] = 'NULL'
    if pending \== .nil then do
      self~note('CONTINUATION_INTERRUPTED', i, 'null card')
      self~complete
    end
    self~edge(c)
      return
  end
  area = substr(bytes, 3, 69) /* precisely columns 3-71 */
  first = strip(area, 'L')
  kind = ''
  name = ''
  operand = ''
  if left(area, 1) \== ' ' then do
    parse var first name rest
    rest = strip(rest, 'L')
    parse var rest kind operand
    kind = translate(kind)
  end
  else do
    parse var first maybe rest
    maybe = translate(maybe)
    /* A pending statement owns the next continuation card.  In particular,
       an operand beginning with the word DD at column 16 is NOT an unnamed
       DD statement.  Test pending BEFORE attempting DD concatenation. */
    if pending \== .nil then kind = 'CONT'
    else if maybe == 'DD' then do
      kind = 'DD'
      name = ''
      operand = rest
    end
    else kind = 'UNKNOWN'
  end
  if kind == 'CONT' then do
    c['KIND'] = 'CONTINUATION'
    /* JCL continuation data begins at column 16 or later. */
    if strip(substr(bytes, 3, 13)) \== '' then self~note('CONTINUATION_POSITION', i, 'columns 3-15 not blank')
    operand = strip(substr(bytes, 16, 56), 'L')
    pending['OPERANDS'] = pending['OPERANDS'] || operand
    pending['CARDS']~append(i)
    self~event('statement.continues', i, pending['OP'], operand)
    if self~expectsMore(operand, bytes) then do
      self~event('statement.continuation.expected', i, pending['OP'])
    end
    else self~complete
    self~edge(c)
      return
  end
  if pending \== .nil then do
    self~note('CONTINUATION_INTERRUPTED', i, 'new statement before continuation')
    self~complete
  end
  if \self~isOperation(kind) then do
    c['KIND'] = 'UNRESOLVED_JCL'
    self~note('UNKNOWN_JCL_OPERATION', i, kind)
    self~edge(c)
      return
  end
  c['KIND'] = kind
  if profile == 'MVS-3.8J' & wordpos(kind, 'SET JCLLIB IF ELSE ENDIF OUTPUT') > 0 then ,
    self~note('RELEASE_NOT_QUALIFIED', i, kind)
  if kind == 'JOB' then do
    if job \== '' then self~note('SECOND_JOB_REVIEW', i, name)
    job = name
    step = ''
    dd = ''
  end
  if kind == 'EXEC' then do
    if job == '' then self~note('EXEC_WITHOUT_JOB', i, name)
    step = name
    dd = ''
    previousDD = ''
    program = ''
    opUpper = translate(operand)
    p = pos('PGM=', opUpper)
    if p > 0 then do
      parse var opUpper . 'PGM=' program ',' .
      program = strip(program)
    end
  end
  if kind == 'DD' then do
    if step == '' then self~note('DD_WITHOUT_EXEC', i, name)
    if name == '' then do
      if previousDD == '' then self~note('ORPHAN_DD_CONCAT', i)
      dd = previousDD
    end
    else do
      dd = name
      previousDD = name
    end
  end
  c['JOB'] = job
  c['STEP'] = step
  c['DD'] = dd
  st = .directory~new
  st['OP'] = kind
  st['NAME'] = name
  st['STEP'] = step
  st['DD'] = dd
  st['OPERANDS'] = strip(operand)
  st['CARDS'] = .array~of(i)
  pending = st
  self~event('statement.started', i, kind, name)
  if self~expectsMore(operand, bytes) then self~event('statement.continuation.expected', i, kind)
  else self~complete
  self~edge(c)
      return
::method isOperation
  use strict arg kind
  return wordpos(kind, 'JOB EXEC DD PROC PEND SET JCLLIB INCLUDE OUTPUT COMMAND IF ELSE ENDIF') > 0
::method expectsMore
  use strict arg operand, bytes
  meaningful = strip(operand, 'T')
  /* A comma after a complete operand asks JES to read another card.
     A nonblank column 72 is separately flagged, not silently confused
     with Assembler F or DFSORT's continuation conventions. */
  if substr(bytes, 72, 1) \== '' & substr(bytes, 72, 1) \== ' ' then self~note('COLUMN72_REVIEW', self~cards~items, substr(bytes, 72, 1))
  return right(meaningful, 1) == ','
::method complete
  expose pending statements inData delimiter dataMode dd previousDD program
  if pending == .nil then return
  st = pending
  pending = .nil
  statements~append(st)
  i = st['CARDS'][st['CARDS']~items]
  self~event('statement.completed', i, st['OP'], st['NAME'])
  if st['OP'] == 'EXEC' then do
    if pos('PGM=IEHPROGM', translate(st['OPERANDS'])) > 0 then ,
      self~event('effect.program.candidate', i, 'IEHPROGM', 'REQUIRES_APPROVAL')
  end
  if st['OP'] == 'DD' then do
    op = translate(strip(st['OPERANDS']))
    if pos('DELETE', op) > 0 then ,
      self~event('effect.disposition.candidate', i, dd, 'REQUIRES_REVIEW')
    dataMode = ''
    if left(op, 1) == '*' & (length(op) == 1 | substr(op, 2, 1) == ',') then dataMode = 'STAR'
    if left(op, 4) == 'DATA' & (length(op) == 4 | substr(op, 5, 1) == ',') then dataMode = 'DATA'
    if dataMode \== '' then do
      delimiter = '/*'
      posD = pos('DLM=', op)
      if posD > 0 then do
        token = strip(substr(op, posD + 4))
        if left(token, 1) == "'" then do
          token = substr(token, 2)
          dEnd = pos("'", token)
          if dEnd > 0 then token = left(token, dEnd - 1)
          else token = ''
        end
        else do
          dEnd = pos(',', token)
          if dEnd > 0 then token = left(token, dEnd - 1)
        end
        /* Only two-character simple DLM is admitted in this increment.
           A longer/escaped DLM remains unresolved, not silently changed. */
        if length(token) == 2 then delimiter = token
        else do
          delimiter = '<UNRESOLVED_DELIMITER>'
          self~note('DLM_UNRESOLVED', i, token)
        end
      end
      inData = .true
      self~event('dd.instream.opened', i, dd, dataMode || ':' || delimiter)
    end
  end
::method edge
  expose lastShape
  use strict arg c
  kind = c['KIND']
  if lastShape \== '' then self~event('card.precedes', c['INDEX'], lastShape, kind)
  lastShape = kind
::method finish
  expose ended pending inData cards
  if ended then return
  if pending \== .nil then do
    self~note('CONTINUATION_AT_EOF', cards~items, pending['OP'])
    self~complete
  end
  if inData then self~note('INSTREAM_AT_EOF', cards~items)
  ended = .true
::method roundTrip
  expose cards
  all = ''
  do c over cards
    all = all || c['BYTES'] || c['EOL']
  end
  return all
::method shapes
  expose cards
  s = .array~new
  do c over cards
    /* Stable language-independent graph label with physical provenance. */
    s~append('BUNDY.CARD.' || c['KIND'])
  end
  return s
/* A *single* logical predicate or tuple of predicates; RCs must be supplied
   independently as a dictionary of actual normal-completion step outcomes.
   Result is SKIP, EXECUTE, or UNKNOWN; never a predicted JES result. */
::method evaluateCond
  use strict arg expression, returnCodes
  s = translate(strip(expression))
  if left(s, 5) == 'COND=' then s = substr(s, 6)
  if left(s, 1) \== '(' | right(s, 1) \== ')' then return 'UNKNOWN'
  s = substr(s, 2, length(s) - 2)
  if left(s, 1) == '(' then do
    pieces = .array~new
    depth = 0
    start = 0
    do i = 1 to length(s)
      ch = substr(s, i, 1)
      if ch == '(' then do
        if depth == 0 then start = i + 1
        depth += 1
      end
      if ch == ')' then do
        depth -= 1
        if depth < 0 then return 'UNKNOWN'
        if depth == 0 then pieces~append(substr(s, start, i - start))
      end
      if depth == 0 & ch \== ')' & ch \== '(' & ch \== ',' then return 'UNKNOWN'
    end
    if depth \= 0 | pieces~items == 0 then return 'UNKNOWN'
  end
  else pieces = .array~of(s)
  unknown = .false
  do p over pieces
    r = self~evalTuple(p, returnCodes)
    if r == 'SKIP' then return 'SKIP'
    if r == 'UNKNOWN' then unknown = .true
  end
  if unknown then return 'UNKNOWN'
  return 'EXECUTE'
::method evalTuple
  use strict arg tuple, returnCodes
  parse var tuple n ',' cmp ',' step
  n = strip(n)
  cmp = strip(cmp)
  step = strip(step)
  if \datatype(n, 'W') then return 'UNKNOWN'
  if n < 0 then return 'UNKNOWN'
  if wordpos(cmp, 'LT LE EQ NE GE GT') == 0 then return 'UNKNOWN'
  if step \== '' then do
    if \returnCodes~hasIndex(step) then return 'UNKNOWN'
    targets = .array~of(returnCodes[step])
  end
  else do
    targets = .array~new
    do k over returnCodes~allIndexes
      targets~append(returnCodes[k])
    end
    if targets~items == 0 then return 'UNKNOWN'
  end
  do rc over targets
    if \datatype(rc, 'W') then return 'UNKNOWN'
    hit = .false
    select
      when cmp == 'LT' then hit = n < rc
      when cmp == 'LE' then hit = n <= rc
      when cmp == 'EQ' then hit = n = rc
      when cmp == 'NE' then hit = n \= rc
      when cmp == 'GE' then hit = n >= rc
      when cmp == 'GT' then hit = n > rc
    end
    if hit then return 'SKIP'
  end
  return 'EXECUTE'
