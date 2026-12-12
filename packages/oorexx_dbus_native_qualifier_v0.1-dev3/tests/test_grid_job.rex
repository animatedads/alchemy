job=.GridAbiJob~new('1'||'0a'x||'2'||'0a'x,1)
if job~steps \== 2 then exit 50
if job~zero \== 0 then exit 51
v=job~add(job~compute(1),job~compute(2))
if v \== 3 then exit 52
if job~report(v) \== 'sum=3' then exit 53
say 'PASS Grid job contract and native extension call'
::requires '../examples/GridAbiJob.cls'
