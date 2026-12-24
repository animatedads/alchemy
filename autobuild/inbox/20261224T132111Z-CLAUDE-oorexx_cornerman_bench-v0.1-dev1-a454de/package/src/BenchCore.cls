/* BenchCore.cls - what every engine of Cornerman Bench looks like from the bench's side.
 * Architecture: Tom Dyer.  Code: Claude (Opus 5.6), 24 December 2026.  Lane cornerman-bench.
 *
 * An engine runs a program step by step and repeats a run exactly.  The bench never asks an engine
 * for more than that: going back, timelines and faults at a step are built on it here.
 *
 * STEPS.  Position n means that n steps are done.  State at n is what the next step will find.     */
::options digits 45

::routine benchRefuse public
  use strict arg code,detail,line=0
  raise syntax 98.900 array(.BenchRefusal~new(code,detail,line))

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
  return .BenchRefusal~new("INTERNAL","the bench itself failed:" co~code text,0,where)

::class BenchRefusal public                /* the bench says no.  A program that is refused is an outcome, not this */
::constant module_version "0.1-dev1"
::constant module_lastChanged "2026-12-24"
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
::constant module_version "0.1-dev1"
::constant module_lastChanged "2026-12-24"
::attribute step get
::attribute kind get
::attribute name get
::attribute value get
::method init
  expose step kind name value
  use strict arg step,kind,name,value
/* A schedule (api_fail, halt) rules from its step on.  A value is put in at its step, so a fork at that
   very step stands before it. */
::method isSchedule
  expose kind
  return wordpos(kind,"api_fail halt")>0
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
::constant module_version "0.1-dev1"
::constant module_lastChanged "2026-12-24"
::method id abstract
::method title abstract
::method version abstract                  /* of the engine itself: part of every recipe */
::method level abstract                    /* source or machine */
::method faultKinds abstract               /* blank-separated */
::method targets abstract                  /* what why and memory take, in words */
::method credit abstract
::method newRun abstract                   /* source, input, array of BenchFault, most steps */
::method checkFault                        /* before a fork: refuse a fault that cannot be */
  use strict arg run,fault
  if wordpos(fault~kind,self~faultKinds)=0 then call benchRefuse "INVALID_ARGUMENT",self~title "takes these faults:" self~faultKinds"; not" fault~kind

/* One run of one program with its faults.  Everything up to ~reached can be read at any step. */
::class BenchRun public
::constant module_version "0.1-dev1"
::constant module_lastChanged "2026-12-24"
::attribute reached                        /* steps recorded */
::attribute ended                          /* no step can follow */
::attribute outcome                        /* RUNNING RETURNED EXITED REFUSED LIMIT */
::attribute value                          /* what the program returned, .nil if nothing */
::attribute refusal                        /* directory code message hint line, or .nil */
::attribute work                           /* steps really carried out, repeats included */
::method init
  self~reached=0; self~ended=.false; self~outcome="RUNNING"; self~value=.nil; self~refusal=.nil; self~work=0
::method extend abstract                   /* record up to this step, or to the end */
::method state abstract                    /* n -> directory */
::method lineAt abstract                   /* n -> source line that comes next, 0 if none */
::method changes abstract                  /* n -> array of directories: what step n did */
::method memory abstract                   /* n, address, count -> directory */
::method lastWrite abstract                /* n, target -> directory or .nil */
::method stepText abstract                 /* n -> everything step n left behind, for comparing two runs */
::method firstDifference                   /* with another run, up to a step; 0 if they are the same */
  use strict arg other,upTo
  do n=1 to upTo
    if self~stepText(n)\==other~stepText(n) then return n
  end
  return 0
