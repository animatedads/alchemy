checks=0
frames=.array~of(.SpriteFrame~new('cloud1',2),.SpriteFrame~new('cloud2',1))
a=.SpriteAnimation~new(frames)
frames~empty
call check a~asset='cloud1','animation owns frame collection'
a~tick(1/60)
call check a~asset='cloud1','frame duration'
a~tick(1/60)
call check a~asset='cloud2','advance animation'
a~tick(1/60)
call check a~asset='cloud1','animation loops'
b=.GameBounds~new(.GamePosition~new(80,10),20,10)
s=.SpriteVisual~new(b,a)
layer=.SceneLayer~new(0.5); layer~add(s)
cam=.PlatformCamera~new(100,500); cam~follow(.GamePosition~new(100,0))
cmd=layer~commands(cam)
call check cmd[1][2]=55,'parallax half speed'
call check cmd[1][1]='cloud1','sprite asset reference'
s~tick(1/60); s~tick(1/60)
cmd=layer~commands(cam)
call check cmd[1][1]='cloud2','live animation rendered'
map=.PlatformMap~new
map~add(.PlatformTile~new(.GameBounds~new(.GamePosition~new(50,90),100,10),'ground'))
player=.GameBounds~new(.GamePosition~new(100,70),10,20)
view=.LayeredView~new; view~addBehind(layer)
front=.SceneLayer~new; front~add(.SpriteVisual~new(b,.SpriteAnimation~new(.array~of(.SpriteFrame~new('grass',1)))))
view~addAhead(front)
cmd=view~commands(map,cam,player)
call check cmd~items=4,'all layers composed'
call check cmd[1][1]='cloud2' & cmd[2][1]='ground' & cmd[3][1]='player' & cmd[4][1]='grass','stable painter order'
call check cmd[3][2]=50,'legacy player coordinates preserved'
cmd[1][1]='changed'
call check view~commands(map,cam,player)[1][1]='cloud2','frame snapshot isolated'
cam~follow(.GamePosition~new(450,0))
call check layer~commands(cam)~items=0,'offscreen layer culled'
say checks 'PASS'
exit 0
check:
  use strict arg ok,label
  if \ok then do
    say 'FAIL' label
    exit 1
  end
  checks=checks+1
  say 'PASS' label
  return
::requires 'Visual.cls'
