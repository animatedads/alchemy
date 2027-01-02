/* OrphanC.cls - C for the orphan finder, on the Rexxmas C interpreter, which is used unchanged.
 * Architecture: Tom Dyer.  Interpreter: ChatGPT, Claude and Muse (see its README).  This: Claude (Opus 5.6), 2 January 2027.  */
::requires "OrphanCore.cls"
::requires "CInterpreter.cls"

::class OrphanCSurvey public subclass OrphanSurvey
::constant module_version "0.1-dev1"
::constant module_lastChanged "2027-01-02"
::attribute builder private
::method language; return "C"
::method mapOf
  use strict arg text
  e=.OrphanCEngine~new
  tokens=.CLexer~scan(text,.OrphanHeaderDialect~all,e~dialect~macroTable,0,e~dialect)
  parser=.CParser~new(tokens,e~dialect); funcs=parser~program
  map=.OrphanMap~new(text); b=.OrphanCBuilder~new(map,funcs); self~builder=b
  do row over b~definitions(tokens)
    parse value row with name from to hidden
    r=.OrphanRoutine~new(name,name,from,to); r~hidden=hidden; r~main=(name=="main")
    do p over funcs[name][2]; r~parameters~append(p[1]); end
    map~addRoutine(r)
  end
  do r over map~routines
    call walkBody b,r,funcs[r~short][3]
  end
  do g over parser~globals; b~references(g,.nil,.nil); end
  return map
::method engineFor private
  use strict arg map,input
  e=.OrphanCEngine~new; e~stepLimit=self~stepLimit; e~input=input
  e~watch(map,self~builder)
  return e
::method runOnce
  use strict arg map,input,force
  e=self~engineFor(map,input); e~force=force
  return self~go(e)
::method callOnce
  use strict arg map,input,routine,values
  e=self~engineFor(map,input); e~insteadOf(routine~short,values)
  return self~go(e)
::method go private
  use strict arg e
  signal on syntax name stopped
  v=e~run(self~source)
  how="no value"
  if v\==.nil then how=v~string
  return .OrphanOutcome~new("RETURNED","returned" how,e~output)
  stopped:
  why=condition("O")~message
  parse var why code ":" .
  code=code~word(1)
  if code=="LIMIT_STEPS" then code="LIMIT"
  return .OrphanOutcome~new(code,why "(line" e~lastLine")",e~output)
::method calledHow; return "called in place of main"
::method cannotCall
  use strict arg r
  do t over r~parameters
    if wordpos(t,self~plain)=0 then return "it takes a" t", which the bench cannot make up: give a driver that calls it"
  end
  return ""
::constant plain "int uint char uchar schar uplainchar short ushort long ulong longlong ulonglong long32 ulong32 const:int"
::method plainValues
  use strict arg r
  values=.array~new
  do r~parameters~items; values~append(1); end
  return values

::class OrphanCBuilder subclass OrphanBuilder
::constant module_version "0.1-dev1"
::constant module_lastChanged "2027-01-02"
::attribute selectorOf get
::method init
  expose funcs selectorOf
  use strict arg map,funcs
  selectorOf=.identityTable~new
  self~init:super(map)
/* name, first line, last line, static - of each function with a body, from the tokens.  Headers have no lines of this file:
   a body that comes from one is left out, because it is not the module's. */
::method definitions
  expose funcs
  use strict arg tokens
  rows=.array~new; depth=0; static=0; i=1
  do while i<=tokens~items
    t=tokens[i]; x=t[2]
    if t[1]=="sym" then do
      if x=="{" then depth=depth+1
      if x=="}" then do; depth=depth-1; if depth=0 then static=0; end
      if x==";" & depth=0 then static=0
    end
    if depth=0 & x=="static" then static=1
    if depth=0 & t[1]=="id" & i<tokens~items then if tokens[i+1][2]=="(" then if funcs~hasIndex(x) then do
      j=self~match(tokens,i+1,"(",")")
      if j>0 & j<tokens~items then if tokens[j+1][2]=="{" then do
        k=self~match(tokens,j+1,"{","}")
        rows~append(x t[3] tokens[k][3] static)
        static=0; i=k+1; iterate
      end
    end
    i=i+1
  end
  return rows
::method match private
  use strict arg tokens,i,open,close
  n=0
  do j=i to tokens~items
    if tokens[j][1]\=="sym" then iterate
    if tokens[j][2]==open then n=n+1
    if tokens[j][2]==close then do; n=n-1; if n=0 then return j; end
  end
  return 0
::method one                                 /* one statement of the tree into an arm */
  use strict arg node,arm,routine,labelled=.false
  kind=node[1]; line=0; tail=node[node~items]
  if tail~isA(.string) then if tail~datatype("W") then line=tail
  select
    when kind=="block" then do
      first=arm~statements~items
      do x over node[2]; self~one(x,arm,routine,labelled); labelled=.false; end
      return
    end
    when kind=="decls" then do; do x over node[2]; self~one(x,arm,routine); end; return; end
    when kind=="typeDecl" then return
    when kind=="empty" & \labelled then return
    when kind=="label" then do; self~one(node[3],arm,routine,.true); return; end
    otherwise nop
  end
  s=self~statement(node,kind,line,arm)
  if labelled then s~labelled=.true
  select
    when kind=="if" then do
      self~references(node[2],routine,s)
      g=self~guardFor(node[2],line)
      self~one(node[3],self~arm("THEN",s,g,.true),routine)
      self~one(node[4],self~arm("ELSE",s,g,.false),routine)
    end
    when kind=="while" then do
      self~references(node[2],routine,s)
      g=self~guardFor(node[2],line)
      self~one(node[3],self~arm("LOOP",s,g,.true),routine)
      if g~constant & node[2][1]=="num" then if node[2][2]\=0 then s~leaves=\self~breaks(node[3])
    end
    when kind=="do" then do
      self~references(node[2],routine,s)
      self~one(node[3],self~arm("BLOCK",s),routine)
    end
    when kind=="for" then do
      self~references(node[3],routine,s)
      if node[4]\==.nil then self~references(node[4],routine,s)
      self~one(node[2],arm,routine)
      g=self~guardFor(node[3],line)
      self~one(node[5],self~arm("LOOP",s,g,.true),routine)
      if node[3][1]=="num" then if node[3][2]\=0 then s~leaves=\self~breaks(node[5])
    end
    when kind=="switch" then do
      self~references(node[2],routine,s)
      self~cases(node,s,routine)
      self~selectorOf[node[2]]=s~id
    end
    when kind=="return" | kind=="goto" | kind=="break" | kind=="continue" then do
      s~leaves=.true
      self~references(node,routine,s)
    end
    otherwise self~references(node,routine,s)
  end
/* each case label begins an arm; what falls through from the case above is the arm of the label it stands behind */
::method cases private
  use strict arg node,s,routine
  values=.table~new
  do c over node[4]; values[c[2]]=c[1]; end
  list=.array~of(node[3]); if node[3][1]=="block" then list=node[3][2]
  arm=.nil; free=0                            /* free: a value that no case has, for the default */
  do v over values~allItems; if v\==.nil then if self~shown(v)~datatype("W") then free=max(free,self~shown(v)+1); end
  do x over list
    text=""; default=.false; pick=""; found=.false; plain=.false
    do while x[1]=="label"
      if values~hasIndex(x[2]) then do
        found=.true
        if values[x[2]]==.nil then default=.true
        else do; if text\=="" then text=text "or "; text=text||self~shown(values[x[2]]); pick=self~shown(values[x[2]]); end
      end
      else plain=.true
      x=x[3]
    end
    if found then do
      if default then arm=self~arm("DEFAULT",s)
      else arm=self~arm("CASE",s,.nil,.true,text)
      if default then pick=free
      if pick~datatype("W") then do; arm~wants=pick; arm~selector=s~id; end
    end
    if arm==.nil then arm=self~arm("BLOCK",s)   /* before the first case: only a goto comes here */
    self~one(x,arm,routine,plain)
  end
::method shown private
  use strict arg v
  if v~isA(.string) then return v
  if v~hasMethod("describe") then return v~describe
  return v~string
::method breaks private                     /* a way out of an endless loop: break, goto */
  use strict arg node
  if \node~isA(.array) then return .false
  if node~items>0 then if node[1]~isA(.string) then if wordpos(node[1],"break goto")>0 then return .true
  do x over node; if x~isA(.array) then if self~breaks(x) then return .true; end
  return .false
::method guardFor private
  expose funcs
  use strict arg node,line
  names=.array~new; flag=.array~of(.false)
  self~operands(node,names,flag)
  return self~guard(node,line,names,flag[1])
::method operands private
  expose funcs
  use strict arg node,names,flag
  if node~items>0 then if node[1]~isA(.string) then do
    if node[1]=="var" then do
      if \funcs~hasIndex(node[2]) & \names~hasItem(node[2]) then names~append(node[2])
      return
    end
    if wordpos(node[1],"call indirect member index stmtexpr va_arg")>0 then flag[1]=.true
    if node[1]=="unary" then if node[2]=="*" then flag[1]=.true
  end
  do x over node; if x~isA(.array) then self~operands(x,names,flag); end
/* every call, and every name of a function that is not a call */
::method references
  expose funcs
  use strict arg node,routine,s
  if \node~isA(.array) then return
  if node~items>1 then if node[1]~isA(.string) & node[2]~isA(.string) then do
    if node[1]=="call" then if funcs~hasIndex(node[2]) then self~map~refer(routine,s,node[2],"CALL")
    if node[1]=="var" then if funcs~hasIndex(node[2]) then self~map~refer(routine,s,node[2],"ADDRESS")
  end
  do x over node; if x~isA(.array) then self~references(x,routine,s); end

::routine walkBody
  use strict arg b,r,body
  b~one(body,b~begin(r),r)

/* The interpreter with two of its methods listened to.  A function's tree is met when the function is first entered; it is then
   walked as the map was, which gives its statements their numbers. */
::class OrphanCEngine subclass CEngine
::constant module_version "0.1-dev1"
::constant module_lastChanged "2027-01-02"
::attribute force
::method init
  expose watching force instead
  watching=.false; force=.nil; instead=.nil
  forward class (super)
::method watch
  expose watching map statements guards selectors entered walker waiting
  use strict arg map,builder
  walker=builder; statements=builder~statementOf; guards=builder~guardOf; selectors=builder~selectorOf; entered=.table~new; waiting=""; watching=.true
::method insteadOf
  expose instead
  use strict arg name,values
  instead=.array~of(name,values)
::method invoke
  expose watching instead waiting entered map
  use arg name,args,site=0
  if \watching then return self~invoke:super(name,args,site)
  if instead\==.nil then if name=="main" then do
    name=instead[1]; args=.array~new
    do v over instead[2]; args~append(self~integer(v)); end
    instead=.nil
  end
  before=waiting; waiting=name
  v=self~invoke:super(name,args,site)
  waiting=before
  return v
::method execInner
  expose watching map statements guards entered walker waiting
  use arg node,sc,target="",knownLine="",blockNeed=""
  if watching then do
    if waiting\=="" then do
      r=map~routine(waiting)
      if r\==.nil then do
        if entered[waiting]==.nil then do; entered[waiting]=1; call walkRun walker,r,node; end
        r~hits=r~hits+1
      end
      waiting=""
    end
    s=statements[node]
    if s\==.nil then s~hits=s~hits+1
  end
  return self~execInner:super(node,sc,target,knownLine,blockNeed)
::method eval
  expose watching guards force selectors
  use arg node,sc
  if \watching then return self~eval:super(node,sc)
  g=guards[node]
  if g==.nil then do
    v=self~eval:super(node,sc)
    if force\==.nil then if \force~done then if selectors[node]==force~guard then do
      force~done=.true
      return self~integer(force~wants)
    end
    return v
  end
  do name over g~names                      /* before the condition is worked out: it may change them */
    cell=sc~lookupOrNil(name)
    if cell\==.nil then if cell~class==.CEngine~package~findClass("CCell") then if cell~bitState==.nil & cell~byteRegion==.nil & cell~type~left(6)\=="array:" & cell~type~left(7)\=="struct:" then do
      shown=cell~describe
      if shown~right(1)==">" & shown~left(1)\=="<" then shown=shown~left(shown~pos("<")-1)   /* without its type and where it came from */
      if shown~length<=60 then g~saw(name,shown)
    end
  end
  v=self~eval:super(node,sc)
  yes=self~truth(v)
  if force\==.nil then if \force~done then if force~guard==g~id then do
    force~done=.true
    yes=force~wants
    v=self~integer(yes)
  end
  g~answered(yes)
  return v

::routine walkRun
  use strict arg b,r,body
  b~one(body,b~begin(r),r)

/* The interpreter asks its dialect about each standard header when a run begins.  This one listens, so the map is read with
   the same headers as the run. */
::class OrphanHeaderDialect subclass CDialect
::constant module_version "0.1-dev1"
::constant module_lastChanged "2027-01-02"
::method all class
  expose headers
  if \var("HEADERS") then do
    d=self~new; d~taken=.table~new
    e=.CEngine~new; e~dialect=d
    e~run("int main(){return 0;}")
    headers=d~taken
  end
  return headers~copy
::attribute taken
::method header
  expose taken
  use strict arg name,text
  given=self~header:super(name,text)
  if var("TAKEN") then taken[name]=given
  return given
