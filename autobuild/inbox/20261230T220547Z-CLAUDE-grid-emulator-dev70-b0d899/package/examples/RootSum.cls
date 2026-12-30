/* RootSum.cls -- a step job that needs an injected library (rexxos_grid_emulator v0.1-dev32).
   Architecture: Tom Dyer (15 Dec 2026: injection of specially compiled external libraries; "in the emulator we will
   use normal libraries to load").  Coding: Claude (Opus 5.5), grid chat.
   Data: one whole number per row, as StepJob.  Each step sums the square roots of the squares of its rows, through
   RxCalcSqrt in the library "umimath": ooRexx's own librxmath.so, injected under a name found nowhere else, so the
   job runs only in a µMI that was given it.  Run with JOB ... umiprovide=FILE. */
::requires "umimath" LIBRARY
::class RootSum public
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
  t=0
  do i=(k-1)*rows+1 to min(k*rows, values~items); t+=format(RxCalcSqrt(values[i]*values[i], 9), , 0); end
  return t
::method report
  use strict arg v
  return "rootsum="v
