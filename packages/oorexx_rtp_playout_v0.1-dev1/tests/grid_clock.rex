/* Real accepted GridClock, not a mock. Scheduler controls advancement. */
numeric digits 30
clock=.GridClock~new('VIRTUAL','RTP-PLAYOUT',1765411200,10000)
p=.RtpPlayout~new(2,8)
base=clock~nowF
pcm='e803'x~copies(160)
if p~offer(1,0,pcm,base)\=='ACCEPTED' then exit 1
if p~offer(3,320,pcm,base)\=='ACCEPTED' then exit 2
clock~advance(39999)
if p~read(clock~nowF)\==.nil then exit 3
clock~advance(1)
f=p~read(clock~nowF)
if f[1]\=='AUDIO' | f[4]\==pcm | f[5]\==base+40000 then exit 4
clock~advance(20000)
f=p~read(clock~nowF)
if f[1]\=='CONCEALED' | f[2]\==2 then exit 5
clock~advance(20000)
f=p~read(clock~nowF)
if f[1]\=='AUDIO' | f[2]\==3 then exit 6
if p~read(clock~nowF)\==.nil then exit 7
say 'PASS accepted GridClock virtual playout 7 assertions'
exit 0
::requires 'GridClock.cls'
::requires 'RtpPlayout.cls'
