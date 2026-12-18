/* Architecture: Tom Dyer. Implementation: ChatGPT. Native normative profile,
   not LegalRuleML, RuleSpeak or a legal compliance certification. */
::requires 'feel_rules.cls'
::class NormativeFinding public
::attribute modality get
::attribute action get
::attribute state get
::attribute asOf get
::attribute effectiveFrom get
::attribute effectiveUntil get
::attribute due get
::attribute observed get
::attribute applicable get
::attribute violation get
::method init
  expose modality action state asOf effectiveFrom effectiveUntil due observed applicable violation
  use strict arg modality,action,state,asOf,effectiveFrom,effectiveUntil,due=.nil,observed=.nil
  applicable=.true
  if .array~of('INACTIVE','NOT_APPLICABLE','EXCUSED')~hasItem(state) then applicable=.false
  violation=(state=='VIOLATED')

::class NormativeResult public subclass RuleResult
::method monitorSummary
  f=self~value
  d=.directory~new
  d['MODALITY']=f~modality
  d['ACTION']=f~action
  d['STATE']=f~state
  d['ASOF']=f~asOf
  d['DUE']=f~due
  d['VIOLATION']=f~violation
  return d

::class NormativeRulePlugin public subclass FeelDecisionPlugin
::method language
  return 'NORMATIVE'
::method version
  return 'snapshot-1'
::method describe
  d=.directory~new
  d['LANGUAGE']=self~language
  d['VERSION']=self~version
  d['CONTRACT']='1'
  d['IMPLEMENTATION']='0.1-dev8'
  d['GRAMMAR']='(oblige|permit|prohibit) action from date until date asof path when (path|always) unless (path|never) [by date] [observed path]'
  d['KEYWORDS']=.array~of('oblige','permit','prohibit','from','until','asof','when','always','unless','never','by','observed')
  d['CAPABILITIES']=.array~of('VALIDATION','COMPLETION','STATIC_GRAPH','EVALUATION_TRACE','TOKENS','SOURCE_MAP','NORMATIVE_FINDING')
  return d
::method validDate private
  use strict arg v
  signal on syntax name bad
  if v~length\==8 | v~verify('0123456789')>0 then return .false
  return date('S',v,'S')==v
bad:
  return .false
::method validName private
  use strict arg v
  letters='ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz_'
  if v=='' | v~left(1)~verify(letters)>0 then return .false
  return v~verify(letters||'0123456789')==0
::method vocabulary private
  use strict arg b
  paths=.array~new
  do p over b~paths
    if p=='' | p~left(1)=='.' | p~right(1)=='.' | p~pos('..')>0 then iterate
    valid=.true
    do part over p~makeArray('.')
      if \self~validName(part) | self~describe['KEYWORDS']~hasItem(part) then valid=.false
    end
    if valid then paths~append(p)
  end
  return paths
::method expected
  use strict arg i,b,mode=''
  select
    when i==1 then return .array~of('oblige','permit','prohibit')
    when i==2 then return .array~of('<action>')
    when i==3 then return .array~of('from')
    when i==4 | i==6 then return .array~of('<date>')
    when i==5 then return .array~of('until')
    when i==7 then return .array~of('asof')
    when i==8 then return self~vocabulary(b)
    when i==9 then return .array~of('when')
    when i==10 then do
      a=self~vocabulary(b);a~append('always');return a
    end
    when i==11 then return .array~of('unless')
    when i==12 then do
      a=self~vocabulary(b);a~append('never');return a
    end
    when mode=='oblige' & i==13 then return .array~of('by')
    when mode=='oblige' & i==14 then return .array~of('<date>')
    when mode=='oblige' & i==15 then return .array~of('observed')
    when mode=='oblige' & i==16 then return self~vocabulary(b)
    when mode=='prohibit' & i==13 then return .array~of('observed')
    when mode=='prohibit' & i==14 then return self~vocabulary(b)
    otherwise return .array~new
  end
::method validate
  use strict arg source,b
  tokens=self~lex(source)
  mode='';needed=12
  if tokens~items>0 then do
    mode=tokens[1][2]
    if mode=='oblige' then needed=16
    if mode=='prohibit' then needed=14
  end
  do i=1 to tokens~items
    t=tokens[i];v=t[2];expected=self~expected(i,b,mode)
    if i>needed then return .RuleDiagnostic~new('INVALID','TRAILING_TOKEN',t[3],t[4],.array~new,tokens)
    valid=expected~hasItem(v)
    if i==2 then valid=self~validName(v) & \self~describe['KEYWORDS']~hasItem(v)
    if expected~hasItem('<date>') then valid=self~validDate(v)
    if \valid then return .RuleDiagnostic~new('INVALID','UNEXPECTED_TOKEN',t[3],t[4],expected,tokens)
    if i==6 then do
      if v<tokens[4][2] then return .RuleDiagnostic~new('INVALID','REVERSED_WINDOW',t[3],t[4],expected,tokens)
    end
    if mode=='oblige' & i==14 then do
      if v<tokens[4][2] | v>tokens[6][2] then return .RuleDiagnostic~new('INVALID','DEADLINE_OUTSIDE_WINDOW',t[3],t[4],expected,tokens)
    end
  end
  if tokens~items<needed then return .RuleDiagnostic~new('INCOMPLETE','MISSING_TOKEN',source~length+1,0,self~expected(tokens~items+1,b,mode),tokens)
  return .RuleDiagnostic~new('VALID','OK',source~length+1,0,.array~new,tokens)
::method complete
  use strict arg source,cursor,b
  if \cursor~datatype('W') then return .nil
  if cursor<1 | cursor>source~length+1 then return .nil
  c=.directory~new;c['START']=cursor;c['LENGTH']=0;c['ITEMS']=.array~new;c['CANDIDATES']=.array~new
  prefix=''
  do t over self~lex(source)
    if cursor>=t[3] & cursor<=t[3]+t[4] then do
      c['START']=t[3];c['LENGTH']=t[4];prefix=source~substr(t[3],cursor-t[3]);leave
    end
  end
  v=self~validate(source~left(c['START']-1),b)
  if v~status=='INVALID' then return c
  do item over v~expected
    placeholder=.array~of('<action>','<date>')~hasItem(item)
    if placeholder | item~left(prefix~length)==prefix then do
      c['ITEMS']~append(item)
      candidate=.directory~new
      candidate['LABEL']=item;candidate['INSERT']=item;candidate['KIND']='TOKEN'
      if placeholder then do
        candidate['INSERT']=.nil;candidate['KIND']='PLACEHOLDER'
      end
      c['CANDIDATES']~append(candidate)
    end
  end
  return c
::method graph
  use strict arg v
  if v~status\=='VALID' then return .nil
  t=v~tokens;mode=t[1][2]
  g=.directory~new;g['NODES']=.array~new;g['EDGES']=.array~new;g['SPANS']=.directory~new
  specs=.array~of(.array~of('ASOF',8,8),.array~of('WINDOW',3,6),.array~of('CONDITION',9,10),.array~of('EXCEPTION',11,12))
  if mode=='oblige' then specs~append(.array~of('DEADLINE',13,14))
  if mode\=='permit' then specs~append(.array~of('OBSERVED',t~items-1,t~items))
  specs~append(.array~of('OUTCOME',1,2))
  prior=''
  do s over specs
    label=''
    do i=s[2] to s[3]
      label=label t[i][2]
    end
    g['NODES']~append(.array~of(s[1],label~strip))
    g['SPANS'][s[1]]=.array~of(t[s[2]][3],t[s[3]][3]+t[s[3]][4]-t[s[2]][3])
    if prior\=='' then g['EDGES']~append(.array~of(prior,s[1],'CONTINUE'))
    prior=s[1]
  end
  do n over .array~of('WINDOW','CONDITION','EXCEPTION')
    if g['EDGES']~items>0 then g['EDGES']~append(.array~of(n,'OUTCOME','STOP'))
  end
  return g
::method evaluate
  use strict arg rule,v,objects,b
  numeric digits 34
  t=v~tokens;mode=t[1][2];action=t[2][2];start=t[4][2];finish=t[6][2]
  due=.nil;observed=.nil;trace=.array~of('ASOF')
  if mode=='oblige' then due=t[14][2]
  x=b~examine(t[8][2],objects)
  if x[1]\=='OK' then return self~failure(rule,x,trace)
  today=x[2]
  if \self~validDate(today) then return self~failure(rule,.array~of('ERROR','INVALID_ASOF'),trace)
  trace~append('WINDOW')
  state='INACTIVE'
  if today>=start & today<=finish then do
    trace~append('CONDITION')
    state='NOT_APPLICABLE'
    flag=.true
    if t[10][2]\=='always' then do
      x=self~flag(t[10][2],objects,b)
      if x[1]\=='OK' then return self~failure(rule,x,trace)
      flag=x[2]
    end
    if flag then do
      trace~append('EXCEPTION');state='EXCUSED';except=.false
      if t[12][2]\=='never' then do
        x=self~flag(t[12][2],objects,b)
        if x[1]\=='OK' then return self~failure(rule,x,trace)
        except=x[2]
      end
      if \except then do
        state='PERMITTED'
        if mode\=='permit' then do
          if mode=='oblige' then trace~append('DEADLINE')
          trace~append('OBSERVED')
          x=b~examine(t[t~items][2],objects)
          if x[1]\=='OK' then return self~failure(rule,x,trace)
          observed=x[2]
          if observed\=='0' then do
            if \self~validDate(observed) then return self~failure(rule,.array~of('ERROR','INVALID_OBSERVATION_DATE'),trace)
            if observed>today then return self~failure(rule,.array~of('ERROR','FUTURE_OBSERVATION'),trace)
          end
          relevant=(observed\=='0' & observed>=start)
          if mode=='prohibit' then do
            state='PROHIBITED'
            if relevant then state='VIOLATED'
          end
          else do
            state='PENDING'
            if relevant then do
              state='FULFILLED'
              if observed>due then state='VIOLATED'
            end
            else if today>due then state='VIOLATED'
          end
        end
      end
    end
  end
  trace~append('OUTCOME')
  finding=.NormativeFinding~new(mode,action,state,today,start,finish,due,observed)
  return .NormativeResult~new(rule,'OK',finding,trace)
::method flag private
  use strict arg path,objects,b
  x=b~examine(path,objects)
  if x[1]\=='OK' then return x
  if x[2]\=='0' & x[2]\=='1' then return .array~of('ERROR','INVALID_FLAG')
  return .array~of('OK',x[2])
::method failure private
  use strict arg rule,x,trace
  trace~append(x[2])
  return .RuleResult~new(rule,x[1],.nil,trace)
