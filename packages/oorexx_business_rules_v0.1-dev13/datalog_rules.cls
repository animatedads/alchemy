/* Architecture Tom Dyer; implementation ChatGPT. Positive Datalog profile. */
::requires 'business_rules.cls'
::class DatalogPlugin public
::method language
  return 'DATALOG'
::method version
  return 'positive-1'
::method relationProfile
  return .false
::method describe
  d=.directory~new
  d['LANGUAGE']=self~language
  d['VERSION']=self~version
  d['IMPLEMENTATION']='0.1-dev4'
  d['CONTRACT']='candidate-1'
  d['GRAMMAR']='external predicate. | atom. | atom :- atom (, atom)*. | ?- atom.'
  d['KEYWORDS']=.array~of('external',':-','?-','(',')',',','.')
  d['CAPABILITIES']=.array~of('VALIDATION','COMPLETION','STATIC_GRAPH','INFERENCE','PROOF_GRAPH','SOURCE_TOKENS','STRUCTURED_COMPLETION')
  return d
::method lex
  use strict arg s
  output=.array~new
  do t over self~tokenize(s)
    text=t[1]
    select
      when self~describe['KEYWORDS']~hasItem(text) then kind='KEYWORD'
      when text~verify('0123456789')=0 then kind='INTEGER'
      when text~left(1)~verify('ABCDEFGHIJKLMNOPQRSTUVWXYZ')=0 then kind='VARIABLE'
      otherwise kind='IDENTIFIER'
    end
    output~append(.array~of(kind,text,t[2],t[3]))
  end
  return output
::method tokenize private
  use strict arg s
  a=.array~new
  i=1
  do while i<=s~length
    c=s~substr(i,1)
    if pos(c,' '||'090A0D'x)>0 then do
      i+=1
      iterate
    end
    start=i
    if s~substr(i,2)==':-' | s~substr(i,2)=='?-' then i+=2
    else if pos(c,'(),.')>0 then i+=1
    else do
      i+=1
      do while i<=s~length
        if pos(s~substr(i,1),' '||'090A0D'x||'(),.:?')>0 then leave
        i+=1
      end
    end
    a~append(.array~of(s~substr(start,i-start),start,i-start))
  end
  return a
::method validate
  use strict arg s,b
  if s~length>8192 then return .RuleDiagnostic~new('INVALID','SOURCE_LIMIT',1,s~length,.array~new,.array~new)
  t=self~tokenize(s)
  if t~items>1024 then return .RuleDiagnostic~new('INVALID','TOKEN_LIMIT',1,s~length,.array~new,t)
  return .DatalogParser~new(s,t,b,self~relationProfile)~parse
::method complete
  use strict arg s,cursor,b
  if \cursor~datatype('W') then return .nil
  if cursor<1 | cursor>s~length+1 | s~length>8192 then return .nil
  start=cursor
  alphabet='ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789_'
  do while start>1
    if pos(s~substr(start-1,1),alphabet)=0 then leave
    start-=1
  end
  finish=cursor
  do while finish<=s~length
    if pos(s~substr(finish,1),alphabet)=0 then leave
    finish+=1
  end
  prefix=s~substr(start,cursor-start)
  v=self~validate(s~left(start-1),b)
  c=.directory~new
  c['START']=start
  c['LENGTH']=finish-start
  c['ITEMS']=.array~new
  c['CANDIDATES']=.array~new
  if v~status=='INVALID' then return c
  do item over v~expected
    if item~left(1)=='<' | prefix=='' | item~left(prefix~length)==prefix then do
      c['ITEMS']~append(item)
      candidate=.directory~new
      candidate['LABEL']=item
      candidate['INSERT']=item
      candidate['KIND']='TOKEN'
      if item~left(1)=='<' then do
        candidate['INSERT']=.nil
        candidate['KIND']='PLACEHOLDER'
      end
      c['CANDIDATES']~append(candidate)
    end
  end
  return c
::method graph
  use strict arg v
  if v~status\=='VALID' then return .nil
  g=.directory~new
  g['NODES']=.array~new
  g['EDGES']=.array~new
  g['SPANS']=.directory~new
  do clause over v~clauses
    id=clause['ID']
    g['NODES']~append(.array~of(id,clause['HEAD'][1]))
    g['SPANS'][id]=clause['SPAN']~copy
  end
  do clause over v~clauses
    do atom over clause['BODY']
      do producer over v~clauses
        if producer['HEAD'][1]==atom[1] then g['EDGES']~append(.array~of(producer['ID'],clause['ID'],atom[1]))
      end
    end
  end
  g['NODES']~append(.array~of('query',v~query[1]))
  g['SPANS']['query']=v~querySpan~copy
  do clause over v~clauses
    if clause['HEAD'][1]==v~query[1] then g['EDGES']~append(.array~of(clause['ID'],'query','query'))
  end
  return g
::method evaluate
  use strict arg rule,v,objects,b
  return .DatalogEvaluation~new(rule,v,objects,b)~run

::class DatalogRelationPlugin public subclass DatalogPlugin
::method version
  return 'positive-2'
::method relationProfile
  return .true
::method describe
  d=self~describe:super
  d['IMPLEMENTATION']='0.1-dev5'
  d['CAPABILITIES']~append('NATIVE_RELATIONS')
  return d

::class DatalogValidation subclass RuleDiagnostic
::attribute clauses get
::attribute query get
::attribute querySpan get
::method init
  expose clauses query querySpan
  use strict arg s,t,clauses,query,querySpan
  self~init:super('VALID','OK',s~length+1,0,.array~of(),t)

::class DatalogParser
::method init
  expose source tokens bindings i arities clauses query querySpan diagnostic relationProfile
  use strict arg source,tokens,bindings,relationProfile
  i=1
  arities=.directory~new
  clauses=.array~new
  query=.nil
  querySpan=.nil
  diagnostic=.nil
::method parse
  expose source tokens bindings i arities clauses query querySpan diagnostic relationProfile
  signal on syntax name failed
  do while i<=tokens~items
    start=tokens[i][2]
    if self~peek=='?-' then do
      i+=1
      query=self~atom
      self~take('.')
      querySpan=.array~of(start,tokens[i-1][2]+tokens[i-1][3]-start)
      if i<=tokens~items then self~fail('TRAILING_TOKEN',.array~new)
      leave
    end
    c=.directory~new
    c['ID']='c'||(clauses~items+1)
    c['BODY']=.array~new
    c['EXTERNAL']=.false
    c['RELATION']=.false
    if self~peek=='external' then do
      i+=1
      name=self~peek
      choices=bindings~paths
      arity=0
      if relationProfile then do
        do rel over bindings~relationNames
          choices~append(rel)
        end
        arity=bindings~relationArity(name)
      end
      if \self~predicate(name) then self~fail('EXPECTED_PREDICATE',choices)
      if arity=0 & bindings~binding(name)==.nil then self~fail('UNBOUND_EXTERNAL',choices)
      if arity>0 then c['RELATION']=.true
      else arity=1
      i+=1
      self~arity(name,arity)
      terms=.array~new
      do col=1 to arity
        terms~append('X'||col)
      end
      c['HEAD']=.array~of(name,terms)
      c['EXTERNAL']=.true
    end
    else do
      c['HEAD']=self~atom
      if self~peek==':-' then do
        i+=1
        c['BODY']~append(self~atom)
        do while self~peek==','
          i+=1
          c['BODY']~append(self~atom)
        end
      end
      if self~peek=='' & c['BODY']~items==0 then self~fail('MISSING_TOKEN',.array~of('.',':-'))
      if self~peek\=='.' then do
        if c['BODY']~items>0 then self~fail('EXPECTED_TOKEN',.array~of('.',','))
        else self~fail('EXPECTED_TOKEN',.array~of('.',':-'))
      end
      if c['BODY']~items>16 then self~fail('BODY_LIMIT',.array~new)
      vars=.set~new
      do atom over c['BODY']
        do term over atom[2]
          if self~variable(term) then vars~put(term)
        end
      end
      do term over c['HEAD'][2]
        if self~variable(term) & \vars~hasIndex(term) then self~fail('UNSAFE_HEAD',.array~new)
      end
    end
    if self~peek=='' & \c['EXTERNAL'] & c['BODY']~items==0 then self~fail('MISSING_TOKEN',.array~of('.',':-'))
    self~take('.')
    c['SPAN']=.array~of(start,tokens[i-1][2]+tokens[i-1][3]-start)
    clauses~append(c)
  end
  if query==.nil then do
    choices=arities~allIndexes~sort
    choices~append('?-')
    choices~append('external')
    choices~append('<predicate>')
    self~fail('QUERY_REQUIRED',choices)
  end
  return .DatalogValidation~new(source,tokens,clauses,query,querySpan)
failed:
  if diagnostic==.nil then raise propagate
  return diagnostic
::method peek private
  expose i tokens
  if i>tokens~items then return ''
  return tokens[i][1]
::method take private
  expose i
  use strict arg word
  if self~peek\==word then self~fail('EXPECTED_TOKEN',.array~of(word))
  i+=1
::method fail private
  expose i source tokens diagnostic
  use strict arg code,expected
  if i>tokens~items then diagnostic=.RuleDiagnostic~new('INCOMPLETE',code,source~length+1,0,expected,tokens)
  else diagnostic=.RuleDiagnostic~new('INVALID',code,tokens[i][2],tokens[i][3],expected,tokens)
  if code=='UNSAFE_HEAD' | code=='ARITY_MISMATCH' | code=='UNBOUND_EXTERNAL' | code=='BODY_LIMIT' then diagnostic=.RuleDiagnostic~new('INVALID',code,1,source~length,expected,tokens)
  raise syntax 93.900 array('DATALOG_PARSE')
::method predicate private
  use strict arg s
  return s\=='' & s\=='external' & s~left(1)~verify('abcdefghijklmnopqrstuvwxyz')=0 & s~verify('abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789_')=0
::method variable private
  use strict arg s
  return s\=='' & s~left(1)~verify('ABCDEFGHIJKLMNOPQRSTUVWXYZ')=0 & s~verify('abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789_')=0
::method arity private
  expose arities
  use strict arg name,n
  if arities~hasIndex(name) then do
    if arities[name]\==n then self~fail('ARITY_MISMATCH',.array~new)
  end
  else arities[name]=n
::method atom private
  expose i arities
  name=self~peek
  if \self~predicate(name) then do
    choices=arities~allIndexes~sort
    choices~append('<predicate>')
    self~fail('EXPECTED_PREDICATE',choices)
  end
  i+=1
  self~take('(')
  a=.array~new
  do forever
    term=self~peek
    if \self~predicate(term) & \self~variable(term) then do
      if term=='' | term~verify('0123456789')\=0 then self~fail('EXPECTED_TERM',.array~of('<constant>','<variable>'))
    end
    a~append(term)
    i+=1
    if self~peek\==',' then leave
    i+=1
  end
  if self~peek\==')' then self~fail('EXPECTED_TOKEN',.array~of(',',')'))
  self~take(')')
  self~arity(name,a~items)
  return .array~of(name,a)

::class DatalogResult public subclass RuleResult
::attribute proof get
::method valueKind
  return 'RELATION'
::method init
  expose proof
  use strict arg rule,status,value,trace,proof
  self~init:super(rule,status,value,trace)

::class DatalogEvaluation
::method init
  expose rule validation objects bindings facts lookup proof trace work
  use strict arg rule,validation,objects,bindings
  facts=.array~new
  lookup=.directory~new
  proof=.directory~new
  proof['NODES']=.array~new
  proof['EDGES']=.array~new
  trace=.array~new
  work=0
::method run
  expose rule validation objects bindings facts lookup proof trace work
  signal on syntax name limited
  do c over validation~clauses
    if c['RELATION'] then do
      v=bindings~examineRelation(c['HEAD'][1],objects)
      if v[1]\=='OK' then return .DatalogResult~new(rule,v[1],.nil,.array~of(c['ID'],v[2]),proof)
      /* Validate every row before adding any external facts. */
      do row over v[2]
        do term over row
          if \self~constant(term) then return .DatalogResult~new(rule,'ERROR',.nil,.array~of(c['ID'],'EXTERNAL_DOMAIN'),proof)
        end
      end
      do row over v[2]
        self~insert(c['HEAD'][1],row,c['ID'],.array~new)
      end
    end
    else if c['EXTERNAL'] then do
      v=bindings~examine(c['HEAD'][1],objects)
      if v[1]\=='OK' then return .DatalogResult~new(rule,v[1],.nil,.array~of(c['ID'],v[2]),proof)
      /* external inputs use the same unsigned integer lexical domain */
      if v[2]=='' | v[2]~verify('0123456789')\=0 then return .DatalogResult~new(rule,'ERROR',.nil,.array~of(c['ID'],'EXTERNAL_DOMAIN'),proof)
      self~insert(c['HEAD'][1],.array~of(v[2]),c['ID'],.array~new)
    end
    else if c['BODY']~items==0 then self~insert(c['HEAD'][1],c['HEAD'][2],c['ID'],.array~new)
  end
  do forever
    before=facts~items
    do c over validation~clauses
      if c['BODY']~items==0 then iterate
      self~join(c,1,.directory~new,.array~new)
    end
    if facts~items==before then leave
  end
  answers=.array~new
  proof['ANSWERS']=.array~new
  do f over facts
    env=self~match(validation~query,f,.directory~new)
    if env==.nil then iterate
    answers~append(env)
    proof['ANSWERS']~append(f[3])
  end
  trace~append('query')
  return .DatalogResult~new(rule,'OK',answers,trace,proof)
limited:
  if work<=200000 & facts~items<2048 then raise propagate
  return .DatalogResult~new(rule,'ERROR',.nil,.array~of('INFERENCE_LIMIT'),proof)
::method constant private
  use strict arg t
  if t=='' | t=='external' then return .false
  if t~verify('0123456789')=0 then return .true
  return t~left(1)~verify('abcdefghijklmnopqrstuvwxyz')=0 & t~verify('abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789_')=0
::method insert private
  expose facts lookup proof trace
  use strict arg predicate,terms,clause,parents
  key=predicate
  do t over terms
    key=key||':'||t
  end
  if lookup~hasIndex(key) then return
  if facts~items>=2048 then raise syntax 93.900 array('DATALOG_LIMIT')
  id='f'||(facts~items+1)
  lookup[key]=id
  facts~append(.array~of(predicate,terms~copy,id))
  proof['NODES']~append(.array~of(id,key,clause))
  do parent over parents
    proof['EDGES']~append(.array~of(parent,id,clause))
  end
  if \trace~hasItem(clause) then trace~append(clause)
::method match private
  expose work
  use strict arg atom,f,env
  work+=1
  if work>200000 then raise syntax 93.900 array('DATALOG_LIMIT')
  if atom[1]\==f[1] then return .nil
  if atom[2]~items\==f[2]~items then return .nil
  matched=env~copy
  do j=1 to atom[2]~items
    t=atom[2][j]
    v=f[2][j]
    if t~left(1)~verify('ABCDEFGHIJKLMNOPQRSTUVWXYZ')=0 then do
      if matched~hasIndex(t) then do
        if matched[t]\==v then return .nil
      end
      else matched[t]=v
    end
    else if t\==v then return .nil
  end
  return matched
::method join private
  expose facts
  use strict arg c,index,env,parents
  if index>c['BODY']~items then do
    terms=.array~new
    do t over c['HEAD'][2]
      if env~hasIndex(t) then terms~append(env[t])
      else terms~append(t)
    end
    self~insert(c['HEAD'][1],terms,c['ID'],parents)
    return
  end
  /* snapshot bound: new facts become visible on later joins/rounds */
  do j=1 to facts~items
    f=facts[j]
    next=self~match(c['BODY'][index],f,env)
    if next==.nil then iterate
    p=parents~copy
    p~append(f[3])
    self~join(c,index+1,next,p)
  end

/* Unordered, multiplicity-preserving equality for query binding rows. */
::class DatalogAnswerComparator public
::method matches
  use strict arg expected,actual
  if \expected~isA(.Array) | \actual~isA(.Array) then return .false
  if expected~items\==actual~items then return .false
  used=.set~new
  do row over expected
    if \row~isA(.Directory) then return .false
    found=.false
    do j=1 to actual~items
      if used~hasIndex(j) then iterate
      if self~sameRow(row,actual[j]) then do
        used~put(j)
        found=.true
        leave
      end
    end
    if \found then return .false
  end
  return .true
::method sameRow private
  use strict arg a,b
  if \b~isA(.Directory) then return .false
  if a~items\==b~items then return .false
  do k over a~allIndexes
    if \b~hasIndex(k) then return .false
    if a[k]\==b[k] then return .false
  end
  return .true
