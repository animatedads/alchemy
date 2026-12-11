/* Actual native presenter, independent of the window host. */
p = .KingdomPresenter~new
q = .KingdomPresenter~new
call check 'west is visible initially', has(p~commands,'WEST') & \has(p~commands,'EAST')
call check 'unmapped key is ignored', \p~key(999)
call check 'camera does not advance clock', p~key(39) & p~status~pos('Time: 0') = 1
call check 'camera pans back', p~key(37) & p~status~pos('Camera: 0') > 0
before = p~status
cmds = p~commands
cmds[1][2] = 999
call check 'command snapshots detached', p~status == before & p~commands[1][2] \= 999
scaled = p~commands(360,220)
base = p~commands
call check 'renderer projection scales coordinates', scaled[1][2] = 2*base[1][2] & scaled[1][4] = 2*base[1][4]
call check 'zero width returns empty projection', p~commands(0,110)~items = 0
 do i = 1 to 300
  p~tick
  q~tick
  if i//2 = 0 then q~key(37)
  else q~key(39)
  discard = q~commands(333,191)
end
parse value p~status with ps ' Camera:' .
parse value q~status with qs ' Camera:' .
call check 'camera-neutral 300 timer callbacks', ps == qs & ps~pos('Time: 300') = 1
 do 10
  p~key(39)
end
call check 'east visible on return', has(p~commands,'EAST') & \has(p~commands,'WEST')
call check 'five villagers and four houses visible', count(p~commands,'VILLAGER') = 5 & count(p~commands,'HOUSE') = 4
call check 'camera returns exact state', p~status~pos('East: 475 595 4 5 0 10') > 0
p~key(84)
call check 'manual advance 30 seconds', p~status~pos('Time: 330') = 1
call check 'projection clips on boundary', clipped(p~commands(333,191),333,191)
say 'PASS 13 presenter checks'
exit 0
check: procedure
  use strict arg label, ok
  if \ok then do
    say 'FAIL' label
    exit 1
  end
  say 'PASS' label
  return
has: procedure
  use strict arg cmds, id
  return count(cmds,id) > 0
count: procedure
  use strict arg cmds,id
  n=0
  do c over cmds
    if c[1] = id then n+=1
  end
  return n
clipped: procedure
  use strict arg cmds,w,h
  do c over cmds
    if c[2] < 0 | c[3] < 0 | c[2]+c[4] > w+0.00001 | c[3]+c[5] > h+0.00001 then return .false
  end
  return .true
::requires 'KingdomPresenter.cls'
