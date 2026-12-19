journal=.CrateReplayJournal~new(200)
session=journal~session
checks=0
keys=.array~of(37,37,32)
journal~frame(keys)
keys[1]=82
do tick=1 to 80
  keys=.array~new
  if tick=5 then keys~append(80)
  if tick=8 then keys~append(80)
  if tick=30 then keys~append(68)
  journal~frame(keys)
end
copy=journal~replay
call check journal~complete & journal~frameCount=81
call check copy~status==session~status
call check copy~game~ballX=session~game~ballX
call check copy~game~ballY=session~game~ballY
call check copy~game~paddleX=session~game~paddleX
a=copy~commands
b=session~commands
call check a~items=b~items
do n=1 to a~items
  call check a[n]~makeString('L',',')==b[n]~makeString('L',',')
end
small=.CrateReplayJournal~new(1)
small~frame(.array~of(37))
small~frame(.array~of(39))
call check \small~complete & small~frameCount=1
call check rejected(small)
call check invalid(small)
say checks 'replay checks PASS'
exit 0
check: procedure expose checks
  use strict arg ok
  if \ok then do
    say 'FAIL replay check' checks+1
    exit 1
  end
  checks+=1
  return
rejected: procedure
  use strict arg journal
  signal on syntax name refused
  journal~replay
  return .false
invalid: procedure
  use strict arg journal
  signal on syntax name refused
  journal~frame(.array~of('bad'))
  return .false
refused:
  return .true
::requires 'CrateReplayJournal.cls'
