/* ShellProbe.cls -- a job that tries what a real MI forbids: a command in its own code, a command in code it
   builds at run time, a file, an external function; and that rxunixsys works inside its own root.  Architecture: Tom Dyer.  Coding: Claude (Opus 5.5), 9 Dec 2026. */
::class ShellProbe public
::attribute context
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
  out=out self~tryUnix
  return out~strip
::method tryUnix             /* rxunixsys inside the MI root works; outside it is refused */
  expose context
  signal on syntax name no
  f=context["root"]"/lease.key"
  call SysUmask 63
  call lineout f, "probe"; call lineout f
  if SysChmod(f, "rw-------")\=0 then return "unix=failed"
  if SysStat(f, "P")\=="-rw-------" then return "unix=failed(stat)"
  if \datatype(SysGetpid(), "W") then return "unix=failed(pid)"
  out="unix=ok"
  signal on syntax name out
  call SysChmod "/tmp/grid-emu-outside.key", "rw-------"
  return out "outside=allowed"
out:
  return out "outside=refused"
no:
  return "unix=refused"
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
