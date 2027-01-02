/* BenchPl1.cls - PL/I source: asks for runs and reads their recordings.
 * Architecture: Tom Dyer.  Interpreter: Claude (Fable 5.2), lane rexxmas-pl1, unchanged.  Adapter: Claude (Opus 5.6), 30 December 2026. */
::requires "BenchSource.cls"
::options digits 45

::class BenchPl1Engine public subclass BenchSourceEngine
::constant module_version "0.1-dev20"
::constant module_lastChanged "2026-12-31"
::method id; return "pl1"
::method title; return "PL/I"
::method version; return "oorexx_pl1_interpreter 0.118"
::method guestFiles; return .array~of("RunSource.cls","PlRuntime.cls","PlArith.cls","PlStreamIO.cls","PlBuiltins.cls","PlAddress.cls","PlSlim.cls","PlRegional.cls","PlCheck.cls","PlDds.cls","PlDataBase.cls","PlEvent.cls","PlParser.cls","PlDialect.cls","PlEngine.cls","PlMaths.cls","RunPl1.cls")
::method heap; return 96
::method room; return 128                   /* v0.118 with PlSlim.cls needs 88, also for 14115 steps, measured 2 January 2027; the rest is for the program and for later versions */
::method guestText
  expose text
  if \var("TEXT") then text="::options digits 80 novalue error"||"0a"x||self~guestText:super
  return text
::method entry; return "benchRunPl1"
::method faultKinds; return "signal api_fail halt set"
::method takesFiles; return .true
::method targets; return "a variable (QTY, or ADD.QTY for a certain procedure) or a block that ALLOCATE made (heap1)"
::method credit; return "Architecture Tom Dyer; PL/I interpreter Claude (Fable 5.2); adapter Claude (Opus 5.6)"
::method platforms; return "linux zos mvs ibmi"
::method libraries; return ""
::method platformNote
  use strict arg name
  select case name
    when "linux" then return "PL/I for workstations: little-endian FIXED BINARY, IEEE FLOAT, ASCII"
    when "zos" then return "Enterprise PL/I for z/OS: big-endian, hexadecimal FLOAT; characters are ASCII"
    when "mvs" then return "PL/I (F) of OS/360 and MVS: what it did not have is refused; characters are ASCII"
    otherwise return "AS/400 PL/I: its built-in functions, limits and file options; characters are ASCII"
  end
::method newRun
  use strict arg source,input,faults,mostSteps
  return .BenchPl1Run~new(source,input,faults,mostSteps)
::constant CONDITIONS "ZERODIVIDE FIXEDOVERFLOW OVERFLOW UNDERFLOW SIZE CONVERSION SUBSCRIPTRANGE STRINGRANGE STRINGSIZE ERROR FINISH AREA STORAGE INVALIDOP ATTENTION"
::constant FILECONDITIONS "ENDFILE ENDPAGE UNDEFINEDFILE KEY RECORD TRANSMIT NAME"
::method checkFault
  use strict arg run,fault
  self~checkFault:super(run,fault)
  if fault~kind=="signal" then do
    if run~ended & fault~step>=run~reached then call benchRefuse "CONFLICT","the program ends at step" run~reached||"; nothing would run after the condition"
    parse value fault~name~upper~space(0) with c "(" file ")" more
    if wordpos(c,self~CONDITIONS)>0 & c\=="" & fault~name~pos("(")=0 then return
    if wordpos(c,self~FILECONDITIONS)>0 & c\=="" & file\=="" & more=="" & file~datatype("S") then return
    call benchRefuse "INVALID_ARGUMENT","signal takes one of:" self~CONDITIONS||"; or with a file, as ENDFILE(SYSIN):" self~FILECONDITIONS
  end
  if fault~kind=="api_fail" then do
    if wordpos(fault~name,"GET ALLOCATE")=0 then call benchRefuse "INVALID_ARGUMENT","api_fail takes the name GET (the input ends at that GET) or ALLOCATE (no storage is left for it). Raise any other condition with signal"
    if fault~value<1 then call benchRefuse "INVALID_ARGUMENT","value is the number of the" fault~name "that fails, from 1"
    self~happened(run,fault)
  end

::class BenchPl1Run public subclass BenchCppRun
::constant module_version "0.1-dev20"
::constant module_lastChanged "2026-12-31"
/* PAY(3), EMP.NAME: the variable that holds it is the first word, unless that is a live procedure */
::method find private
  use strict arg list,target
  t=target~upper~space(0)
  parse var t one "." two
  if two\=="" then do
    parse var two two "(" .; parse var two two "." .
    do i=list~items to 1 by -1; if list[i]["function"]==one & list[i]["name"]==two then return i; end
  end
  if t~left(4)=="HEAP" then if t~substr(5)~datatype("W") then t="heap"t~substr(5)
  if t~left(8)=="STORAGE." then t="heap"t~substr(13)
  t=t~translate("  ","(.")~word(1)
  do i=list~items to 1 by -1; if list[i]["name"]==t then return i; end
  return 0
::method overlays; return .false             /* the recording has the changed value already */
::method checkSet
  use strict arg fault
  self~checkSet:super(fault)
  if fault~name~upper~space(0)~verify("ABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789_#@$(),.-+")>0 then call benchRefuse "INVALID_ARGUMENT","name a variable, such as QTY, PAY(3) or EMP.HOURS"
  if fault~name~left(4)~upper=="HEAP" then call benchRefuse "INVALID_ARGUMENT","name the variable, as the program does; heap1 is a name of the bench"
::method callLine private                    /* a step is a statement: what changed, it did.  After a RETURN it is the statement that waited */
  use strict arg n,depth
  parse value self~kindAt(n-1) with kind "/"
  if kind=="RETURN" then return self~callLine:super(n,depth)
  return self~lineAt(n-1)
::method notes                               /* leaks and what a compiler would not say */
  if \self~ended then return .array~new
  return self~noteList
::method leaks
  if self~outcome\=="RETURNED" then return -1
  k=0
  do n over self~noteList; if n[1]=="NOT_FREED" then k=k+1; end
  return k
::method changes
  use strict arg n
  list=self~changes:super(n)
  do ev over self~eventsAt(n)
    if wordpos(ev[3],"display alloc free")=0 & ev[4]~left(5)\=="file:" then iterate
    c=.directory~new
    c["event"]=ev[1]; c["action"]=ev[3]; c["where"]=ev[4]; c["by"]=ev[5]; c["line"]=ev[6]; c["old"]=ev[7]; c["new"]=ev[8]
    list~append(c)
  end
  return list
