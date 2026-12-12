r=.AlchemyPrologRuntime~new
e=r~engine
x=r~variable('X')
q=e~query('user','between',.array~of(r~integer(1),r~integer(3),x))
if \q~nextSolution then exit 1
if x~text \= '1' then exit 2
q~cut
if e~liveQueryCount \= 0 then exit 3
y=r~variable('Y')
q=e~query('user','between',.array~of(r~integer(4),r~integer(5),y))
values=''
do while q~nextSolution
 values=values y~text
end
if values~strip \= '4 5' then exit 4
if e~liveQueryCount \= 0 then exit 5
e~close
say 'PASS cut, exhaustion, engine reuse'
::requires 'AlchemyProlog.cls'
