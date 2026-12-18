/* Exercise actual public scene API and game command snapshots. */
game=.CrateCrasher~new
scene=.OodScene3D~new
adapter=.Crate3DAdapter~new(scene)
checks=0
call check scene~takeBatch~pos('mat ')>0
adapter~update(game~commands)
call check adapter~allocated=27
batch=scene~takeBatch
call check batch~pos('trs ')>0 & batch~pos('show ')>0
adapter~update(game~commands)
call check adapter~allocated=27
call check scene~takeBatch~pos('node ')=0
cmds=game~commands
reduced=.array~new
do i=1 to cmds~items
  if i\=2 then reduced~append(cmds[i])
end
cmds=reduced
adapter~update(cmds)
call check adapter~allocated=27
batch=scene~takeBatch
call check batch~pos('show ')>0 & batch~right(1)=='0'
adapter~update(game~commands)
call check adapter~allocated=27
call check scene~takeBatch~pos('node ')=0
say checks '3D adapter checks PASS'
exit 0
check: procedure expose checks
  use strict arg ok
  if \ok then do
    say 'FAIL 3D check' checks+1
    exit 1
  end
  checks+=1
  return
::requires 'Crate3DAdapter.cls'
::requires 'CrateCrasher.cls'
::requires 'ood3dScene.cls'
