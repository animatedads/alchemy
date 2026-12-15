/* UmiCrash.cls -- a step job that breaks the box it runs in (rexxos_grid_emulator v0.1-dev25).
   Architecture: Tom Dyer.  Coding: Claude (Opus 5.5), grid chat, 13 Dec 2026.
   Data: one whole number per row, as StepJob.  Step 3 kills the process it runs in, every time: it stands in for
   work that an overflow takes over or crashes.  Run with JOB ... umi it can only kill its µMI: the MI restarts the
   µMI, tries the step twice more, then reports a JOB ERROR, and every other job and MI carries on. */
::class UmiCrash public
::method init
  expose values rows
  use strict arg data, rows
  values=.array~new
  do line over data~makeArray("0a"x); line=line~strip; if line\=="" then values~append(line); end
::method steps
  expose values rows
  return (values~items+rows-1)%rows
::method zero
  return 0
::method add
  use strict arg a, b
  return a+b
::method compute
  expose values rows
  use strict arg k
  if k=3 then address system "kill -9 $PPID"     /* the shell's parent is the process this job runs in */
  t=0
  do i=(k-1)*rows+1 to min(k*rows, values~items); t+=values[i]; end
  return t
::method report
  use strict arg v
  return "sum="v
