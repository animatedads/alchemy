/* Architecture Tom Dyer; implementation ChatGPT. Restricted FEEL expression profile. */
::requires 'feel_rules.cls'
::class FeelExpressionPlugin public subclass FeelDecisionPlugin
::method version
  return '1.5-profile2'
::method describe
  d = self~describe:super
  d['VERSION'] = self~version
  d['IMPLEMENTATION'] = '0.1-dev3'
  d['GRAMMAR'] = 'conditional | boolean | comparison | arithmetic | scalar | path | abs(expression) | not(expression) | (expression)'
  d['KEYWORDS'] = .array~of('if','then','else','true','false','and','or','not','abs')
  d['CAPABILITIES']~append('TYPED_AST')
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
      when pos(ch,'<>=!+-*/(),') > 0 then do
        kind = 'OPERATOR'
        i += 1
        if i <= source~length & pos(ch,'<>!') > 0 then do
          if source~substr(i,1) == '=' then i += 1
        end
      end
      otherwise do
        i += 1
        do while i <= source~length
          if pos(source~substr(i,1),' ' || '090A0D'x || '<>=!+-*/(),"') > 0 then leave
          i += 1
        end
      end
    end
    a~append(.array~of(kind,source~substr(s,i-s),s,i-s))
  end
  return a
::method validate
  use strict arg source,b
  if source~length > 8192 then return .RuleDiagnostic~new('INVALID','SOURCE_LIMIT',1,source~length,.array~new,.array~new)
  tokens = self~lex(source)
  if tokens~items > 256 then return .RuleDiagnostic~new('INVALID','TOKEN_LIMIT',1,source~length,.array~new,tokens)
  return .FeelExpressionParser~new(source,tokens,b)~parse
::method complete
  use strict arg source,cursor,b
  if source~length > 8192 then return .nil
  c=self~complete:super(source,cursor,b)
  if c==.nil then return c
  before=source~left(c['START']-1)
  items=.array~new
  candidates=.array~new
  do candidate over c['CANDIDATES']
    insert=candidate['INSERT']
    if insert==.nil then do
      if candidate['LABEL']=='<decimal>' then insert='1'
      else insert='"text"'
    end
    v=self~validate(before||insert,b)
    if v~status\=='INVALID' then do
      items~append(candidate['LABEL'])
      candidates~append(candidate)
    end
  end
  c['ITEMS']=items
  c['CANDIDATES']=candidates
  return c
::method graph
  use strict arg v
  if v~status \== 'VALID' then return .nil
  g = .directory~new
  g['NODES'] = .array~new
  g['EDGES'] = .array~new
  g['SPANS'] = .directory~new
  self~graphNode(v~root,g)
  return g
::method graphNode private
  use strict arg n,g
  g['NODES']~append(.array~of(n~id,n~label))
  g['SPANS'][n~id] = .array~of(n~start,n~length)
  do i = 1 to n~children~items
    child = n~children[i]
    edge = i
    if n~op == 'if' then edge = word('condition true false',i)
    g['EDGES']~append(.array~of(n~id,child~id,edge))
    self~graphNode(child,g)
  end
::method evaluate
  use strict arg rule,v,objects,b
  trace = .array~new
  if v~status \== 'VALID' then return .RuleResult~new(rule,'INVALID',.nil,trace)
  r = self~runNode(v~root,objects,b,trace)
  return .FeelTypedResult~new(rule,r[1],r[2],trace,v~root~kind)
::method runNode private
  use strict arg n,objects,b,trace
  numeric digits 34
  signal on syntax name failed
  trace~append(n~id)
  op = n~op
  if op == 'literal' then return .array~of('OK',n~value)
  if op == 'path' then do
    r = b~examine(n~value,objects)
    if r[1] \== 'OK' then return .array~of(r[1],.nil)
    if \r[2]~datatype('N') then return .array~of('ERROR',.nil)
    return r
  end
  a = self~runNode(n~children[1],objects,b,trace)
  if a[1] \== 'OK' then return a
  x = a[2]
  select
    when op == 'if' then return self~runNode(n~children[2 + (\x)],objects,b,trace)
    when op == 'group' then return a
    when op == 'negate' then return .array~of('OK',-x)
    when op == 'abs' then return .array~of('OK',abs(x))
    when op == 'not' then return .array~of('OK',\x)
    when op == 'and' then do
      if \x then return .array~of('OK',.false)
    end
    when op == 'or' then do
      if x then return .array~of('OK',.true)
    end
    otherwise nop
  end
  a = self~runNode(n~children[2],objects,b,trace)
  if a[1] \== 'OK' then return a
  y = a[2]
  select
    when op == '+' then z = x+y
    when op == '-' then z = x-y
    when op == '*' then z = x*y
    when op == '/' then do
      if y = 0 then return .array~of('ERROR',.nil)
      z = x/y
    end
    when op == 'and' then z = x & y
    when op == 'or' then z = x | y
    when op == '=' then do
      if n~children[1]~kind == 'NUMBER' then z = x = y
      else z = x == y
    end
    when op == '!=' then do
      if n~children[1]~kind == 'NUMBER' then z = x \= y
      else z = x \== y
    end
    when op == '<' then z = x < y
    when op == '<=' then z = x <= y
    when op == '>' then z = x > y
    when op == '>=' then z = x >= y
    otherwise return .array~of('ERROR',.nil)
  end
  return .array~of('OK',z)
failed:
  return .array~of('ERROR',.nil)

::class FeelTypedResult public subclass RuleResult
::attribute valueKind get
::method init
  expose valueKind
  use strict arg rule,status,value,trace,valueKind
  self~init:super(rule,status,value,trace)

::class FeelExpressionValidation subclass RuleDiagnostic
::attribute root get
::method init
  expose root
  use strict arg status,code,start,length,expected,tokens,root=.nil
  self~init:super(status,code,start,length,expected,tokens)

::class FeelExpressionNode
::attribute id get
::attribute op get
::attribute kind get
::attribute value get
::attribute label get
::attribute start get
::attribute length get
::attribute children get
::method init
  expose id op kind value label start length children
  use strict arg id,op,kind,value,label,start,length,children

::class FeelExpressionParser
::method init
  expose source tokens bindings idx issue depth serial
  use strict arg source,tokens,bindings
  idx=1; issue=.nil; depth=0; serial=0
::method parse
  expose source tokens idx issue
  root=self~expression
  if issue \== .nil then return issue
  if idx <= tokens~items then do
    self~fail('TRAILING_TOKEN',.array~new)
    return issue
  end
  return .FeelExpressionValidation~new('VALID','OK',source~length+1,0,self~operators(root~kind),tokens,root)
::method peek
  expose idx tokens
  if idx > tokens~items then return ''
  return tokens[idx][2]
::method take
  expose idx tokens
  t=tokens[idx]; idx+=1
  return t
::method fail
  expose issue tokens source idx
  use strict arg code,expected
  if issue \== .nil then return .nil
  if idx > tokens~items then issue=.FeelExpressionValidation~new('INCOMPLETE',code,source~length+1,0,expected,tokens)
  else do
    t=tokens[idx]
    status='INVALID'
    if t[1]=='OPEN_STRING' then status='INCOMPLETE'
    issue=.FeelExpressionValidation~new(status,code,t[3],t[4],expected,tokens)
  end
  return .nil
::method expect
  use strict arg word,extra=.nil
  if self~peek == word then return self~take
  a=.array~of(word)
  if extra \== .nil then do item over extra
    a~append(item)
  end
  return self~fail('EXPECTED_TOKEN',a)
::method operators
  use strict arg kind
  select
    when kind=='NUMBER' then return .array~of('+','-','*','/','<','<=','>','>=','=','!=')
    when kind=='BOOLEAN' then return .array~of('and','or','=','!=')
    otherwise return .array~of('=','!=')
  end
::method operands
  expose bindings
  a=.array~of('if','true','false','not','abs','(','-','<decimal>','<string>')
  do p over bindings~paths
    if self~validPath(p) then a~append(p)
  end
  return a
::method validPath
  use strict arg p
  letters='ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz_'
  if p=='' | p~left(1)=='.' | p~right(1)=='.' | p~pos('..')>0 then return .false
  do part over p~makeArray('.')
    if part~left(1)~verify(letters)>0 | part~verify(letters||'0123456789')>0 then return .false
    if .array~of('if','then','else','true','false','and','or','abs','not')~hasItem(part) then return .false
  end
  return .true
::method expression
  expose depth issue
  depth+=1
  if depth>32 then return self~fail('DEPTH_LIMIT',.array~new)
  if self~peek=='if' then do
    t=self~take
    c=self~expression
    if c==.nil then return .nil
    if c~kind \== 'BOOLEAN' then do
      if self~peek=='' then return self~fail('BOOLEAN_REQUIRED',self~operators(c~kind))
      return self~typeError('BOOLEAN_REQUIRED',c)
    end
    if self~expect('then',self~operators(c~kind))==.nil then return .nil
    a=self~expression
    if a==.nil then return .nil
    if self~expect('else',self~operators(a~kind))==.nil then return .nil
    b=self~expression
    if b==.nil then return .nil
    if a~kind \== b~kind then return self~typeError('BRANCH_TYPE',b)
    n=self~node('if',a~kind,.nil,'if',t[3],b~start+b~length-t[3],.array~of(c,a,b))
  end
  else n=self~binary(1)
  depth-=1
  return n
::method precedence
  use strict arg op
  select
    when op=='or' then return 1
    when op=='and' then return 2
    when .array~of('<','<=','>','>=','=','!=')~hasItem(op) then return 3
    when op=='+' | op=='-' then return 4
    when op=='*' | op=='/' then return 5
    otherwise return 0
  end
::method binary
  use strict arg minimum
  left=self~primary
  if left==.nil then return .nil
  do while self~precedence(self~peek)>=minimum
    t=self~take; op=t[2]; p=self~precedence(op)
    right=self~binary(p+1)
    if right==.nil then return .nil
    kind='BOOLEAN'
    select
      when p<=2 then do
        if left~kind \== 'BOOLEAN' then return self~typeError('BOOLEAN_REQUIRED',left)
        if right~kind \== 'BOOLEAN' then do
          if self~peek=='' then return self~fail('BOOLEAN_REQUIRED',self~operators(right~kind))
          return self~typeError('BOOLEAN_REQUIRED',right)
        end
      end
      when p==3 then do
        if left~kind \== right~kind then return self~typeError('COMPARISON_TYPE',right)
        if op\=='=' & op\=='!=' & left~kind\=='NUMBER' then return self~typeError('NUMBER_REQUIRED',left)
      end
      otherwise do
        if left~kind\=='NUMBER' | right~kind\=='NUMBER' then return self~typeError('NUMBER_REQUIRED',right)
        kind='NUMBER'
      end
    end
    left=self~node(op,kind,.nil,op,left~start,right~start+right~length-left~start,.array~of(left,right))
  end
  return left
::method primary
  expose tokens idx bindings depth
  if idx>tokens~items then return self~fail('OPERAND_REQUIRED',self~operands)
  t=tokens[idx]; v=t[2]; s=t[3]; k=t[4]
  if v=='-' then do
    self~take
    depth+=1
    if depth>32 then return self~fail('DEPTH_LIMIT',.array~new)
    n=self~primary
    depth-=1
    if n==.nil then return .nil
    if n~kind\=='NUMBER' then return self~typeError('NUMBER_REQUIRED',n)
    return self~node('negate','NUMBER',.nil,'-',s,n~start+n~length-s,.array~of(n))
  end
  if v=='(' | v=='abs' | v=='not' then do
    self~take
    if v\=='(' then if self~expect('(')==.nil then return .nil
    n=self~expression
    if n==.nil then return .nil
    close=self~expect(')',self~operators(n~kind))
    if close==.nil then return .nil
    if v=='(' then return self~node('group',n~kind,.nil,'()',s,close[3]+close[4]-s,.array~of(n))
    kind='NUMBER'
    if v=='not' then kind='BOOLEAN'
    if n~kind\==kind then return self~typeError('FUNCTION_ARGUMENT_TYPE',n)
    return self~node(v,kind,.nil,v,s,close[3]+close[4]-s,.array~of(n))
  end
  if t[1]=='STRING' then do
    self~take
    return self~node('literal','STRING',v~substr(2,k-2),v,s,k,.array~new)
  end
  if v=='true' | v=='false' then do
    self~take
    return self~node('literal','BOOLEAN',v=='true',v,s,k,.array~new)
  end
  if v~verify('0123456789.')==0 & v~countStr('.')<=1 & v~left(1)\=='.' & v~right(1)\=='.' & k<=34 then do
    self~take
    return self~node('literal','NUMBER',v,v,s,k,.array~new)
  end
  if self~validPath(v) & bindings~binding(v)\==.nil then do
    self~take
    return self~node('path','NUMBER',v,v,s,k,.array~new)
  end
  return self~fail('OPERAND_REQUIRED',self~operands)
::method typeError
  expose issue tokens
  use strict arg code,n
  issue=.FeelExpressionValidation~new('INVALID',code,n~start,n~length,.array~new,tokens)
  return .nil
::method node
  expose serial
  use strict arg op,kind,value,label,s,k,children
  serial+=1
  return .FeelExpressionNode~new('N'||serial,op,kind,value,label,s,k,children)
