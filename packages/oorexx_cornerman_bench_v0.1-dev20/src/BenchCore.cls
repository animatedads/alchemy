/* BenchCore.cls - what every engine of Cornerman Bench looks like from the bench's side.
 * Architecture: Tom Dyer.  Code: Claude (Opus 5.6), 24 December 2026.  Lane cornerman-bench.
 *
 * dev2: an engine never runs here.  One run is one text sent away (program, faults, most steps) and one
 * recording that comes back.  It is a pure function: the same text gives the same recording on any node, so
 * it may be sent again.  Going back, timelines and every question are answered from the recording.
 *
 * STEPS.  Position n means that n steps are done.  State at n is what the next step will find.     */
::options digits 45

::routine benchRefuse public
  use strict arg code,detail,line=0
  raise syntax 98.900 array(.BenchRefusal~new(code,detail,line))

/* Seconds on the bench's clock, with fractions. */
::routine benchSeconds public
  return .DateTime~new~fullDate/1000000

/* The refusal inside a trapped condition, or INTERNAL for anything else. */
::routine benchRefusalFrom public
  use strict arg co
  if co~additional~isA(.array) then do
    if co~additional~items>0 then if co~additional[1]~isA(.BenchRefusal) then return co~additional[1]
  end
  text=co~message
  if text==.nil then text=co~errortext
  where=""
  if co~traceback~isA(.list) then if co~traceback~items>0 then where=co~traceback~makearray[1]~strip
  /* the text may hold a value of the user's program, so the log gets the number of the error and the place only */
  return .BenchRefusal~new("INTERNAL","the bench itself failed:" co~code text,0,"error" co~code where)

::class BenchRefusal public                /* the bench says no.  A program that is refused is an outcome, not this */
::constant module_version "0.1-dev20"
::constant module_lastChanged "2026-12-31"
::attribute code get
::attribute detail get
::attribute line get                       /* line of the user's program, 0 if none */
::attribute where get                      /* for the log only, never for the caller */
::method init
  expose code detail line where
  use strict arg code,detail,line=0,where=""
::method string
  expose code detail
  return code":" detail

::class BenchFault public
::constant module_version "0.1-dev20"
::constant module_lastChanged "2026-12-31"
::attribute step get
::attribute kind get
::attribute name get
::attribute value get
::method init
  expose step kind name value
  use strict arg step,kind,name,value
/* A schedule (api_fail, short_io, bad_answer, halt) rules from its step on.  A value is put in at its step, so a fork at that
   very step stands before it. */
::method isSchedule
  expose kind
  return wordpos(kind,"api_fail short_io bad_answer halt")>0
::method appliesAt
  expose step
  use strict arg n
  if self~isSchedule then return step<=n
  return step<n
::method string
  expose step kind name value
  return kind name value "at step" step

/* One engine: a language or a chip, and what it can do. */
::class BenchEngine public
::constant module_version "0.1-dev20"
::constant module_lastChanged "2026-12-31"
::method id abstract
::method title abstract
::method version abstract                  /* of the engine itself: part of every recipe */
::method level abstract                    /* source or machine */
::method faultKinds abstract               /* blank-separated */
::method targets abstract                  /* what why and memory take, in words */
::method credit abstract
::method caution; return ""                /* what a user must know before trusting an answer; "" if nothing */
::method takesFiles; return .false         /* a program can be given files */
::method heap; return 64                    /* MiB that one run of it needs in a µMI: with less it is not offered */
::method room; return self~heap             /* MiB that a run is given where the place has them: near the limit Rexx fails in odd ways before it says that storage is used up */
::attribute offers                         /* libraries that the operator allows, as words */
::method libraries; return ""              /* those that it can use, as words */
::method platforms; return ""              /* what a program can be run as; the first is what it is when nothing is said */
::method platformNote                      /* word -> what is like that platform, and what is not */
  use strict arg name
  return ""
::method kit                               /* libraries, as words -> what a place loads for such a run */
  use strict arg names
  return self
::method explorable                        /* name of a call -> the kind of fault that explore puts there */
  use strict arg name
  return "api_fail"
::method init
  self~offers=""
::method guestText abstract                /* one source text without files: what a place loads */
::method entry abstract                    /* the routine in it that takes a request and returns a recording */
::method newRun abstract                   /* source, input, array of BenchFault, most steps */
::method calls                             /* run -> the calls that explore can fail: arrays name number step line */
  return .array~new
::method checkFault                        /* before a fork: refuse a fault that cannot be */
  use strict arg run,fault
  if wordpos(fault~kind,self~faultKinds)=0 then call benchRefuse "INVALID_ARGUMENT",self~title "takes these faults:" self~faultKinds"; not" fault~kind

/* One run of one program with its faults.  Everything up to ~reached can be read at any step.
   A longer record is a new run from the start; each is at least four times the last, so repeats stay few. */
::class BenchRun public
::constant module_version "0.1-dev20"
::constant module_lastChanged "2026-12-31"
::attribute carrier                        /* sends a request away and returns the recording */
::attribute recorded                       /* there is a recording */
::attribute reached                        /* steps recorded */
::attribute ended                          /* no step can follow */
::attribute outcome                        /* RUNNING RETURNED EXITED REFUSED LIMIT */
::attribute value                          /* what the program returned, .nil if nothing */
::attribute refusal                        /* directory code message hint line, or .nil */
::attribute work                           /* steps for the meter: each step of the run once, repeats not */
::attribute metered                        /* steps the meter has seen, also in an earlier life of the session */
::attribute mostSteps
::attribute files                          /* files of the program as the caller gave them, "" if none */
::attribute platform                       /* word, "" if the engine has none */
::attribute libraries                      /* words, "" if none */
::attribute haltAt                         /* step of a halt, -1 if there is none */
::method init
  use strict arg faults,mostSteps
  self~files=""; self~platform=""; self~libraries=""
  self~recorded=.false; self~reached=0; self~ended=.false; self~outcome="RUNNING"; self~value=.nil; self~refusal=.nil
  self~work=0; self~metered=0; self~carrier=.nil; self~mostSteps=mostSteps; self~haltAt=-1
  do f over faults
    if f~kind="halt" then if self~haltAt<0 | f~step<self~haltAt then self~haltAt=f~step
  end
::method extend                            /* record up to this step at least, or to the end */
  use strict arg target
  if self~recorded then if self~ended | target<=self~reached then return
  most=self~mostSteps
  if self~haltAt>=0 then most=min(most,self~haltAt)
  target=min(target,most)
  ask=max(target,min(most,max(1000,self~reached*4)))
  before=self~reached
  got=self~carrier~fetch(self,ask,target)
  self~take(got[1],got[2])
  self~recorded=.true
  if self~reached<before then call benchRefuse "INTERNAL","a longer run stopped sooner:" self~reached "after" before
  if \self~ended & self~reached=self~haltAt then do
    r=.directory~new
    r["code"]="HALTED"; r["message"]="stopped by the fault put in at step" self~haltAt; r["hint"]=""; r["line"]=self~lineAt(self~reached)
    self~refusal=r; self~outcome="REFUSED"; self~ended=.true
  end
  if self~reached>self~metered then do
    self~work=self~work+self~reached-self~metered; self~metered=self~reached
  end
::method request abstract                  /* most steps -> the text that is sent away */
::method take abstract                     /* request, recording: read it.  Nothing in it is run */
::method state abstract                    /* n -> directory */
::method lineAt abstract                   /* n -> source line that comes next, 0 if none */
::method changes abstract                  /* n -> array of directories: what step n did */
::method memory abstract                   /* n, address, count -> directory */
::method lastWrite abstract                /* n, target -> directory or .nil */
::method stepText abstract                 /* n -> everything step n left behind, for comparing two runs */
::method leaks                             /* blocks still held at the end, -1 if the engine does not say */
  return -1
::method notes                             /* legal but seldom meant: arrays of code, line, text */
  return .array~new
::method firstDifference                   /* with another run, up to a step; 0 if they are the same */
  use strict arg other,upTo
  do n=1 to upTo
    if self~stepText(n)\==other~stepText(n) then return n
  end
  return 0

/* A text as the recordings have it (benchText of RunSource.cls, which is in the runs only). */
::routine benchEncode public
  use strict arg t
  if t\=="" then if t~verify(xrange("21"x,"7e"x))=0 then return "="t
  return "#"c2x(t)

/* The text of a class file without what a place without files cannot follow. */
::routine benchGuestText public
  use strict arg files
  out=.mutablebuffer~new
  do f over files
    path=f
    if f~pos("/")=0 then path=SysSearchPath("REXX_PATH",f)
    if path=="" then call benchRefuse "PLUGIN_UNAVAILABLE","this bench was installed without" f
    s=.stream~new(path)
    if s~open("read")\=="READY:" then call benchRefuse "PLUGIN_UNAVAILABLE","cannot read" f
    do l over s~arrayIn
      w=l~strip~word(1)~lower
      if w=="::requires" | w=="::options" then iterate
      out~append(l||"0a"x)
    end
    s~close
  end
  return out~string

/* Files for a program, as one text:   @file NAME   or   @hexfile NAME   begins a file; its text goes to the next such line.
   A line that begins with @@ stands for one that begins with @.  Answers an array of (name, bytes). */
::routine benchFiles public
  use strict arg text
  list=.array~new; seen=.set~new; name=""; hex=.false; body=.mutablebuffer~new; many=0
  t=text; if t~right(1)\=="0a"x then t=t"0a"x
  do while t\==""
    parse var t line ("0a"x) t
    head=line~strip("T","0d"x)
    if head~word(1)=="@file" | head~word(1)=="@hexfile" then do
      if name\=="" then call benchFileEnd
      name=head~subword(2)
      if name~words\=1 | name~length>200 then call benchRefuse "INVALID_ARGUMENT","files: a name is one word of at most 200 characters"
      if seen~hasIndex(name) then call benchRefuse "INVALID_ARGUMENT","files:" name "is there twice"
      seen~put(name); hex=(head~word(1)=="@hexfile"); body=.mutablebuffer~new
      iterate
    end
    if name=="" then do
      if line~strip=="" then iterate
      call benchRefuse "INVALID_ARGUMENT","files: the first line is @file NAME"
    end
    if line~left(2)=="@@" then line=line~substr(2)
    body~append(line,"0a"x)
  end
  if name\=="" then call benchFileEnd
  if list~items=0 then call benchRefuse "INVALID_ARGUMENT","files: no file is named"
  if list~items>64 | many>262144 then call benchRefuse "INVALID_ARGUMENT","files: at most 64, 256 KiB together"
  return list
  benchFileEnd:
    b=body~string
    if hex then do
      b=b~space(0)~changestr("0a"x,"")~changestr("0d"x,"")
      if b\=="" then if \b~datatype("X") | b~length//2=1 then call benchRefuse "INVALID_ARGUMENT","files:" name "is not hexadecimal"
      b=x2c(b)
    end
    if b~length>65536 then call benchRefuse "INVALID_ARGUMENT","files:" name "has more than 64 KiB"
    many=many+b~length; list~append(.array~of(name,b))
    return
