/* Architecture: Tom Dyer. Implementation: ChatGPT. */
::class Rule public
::attribute id get
::attribute language get
::attribute version get
::attribute definition get
::attribute revision get
::method init
  expose id language version definition revision
  use strict arg id, language, version, definition, revision = '1'
  language = language~upper

::class RuleLibrary public
::method init
  expose rules
  rules = .directory~new
::method add
  expose rules
  use strict arg rule
  if rules~hasIndex(rule~id) then return .false
  rules[rule~id] = rule
  return .true
::method rule
  expose rules
  use strict arg id
  return rules[id]

::class RuleBindings public
::method init
  expose bindings
  bindings = .directory~new
::method declare
  expose bindings
  use strict arg path, root, method, kind
  if kind \== 'NUMBER' then return .false
  if bindings~hasIndex(path) then return .false
  bindings[path] = .array~of(root, method, kind)
  return .true
::method paths
  expose bindings
  return bindings~allIndexes~sort
::method binding
  expose bindings
  use strict arg path
  if \bindings~hasIndex(path) then return .nil
  return bindings[path]~copy
::method examine
  expose bindings
  use strict arg path, objects
  signal on syntax name failed
  b = self~binding(path)
  if b == .nil then return .array~of('ERROR', 'UNBOUND_PATH')
  if \objects~hasIndex(b[1]) then return .array~of('UNKNOWN', 'MISSING_ROOT')
  obj = objects[b[1]]
  if obj == .nil then return .array~of('UNKNOWN', 'NIL_ROOT')
  if \obj~hasMethod(b[2]) then return .array~of('ERROR', 'MISSING_METHOD')
  value = obj~send(b[2])
  if value == .nil then return .array~of('UNKNOWN', 'NIL_VALUE')
  if \value~isA(.String) then return .array~of('ERROR', 'WRONG_TYPE')
  if \value~datatype('N') then return .array~of('ERROR', 'WRONG_TYPE')
  return .array~of('OK', value)
failed:
  return .array~of('ERROR', 'EXAMINATION_FAILED')

::class RuleResult public
::attribute status get
::attribute value get
::attribute trace get
::attribute ruleId get
::attribute revision get
::attribute language get
::method init
  expose status value trace ruleId revision language
  use strict arg rule, status, value, trace
  ruleId = rule~id
  revision = rule~revision
  language = rule~language

::class BusinessRulesEngine public
::attribute library
::attribute monitor
::method init
  expose plugins library monitor
  plugins = .directory~new
  library = .RuleLibrary~new
  monitor = .nil
::method register
  expose plugins
  use strict arg plugin
  do method over .array~of('LANGUAGE','VERSION','DESCRIBE','VALIDATE','COMPLETE','GRAPH','EVALUATE')
    if \plugin~hasMethod(method) then return .false
  end
  key = plugin~language~upper || ':' || plugin~version
  if plugins~hasIndex(key) then return .false
  plugins[key] = plugin
  return .true
::method plugin
  expose plugins
  use strict arg language, version
  return plugins[language~upper || ':' || version]
::method evaluate
  expose monitor
  use strict arg id, objects, bindings
  outcome = self~evaluateRule(id, objects, bindings)
  if monitor \== .nil & outcome \== .nil then monitor~record(outcome)
  return outcome
::method evaluateRule private
  expose library
  use strict arg id, objects, bindings
  rule = library~rule(id)
  if rule == .nil then return .nil
  p = self~plugin(rule~language, rule~version)
  if p == .nil then return .RuleResult~new(rule, 'ERROR', .nil, .array~of('NO_PLUGIN'))
  signal on syntax name failed
  validation = p~validate(rule~definition, bindings)
  if validation~status \== 'VALID' then return .RuleResult~new(rule, 'INVALID', .nil, .array~of(validation~code))
  return p~evaluate(rule, validation, objects, bindings)
failed:
  return .RuleResult~new(rule, 'ERROR', .nil, .array~of('PLUGIN_FAILURE'))

::class RuleDiagnostic public
::attribute status get
::attribute code get
::attribute start get
::attribute length get
::attribute expected get
::attribute tokens get
::method init
  expose status code start length expected tokens
  use strict arg status, code, start, length, expected, tokens

/* Reference language: deliberately not a claim of SBVR or FEEL conformance. */
::class NumericDecisionPlugin public
::method language
  return 'NUMERIC-DECISION'
::method version
  return '1'
::method describe
  d = .directory~new
  d~language = self~language
  d~version = self~version
  d~grammar = 'WHEN path (LT|LE|EQ|NE|GE|GT) number THEN decision ELSE decision'
  d~keywords = .array~of('WHEN','THEN','ELSE','LT','LE','EQ','NE','GE','GT')
  d~capabilities = .array~of('VALIDATION','COMPLETION','STATIC_GRAPH','EVALUATION_TRACE')
  return d
::method expected
  use strict arg index, bindings
  select
    when index = 1 then return .array~of('WHEN')
    when index = 2 then return bindings~paths
    when index = 3 then return .array~of('LT','LE','EQ','NE','GE','GT')
    when index = 4 then return .array~of('<number>')
    when index = 5 then return .array~of('THEN')
    when index = 6 | index = 8 then return .array~of('<decision>')
    when index = 7 then return .array~of('ELSE')
    otherwise return .array~new
  end
::method validToken private
  use strict arg index, token, bindings
  select
    when index = 2 then return bindings~binding(token) \== .nil
    when index = 4 then return token~datatype('N')
    when index = 6 | index = 8 then do
      if token = '' then return .false
      return token~verify('ABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789_') = 0 & token~left(1)~verify('ABCDEFGHIJKLMNOPQRSTUVWXYZ') = 0
    end
    otherwise return self~expected(index, bindings)~hasItem(token)
  end
::method validate
  use strict arg source, bindings
  source = source~translate('   ', '090A0D'x)
  tokens = .array~new
  do i = 1 to source~words
    t = source~word(i)
    if i > 8 then return .RuleDiagnostic~new('INVALID','TRAILING_TOKEN',source~wordIndex(i),t~length,.array~new,tokens)
    if \self~validToken(i,t,bindings) then return .RuleDiagnostic~new('INVALID','UNEXPECTED_TOKEN',source~wordIndex(i),t~length,self~expected(i,bindings),tokens)
    tokens~append(t)
  end
  if tokens~items < 8 then return .RuleDiagnostic~new('INCOMPLETE','MISSING_TOKEN',source~length+1,0,self~expected(tokens~items+1,bindings),tokens)
  return .RuleDiagnostic~new('VALID','OK',source~length+1,0,.array~new,tokens)
::method complete
  use strict arg source, cursor, bindings
  /* Cursor is a one-based insertion position; caller replaces returned span. */
  if \cursor~datatype('W') then return .nil
  if cursor < 1 | cursor > source~length+1 then return .nil
  prefix = source~left(cursor-1)~translate('   ', '090A0D'x)
  start = cursor
  do while start > 1
    if prefix~substr(start-1,1) = ' ' then leave
    start -= 1
  end
  partial = prefix~substr(start)
  before = prefix~left(start-1)
  check = self~validate(before,bindings)
  completion = .directory~new
  completion['START'] = start
  finish = cursor
  do while finish <= source~length
    if source~substr(finish,1)~translate('   ', '090A0D'x) = ' ' then leave
    finish += 1
  end
  completion['LENGTH'] = finish-start
  completion['ITEMS'] = .array~new
  if check~status == 'INVALID' then return completion
  do item over check~expected
    if item~left(1) = '<' | item~left(partial~length) == partial then completion['ITEMS']~append(item)
  end
  return completion
::method graph
  use strict arg validation
  if validation~status \== 'VALID' then return .nil
  t = validation~tokens
  g = .directory~new
  g["NODES"] = .array~of(.array~of('input',t[2]), .array~of('predicate',t[3] || ' ' || t[4]), .array~of('yes',t[6]), .array~of('no',t[8]))
  g["EDGES"] = .array~of(.array~of('input','predicate','value'),.array~of('predicate','yes','true'),.array~of('predicate','no','false'))
  return g
::method evaluate
  use strict arg rule, validation, objects, bindings
  numeric digits 34
  t = validation~tokens
  observed = bindings~examine(t[2],objects)
  if observed[1] \== 'OK' then return .RuleResult~new(rule, observed[1], .nil, .array~of(observed[2],t[2]))
  actual = observed[2]
  limit = t[4]
  select
    when t[3] == 'LT' then hit = actual < limit
    when t[3] == 'LE' then hit = actual <= limit
    when t[3] == 'EQ' then hit = actual = limit
    when t[3] == 'NE' then hit = actual \= limit
    when t[3] == 'GE' then hit = actual >= limit
    when t[3] == 'GT' then hit = actual > limit
  end
  if hit then decision = t[6]
  else decision = t[8]
  /* Evidence uses graph node IDs, not object contents. */
  return .RuleResult~new(rule,'OK',decision,.array~of('input','predicate',word('no yes',hit+1)))

/* Bounded, in-process monitoring; callers may drain snapshots. */
::class RuleMonitor public
::method init
  expose events capacity dropped
  use strict arg capacity = 100
  if \capacity~datatype('W') | capacity < 1 then raise syntax 93.907 array('capacity',1,capacity)
  events = .queue~new
  dropped = 0
::method record
  expose events capacity dropped
  use strict arg outcome
  event = .directory~new
  event['RULE'] = outcome~ruleId
  event['REVISION'] = outcome~revision
  event['LANGUAGE'] = outcome~language
  event['STATUS'] = outcome~status
  event['TRACE'] = outcome~trace~copy
  if events~items >= capacity then do
    events~pull
    dropped += 1
  end
  events~queue(event)
::method snapshot
  expose events dropped
  snapshot = .directory~new
  snapshot['DROPPED'] = dropped
  snapshot['EVENTS'] = .array~new
  do event over events
    copy = event~copy
    copy['TRACE'] = event['TRACE']~copy
    snapshot['EVENTS']~append(copy)
  end
  return snapshot

/* Second independent language, for dispatch and contract tests. */
::class LiteralDecisionPlugin public
::method language
  return 'LITERAL-DECISION'
::method version
  return '1'
::method describe
  d = .directory~new
  d['LANGUAGE'] = self~language
  d['VERSION'] = self~version
  d['GRAMMAR'] = 'ACCEPT | DECLINE'
  d['KEYWORDS'] = .array~of('ACCEPT','DECLINE')
  d['CAPABILITIES'] = .array~of('VALIDATION','COMPLETION','STATIC_GRAPH','EVALUATION_TRACE')
  return d
::method validate
  use strict arg source, bindings
  options = self~describe['KEYWORDS']
  if source~strip = '' then return .RuleDiagnostic~new('INCOMPLETE','MISSING_TOKEN',source~length+1,0,options,.array~new)
  if \options~hasItem(source~strip) then return .RuleDiagnostic~new('INVALID','UNEXPECTED_TOKEN',1,source~length,options,.array~new)
  return .RuleDiagnostic~new('VALID','OK',source~length+1,0,.array~new,.array~of(source~strip))
::method complete
  use strict arg source, cursor, bindings
  if \cursor~datatype('W') then return .nil
  if cursor < 1 | cursor > source~length+1 then return .nil
  c = .directory~new
  c['START'] = 1
  c['LENGTH'] = source~length
  c['ITEMS'] = .array~new
  prefix = source~left(cursor-1)~strip
  do option over self~describe['KEYWORDS']
    if option~left(prefix~length) == prefix then c['ITEMS']~append(option)
  end
  return c
::method graph
  use strict arg validation
  if validation~status \== 'VALID' then return .nil
  g = .directory~new
  g['NODES'] = .array~of(.array~of('decision',validation~tokens[1]))
  g['EDGES'] = .array~new
  return g
::method evaluate
  use strict arg rule, validation, objects, bindings
  return .RuleResult~new(rule,'OK',validation~tokens[1],.array~of('decision'))
