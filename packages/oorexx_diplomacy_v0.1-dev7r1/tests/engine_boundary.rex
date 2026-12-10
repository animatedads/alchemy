/* Architecture: Tom Dyer. Implementation and test: ChatGPT GPT-6.2.
   Neutral synthetic player; no model API, competitive prompt or network.
   Run with REXX_PATH pointing to the candidate src and estate crypto.cls. */
checks = 0
failures = 0
lf = '0A'x
prompts = .directory~new
do power over .array~of('AUS','ENG','FRA','GER','ITA','RUS','TUR')
  prompts[power] = ''
end
engine = .BoundaryEngine~new
journal = .BoundaryJournal~new
player = .DiplomacyPlayer~new(engine,prompts,'Neutral fixture',journal,'boundary-fixture',7)
view = .directory~new
do key over .array~of('MAP','BOARD','OWNERSHIP','HISTORY','DISLODGED','PUBLIC_SINCE_CALL','TASK','INBOX','PLAYER_LIST')
  view[key] = .array~new
end
view['POWER'] = 'AUS'
view['KIND'] = 'PRESS'
view['YEAR'] = 1901
view['PHASE'] = 'SPRING_MOVEMENT'
view['BALANCE'] = 0
view['ROUND'] = 1
view['ROUNDS'] = 3
keep = 'MEMORY:'||lf||'KEEP'||lf||'END MEMORY'
poison = 'MEMORY:'||lf||'POISON'||lf||'END MEMORY'
engine~reply = envelope('OK',keep,10,20)
answer = invokeSafely(player,view)
call check answer[1] == 'OK','seed memory'
call check lastStatus(journal) == 'OK','successful call audit'

cases = .directory~new
cases['01 scalar'] = 'not a directory'
cases['02 nil'] = .nil
cases['03 empty directory'] = .directory~new
bad = envelope('UNRECOGNISED',poison,10,20)
cases['04 unknown status'] = bad
cases['05 status delimiter'] = envelope('OK|FORGED',poison,10,20)
bad = envelope('OK',poison,10,20)
bad~remove('TEXT')
cases['06 missing text'] = bad
cases['07 nontext'] = envelope('OK',.array~of(poison),10,20)
bad = envelope('OK',poison,10,20)
bad~remove('INPUT_TOKENS')
cases['08 missing usage'] = bad
cases['09 usage delimiter'] = envelope('OK',poison,'10|FORGED',20)
cases['10 usage newline'] = envelope('OK',poison,10,'20'||lf||'FORGED')
cases['11 negative usage'] = envelope('OK',poison,-1,20)
cases['12 decimal usage'] = envelope('OK',poison,10,'1.5')
cases['13 OK missing usage marker'] = envelope('OK',poison,'-',20)
cases['14 nonstring usage'] = envelope('OK',poison,.array~of(10),20)
cases['15 nonstring status'] = envelope(.array~of('OK'),poison,10,20)
do caseName over cases~allIndexes~sort
  before = journal~rows~items
  engine~reply = cases[caseName]
  answer = invokeSafely(player,view)
  call check answer[1] == 'BAD_RESPONSE',caseName 'status:' answer[1]
  call check answer[2] == '',caseName 'no mail'
  call check engine~lastInput~pos('> KEEP') > 0,caseName 'memory retained'
  call check engine~lastInput~pos('> POISON') = 0,caseName 'no poisoned memory'
  call check journal~rows~items = before+1,caseName 'exactly one player audit'
  if journal~rows~items = before+1 then do
    row = journal~rows[journal~rows~items]
    call check validAudit(row,'BAD_RESPONSE'),caseName 'valid audit fields'
  end
end
engine~reply = envelope('TIMEOUT','','-','-')
answer = invokeSafely(player,view)
call check answer[1] == 'TIMEOUT','legitimate timeout'
call check lastStatus(journal) == 'TIMEOUT','timeout audit'
call check engine~lastInput~pos('> KEEP') > 0,'memory preserved after malformed cases'
engine~reply = envelope('BAD_RESPONSE','partial|text'||lf||'more',13,42)
answer = invokeSafely(player,view)
call check answer[1] == 'BAD_RESPONSE','provider-declared failure'
row = journal~rows[journal~rows~items]
call check validAudit(row,'BAD_RESPONSE'),'provider failure audit'
fields = (row||'END')~makeArray('|')
call check fields[12] == ('partial|text'||lf||'more')~c2x,'visible rejected text retained as hex'
call check fields[14] == '13' & fields[15] == '42','valid failure usage retained'
engine~throw = .true
before = journal~rows~items
answer = invokeSafely(player,view)
call check answer[1] == 'ERROR','actual engine syntax fault'
call check journal~rows~items = before+1,'fault audited once'
call check journal~diagnostics = 1,'fault diagnostic retained'
call check lastStatus(journal) == 'ERROR','fault audit status'
engine~throw = .false
view['KIND'] = 'MOVEMENT'
view~remove('ROUND')
view~remove('ROUNDS')
view['TASK']~append('A VIE')
engine~reply = envelope('OK','ORDERS:'||lf||'A VIE H'||lf||'END ORDERS',0,1)
answer = invokeSafely(player,view)
call check answer[1] == 'OK','valid orders still accepted'
if answer[2]~isA(.array) then call check answer[2][1] == 'A VIE H','literal order preserved'
else call check .false,'order output type'
call check engine~lastInput~pos('> KEEP') > 0,'memory retained on subsequent order call'
call check validAudit(journal~rows[journal~rows~items],'OK'),'order audit'
engine~reply = envelope('OK','MEMORY:'||lf||'END MEMORY'||lf||'ORDERS:'||lf||'A VIE H'||lf||'END ORDERS',1,2)
answer = invokeSafely(player,view)
call check answer[1] == 'OK','valid empty memory clears'
engine~reply = envelope('OK','ORDERS:'||lf||'A VIE H'||lf||'END ORDERS',0,1)
answer = invokeSafely(player,view)
call check engine~lastInput~pos('> KEEP') = 0,'memory clear still works'
say 'Engine boundary:' checks 'checks;' failures 'failures'
exit (failures > 0)
check:
  procedure expose checks failures
  use strict arg ok, caseName
  checks += 1
  if \ok then do
    failures += 1
    say 'FAIL:' caseName
  end
  return
::routine envelope
  use strict arg status, raw, nIn, nOut
  r = .directory~new
  r['STATUS'] = status
  r['TEXT'] = raw
  r['INPUT_TOKENS'] = nIn
  r['OUTPUT_TOKENS'] = nOut
  return r
::routine invokeSafely
  use strict arg player, view
  signal on syntax name escaped
  if view['KIND'] == 'PRESS' then return player~press(view)
  return player~orders(view)
escaped:
  return .array~of('ESCAPED','')
::routine lastStatus
  use strict arg journal
  if journal~rows~items = 0 then return 'MISSING'
  fields = (journal~rows[journal~rows~items]||'END')~makeArray('|')
  return fields[13]
::routine validAudit
  use strict arg row, status
  if row~pos('0A'x) > 0 | row~pos('0D'x) > 0 then return .false
  fields = (row||'END')~makeArray('|')
  if fields~items \= 17 then return .false
  if fields[1] \== 'PLAYER_CALL' | fields[13] \== status then return .false
  do idx over .array~of(14,15)
    if fields[idx] == '-' then iterate
    if fields[idx] == '' | fields[idx]~verify('0123456789') > 0 then return .false
  end
  return .true
::class BoundaryEngine
::attribute reply
::attribute throw
::attribute lastInput get
::method init
  expose reply throw lastInput
  reply = .nil
  throw = .false
  lastInput = ''
::method profile
  return self
::method identity
  return 'STUB|boundary-fixture|deterministic|units|0'
::method invoke
  expose reply throw lastInput
  use strict arg system, input
  lastInput = input
  if throw then raise syntax 93.900 array('Synthetic engine fault')
  return reply
::class BoundaryJournal
::attribute rows get
::attribute diagnostics get
::method init
  expose rows diagnostics
  rows = .array~new
  diagnostics = 0
::method audit
  expose rows
  use strict arg payload
  rows~append(payload)
::method diagnostic
  expose diagnostics
  use strict arg location, code, line, kind, detail
  diagnostics += 1
::requires 'DiplomacyPlayer.cls'
