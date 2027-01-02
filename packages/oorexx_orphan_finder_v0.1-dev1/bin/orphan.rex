/* orphan.rex - what never ran in a module, why, and what it does when it is made to run.
 * Architecture: Tom Dyer.  Code: Claude (Opus 5.6), 2 January 2027.
 *
 *   rexx bin/orphan.rex FILE [--input FILE]... [--driver FILE] [--entry "NAME NAME"] [--bench] [--steps N]
 *
 * FILE ends in .c, or in .pli or .pl1.  Each --input is a run of its own; without one there is one run with no input.
 * --driver is source that is put behind a module that has no main program.  Exit 0: everything ran.  1: something did not.
 * 2: the call is wrong or the source is not read.                                                                      */
  args=arg(1)~makeArray(" "); if .SysCArgs\==.nil then if .SysCArgs~isA(.array) then args=.SysCArgs
  signal on syntax name failed
  file=""; inputs=.array~new; driver=""; entries=""; bench=.false; steps=""
  i=1
  do while i<=args~items
    a=args[i]
    select
      when a=="--input" then do; i=i+1; inputs~append(orphanFile(args[i])); end
      when a=="--driver" then do; i=i+1; driver=orphanFile(args[i]); end
      when a=="--entry" then do; i=i+1; entries=args[i]; end
      when a=="--steps" then do; i=i+1; steps=args[i]; end
      when a=="--bench" then bench=.true
      when a~left(2)=="--" then call usage "no option" a
      when file=="" then file=a
      otherwise call usage "one source at a time; the second is" a
    end
    i=i+1
  end
  if file=="" then call usage "no source is given"
  log=.OrphanLog~new("oorexx_orphan_finder",.error)
  kind=file~substr(file~lastPos(".")+1)~lower
  select
    when kind=="c" then surveyClass=.context~package~loadPackage("OrphanC.cls")~findClass("OrphanCSurvey")
    when kind=="pli" | kind=="pl1" then surveyClass=.context~package~loadPackage("OrphanPl1.cls")~findClass("OrphanPl1Survey")
    otherwise call usage "C (.c) and PL/I (.pli, .pl1) are read, and not" file
  end
  log~line("reading" file)
  survey=surveyClass~new(orphanFile(file),driver)
  if steps\=="" then survey~stepLimit=steps
  if entries\=="" then survey~entries(entries)
  if inputs~items=0 then inputs~append("")
  n=0
  do input over inputs
    n=n+1; o=survey~run(input)
    log~line("run" n "of" inputs~items":" o~text)
  end
  found=survey~findings
  if bench then do f over found
    t=survey~open(f)
    log~line("bench" f~number "of" found~items":" t~code)
  end
  do l over .OrphanReport~lines(survey,filespec("N",file),found); say l; end
  exit (found~items>0)
failed:
  c=condition("O")
  if c~message~left(7)=="USAGE: " then do
    .error~say("orphan:" c~message~substr(8))
    .error~say('usage: rexx bin/orphan.rex FILE [--input FILE]... [--driver FILE] [--entry "NAME NAME"] [--bench] [--steps N]')
    exit 2
  end
  .error~say("orphan: rc="rc "sigl="sigl "condition("condition("C")")" condition("D"))
  .error~say("orphan:" c~message)
  exit 2
::requires "OrphanReport.cls"
::routine usage                             /* an exit here would only leave the routine */
  use arg why
  raise syntax 93.900 additional("USAGE:" why)
::routine orphanFile
  use strict arg name
  s=.stream~new(name)
  if s~open("READ")\=="READY:" then call usage "cannot read" name
  t=s~charIn(1,s~chars); s~close
  return t~changeStr("0d0a"x,"0a"x)
