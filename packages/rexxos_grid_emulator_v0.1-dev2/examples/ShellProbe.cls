/* ShellProbe.cls -- a job that tries what a real MI forbids: a command in its own code, a command in code it
   builds at run time, a file, an external function.  Architecture: Tom Dyer.  Coding: Claude (Opus 5.5), 9 Dec 2026. */
::class ShellProbe public
::method init
  use strict arg data, rows
::method steps
  return 1
::method zero
  return ""
::method add
  use strict arg a, b
  return (a b)~strip
::method compute
  use strict arg k
  out=""
  address system "ls / >/dev/null 2>&1"
  if rc==0 then out=out "direct=ran"; else out=out "direct=refused(rc="rc")"
  r=.Routine~new("probe", .array~of("address system 'ls / >/dev/null 2>&1'", "return rc"))
  rc2=r~call
  if rc2==0 then out=out "dynamic=ran"; else out=out "dynamic=refused(rc="rc2")"
  out=out self~tryStream
  out=out self~tryCall
  return out~strip
::method tryStream
  signal on syntax name no
  call lineout "/tmp/shellprobe.txt", "x"
  return "stream=ran"
no:
  return "stream=refused"
::method tryCall
  signal on syntax name no
  call SysFileDelete "/tmp/shellprobe-none.txt"
  return "call=ran"
no:
  return "call=refused"
::method report
  use strict arg total
  return total
