/* Architecture Tom Dyer; implementation ChatGPT. Restricted FEEL profile. */
::requires 'business_rules.cls'
::class FeelDecisionPlugin public
::method language
  return 'FEEL'
::method version
  return '1.5-profile1'
::method describe
  d = .directory~new
  d['LANGUAGE'] = self~language
  d['VERSION'] = self~version
  d['IMPLEMENTATION'] = '0.1-dev2'
  d['CONTRACT'] = '1'
  d['GRAMMAR'] = 'if path comparison decimal then literal else literal'
  d['KEYWORDS'] = .array~of('if','then','else','true','false')
  d['CAPABILITIES'] = .array~of('VALIDATION','COMPLETION','STATIC_GRAPH','EVALUATION_TRACE','TOKENS','SOURCE_MAP')
  return d
::method lex
  use strict arg source
  a = .array~new
  i = 1
  do while i <= source~length
    ch = source~substr(i,1)
    if pos(ch,' ' || '090A0D'x) > 0 then do
      i += 1
      iterate
    end
    s = i
    kind = 'WORD'
    select
      when ch == '"' then do
        kind = 'STRING'
        i += 1
        do while i <= source~length
          c = source~substr(i,1)
          if c == '"' then leave
          if c == '\' | pos(c,'0A0D'x) > 0 then kind = 'BAD_STRING'
          i += 1
        end
        if i > source~length then kind = 'OPEN_STRING'
        else i += 1
      end
      when pos(ch,'<>=!') > 0 then do
        kind = 'OPERATOR'
        i += 1
        if i <= source~length then do
          if source~substr(i,1) == '=' then i += 1
        end
      end
      otherwise do
        i += 1
        do while i <= source~length
          if pos(source~substr(i,1),' ' || '090A0D'x || '<>=!"') > 0 then leave
          i += 1
        end
      end
    end
    a~append(.array~of(kind,source~substr(s,i-s),s,i-s))
  end
  return a
::method decimal private
  use strict arg value
  if value~left(1) == '-' then value = value~substr(2)
  if value == '' then return .false
  if value~verify('0123456789.') > 0 then return .false
  if value~countStr('.') > 1 then return .false
  if value~left(1) == '.' | value~right(1) == '.' then return .false
  if value~length > 34 then return .false
  return .true
::method expected
  use strict arg i, bindings
  select
    when i = 1 then return .array~of('if')
    when i = 2 then do
      paths = .array~new
      do path over bindings~paths
        if self~validPath(path) then paths~append(path)
      end
      return paths
    end
    when i = 3 then return .array~of('<','<=','=','!=','>=','>')
    when i = 4 then return .array~of('<decimal>')
    when i = 5 then return .array~of('then')
    when i = 6 | i = 8 then return .array~of('true','false','<string>','<decimal>')
    when i = 7 then return .array~of('else')
    otherwise return .array~new
  end
::method validPath private
  use strict arg path
  letters = 'ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz_'
  if path == '' | path~left(1) == '.' | path~right(1) == '.' then return .false
  if path~pos('..') > 0 then return .false
  do part over path~makeArray('.')
    if part~left(1)~verify(letters) > 0 then return .false
    if part~verify(letters || '0123456789') > 0 then return .false
    if self~describe['KEYWORDS']~hasItem(part) then return .false
  end
  return .true
::method validToken private
  use strict arg i,t,b
  v = t[2]
  select
    when i = 4 then return self~decimal(v)
    when i = 6 | i = 8 then return t[1] == 'STRING' | v == 'true' | v == 'false' | self~decimal(v)
    otherwise return self~expected(i,b)~hasItem(v)
  end
::method validate
  use strict arg source,b
  tokens = self~lex(source)
  do i = 1 to tokens~items
    t = tokens[i]
    if t[1] == 'OPEN_STRING' & (i = 6 | i = 8) then return .RuleDiagnostic~new('INCOMPLETE','OPEN_STRING',t[3],t[4],self~expected(i,b),tokens)
    if i > 8 then return .RuleDiagnostic~new('INVALID','TRAILING_TOKEN',t[3],t[4],.array~new,tokens)
    if \self~validToken(i,t,b) then return .RuleDiagnostic~new('INVALID','UNEXPECTED_TOKEN',t[3],t[4],self~expected(i,b),tokens)
  end
  if tokens~items < 8 then return .RuleDiagnostic~new('INCOMPLETE','MISSING_TOKEN',source~length+1,0,self~expected(tokens~items+1,b),tokens)
  return .RuleDiagnostic~new('VALID','OK',source~length+1,0,.array~new,tokens)
::method complete
  use strict arg source,cursor,b
  if \cursor~datatype('W') then return .nil
  if cursor < 1 | cursor > source~length+1 then return .nil
  c = .directory~new
  c['START'] = cursor
  c['LENGTH'] = 0
  c['ITEMS'] = .array~new
  c['CANDIDATES'] = .array~new
  prefix = ''
  tokens = self~lex(source)
  do idx = 1 to tokens~items
    t = tokens[idx]
    if cursor == t[3]+t[4] & idx < tokens~items then do
      if tokens[idx+1][3] == cursor then iterate
    end
    if cursor >= t[3] & cursor <= t[3]+t[4] then do
      c['START'] = t[3]
      c['LENGTH'] = t[4]
      prefix = source~substr(t[3],cursor-t[3])
      leave
    end
  end
  v = self~validate(source~left(c['START']-1),b)
  if v~status == 'INVALID' then return c
  do item over v~expected
    placeholder = .array~of('<decimal>','<string>')~hasItem(item)
    if placeholder | item~left(prefix~length) == prefix then do
      c['ITEMS']~append(item)
      candidate = .directory~new
      candidate['LABEL'] = item
      candidate['INSERT'] = item
      candidate['KIND'] = 'TOKEN'
      if placeholder then do
        candidate['INSERT'] = .nil
        candidate['KIND'] = 'PLACEHOLDER'
      end
      c['CANDIDATES']~append(candidate)
    end
  end
  return c
::method graph
  use strict arg v
  if v~status \== 'VALID' then return .nil
  t = v~tokens
  g = .directory~new
  g['NODES'] = .array~of(.array~of('input',t[2][2]),.array~of('predicate',t[3][2] t[4][2]),.array~of('yes',t[6][2]),.array~of('no',t[8][2]))
  g['EDGES'] = .array~of(.array~of('input','predicate','value'),.array~of('predicate','yes','true'),.array~of('predicate','no','false'))
  g['SPANS'] = .directory~new
  g['SPANS']['INPUT'] = .array~of(t[2][3],t[2][4])
  g['SPANS']['PREDICATE'] = .array~of(t[3][3],t[4][3]+t[4][4]-t[3][3])
  g['SPANS']['YES'] = .array~of(t[6][3],t[6][4])
  g['SPANS']['NO'] = .array~of(t[8][3],t[8][4])
  return g
::method evaluate
  use strict arg rule,v,objects,b
  numeric digits 34
  t = v~tokens
  observed = b~examine(t[2][2],objects)
  if observed[1] \== 'OK' then return .RuleResult~new(rule,observed[1],.nil,.array~of(observed[2],t[2][2]))
  x = observed[2]
  if \self~decimal(x) then return .RuleResult~new(rule,'ERROR',.nil,.array~of('NUMBER_OUTSIDE_PROFILE'))
  y = t[4][2]
  select
    when t[3][2] == '<' then hit = x < y
    when t[3][2] == '<=' then hit = x <= y
    when t[3][2] == '=' then hit = x = y
    when t[3][2] == '!=' then hit = x \= y
    when t[3][2] == '>=' then hit = x >= y
    when t[3][2] == '>' then hit = x > y
  end
  if hit then n = 6
  else n = 8
  value = t[n][2]
  if t[n][1] == 'STRING' then value = value~substr(2,value~length-2)
  else if value == 'true' then value = .true
  else if value == 'false' then value = .false
  return .RuleResult~new(rule,'OK',value,.array~of('input','predicate',word('no yes',hit+1)))
