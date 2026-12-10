/* GrantJob.cls -- StepJob that requires a package, for the explicit grant check (rexxos_grid_emulator v0.1-dev6,
   asked by the Boston Crab chat).  Architecture: Tom Dyer.  Coding: Claude (Opus 5.5), grid chat, 10 Dec 2026, from
   StepJob by Claude (Opus 5.5), Cornerman chat.
   Data: one whole number per row.  A row reading RAISE makes the step that reaches it raise 88.900, on purpose.
   Job interface: init(data, rows), steps, zero, add, compute(k), report. */
::class GrantJob public
::method module_version class
  return "0.1-dev6"
::method module_lastChanged class
  return "2026-12-10"
::method init
  expose values rows
  use strict arg data, rows
  values=.array~new
  do line over data~makeArray("0a"x)
    line=line~strip; if line=="" then iterate
    values~append(line)
  end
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
  do i=(k-1)*rows+1 to min(k*rows, values~items)
    if values[i]=="RAISE" then raise syntax 88.900 array("JOB_TEST_RAISE (StepJob row" i")")
    t+=values[i]
  end
  return t
::method report
  use strict arg v
  return "sum="v
::requires "ClusterPart.cls"     /* any package the MI can resolve: the point is that the job requires one */
