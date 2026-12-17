/* Run Grid job contract in direct ooRexx, on a private test bus. */
job=.GridDBusProbeJob~new('1'||'0a'x||'2'||'0a'x,1)
if job~steps \== 2 then exit 65
v=job~add(job~compute(1),job~compute(2))
if v \== 3 then exit 66
if job~report(v) \== 'bus-ok=3' then exit 67
say 'PASS native libdbus ListNames via Grid job contract'
::requires '../examples/GridDBusProbeJob.cls'
