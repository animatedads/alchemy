/* OrphanCore.cls - what never ran in a module, and why.  It knows no language.
 * Architecture: Tom Dyer.  Code: Claude (Opus 5.6), 2 January 2027.
 *
 * An adapter (OrphanC.cls, OrphanPl1.cls) reads a source into an OrphanMap: routines, their statements, the arms the
 * statements stand in, and the guard that opens each arm.  Runs of the program add their hits to the map by statement
 * number, so many runs make one answer.  OrphanMap~findings then says what never ran, and OrphanSurvey~bench opens it. */

::class OrphanRoutine public
::constant module_version "0.1-dev1"
::constant module_lastChanged "2027-01-02"
::attribute name
::attribute short                 /* the name that a call uses */
::attribute line
::attribute last
::attribute main                  /* .true: the program begins here */
::attribute entry                 /* .true: said to be an entry from outside */
::attribute driver                /* .true: of the test driver, not of the module */
::attribute hidden                /* .true: nothing outside the file can name it (static, or inside another procedure) */
::attribute parameters
::attribute body
::attribute hits
::method init
  expose name short line last main entry driver hidden parameters body hits
  use strict arg name,short,line,last
  main=.false; entry=.false; driver=.false; hidden=.false; parameters=.array~new; body=.nil; hits=0

::class OrphanStatement public
::constant module_version "0.1-dev1"
::constant module_lastChanged "2027-01-02"
::attribute id
::attribute kind
::attribute line
::attribute arm
::attribute arms
::attribute hits
::attribute labelled              /* a GOTO may come here */
::attribute leaves                /* nothing behind it in its arm is reached by falling through */
::method init
  expose id kind line arm arms hits labelled leaves
  use strict arg id,kind,line,arm
  arms=.array~new; hits=0; labelled=.false; leaves=.false

/* statements that run together when their guard opens */
::class OrphanArm public
::constant module_version "0.1-dev1"
::constant module_lastChanged "2027-01-02"
::attribute id
::attribute sense                 /* BODY THEN ELSE LOOP CASE DEFAULT WHEN OTHERWISE HANDLER BLOCK */
::attribute label                 /* the case value or the condition's name, as text */
::attribute routine
::attribute owner                 /* the statement it belongs to, .nil for the body of a routine */
::attribute guard                 /* .nil where nothing is asked */
::attribute wants                 /* what the guard must be for this arm */
::attribute selector              /* of a case or a handler: what the bench answers for, or "" where it cannot */
::attribute statements
::method init
  expose id sense label routine owner guard wants statements selector
  use strict arg id,sense,routine,owner
  selector=""; label=""; guard=.nil; wants=.true; statements=.array~new
::method hits
  expose statements
  n=0
  do s over statements; n=max(n,s~hits); end
  return n
::method line
  expose statements
  if statements~items=0 then return 0
  return statements[1]~line

/* a condition: how often it was asked, what it answered, what its variables held */
::class OrphanGuard public
::constant module_version "0.1-dev1"
::constant module_lastChanged "2027-01-02"
::attribute id
::attribute line
::attribute names
::attribute calls                 /* .true: it asks a routine, a file or a pointer, so its variables do not say all */
::attribute yes
::attribute no
::attribute seen
::method init
  expose id line names calls yes no seen
  use strict arg id,line,names,calls
  yes=0; no=0; seen=.directory~new
::method asked; expose yes no; return yes+no
::method constant; expose names calls; return names~items=0 & \calls
::method answered
  expose yes no
  use strict arg answer
  if answer then yes=yes+1; else no=no+1
::method saw                                /* lowest, highest and the first few of what a variable held */
  expose seen
  use strict arg name,value
  value=value~string
  r=seen[name]
  if r==.nil then do; r=.OrphanValues~new; seen[name]=r; end
  r~add(value)
::method addFrom
  expose yes no seen
  use strict arg other
  yes=yes+other~yes; no=no+other~no
  do name over other~seen~allIndexes
    if seen[name]==.nil then seen[name]=.OrphanValues~new
    seen[name]~addFrom(other~seen[name])
  end
::method text
  expose seen
  t=""
  do name over seen~allIndexes~sort
    if t\=="" then t=t||", "
    t=t||name seen[name]~text
  end
  return t

::class OrphanValues public
::constant module_version "0.1-dev1"
::constant module_lastChanged "2027-01-02"
::constant most 4
::attribute low get
::attribute high get
::attribute numeric get
::attribute some get
::attribute more get
::method init
  expose low high numeric some more
  low=""; high=""; numeric=.true; some=.array~new; more=.false
::method add
  expose low high numeric some more
  use strict arg value
  numeric digits 40
  if \value~datatype("N") then numeric=.false
  else do
    if low=="" then do; low=value; high=value; end
    if value<low then low=value
    if value>high then high=value
  end
  if some~hasItem(value) then return
  if some~items<self~most then some~append(value)
  else more=.true
::method addFrom
  expose numeric more
  use strict arg other
  do v over other~some; self~add(v); end
  if other~low\=="" then do; self~add(other~low); self~add(other~high); end
  if \other~numeric then numeric=.false
  if other~more then more=.true
::method text
  expose low high numeric some more
  numeric digits 40
  if numeric then do
    if low=high then return "was always" low
    return "was" low "to" high
  end
  t=some~makeString("L"," / ")
  if more then t=t "/ ..."
  return "was" t

::class OrphanMap public
::constant module_version "0.1-dev1"
::constant module_lastChanged "2027-01-02"
::attribute source get
::attribute routines get          /* in the order of the source */
::attribute statements get        /* id to OrphanStatement */
::attribute arms get
::attribute guards get
::attribute runs
::attribute outcomes get
::method init
  expose source routines statements arms guards runs outcomes references byShort
  use strict arg text
  source=text~makeArray("0a"x)
  routines=.array~new; statements=.table~new; arms=.table~new; guards=.table~new; references=.array~new; byShort=.table~new; runs=0; outcomes=.array~new
::method addRoutine
  expose routines byShort
  use strict arg r
  routines~append(r)
  if byShort[r~short]==.nil then byShort[r~short]=.array~new
  byShort[r~short]~append(r)
::method named
  expose byShort
  use strict arg short
  found=byShort[short]
  if found==.nil then return .array~new
  return found
::method routine
  expose routines
  use strict arg name
  do r over routines; if r~name==name then return r; end
  return .nil
::method hasMain
  expose routines
  do r over routines; if r~main then return .true; end
  return .false
/* from: a routine, or .nil for what stands outside all of them.  how: CALL or ADDRESS */
::method refer
  expose references
  use strict arg from,statement,short,how
  references~append(.OrphanReference~new(from,statement,short,how))
::method lineText
  expose source
  use strict arg n
  if n<1 | n>source~items then return ""
  return source[n]~translate(" ","09"x)~strip
/* hits of another run of the same source, by number */
::method addRun
  expose statements guards runs outcomes routines
  use strict arg other
  do id over other~statements~allIndexes
    if statements[id]==.nil then raise syntax 93.900 additional("ORPHAN: a run has a statement that the source does not:" id)
    statements[id]~hits=statements[id]~hits+other~statements[id]~hits
  end
  do id over other~guards~allIndexes; guards[id]~addFrom(other~guards[id]); end
  do r over other~routines; mine=self~routine(r~name); mine~hits=mine~hits+r~hits; end
  runs=runs+1
/* which routines anything can come to, by reading alone.  An arm that no input can open leads nowhere. */
::method reachable
  expose routines references
  live=.identityTable~new; queue=.queue~new
  do r over routines
    if r~main | r~entry | r~driver | r~hits>0 then do; live[r]=1; queue~queue(r); end
  end
  do ref over references
    if ref~from==.nil then do r over self~named(ref~short); if live[r]==.nil then do; live[r]=1; queue~queue(r); end; end
  end
  do while queue~items>0
    from=queue~pull
    do ref over references
      if ref~from\==from then iterate
      if ref~statement\==.nil then if self~shut(ref~statement) then iterate
      do r over self~named(ref~short)
        if live[r]==.nil then do; live[r]=1; queue~queue(r); end
      end
    end
  end
  return live
/* no input opens the way to this statement: a guard without a variable, or code behind a jump */
::method shut
  use strict arg s
  do forever
    if s~hits>0 then return .false
    if self~behindJump(s) then return .true
    g=s~arm~guard
    if g\==.nil then if g~constant & g~asked>0 & s~arm~hits=0 then return .true
    s=s~arm~owner
    if s==.nil then return .false
  end
::method behindJump
  use strict arg s
  away=.false
  do one over s~arm~statements
    if one~labelled | self~holdsLabel(one) then away=.false
    if one==s then return away
    if one~leaves then away=.true
  end
  return .false
::method holdsLabel
  use strict arg s
  if s~labelled then return .true
  do a over s~arms; do one over a~statements; if self~holdsLabel(one) then return .true; end; end
  return .false
::method referencesTo
  expose references
  use strict arg r
  list=.array~new
  do ref over references; if ref~short==r~short then list~append(ref); end
  return list
::method measure                            /* statements of the module, and how many of them ran */
  expose statements
  all=0; ran=0
  do s over statements~allItems
    if s~arm~routine~driver then iterate
    all=all+1; if s~hits>0 then ran=ran+1
  end
  return .array~of(all,ran)
/* an array of OrphanFinding: whole routines first, then the parts of routines that did run */
::method findings
  expose routines
  list=.array~new; live=self~reachable
  do r over routines
    if r~driver | r~hits>0 then iterate
    list~append(self~judgeRoutine(r,live))
  end
  do r over routines
    if r~driver | r~hits=0 then iterate
    if r~body\==.nil then self~judgeArm(r~body,list)
  end
  n=0
  do f over list; n=n+1; f~number=n; end
  return list
::method judgeRoutine private
  use strict arg r,live
  refs=self~referencesTo(r); callers=.array~new; sites=""; called=0; addressed=0
  do ref over refs
    if ref~from==r then iterate
    who="the file's own data"
    if ref~from\==.nil then who=ref~from~name
    if \callers~hasItem(who) then callers~append(who)
    if ref~how=="CALL" then called=called+1; else addressed=addressed+1
    if ref~statement\==.nil then if wordpos(ref~statement~line,sites)=0 then sites=sites ref~statement~line
  end
  by=callers~makeString("L",", ")
  select
    when live[r]==.nil & callers~items=0 & \self~hasMain & \r~hidden then do
      code="ENTRY_UNUSED"; why="nothing in the module calls it, so it is an entry for others, and no run used it"
    end
    when live[r]==.nil & callers~items=0 then do
      code="ORPHAN"; why="nothing refers to it"
      if refs~items>0 then why="only it calls itself"
    end
    when live[r]==.nil then do; code="ISLAND"; why="only code that nothing comes to refers to it:" by; end
    when r~main then do; code="NOT_RUN"; why="the program begins here, and no run came to it"; end
    when r~entry then do; code="ENTRY_UNUSED"; why="it is named as an entry, and no run used it"; end
    when called=0 then do; code="HELD"; why="its address is taken by" by "and no run called through it"; end
    otherwise do; code="NOT_CALLED"; why="it is called by" by "on line" sites~space(1)~changestr(" ",", ")", and no run came to that call"; end
  end
  f=.OrphanFinding~new(code,r,r~line,r~last,why)
  if code=="NOT_CALLED" | code=="ISLAND" then f~note="see" sites~space(1)~changestr(" ",", ")
  return f
/* the outermost things that did not run */
::method judgeArm private
  use strict arg arm,list
  away=.false; i=1; all=arm~statements
  do while i<=all~items
    s=all[i]
    if s~labelled | self~holdsLabel(s) then away=.false
    if s~hits=0 then do
      j=i; word="STOPPED_BEFORE"
      if away then word="BEHIND_JUMP"
      do while j<all~items
        if all[j+1]~hits>0 then leave
        if word=="BEHIND_JUMP" & (all[j+1]~labelled | self~holdsLabel(all[j+1])) then leave
        j=j+1
      end
      why="every run left the routine, or ended, before it"
      if away then why="it stands behind a statement that always leaves, and no label leads to it"
      if i>1 then f=.OrphanFinding~new(word,arm~routine,s~line,self~lastLine(all[j]),why "(the statement before it: line" all[i-1]~line")")
      else f=.OrphanFinding~new(word,arm~routine,s~line,self~lastLine(all[j]),why)
      list~append(f)
      i=j+1; iterate
    end
    do a over s~arms
      if a~statements~items=0 then iterate
      if a~hits>0 then call judgeInner self,a,list
      else list~append(self~judgeShut(a))
    end
    if s~leaves then away=.true
    i=i+1
  end
::method inner                              /* judgeArm for the routine below */
  use strict arg arm,list
  self~judgeArm(arm,list)
::method lastLine
  use strict arg s
  n=s~line
  do a over s~arms; do one over a~statements; n=max(n,self~lastLine(one)); end; end
  return n
::method judgeShut private                  /* its statement ran, and the arm never did */
  use strict arg a
  g=a~guard; from=a~line; to=from
  do s over a~statements; to=max(to,self~lastLine(s)); end
  select
    when a~sense=="HANDLER" then do; code="NO_CONDITION"; why="the condition" a~label "never came up"; end
    when a~sense=="CASE" then do; code="NO_CASE"; why="the value never was" a~label; end
    when a~sense=="DEFAULT" then do; code="NO_CASE"; why="one of the cases always fitted"; end
    when a~sense=="OTHERWISE" then do; code="NO_CASE"; why="one of the WHENs always fitted"; end
    when g==.nil then do; code="NO_TURN"; why="the loop made no turn"; end
    when g~asked=0 then do; code="NOT_ASKED"; why="the condition on line" g~line "was never asked"; end
    when g~constant then do; code="SHUT"; why="the condition has no variable: no input opens it"; end
    otherwise do
      code="GUARD_SHUT"; was="false"
      if \a~wants then was="true"
      why="the condition on line" g~line "was asked" times(g~asked) "and was always" was
      if g~text\=="" then why=why";" g~text
    end
  end
  f=.OrphanFinding~new(code,a~routine,from,to,why)
  f~arm=a
  if g\==.nil then f~note=self~lineText(g~line)
  else if a~owner\==.nil then f~note=self~lineText(a~owner~line)
  return f

::class OrphanReference
::attribute from get
::attribute statement get
::attribute short get
::attribute how get
::method init
  expose from statement short how
  use strict arg from,statement,short,how

::class OrphanFinding public
::constant module_version "0.1-dev1"
::constant module_lastChanged "2027-01-02"
::attribute number
::attribute code get
::attribute routine get
::attribute from get
::attribute to get
::attribute why get
::attribute note                  /* the line of the guard as it is written */
::attribute arm                   /* what the bench can open, or .nil */
::attribute trial                 /* an OrphanTrial, when the bench has been there */
::method init
  expose number code routine from to why note arm trial
  use strict arg code,routine,from,to,why
  number=0; note=""; arm=.nil; trial=.nil
::method whole; expose code; return wordpos(code,"ORPHAN ISLAND HELD NOT_CALLED ENTRY_UNUSED NOT_RUN")>0
::method place
  expose from to
  if from=to then return "line" from
  return "lines" from"-"to

/* what the bench found when it opened a guard by hand or called an entry itself */
::class OrphanTrial public
::constant module_version "0.1-dev1"
::constant module_lastChanged "2027-01-02"
::attribute code get              /* ENDS: the program came to its end; whether its answer is right is not judged.  BREAKS LIMIT NOT_MET CANNOT */
::attribute text get
::attribute how                   /* how a routine was called, for a whole routine */
::attribute fresh                 /* statements that ran for the first time in any run */
::attribute map                   /* the map of that run, apart from the survey's */
::method init
  expose code text fresh map how
  use strict arg code,text
  how=""; fresh=0; map=.nil

/* One module, its runs, and the bench.  An adapter subclass gives mapOf, runOnce and callable. */
::class OrphanSurvey public
::constant module_version "0.1-dev1"
::constant module_lastChanged "2027-01-02"
::attribute source get            /* the module, with the driver behind it when there is one */
::attribute map get
::attribute firstDriverLine get
::attribute inputs get
::attribute stepLimit
::method init
  expose source map firstDriverLine inputs stepLimit
  use strict arg text,driver=""
  stepLimit=1000000; firstDriverLine=0; inputs=.array~new
  source=text
  if driver\=="" then do
    if source~right(1)\=="0a"x then source=source||"0a"x
    firstDriverLine=source~countStr("0a"x)+1
    source=source||driver
  end
  map=self~newMap
::method newMap
  expose source firstDriverLine
  m=self~mapOf(source)
  if firstDriverLine>0 then do r over m~routines; if r~line>=firstDriverLine then r~driver=.true; end
  return m
::method entries                            /* names that others call from outside */
  expose map
  use strict arg names
  do n over names~makeArray(" ")
    r=map~routine(n)
    if r==.nil then raise syntax 93.900 additional("ORPHAN: no routine" n "in this source")
    r~entry=.true
  end
::method run
  expose map inputs
  use strict arg input=""
  one=self~newMap
  outcome=self~runOnce(one,input,.nil)
  map~addRun(one); map~outcomes~append(outcome); inputs~append(input)
  return outcome
::method findings; expose map; return map~findings
/* open the arm of a finding at the first time its condition is asked, with each input until one comes there */
::method open
  expose map inputs
  use strict arg f
  if f~whole then return self~enter(f)
  if f~arm==.nil then return self~tried(f,.OrphanTrial~new("CANNOT","nothing is asked here that the bench could answer otherwise"))
  if \self~canForce(f~arm) then return self~tried(f,.OrphanTrial~new("CANNOT","the bench has no way to open this kind"))
  do input over inputs
    one=self~newMap
    force=self~forceFor(f~arm)
    outcome=self~runOnce(one,input,force)
    if \force~done then iterate
    return self~tried(f,self~judge(one,outcome,one~arms[f~arm~id]~hits>0))
  end
  return self~tried(f,.OrphanTrial~new("NOT_MET","no run comes to the condition"))
/* call a routine that did not run by itself, with these values or with plain ones */
::method enter
  expose inputs
  use strict arg f,values=.nil
  why=self~cannotCall(f~routine)
  if why\=="" then return self~tried(f,.OrphanTrial~new("CANNOT",why))
  if values==.nil then values=self~plainValues(f~routine)
  if values~items\=f~routine~parameters~items then return self~tried(f,.OrphanTrial~new("CANNOT","it takes" f~routine~parameters~items "values and" values~items "were given"))
  one=self~newMap
  input=""; if inputs~items>0 then input=inputs[1]
  outcome=self~callOnce(one,input,f~routine,values)
  t=self~judge(one,outcome,one~routine(f~routine~name)~hits>0)
  t~how=self~calledHow
  if values~items>0 then t~how=t~how "with" values~makeString("L",", ")
  return self~tried(f,t)
::method tried private
  use strict arg f,trial
  f~trial=trial
  return trial
::method judge private
  expose map
  use strict arg one,outcome,came
  fresh=0
  do id over one~statements~allIndexes
    if one~statements[id]~hits>0 & map~statements[id]~hits=0 then fresh=fresh+1
  end
  select
    when \came then t=.OrphanTrial~new("NOT_MET","the run did not come to it:" outcome~text)
    when outcome~code=="RETURNED" then t=.OrphanTrial~new("ENDS",outcome~text)
    when outcome~code=="LIMIT" then t=.OrphanTrial~new("LIMIT",outcome~text)
    otherwise t=.OrphanTrial~new("BREAKS",outcome~text)
  end
  t~fresh=fresh; t~map=one
  return t
::method calledHow abstract
::method mapOf abstract
::method runOnce abstract
::method callOnce abstract
::method cannotCall abstract
::method plainValues abstract
::method canForce
  use strict arg arm
  return arm~guard\==.nil | arm~selector\==""
::method forceFor
  use strict arg arm
  if arm~guard\==.nil then return .OrphanForce~new(arm~id,arm~guard~id,arm~wants)
  return .OrphanForce~new(arm~id,arm~selector,arm~wants)

::class OrphanForce public
::constant module_version "0.1-dev1"
::constant module_lastChanged "2027-01-02"
::attribute arm get
::attribute guard get
::attribute wants get
::attribute done
::method init
  expose arm guard wants done
  use strict arg arm,guard,wants
  done=.false

::class OrphanOutcome public
::constant module_version "0.1-dev1"
::constant module_lastChanged "2027-01-02"
::attribute code get              /* RETURNED, LIMIT, or what stopped it */
::attribute text get
::attribute output get
::method init
  expose code text output
  use strict arg code,text,output

/* Gives each statement its number.  The same source is always walked the same way, so the number is the same in each run. */
::class OrphanBuilder public
::constant module_version "0.1-dev1"
::constant module_lastChanged "2027-01-02"
::attribute map get
::attribute statementOf get       /* a node of the interpreter's tree to its statement */
::attribute guardOf get
::method init
  expose map statementOf guardOf routine count
  use strict arg map
  statementOf=.identityTable~new; guardOf=.identityTable~new; routine=.nil; count=0
::method begin
  expose routine count map
  use strict arg r
  routine=r; count=0
  if r~body==.nil then r~body=self~arm("BODY",.nil)
  else count=1                              /* the same walk again, over the tree of a run */
  return r~body
::method next private; expose routine count; count=count+1; return routine~name"/"count
::method arm
  expose routine map
  use strict arg sense,owner,guard=.nil,wants=.true,label=""
  id=self~next; a=map~arms[id]
  if a\==.nil then return a
  a=.OrphanArm~new(id,sense,routine,owner); a~guard=guard; a~wants=wants; a~label=label
  map~arms[id]=a
  if owner\==.nil then owner~arms~append(a)
  return a
::method statement
  expose map statementOf
  use strict arg node,kind,line,arm
  id=self~next; s=map~statements[id]
  if s==.nil then do
    s=.OrphanStatement~new(id,kind,line,arm)
    map~statements[id]=s; arm~statements~append(s)
  end
  statementOf[node]=s
  return s
::method guard
  expose map guardOf
  use strict arg node,line,names,calls
  id=self~next; g=map~guards[id]
  if g==.nil then do; g=.OrphanGuard~new(id,line,names,calls); map~guards[id]=g; end
  guardOf[node]=g
  return g

::routine judgeInner
  use strict arg map,arm,list
  map~inner(arm,list)
::routine times
  use strict arg n
  if n=1 then return "once"
  return n "times"
