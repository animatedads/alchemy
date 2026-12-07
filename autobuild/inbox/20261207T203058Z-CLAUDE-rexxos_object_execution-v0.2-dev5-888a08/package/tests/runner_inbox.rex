/* Test: safe read servicing must not dispatch mutation/control messages. */
parse arg root
call SysMkDir root
f = .LocalFabric~new(root)
r = .ProbeRunner~new('Probe', 'LIVE', 2, 'A', 0, root)
f~send('Probe', 'Client', 'TASK first')
f~send('Probe', 'Client', 'READ req1 P9 0 Client', .array~of(1))
f~send('Probe', 'Client', 'PROFILE second')
r~serviceReads
m = f~receive('Client')
if m~items \= 1 then exit 1
if m[1][1] \== 'READREJECT req1 P9 NOTPROVIDER' then exit 2
if r~seen~items \= 0 then exit 3
r~pump
if r~seen~items \= 2 then exit 4
if r~seen[1] \== 'TASK first' | r~seen[2] \== 'PROFILE second' then exit 5
say 'PASS committed-state READ serviced; control messages deferred and dispatched in FIFO order'
exit 0
::requires '../src/Runner.cls'
::class ProbeRunner subclass ApplicationRunner
::method init
  expose seen
  forward class (super) continue
  seen = .array~new
::attribute seen get
::method dispatch
  expose seen
  use strict arg m
  seen~append(m[1])
