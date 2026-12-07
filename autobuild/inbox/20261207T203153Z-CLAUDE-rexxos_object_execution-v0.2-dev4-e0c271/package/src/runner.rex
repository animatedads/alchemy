/* runner.rex Node role maxobj=N fabricRoot [mu=NAME] [udp]
   Architecture: Tom Dyer.  Code: Claude (Opus 5.5). */
parse arg node role cap root rest
role = translate(role)
if left(translate(cap), 7) = 'MAXOBJ=' then cap = substr(cap, 8)
mu = 'MU-'node; udp = 0
do w over rest~makearray(' ')
  if left(translate(w), 3) = 'MU=' then mu = substr(w, 4)
  if translate(w) = 'UDP' then udp = 1
end
if node = '' | verify(node, 'ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789_-') > 0 then exit 2
if (role \= 'LIVE' & role \= 'SPARE') | \datatype(cap, 'W') | root = '' then exit 2
if cap < 1 then exit 2
exit .ApplicationRunner~new(node, role, cap, mu, udp, root)~run
::requires 'Runner.cls'
