/* Verify pooled renderer nodes resolve to current game objects. */
game=.CrateCrasher~new
scene=.OodScene3D~new
adapter=.Crate3DAdapter~new(scene)
adapter~update(game~commands,game)
checks=0
first=0; last=0
do n=1 to 100
  owner=adapter~ownerOf(n)
  if owner==.nil then iterate
  if owner['KIND']\=='crate' then iterate
  if owner['INDEX']=1 then first=n
  if owner['INDEX']=8 then last=n
end
call check first>0 & last>0
view=.PickStub~new(first)
owner=adapter~pickOwner(view,.nil,3,4)
call check owner['KIND']=='crate' & owner['INDEX']=1
cmds=game~commands
reduced=.array~new
do i=1 to cmds~items
  if i\=2 then reduced~append(cmds[i])
end
adapter~update(reduced,game)
owner=adapter~ownerOf(first)
call check owner['INDEX']=2
call check adapter~ownerOf(last)==.nil
view=.PickStub~new(9999)
call check adapter~pickOwner(view,.nil,0,0)==.nil
adapter~update(game~commands,game)
call check adapter~ownerOf(first)['INDEX']=1
replacement=.CrateCrasher~new
adapter~update(replacement~commands,replacement)
call check adapter~ownerOf(first)['INDEX']=1
say checks 'picking checks PASS'
exit 0
check: procedure expose checks
  use strict arg ok
  if \ok then do
    say 'FAIL picking check' checks+1
    exit 1
  end
  checks+=1
  return
::class PickStub
::method init
  expose node
  use strict arg node
::method pick
  expose node
  use strict arg control,x,y
  if node=9999 then return .nil
  return .PickHit~new(node)
::class PickHit
::attribute node get
::method init
  expose node
  use strict arg node
::requires 'Crate3DAdapter.cls'
::requires 'CrateCrasher.cls'
::requires 'ood3dScene.cls'
