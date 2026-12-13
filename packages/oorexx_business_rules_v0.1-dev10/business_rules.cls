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
  expose rules associations groups dependencies
  dependencies = .directory~new
  rules = .directory~new
  associations = .array~new
  groups = .directory~new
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

::method ruleIds
  expose rules
  return rules~allIndexes~sort
/* Edges use exact rule IDs. A consumer receives only its direct prerequisites. */
::method dependsOn
  expose rules dependencies
  use strict arg consumer, prerequisite
  if \consumer~isA(.String) | \prerequisite~isA(.String) then return .false
  if \rules~hasIndex(consumer) | \rules~hasIndex(prerequisite) then return .false
  if consumer==prerequisite then return .false
  if \dependencies~hasIndex(consumer) then dependencies[consumer]=.array~new
  if dependencies[consumer]~hasItem(prerequisite) then return .false
  dependencies[consumer]~append(prerequisite)
  return .true
::method removeDependency
  expose dependencies
  use strict arg consumer, prerequisite
  if \dependencies~hasIndex(consumer) then return .false
  if \dependencies[consumer]~hasItem(prerequisite) then return .false
  dependencies[consumer]~removeItem(prerequisite)
  return .true
::method prerequisites
  expose dependencies
  use strict arg id
  if \dependencies~hasIndex(id) then return .array~new
  return dependencies[id]~copy~sort
::method dependencyPlan
  use strict arg targets
  return .RuleDependencyPlan~new(self,targets)
::method dependencyGraph
  return self~dependencyPlan(self~ruleIds)~graph

/* Slot is the semantic identity of a class-associated rule, distinct from its ID. */
::method associate
  expose rules associations
  use strict arg owner, slot, id, allowOverride = .false, overrides = .false
  if \owner~isA(.Class) then return .false
  if \slot~isA(.String) | \id~isA(.String) then return .false
  if slot=='' | \rules~hasIndex(id) then return .false
  if allowOverride\==0 & allowOverride\==1 then return .false
  if overrides\==0 & overrides\==1 then return .false
  do a over associations
    if a[1]==owner & a[2]==slot then return .false
  end
  associations~append(.array~of(owner,slot,id,allowOverride,overrides))
  return .true
::method associations
  expose associations
  out=.array~new
  do a over associations
    out~append(a~copy)
  end
  return out
/* Group paths are labels, not class relationships or execution order. */
::method addToGroup
  expose rules groups
  use strict arg path,id
  if \path~isA(.String) | \id~isA(.String) then return .false
  if path=='' | path~left(1)=='/' | path~right(1)=='/' | path~pos('//')>0 then return .false
  if \rules~hasIndex(id) then return .false
  if \groups~hasIndex(path) then groups[path]=.array~new
  if groups[path]~hasItem(id) then return .false
  groups[path]~append(id)
  return .true
::method groupPaths
  expose groups
  return groups~allIndexes~sort
::method groupRules
  expose groups
  use strict arg path
  if \groups~hasIndex(path) then return .array~new
  return groups[path]~copy~sort
::method groupGraph
  expose groups
  g=.directory~new
  g['NODES']=.array~new
  g['EDGES']=.array~new
  seen=.set~new
  do path over self~groupPaths
    parent=''
    remaining=path
    do while remaining\==''
      parse var remaining segment '/' remaining
      current=segment
      if parent\=='' then current=parent||'/'||segment
      gid='GROUP:'||current
      if \seen~hasItem(gid) then do
        seen~put(gid)
        g['NODES']~append(.array~of(gid,'GROUP',segment))
        if parent\=='' then g['EDGES']~append(.array~of('GROUP:'||parent,gid,'CONTAINS'))
      end
      parent=current
    end
    do id over self~groupRules(path)
      rid='RULE:'||id
      if \seen~hasItem(rid) then do
        seen~put(rid)
        g['NODES']~append(.array~of(rid,'RULE',id))
      end
      g['EDGES']~append(.array~of('GROUP:'||path,rid,'MEMBER'))
    end
  end
  return g
::method resolveClass
  use strict arg target
  if \target~isA(.Class) then return .nil
  return .RuleClassResolution~new(target,self~associations)
::method resolveObject
  use strict arg obj
  if obj==.nil then return .nil
  return self~resolveClass(obj~class)

/* Native rule specialisation is independent of language and class applicability. */
::class DecisionRule public subclass Rule
::class EligibilityRule public subclass DecisionRule
::class PricingRule public subclass DecisionRule
::class ConstraintRule public subclass Rule
::class InferenceRule public subclass Rule
::class ObligationRule public subclass Rule
::class ProhibitionRule public subclass Rule

/* Resolution is language-neutral. Every candidate is retained for UI evidence. */
::class RuleClassResolution public
::attribute target get
::attribute status get
::method init
  expose target status slots effective
  use strict arg target, associations
  slots=.directory~new
  effective=.array~new
  status='OK'
  buckets=.directory~new
  do a over associations
    if target==a[1] | target~isSubclassOf(a[1]) then do
      if \buckets~hasIndex(a[2]) then buckets[a[2]]=.array~new
      buckets[a[2]]~append(a)
    end
  end
  do slot over buckets~allIndexes~sort
    candidates=buckets[slot]
    maxima=.array~new
    code='OK'
    do a over candidates
      dominated=.false
      do b over candidates
        if a[1]==b[1] then iterate
        if b[1]~isSubclassOf(a[1]) then do
          dominated=.true
          if \a[4] then code='PROTECTED_RULE'
          else if \b[5] & code\=='PROTECTED_RULE' then code='OVERRIDE_NOT_DECLARED'
        end
      end
      if \dominated then maxima~append(a)
    end
    if maxima~items\==1 & code=='OK' then code='AMBIGUOUS_INHERITANCE'
    selected=.nil
    if code=='OK' then do
      selected=maxima[1]
      effective~append(selected[3])
    end
    else status='CONFLICT'
    report=.directory~new
    report['CODE']=code
    report['SELECTED']=.nil
    if selected\==.nil then report['SELECTED']=selected[3]
    report['CANDIDATES']=.array~new
    do a over candidates
      row=.directory~new
      row['OWNER']=a[1]
      row['RULE']=a[3]
      row['ALLOW_OVERRIDE']=a[4]
      row['DECLARES_OVERRIDE']=a[5]
      row['STATE']='CONFLICT'
      if selected\==.nil then do
        row['STATE']='OVERRIDDEN'
        if a==selected then do
          row['STATE']='INHERITED'
          if a[1]==target then row['STATE']='LOCAL'
        end
      end
      report['CANDIDATES']~append(row)
    end
    slots[slot]=report
  end
::method effectiveIds
  expose effective status
  if status\=='OK' then return .array~new
  /* Same rule can apply in multiple slots; execute it once. */
  ids=.array~new
  do id over effective
    if \ids~hasItem(id) then ids~append(id)
  end
  return ids
::method slotNames
  expose slots
  return slots~allIndexes~sort
::method slot
  expose slots
  use strict arg name
  if \slots~hasIndex(name) then return .nil
  out=slots[name]~copy
  out['CANDIDATES']=.array~new
  do row over slots[name]['CANDIDATES']
    out['CANDIDATES']~append(row~copy)
  end
  return out
::method classGraph
  return .RuleClassGraph~new(self~target)

/* Actual Class objects are node identities; same-named classes remain distinct. */
::class RuleClassGraph public
::method init
  expose nodes edges
  use strict arg target
  nodes=.array~of(target)
  edges=.array~new
  i=1
  do while i<=nodes~items
    c=nodes[i]
    do parent over c~superclasses
      if \nodes~hasItem(parent) then nodes~append(parent)
      edges~append(.array~of(c,parent,'INHERITS'))
    end
    i+=1
  end
::method nodes
  expose nodes
  return nodes~copy
::method edges
  expose edges
  out=.array~new
  do e over edges
    out~append(e~copy)
  end
  return out

::class RuleBindings public
::method init
  expose bindings relations
  bindings = .directory~new
  relations = .directory~new
::method declare
  expose bindings relations
  use strict arg path, root, method, kind
  if kind \== 'NUMBER' then return .false
  if bindings~hasIndex(path) | relations~hasIndex(path) then return .false
  if \self~validChain(.array~of(method)) then return .false
  bindings[path] = .array~of(root, method, kind)
  return .true
::method declarePath
  expose bindings relations
  use strict arg path, root, chain, kind
  if kind \== 'NUMBER' then return .false
  if bindings~hasIndex(path) | relations~hasIndex(path) then return .false
  if \self~validChain(chain) then return .false
  bindings[path] = .array~of(root, chain~copy, kind)
  return .true
::method paths
  expose bindings
  return bindings~allIndexes~sort
::method binding
  expose bindings
  use strict arg path
  if \bindings~hasIndex(path) then return .nil
  b=bindings[path]~copy
  if b[2]~isA(.Array) then b[2]=b[2]~copy
  return b
::method validChain private
  use strict arg chain
  if \chain~isA(.Array) then return .false
  if chain~dimension > 1 | chain~size>16 | chain~items \== chain~size then return .false
  do m over chain
    if \m~isA(.String) then return .false
    if m=='' | m~verify('ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789_')>0 then return .false
  end
  return .true
::method walk private
  use strict arg obj, chain
  signal on syntax name failed
  if obj == .nil then return .array~of('UNKNOWN','NIL_VALUE')
  do m over chain
    if \obj~hasMethod(m) then return .array~of('ERROR','MISSING_METHOD')
    obj=obj~send(m)
    if obj==.nil then return .array~of('UNKNOWN','NIL_VALUE')
  end
  return .array~of('OK',obj)
failed:
  return .array~of('ERROR','EXAMINATION_FAILED')
::method examine
  use strict arg path, objects
  signal on syntax name failed
  b = self~binding(path)
  if b == .nil then return .array~of('ERROR', 'UNBOUND_PATH')
  if \objects~hasIndex(b[1]) then return .array~of('UNKNOWN', 'MISSING_ROOT')
  obj = objects[b[1]]
  if obj == .nil then return .array~of('UNKNOWN', 'NIL_ROOT')
  chain=b[2]
  if \chain~isA(.Array) then chain=.array~of(chain)
  observed=self~walk(obj,chain)
  if observed[1]\=='OK' then return observed
  value=observed[2]
  if \value~isA(.String) then return .array~of('ERROR', 'WRONG_TYPE')
  if \value~datatype('N') then return .array~of('ERROR', 'WRONG_TYPE')
  return .array~of('OK', value)
failed:
  return .array~of('ERROR', 'EXAMINATION_FAILED')
/* Relations are separate from scalar vocabulary. Columns are approved getter chains. */
::method declareRelation
  expose bindings relations
  use strict arg name, root, collectionChain, columns
  if bindings~hasIndex(name) | relations~hasIndex(name) then return .false
  if \self~validChain(collectionChain) then return .false
  if \columns~isA(.Array) then return .false
  if columns~dimension\==1 | columns~size<1 | columns~size>16 | columns~items\==columns~size then return .false
  copy=.array~new
  do column over columns
    if \self~validChain(column) then return .false
    copy~append(column~copy)
  end
  relations[name]=.array~of(root,collectionChain~copy,copy)
  return .true
::method relationNames
  expose relations
  return relations~allIndexes~sort
::method relationArity
  expose relations
  use strict arg name
  if \relations~hasIndex(name) then return 0
  return relations[name][3]~items
::method examineRelation
  expose relations
  use strict arg name, objects
  signal on syntax name failed
  if \relations~hasIndex(name) then return .array~of('ERROR','UNBOUND_RELATION')
  r=relations[name]
  if \objects~hasIndex(r[1]) then return .array~of('UNKNOWN','MISSING_ROOT')
  observed=self~walk(objects[r[1]],r[2])
  if observed[1]\=='OK' then return observed
  rows=observed[2]
  if \rows~isA(.Array) then return .array~of('ERROR','RELATION_NOT_ARRAY')
  if rows~dimension>1 | rows~size>2048 then return .array~of('ERROR','RELATION_LIMIT')
  if rows~size\==rows~items then return .array~of('UNKNOWN','MISSING_ROW')
  projected=.array~new
  do row over rows
    values=.array~new
    do column over r[3]
      v=self~walk(row,column)
      if v[1]\=='OK' then return v
      if \v[2]~isA(.String) then return .array~of('ERROR','RELATION_NON_SCALAR')
      values~append(v[2])
    end
    projected~append(values)
  end
  return .array~of("OK",projected)
failed:
  return .array~of('ERROR','EXAMINATION_FAILED')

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
/* Plan execution is explicit; legacy evaluate remains single-rule evaluation. */
::method evaluatePlan
  expose library monitor
  use strict arg targets, objects, bindings
  plan=library~dependencyPlan(targets)
  report=.directory~new
  report['PLAN']=plan
  report['STATUS']=plan~status
  report['RESULTS']=.directory~new
  report['ORDER']=.array~new
  report['DIAGNOSTICS']=.directory~new
  if plan~status\=='OK' then return report
  if \objects~isA(.Directory) then do
    report['STATUS']='INVALID_ROOTS'
    return report
  end
  do key over objects~allIndexes
    if key~upper~left(5)=='RULE:' then do
      report['STATUS']='ROOT_CONFLICT'
      return report
    end
  end
  /* No getter calls before all definitions and plugin registrations pass. */
  do id over plan~order
    check=self~preflightRule(id,bindings)
    if check\=='OK' then report['DIAGNOSTICS'][id]=check
  end
  if report['DIAGNOSTICS']~items>0 then do
    report['STATUS']='INVALID_PLAN'
    return report
  end
  do id over plan~order
    roots=objects~copy
    blocked=.array~new
    do prior over plan~prerequisites(id)
      outcome=report['RESULTS'][prior]
      if outcome~status\=='OK' then blocked~append(prior)
      else roots['RULE:'||prior]=outcome
    end
    if blocked~items>0 then do
      outcome=.RuleResult~new(library~rule(id),'BLOCKED',.nil,blocked)
      if monitor\==.nil then monitor~record(outcome)
    end
    else outcome=self~evaluate(id,roots,bindings)
    report['RESULTS'][id]=outcome
    report['ORDER']~append(id)
    if outcome~status\=='OK' then report['STATUS']='RULE_FAILURE'
  end
  return report
::method preflightRule private
  expose library
  use strict arg id,bindings
  signal on syntax name failed
  rule=library~rule(id)
  p=self~plugin(rule~language,rule~version)
  if p==.nil then return 'NO_PLUGIN'
  v=p~validate(rule~definition,bindings)
  if v~status\=='VALID' then return v~code
  return 'OK'
failed:
  return 'PLUGIN_FAILURE'
::method resolveApplicable
  expose library
  use strict arg obj
  return library~resolveObject(obj)
::method evaluateApplicable
  expose library
  use strict arg obj, objects, bindings
  report=.directory~new
  report['RESULTS']=.array~new
  resolution=library~resolveObject(obj)
  report['RESOLUTION']=resolution
  report['STATUS']='ERROR'
  if resolution==.nil then return report
  report['STATUS']=resolution~status
  if resolution~status\=='OK' then return report
  if objects~hasIndex('THIS') then do
    if objects['THIS']\==obj then do
      report['STATUS']='ROOT_CONFLICT'
      return report
    end
  end
  roots=objects~copy
  roots['THIS']=obj
  effective=resolution~effectiveIds
  /* Preserve legacy no-dependency reports. Class plans cannot reinstate a
     non-effective class-associated rule; unassociated library helpers may run. */
  do id over effective
    if library~prerequisites(id)~items>0 then do
      plan=library~dependencyPlan(effective)
      report['PLAN']=plan
      report['STATUS']=plan~status
      if plan~status\=='OK' then return report
      sequence=plan~order
      do a over library~associations
        if sequence~hasItem(a[3]) & \effective~hasItem(a[3]) then do
          report['STATUS']='CLASS_RULE_NOT_EFFECTIVE'
          report['BLOCKED_RULE']=a[3]
          return report
        end
      end
      execution=self~evaluatePlan(effective,roots,bindings)
      report['PLAN_REPORT']=execution
      report['STATUS']=execution['STATUS']
      do selected over effective
        if execution['RESULTS']~hasIndex(selected) then report['RESULTS']~append(execution['RESULTS'][selected])
      end
      return report
    end
  end
  do id over effective
    outcome=self~evaluate(id,roots,bindings)
    report['RESULTS']~append(outcome)
    if outcome~status\=='OK' then report['STATUS']='RULE_FAILURE'
  end
  return report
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
  /* Optional scalar-only summary; trusted result implementation. */
  if outcome~hasMethod('monitorSummary') then do
    summary=outcome~monitorSummary
    if summary~isA(.Directory) then do
      event['FINDING']=.directory~new
      do key over summary~allIndexes
        if summary[key]~isA(.String) | summary[key]==.nil then event['FINDING'][key]=summary[key]
      end
    end
  end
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
    if event~hasIndex('FINDING') then copy['FINDING']=event['FINDING']~copy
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

/* Deterministic Kahn traversal over the requested transitive closure. */
::class RuleDependencyPlan public
::attribute status get
::method init
  expose status ordered nodes edges requirements residual missing
  use strict arg library, targets
  status='OK'
  ordered=.array~new
  nodes=.array~new
  edges=.array~new
  requirements=.directory~new
  residual=.array~new
  missing=.array~new
  if \targets~isA(.Array) then do
    status='INVALID_TARGETS'
    return
  end
  if targets~dimension>1 | targets~items\==targets~size then do
    status='INVALID_TARGETS'
    return
  end
  pending=.array~new
  do id over targets
    if \id~isA(.String) then do
      status='INVALID_TARGETS'
      return
    end
    if \pending~hasItem(id) then pending~append(id)
  end
  i=1
  do while i<=pending~items
    id=pending[i];i+=1
    rule=library~rule(id)
    if rule==.nil then do
      missing~append(id)
      iterate
    end
    nodes~append(id)
    deps=library~prerequisites(id)
    requirements[id]=deps
    do prior over deps
      edges~append(.array~of(prior,id,'REQUIRES'))
      if \pending~hasItem(prior) then pending~append(prior)
    end
  end
  nodes~sort
  if missing~items>0 then do
    status='UNKNOWN_RULE'
    return
  end
  /* Queue-free topological order, lexically smallest currently ready node. */
  done=.set~new
  do while ordered~items<nodes~items
    chosen=.nil
    do id over nodes
      if done~hasItem(id) then iterate
      ready=.true
      do prior over requirements[id]
        if \done~hasItem(prior) then ready=.false
      end
      if ready then do
        chosen=id
        leave
      end
    end
    if chosen==.nil then do
      status='CYCLE'
      do id over nodes
        if \done~hasItem(id) then residual~append(id)
      end
      ordered=.array~new
      return
    end
    ordered~append(chosen)
    done~put(chosen)
  end
::method order
  expose ordered
  return ordered~copy
::method prerequisites
  expose requirements
  use strict arg id
  if \requirements~hasIndex(id) then return .array~new
  return requirements[id]~copy
::method residual
  expose residual
  return residual~copy
::method missing
  expose missing
  return missing~copy
::method graph
  expose nodes edges
  g=.directory~new
  g['NODES']=.array~new
  g['EDGES']=.array~new
  do id over nodes
    g['NODES']~append(.array~of(id,'RULE',id))
  end
  do e over edges
    g['EDGES']~append(e~copy)
  end
  return g
