/* gate.rex - new C++ programs every time, g++ and clang++ against Muse's interpreter.
 * Architecture: Tom Dyer.  Code: Claude (Opus 5.6), 24 December 2026.
 *
 *  rexx gate.rex HOME [--programs N] [--seed S] [--report FILE] [--log FILE]
 *    HOME          the interpreter's folder, the one that holds src
 *    --programs N  how many; 1000 if not said
 *    --seed S      the first seed.  Not said: from the clock, so that nobody knows the programs before
 *    --report FILE each cause once, with its smallest program, to send to the author
 *  Exit 0: the gate is open: N programs and not one wrong answer without a warning (WRONG, MISSED).
 *       1: it is shut.  2: usage.                                                                        */
parse source . . me
here=qualify(me); here=here~left(here~lastPos("/"))
args=.sysCArgs; home=""; many=1000; seed=""; report=""; logFile=""
i=1
do while i<=args~items
  select case args[i]
    when "--programs" then do; i=i+1; many=args[i]; end
    when "--seed" then do; i=i+1; seed=args[i]; end
    when "--report" then do; i=i+1; report=args[i]; end
    when "--log" then do; i=i+1; logFile=args[i]; end
    otherwise home=qualify(args[i])
  end
  i=i+1
end
if home=="" | \many~datatype("W") | \SysFileExists(home"/src/CppInterpreter.cls") then do
  say "rexx gate.rex HOME [--programs N] [--seed S] [--report FILE] [--log FILE]"; exit 2
end
if seed=="" then seed=time("F")%1000000//100000000*10
if \seed~datatype("W") then do; say "a seed is a whole number"; exit 2; end
log=.GtLog~new(logFile); dir=SysTempFileName("/tmp/cppgate-?????")
patterns=.GtPatterns~new(here"features.txt"); judge=.GtJudge~new(dir,home,here"src/run_many.rex",log)
log~say("seeds" seed "to" seed+many-1 "against" home)
count.=0; bad=.array~new; made=0
do while made<many
  part=.array~new
  do min(judge~PACK,many-made)
    s=seed+made; made=made+1
    if s//4=3 then do                         /* one in four is arithmetic, from oorexx_rexxmas_witness */
      kind="INT"; if s//8=7 then kind="TYPED"
      p=.GtProgram~new("arithmetic."s,"arithmetic_"kind~lower)
      p~whole=.RwGenerate~new(kind,s,.true,.true)~program~changestr("#include <iostream>"||"0a"x,"")
    end
    else p=patterns~make(s)
    part~append(p)
  end
  do r over judge~judge(part)
    v=r["verdict"]; count.v=count.v+1; n=r["program"]~pattern; count.n.v=count.n.v+1
    if wordpos(v,"AGREE NAMED")=0 then bad~append(r)
    if v=="NO_JUDGE" | (r["native"]["kind"]=="UB" & r["program"]~whole=="") then log~say("the pattern is at fault:" r["program"]~name r["native"]["why"])
  end
  log~say(made "of" many": WRONG" count.WRONG "MISSED" count.MISSED "RECORD" count.RECORD "FALSE_UB" count.FALSE_UB "BROKE" count.BROKE "NOT_THERE" count.NOT_THERE)
end
/* each line of a failing program by itself: which one is it? */
causes=.directory~new; singles=.array~new
do r over bad
  p=r["program"]
  if r["verdict"]=="NO_JUDGE" then iterate
  if p~whole\=="" then do; call cause r,p~pattern; iterate; end
  do k=1 to p~lines~items
    if p~lines[k][2] then do
      key=p~pattern":"p~lines[k][3]
      if count.key<3 then do; count.key=count.key+1; q=p~alone(k); q~name=key; singles~append(q); end
    end
  end
  q=p~alone(0); key=p~pattern":0"             /* and without any of them */
  if count.key<2 then do; count.key=count.key+1; q~name=key; singles~append(q); end
end
log~say(bad~items "programs that did not agree;" singles~items "smaller ones to find the causes")
do r over judge~judge(singles,.false)
  if wordpos(r["verdict"],"AGREE NAMED NO_JUDGE")=0 then call cause r,r["program"]~name
end
found=.directory~new; do c over causes~allItems; found[c["program"]~pattern]=.true; end
do r over bad                                 /* only the lines together do it */
  if r["verdict"]\=="NO_JUDGE" then if found[r["program"]~pattern]==.nil then call cause r,r["program"]~pattern":together"
end
/* what fails without any line fails with each: say it once */
do key over causes~allIndexes
  parse var key pattern ":" line "/" v
  if line\==0 then if causes[pattern":0/"v]\==.nil then causes~remove(key)
end
t="# C++ gate:" many "programs, seeds" seed "to" seed+many-1||"0a"x"0a"x||"Interpreter:" home~substr(home~lastpos("/")+1)". Judges: g++ and clang++, C++20, address and undefined sanitizers. The patterns hold no undefined behaviour."||"0a"x
t=t||"0a"x"| Verdict | Programs | Causes |"||"0a"x"|---|---|---|"||"0a"x
order=.array~of("WRONG","MISSED","RECORD","BROKE","FALSE_UB","NOT_THERE")
do v over .array~of("AGREE","NAMED")~union(order)
  n=0; do key over causes~allIndexes; if key~substr(key~lastpos("/")+1)==v then n=n+1; end
  if wordpos(v,"AGREE NAMED")>0 then n=""
  t=t"|" v "|" count.v "|" n "|"||"0a"x
end
if count.NO_JUDGE>0 then t=t"| dropped, no judge |" count.NO_JUDGE "| |"||"0a"x
meaning=.directory~new
meaning["WRONG"]="Another answer than the compilers, and nobody is warned"; meaning["MISSED"]="Undefined behaviour that was answered"
meaning["RECORD"]="run() is right, recordSession() is not"; meaning["BROKE"]="An ooRexx error comes through, or no answer in time"
meaning["FALSE_UB"]="A right program refused as undefined"; meaning["NOT_THERE"]="Not taken yet"
do v over order
  list=.array~new
  do key over causes~allIndexes~sort; if key~substr(key~lastpos("/")+1)==v then list~append(causes[key]); end
  if list~items=0 then iterate
  t=t||"0a"x"##" v": "meaning[v]||"0a"x; number=0
  do c over list
    number=number+1; i=c["interpreter"]["run"]; if v=="RECORD" then i=c["interpreter"]["record"]
    t=t||"0a"x||number"." c["program"]~name||"0a"x"```cpp"||"0a"x||c["program"]~text("main")"```"||"0a"x
    if c["native"]["kind"]=="UB" then t=t"must be refused:" c["native"]["why"]||"0a"x
    else t=t"must print" shown(c["native"]["output"])||"0a"x
    if i[1]=="RETURN" then t=t"prints" shown(i[2])||"0a"x
    else t=t"refused:" shown(i[3]~left(160)~strip)||"0a"x
  end
end
if report\=="" then do; s=.stream~new(report); s~open("write replace"); s~charout(t); s~close; end
do l over t~makearray("0a"x)~section(1,16); if l\=="" then say l; end
silent=count.WRONG+count.MISSED
if silent=0 then say "THE GATE IS OPEN:" many "programs, no wrong answer without a warning"
else say "THE GATE IS SHUT:" silent "of" many "programs got a wrong answer without a warning"
address system "rm -rf" dir
exit silent>0
cause: procedure expose causes
  use arg r,name
  key=name; if key~pos(":")=0 then key=key":0"
  key=key"/"r["verdict"]
  if causes[key]\==.nil then if causes[key]["program"]~text("main")~length<=r["program"]~text("main")~length then return
  causes[key]=r
  return
shown: procedure
  use arg t
  t=t~changestr("0a"x,"\n"); u=""
  do c over t~makearray("")                     /* a byte that cannot be read is shown as \x and its number */
    if c<<" " | c>>"~" then u=u"\x"c2x(c)
    else u=u||c
  end
  t=u
  if t~length>200 then t=t~left(197)"..."
  return "`"t"`"
::options digits 20
::requires "GtJudge.cls"
::requires "GtLog.cls"
::requires "RwGenerate.cls"
