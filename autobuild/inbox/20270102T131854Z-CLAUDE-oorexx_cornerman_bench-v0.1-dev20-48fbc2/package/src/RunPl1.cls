/* RunPl1.cls - one run of a PL/I program as a pure function: a request goes in, a recording comes out.
 * Architecture: Tom Dyer.  Interpreter: Claude (Fable 5.2) (oorexx_pl1_interpreter, unchanged).  This: Claude (Opus 5.6), 30 December 2026.
 * The engine is watched by a subclass that notes what each statement finds.  A condition put in by hand is a SIGNAL
 * statement of its own, so the ON-unit that answers it is seen step by step.                                        */
::routine benchRunPl1 public
  use arg text,job="",step=""
  q=benchRequest(text)
  quiet=.output~isA(.Monitor)
  if quiet then .output~destination(.BenchPlQuiet~new)   /* the engine says a word when it fails itself: not here */
  .PlEngine~roomStrings=0                                /* v0.117 takes 60 MB at once for speed; here that is 2 to 7 % of the time, and the run has to fit a micro-MI */
  e=.BenchPlEngine~new(q)
  e~maxDepth=400                                         /* v0.117 allows 20000; here each step shows every open call, and a micro-MI has room for about 100 */
  select case q["platform"]
    when "zos" then e~dialect=.PlDialectEnterpriseZos~new
    when "mvs" then e~dialect=.PlDialectF~new
    when "ibmi" then e~dialect=.PlDialectAs400~new
    otherwise nop
  end
  do f over q["files"]                                   /* a line is a record; %INCLUDE finds the same names */
    name=f[1]~upper; body=f[2]
    e~datasets[name]=body~makearray("0a"x); e~members[name]=body
    if name~pos(".")>0 then e~members[name~left(name~pos(".")-1)]=body
  end
  signal on syntax name fell
  r=e~run(q["source"],q["input"])
  if quiet then .output~destination
  return e~recording(r)
  fell:
  if quiet then .output~destination
  raise propagate

::class BenchPlQuiet
::method lineout; return 0
::method charout; return 0
::method say; return 0

/* What was written since the last step.  The storage classes of the interpreter get setters that tell it; its text stays as it is. */
::class BenchPlDirty
::attribute all
::attribute list get
::method init
  expose all list had
  all=.false; list=.array~new; had=.IdentityTable~new
::method clear
  expose list had
  if list~items>0 then do; list=.array~new; had=.IdentityTable~new; end
::method put
  expose list had
  use arg st
  if had[st]==.nil then do; had[st]=1; list~append(st); end
::class BenchPlWatch
::method install class guarded
  expose done
  if var("DONE") then return
  done=.true
  tell='if var("BENCHOWNERS") then do o over benchOwners; benchDirty~put(o); end'
  do name over .array~of("V","BAD","T"); self~setter(.PlVar,name,tell); end
  do class over .array~of(.PlVar,.PlArray,.PlStruct)       /* a pointer shows whether its block is freed, so that one tells all */
    self~setter(class,"FREED",'if var("BENCHOWNERS") then benchDirty~all=.true')
    class~define("BENCHWATCH",.Method~new("BENCHWATCH",.array~of("expose benchOwners benchDirty","use arg benchDirty,o","if \var('BENCHOWNERS') then benchOwners=.array~new","if \benchOwners~hasItem(o) then benchOwners~append(o)")))
    class~define("BENCHROW",.Method~new("BENCHROW",.array~of("expose benchRow","if var('BENCHROW') then return benchRow","return 0")))
    class~define("BENCHROW=",.Method~new("BENCHROW=",.array~of("expose benchRow","use arg benchRow")))
  end
::method setter class private
  use arg class,name,tell
  class~define(name"=",.Method~new(name"=",.array~of("expose" name "benchOwners benchDirty","use arg" name,tell)))

::class BenchPlEngine subclass PlEngine
::method init
  expose most out last rows sets signals ends gets busy blocks numbers empty allocations tails dirty heapRows heapText unsure
  use arg q
  self~init:super
  most=q["most"]; self~maxSteps=most+10; self~clock="20000101000000000"
  out=.mutablebuffer~new("BENCH_RECORDING 1"||"0a"x,1000000); last=.nil; rows=0; gets=0; busy=.false
  sets=.directory~new; signals=.directory~new; ends=.set~new; empty=.set~new; allocations=0; blocks=.array~new; numbers=.IdentityTable~new
  do f over q["faults"]
    select case f[2]
      when "set" then sets[f[1]+1]=.array~of(f[3],f[4])
      when "signal" then signals[f[1]+1]=f[3]
      when "api_fail" then do; if f[3]=="ALLOCATE" then empty~put(f[4]); else ends~put(f[4]); end
      otherwise nop
    end
  end
  self~listener=self
  .BenchPlWatch~install
  tails=.IdentityTable~new; dirty=.BenchPlDirty~new; heapRows=.array~new; heapText=""; unsure=.IdentityTable~new
::method step
  expose signals busy
  use arg s,f
  k=self~steps+1
  if \busy then if signals[k]\==.nil then do
    text=signals[k]; signals~remove(k)
    st=.PlParser~new("SIGNAL" text";",self~members,self~dialect)~injected[1]; st~line=s~line
    r=self~step:super(st,f)
    if r\==.nil then return r
  end
  return self~step:super(s,f)
::method statement                                       /* the engine is before statement number ~steps */
  expose most out last rows sets busy
  use arg engine,line,kind,f
  if busy then return
  k=self~steps
  do while rows<k-1; self~row(line,kind); end            /* none is left out: the reader counts them */
  if sets[k]\==.nil then self~change(k,line,f)
  self~row(line,kind)
  if k>most then self~pause("STEP",line)
::method row private
  expose out last rows
  use arg line,kind
  rows=rows+1
  t=self~seen
  /*PROVE*/
  if last==.nil then do; call benchState out,.nil,t[1]||t[2]; last=t; end
  else if t[1]\==last[1] | t[2]\==last[2] then do       /* the calls and the storage change at two places: a line for each */
    middle=t[1]||last[2]
    call benchState out,last[1]||last[2],middle
    call benchState out,middle,t[1]||t[2]
    last=t
  end
  out~append("P" benchText(kind"/"self~deep) line self~sysprint~text~length||"0a"x)
::method deep private
  n=0; g=self~cur
  do while g\==.nil; if g~parent\==.nil then n=n+1; g=g~caller; end
  return n
/* function depth name type known value, for each variable of each live block, outermost first; then what ALLOCATE made.
   Two texts; each row begins with a blank.  A row is made again only when something was written to what it shows. */
::method seen private
  expose blocks tails dirty heapRows heapText unsure
  stale=.array~new; changed=.false
  if dirty~all then do; tails~empty; unsure~empty; changed=.true; do i=1 to blocks~items; stale~append(i); end; dirty~all=.false; dirty~clear; end
  else do
    do st over dirty~list
      tails~remove(st)
      if st~benchRow>0 then stale~append(st~benchRow)
    end
    dirty~clear
    do i over unsure; stale~append(i); end
    do i=heapRows~size+1 to blocks~items; stale~append(i); end
  end
  list=.array~new; g=self~cur
  do while g\==.nil; if g~parent\==.nil then list~append(g); g=g~caller; end
  calls=.mutableBuffer~new
  do i=list~items to 1 by -1
    g=list[i]; name=g~procName
    if g~isOnUnit=1 then name=name"(ON)"
    head=" "benchText(name) (list~items+1-i)" "
    do v over g~vars~allIndexes~sort
      st=g~vars[v]
      if \(st~isA(.PlVar) | st~isA(.PlArray) | st~isA(.PlStruct) | st~isA(.PlCtl)) then iterate
      calls~append(head,benchText(v)," ",self~tail(st))
    end
  end
  do i over stale
    st=blocks[i]; st~benchRow=i
    if st~freed=1 then row=""
    else row=" =storage 0 =heap"i self~tail(st)
    if tails[st]==.nil & st~freed\=1 then unsure[st]=i; else unsure~remove(st)
    if heapRows[i]\==row then do; heapRows[i]=row; changed=.true; end
  end
  if changed then heapText=heapRows~makeString("L","")
  return .array~of(calls~string,heapText)
/* type known value of one variable, as made before when nothing was written to it since */
::method tail private
  expose tails dirty
  use arg st
  t=tails[st]; if t\==.nil then return t
  value=self~describe(st)
  t=benchText(self~kindOf(st)) (value\=="?") benchText(value)
  if self~watched(st,st) then tails[st]=t
  return t
/* every part of st tells when it is written.  .false: st shows something that cannot tell, so it is made each time. */
::method watched private
  expose dirty
  use arg st,owner
  select
    when st~isA(.PlVar) then do
      if st~unionOf\==.nil then return .false
      st~benchWatch(dirty,owner); return .true
    end
    when st~isA(.PlArray) then do
      st~benchWatch(dirty,owner); n=0
      do c over st~cells; n=n+1; if n>24 then leave; if \self~watched(c,owner) then return .false; end
      return .true
    end
    when st~isA(.PlStruct) then do
      if st~isUnion then return .false
      st~benchWatch(dirty,owner)
      do n over st~names; if \self~watched(st~kids[n],owner) then return .false; end
      return .true
    end
    otherwise return .false
  end
::method kindOf private
  use arg st
  if st~isA(.PlStruct) then return "structure"
  if st~isA(.PlCtl) then return "CONTROLLED"
  if st~isA(.PlArray) then do
    s=""
    do d over st~dims; s=s","d[1]":"d[2]; end
    of=""
    if st~cells~items>0 then of=" OF" self~kindOf(st~cells[1])
    return "("s~substr(2)")"of
  end
  y=st~t
  select case y~kind
    when "FIXED" then return "FIXED" y~base"("y~p","y~q")"
    when "FLOAT" then return "FLOAT" y~base"("y~p")"
    when "CHAR","BIT" then do; if y~varying=1 then return y~kind"("y~len") VARYING"; return y~kind"("y~len")"; end
    when "PIC" then return "PICTURE"
    when "PTR" then return "POINTER"
    otherwise return y~kind
  end
::method describe                                        /* a pointer names the very block it points to */
  expose numbers
  use arg st
  if st~isA(.PlVar) then if st~freed\=1 & st~bad==.nil & st~t~kind=="PTR" then do
    v=st~v
    if v\==.nil then if \v~isA(.String) then if numbers[v]\==.nil then do
      if v~freed=1 then return "-> heap"numbers[v] "(freed)"
      return "-> heap"numbers[v]
    end
  end
  return self~describe:super(st)
::method change private                                  /* a value put in by hand; the statement that does it is no step */
  expose sets out busy
  use arg k,line,f
  target=sets[k][1]; value=sets[k][2]
  root=target~translate("  ","(.")~word(1)~upper; before=self~inspect(root)
  it=.directory~new; it~text=target"="value";"; it~occurrence=0; it~hits=0; it~stmts=.nil
  busy=.true; at=self~steps
  r=self~runInjections(.array~of(it),f)
  self~steps=at; busy=.false
  out~append("E" k "write" line benchText("by hand") benchText(root) benchText(before) benchText(self~inspect(root))||"0a"x)
::method xGET
  expose ends gets out busy
  use arg s,f
  if s~stringE==.nil & \busy then do
    gets=gets+1; out~append("A GET" gets self~steps s~line||"0a"x)
    if ends~hasIndex(gets) then do                       /* the input ends here, for this GET and all after it */
      in=self~sysin
      if s~file\==.nil then do
        fl=self~getFile(s~file,f)
        if fl~isOpen\=1 then self~openFile(fl,"INPUT","STREAM")
        in=fl~stream
      end
      if in~isA(.PlInStream) then in~pos=in~text~length+1
    end
  end
  return self~xGET:super(s,f)
::method xALLOCATE                                       /* one count for each variable that the statement names */
  expose blocks numbers out empty allocations rows dirty
  use arg s,f
  if self~failAllocate<0 then do i=1 to s~refs~items
    if empty~hasIndex(allocations+i) then do; self~failAllocate=i-1; leave; end
  end
  do i=1 to s~refs~items; allocations=allocations+1; out~append("A ALLOCATE" allocations self~steps s~line||"0a"x); end
  before=self~allocs~items; made=rows
  r=self~xALLOCATE:super(s,f)
  if rows\==made then dirty~all=.true          /* an ON-unit ran: a pointer was shown before its block had a number */
  do i=before+1 to self~allocs~items
    blocks~append(self~allocs[i]); numbers[self~allocs[i]]=i
    out~append("E" self~steps "alloc" s~line benchText(f~procName"()") "=heap"i "#" benchText(self~kindOf(self~allocs[i]))||"0a"x)
  end
  return r
::method xFREE
  expose blocks out
  use arg s,f
  was=.array~new; do st over blocks; was~append(st~freed); end
  r=self~xFREE:super(s,f)
  do i=1 to blocks~items
    if blocks[i]~freed=1 & was[i]\=1 then out~append("E" self~steps "free" s~line benchText(f~procName"()") "=heap"i "# #"||"0a"x)
  end
  return r
::method xDISPLAY
  expose out
  use arg s,f
  before=self~displayed~items
  r=self~xDISPLAY:super(s,f)
  do i=before+1 to self~displayed~items
    out~append("E" self~steps "display" s~line benchText(f~procName"()") "=operator #" benchText(self~displayed[i])||"0a"x)
  end
  return r
::method recording
  expose out rows
  use arg r
  what=r["outcome"]; steps=r["steps"]; line=0; code=r["code"]
  if r["line"]\==.nil then line=r["line"]
  if what=="REFUSE" & rows=0 then return benchBad("INVALID_ARGUMENT",line,"the PL/I interpreter does not take this source:" code r["what"])
  if what=="INTERNAL" & rows=0 then return benchBad("INVALID_ARGUMENT",line,"the PL/I interpreter failed on this source before the first statement; this says nothing about the program")
  do while rows<steps & what\=="PAUSED"; self~row(line,"end"); end
  if what=="PAUSED" then steps=rows-1
  if what\=="RETURN" & what\=="PAUSED" then steps=rows-1
  if what\=="PAUSED" then do n over r["files"]~allIndexes~sort
    data=r["files"][n]
    if \data~isA(.String) then data=data~makestring("L","0a"x)||copies("0a"x,data~items>0)
    out~append("E" steps "file_write 0 =close" benchText("vfile:"c2x(n)) benchText("length=0 offset=0 bytes= exists=0 origins=") benchText("length="||data~length "offset=0 bytes="||c2x(data) "exists=1 origins=")||"0a"x)
  end
  do n over r["notes"]
    parse var n key rest
    if key~strip("T",":")=="INJECTED" then iterate
    at=0; if rest~word(1)=="line" then do; parse var rest . at rest; at=at~strip("T",":"); end
    if \at~datatype("W") then at=0
    out~append("N" benchText(key~strip("T",":")) at benchText(rest)||"0a"x)
  end
  out~append("O" benchText(r["output"])||"0a"x)
  select case what
    when "PAUSED" then out~append("END RUNNING" steps "# - 0 #"||"0a"x)
    when "RETURN" then out~append("END RETURNED" steps benchText(r["retcode"]) "- 0 #"||"0a"x)
    when "CONDITION" then out~append("END REFUSED" steps "# UNCAUGHT_CONDITION" line benchText(r["name"]", ONCODE" r["oncode"]":" r["what"])||"0a"x)
    when "INTERNAL" then if r["what"]~string~pos("Rexx error 5")>0 then out~append("END REFUSED" steps "# NO_MEMORY" line benchText("the program needs more memory than a run has here; the steps before this one are right. Make its data smaller")||"0a"x)
      else out~append("END REFUSED" steps "# INTERPRETER_FAULT" line benchText("the PL/I interpreter itself failed at this statement; this says nothing about the program")||"0a"x)
    otherwise do
      outcome="REFUSED"; if wordpos(code,"STEP_LIMIT DEPTH")>0 then outcome="LIMIT"
      says=r["what"]; cut=says~pos(" deep")      /* what follows is for who runs the interpreter himself */
      if code=="DEPTH" & cut>0 then says=says~left(cut+4)", and a run here has no room for more. A recursion without an end comes to this; one that has an end may need more than the bench can give"
      out~append("END" outcome steps "#" code line benchText(says)||"0a"x)
    end
  end
  return out~string
