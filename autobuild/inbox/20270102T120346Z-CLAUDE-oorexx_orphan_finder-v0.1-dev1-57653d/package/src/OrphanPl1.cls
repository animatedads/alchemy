/* OrphanPl1.cls - PL/I for the orphan finder, on the Rexxmas PL/I interpreter, which is used unchanged.
 * Architecture: Tom Dyer.  Interpreter: Claude (see its README).  This: Claude (Opus 5.6), 2 January 2027.  */
::requires "OrphanCore.cls"
::requires "PlEngine.cls"

::class OrphanPl1Survey public subclass OrphanSurvey
::constant module_version "0.1-dev1"
::constant module_lastChanged "2027-01-02"
::attribute builder private
::method language; return "PL/I"
::method mapOf
  use strict arg text
  e=.OrphanPl1Engine~new
  signal on syntax name unread
  prog=.PlParser~new(e~prepared(text),e~members,e~dialect)~program
  signal off syntax
  map=.OrphanMap~new(text); b=.OrphanPl1Builder~new(map); self~builder=b
  b~program(prog); b~signals(map)
  return map
  unread:
  a=condition("A"); why=condition("O")~message
  if a~isA(.array) then if a~items>=4 then if a[1]=="PLREFUSE" then why=a[2] "line" a[3]":" a[4]
  raise syntax 93.900 additional("ORPHAN: the PL/I interpreter does not take this source:" why)
::method engineFor private
  use strict arg map
  e=.OrphanPl1Engine~new; e~maxSteps=self~stepLimit
  e~watch(map,self~builder)
  return e
::method runOnce
  use strict arg map,input,force
  e=self~engineFor(map)
  if force\==.nil then do
    if force~guard~left(1)=="=" then do
      e~injectAt(force~guard~substr(2),"SIGNAL" force~wants";",1); force~done=.true
    end
    else e~force=force
  end
  return self~outcomeOf(e~run(self~source,input))
::method callOnce
  use strict arg map,input,routine,values
  e=self~engineFor(map)
  main=.nil
  do r over map~routines; if r~main then main=r; end
  at=main~body~statements[1]                  /* as late as the main procedure comes, so that its variables have their values */
  do s over main~body~statements; if self~map~statements[s~id]~hits>0 & s~line>at~line then at=s; end
  text="CALL" routine~short
  if values~items>0 then text=text"("values~makeString("L",",")")"
  e~injectAt(at~line,text"; STOP;",1)
  return self~outcomeOf(e~run(self~source,input))
::method outcomeOf private
  use strict arg r
  out=r["output"]
  if out~isA(.array) then out=out~makeString("L","0a"x)
  select case r["outcome"]
    when "RETURN" then return .OrphanOutcome~new("RETURNED","ended, return code" r["retcode"],out)
    when "REFUSE" then do
      code=r["code"]; if code=="STEP_LIMIT" then code="LIMIT"
      return .OrphanOutcome~new(code,code":" r["what"] "(line" r["line"]")",out)
    end
    when "CONDITION" then return .OrphanOutcome~new(r["name"],"the condition" r["name"] "ended the program:" r["what"] "(line" r["line"]")",out)
    otherwise return .OrphanOutcome~new(r["outcome"],r["outcome"] r["what"],out)
  end
::method calledHow; return "called near the end of the main procedure"
::method cannotCall
  use strict arg r
  if self~map~hasMain=.false then return "there is no main procedure to call it from: give a driver"
  do x over self~map~routines; if x~main then main=x; end
  if main~body~statements~items=0 then return "the main procedure has no statement to call it from"
  if r~name~pos(".")>0 then if r~name~left(r~name~lastPos(".")-1)\==main~name then return "it stands inside" r~name~left(r~name~lastPos(".")-1)", which alone can call it"
  return ""
::method plainValues
  use strict arg r
  values=.array~new
  do r~parameters~items; values~append("1"); end
  return values

::class OrphanPl1Builder subclass OrphanBuilder
::constant module_version "0.1-dev1"
::constant module_lastChanged "2027-01-02"
/* A condition can be signalled at the statement behind its ON statement. */
::method signals
  use strict arg map
  do a over map~arms~allItems
    if a~sense\=="HANDLER" | a~wants==.true then iterate
    found=.false
    do s over a~owner~arm~statements
      if found & s~line>map~lastLine(a~owner) then do; a~selector="="s~line; leave; end
      if s==a~owner then found=.true
    end
  end
/* The first walk makes the map, each later one gives the tree of a run the same numbers. */
::method program
  expose all
  use strict arg prog
  all=.identityTable~new
  anyMain=.false
  do pr over prog~procs; if pr~main=1 then anyMain=.true; end
  again=self~map~routines~items>0
  first=.true
  do pr over prog~procs
    self~procedure(pr,"",(pr~main=1) | (\anyMain & first),again); first=.false
  end
  do r over self~map~routines
    node=all[r]
    if node==.nil then iterate
    top=self~begin(r)
    self~list(node~body,top,r,again)
  end
::method procedure private
  expose all
  use strict arg pr,outer,main,again
  names=pr~names; short="(no name)"; if names\==.nil then short=names[1]
  name=short; if outer\=="" then name=outer"."short
  if again then r=self~map~routine(name)
  else do
    r=.OrphanRoutine~new(name,short,pr~line,self~lastLine(pr)); r~main=main; r~hidden=(outer\=="")
    if pr~params\==.nil then do p over pr~params; r~parameters~append(p); end
    self~map~addRoutine(r)
  end
  all[r]=pr
  self~inner(pr~body,name,again)
  return r
::method inner private                      /* procedures inside, at any depth of groups */
  use strict arg list,outer,again
  if list==.nil then return
  do s over list
    if s~kind=="PROC" then self~procedure(s,outer,.false,again)
    else if s~body~isA(.array) then self~inner(s~body,outer,again)
  end
::method lastLine private
  use strict arg s
  if s~endLine\==.nil then return s~endLine
  n=s~line
  do key over .array~of("BODY","THENS","ELSES","OTHER")
    x=s[key]
    if x~isA(.array) then do one over x; if one~isA(.directory) then if one~line\==.nil then n=max(n,self~lastLine(one)); end
    else if x~isA(.directory) then if x~line\==.nil then n=max(n,self~lastLine(x))
  end
  if s~whens~isA(.array) then do w over s~whens; if w~body\==.nil then n=max(n,self~lastLine(w~body)); end
  return n
::method list private
  use strict arg nodes,arm,routine,again
  if nodes==.nil then return
  do s over nodes; self~one(s,arm,routine,again); end
::method one private
  use strict arg node,arm,routine,again
  kind=node~kind
  if kind=="PROC" then return
  if wordpos(kind,"DCL DEFAULT FORMAT ENTRY DEFINE")>0 then do
    if \again then self~references(node,routine,.nil)
    return
  end
  if kind=="NULL" then if node~labels==.nil & arm~sense\=="THEN" then return
  s=self~statement(node,kind,node~line,arm)
  if node~labels\==.nil then s~labelled=.true
  select
    when kind=="IF" then do
      if \again then self~references(node~cond,routine,s)
      node~cond~plainTest=.false            /* the longer of the engine's two ways, which says the same and is listened to */
      g=self~guardFor(node~cond,node~line)
      self~one(node~thenS,self~arm("THEN",s,g,.true),routine,again)
      if node~elseS\==.nil then self~one(node~elseS,self~arm("ELSE",s,g,.false),routine,again)
    end
    when kind=="LOOP" then do
      if \again then do; do key over node~allIndexes; if key\=="BODY" then self~references(node[key],routine,s); end; end
      g=.nil; test=node~whileE
      if test==.nil then if node~specs\==.nil then if node~specs~items=1 then test=node~specs[1]~whileE
      if test\==.nil then g=self~guardFor(test,node~line)
      self~list(node~body,self~arm("LOOP",s,g,.true),routine,again)
    end
    when kind=="GROUP" | kind=="BEGIN" then self~list(node~body,self~arm("BLOCK",s),routine,again)
    when kind=="SELECT" then do
      if \again then if node~expr\==.nil then self~references(node~expr,routine,s)
      do w over node~whens
        g=.nil
        if \again then self~references(w~exprs,routine,s)
        if node~expr==.nil & w~exprs~items=1 then g=self~guardFor(w~exprs[1],w~body~line)
        if g==.nil then a=self~arm("CASE",s,.nil,.true,"the one that the WHEN before line" w~body~line "names")
        else a=self~arm("WHEN",s,g,.true)
        self~one(w~body,a,routine,again)
      end
      if node~other\==.nil then self~one(node~other,self~arm("OTHERWISE",s),routine,again)
    end
    when kind=="ON" then do
      if node~body\==.nil then do
        names=""
        do c over node~conds
          if names\=="" then names=names", "
          names=names||c~name
          if c~arg~isA(.string) then if c~arg\=="" then names=names"("c~arg")"
        end
        a=self~arm("HANDLER",s,.nil,.true,names)
        self~one(node~body,a,routine,again)
        if node~conds~items=1 & names~pos("CHECK")=0 then a~wants=names
      end
    end
    otherwise do
      if wordpos(kind,"RETURN GOTO STOP EXIT LEAVE ITERATE")>0 then s~leaves=.true
      if \again then self~references(node,routine,s)
    end
  end
::method guardFor private
  use strict arg node,line
  names=.array~new; flag=.array~of(.false)
  self~operands(node,names,flag,.identityTable~new)
  return self~guard(node,line,names,flag[1])
::method operands private
  use strict arg node,names,flag,seen
  if seen[node]\==.nil then return
  seen[node]=1
  if node~isA(.array) then do
    do x over node; if x~isA(.array) | x~isA(.directory) then self~operands(x,names,flag,seen); end
    return
  end
  if node["KIND"]=="REF" then if node~parts~isA(.array) then do
    name=node~parts[1]~name
    if node~parts~items>1 | node~ptr\==.nil | node~parts[1]~args\==.nil then flag[1]=.true
    if self~map~named(name)~items>0 then flag[1]=.true
    else if node~ptr\==.nil | node~parts~items>1 then nop
    else if \names~hasItem(name) then names~append(name)
  end
  do key over node~allIndexes
    x=node[key]; if x~isA(.array) | x~isA(.directory) then self~operands(x,names,flag,seen)
  end
/* Every name of a procedure of this source is taken for a call.  That can hide an orphan and never makes one up. */
::method references private
  use strict arg node,routine,s
  self~names(node,routine,s,.identityTable~new)
::method names private
  use strict arg node,routine,s,seen
  if \node~isA(.array) & \node~isA(.directory) then return
  if seen[node]\==.nil then return
  seen[node]=1
  if node~isA(.array) then do; do x over node; self~names(x,routine,s,seen); end; return; end
  if node["KIND"]=="PROC" then return
  if node["KIND"]=="REF" then if node~parts~isA(.array) then if node~parts~items=1 then do
    name=node~parts[1]~name
    if self~map~named(name)~items>0 then self~map~refer(routine,s,name,"CALL")
  end
  do key over node~allIndexes; self~names(node[key],routine,s,seen); end

/* The interpreter with three of its methods listened to */
::class OrphanPl1Engine subclass PlEngine
::constant module_version "0.1-dev1"
::constant module_lastChanged "2027-01-02"
::method init
  expose watching forced
  watching=.false; forced=.nil
  forward class (super)
::method prepared                           /* card images and *PROCESS lines, as run treats them before it reads the source */
  use strict arg text
  self~dialectBack
  return self~cardImage(text)
::method "force="
  expose forced
  use strict arg forced
::method watch
  expose watching map statements guards walker
  use strict arg map,builder
  walker=builder; statements=builder~statementOf; guards=builder~guardOf; watching=.true
::method nameFetchables                     /* the first thing that is given the whole tree of a run */
  expose watching walker
  use arg prog,g
  if watching then walker~program(prog)
  self~nameFetchables:super(prog,g)
::method step
  expose watching statements
  use arg s,f
  if watching then do
    x=statements[s]
    if x\==.nil then do
      x~hits=x~hits+1
      r=x~arm~routine; if r~hits=0 then r~hits=1
    end
  end
  return self~step:super(s,f)
::method condition
  expose watching guards forced
  use arg n,f,elsewhere=.false,anyLength=.false
  if \watching then return self~condition:super(n,f,elsewhere,anyLength)
  g=guards[n]
  if g==.nil then return self~condition:super(n,f,elsewhere,anyLength)
  do name over g~names
    thing=self~lookup(f,name)               /* never inspect: for a member behind a pointer without a value it ends the program */
    if \thing~isA(.PlVar) then iterate
    if thing~unionOf\==.nil | thing~overlay\==.nil then iterate
    shown=self~describe(thing)
    if shown~length<=60 then g~saw(name,shown)
  end
  yes=self~condition:super(n,f,elsewhere,anyLength)
  if forced\==.nil then if \forced~done then if forced~guard==g~id then do
    forced~done=.true
    yes=forced~wants
  end
  g~answered(yes)
  return yes
