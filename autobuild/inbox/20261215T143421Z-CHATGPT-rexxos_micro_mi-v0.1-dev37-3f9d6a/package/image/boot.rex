/* Real ooRexx runtime acceptance program; not executed by stage MU0. */
if .probe~new(21)~twice <> 42 then exit 10
values = .array~of('REXXOS.PLATFORM','REXXOS.MI','REXXOS.LABELS','NEWSHELL.MI.RUNTIME')
if values~items <> 4 then exit 11
say 'UMI OOREXX PASS' 
exit 0
::class probe
::method init
  expose value
  use strict arg value
::method twice
  expose value
  return value * 2
