/* Architecture: Tom Dyer. Implementation: ChatGPT GPT-6.2. */
::requires 'Platform.cls'
::class PlatformInput public
::constant module_version '0.1-dev3'
::constant module_lastChanged '2026-12-10'
::method init
  expose held jumpPending
  held=.directory~new
  jumpPending=.false
::method press
  expose held jumpPending
  use strict arg key
  key=key~upper
  if held~hasIndex(key) then return
  held[key]=.true
  if key='JUMP' then jumpPending=.true
::method release
  expose held
  use strict arg key
  held~remove(key~upper)
::method direction
  expose held
  return held~hasIndex('RIGHT')-held~hasIndex('LEFT')
::method takeJump
  expose jumpPending
  pending=jumpPending
  jumpPending=.false
  return pending
::method clear
  expose held jumpPending
  held~empty
  jumpPending=.false

::class PlatformController public
::constant module_version '0.1-dev3'
::constant module_lastChanged '2026-12-10'
::method init
  expose input velocity body speed jumpSpeed
  use strict arg input,velocity,body,speed=120,jumpSpeed=350
::method tick
  expose input velocity body speed jumpSpeed
  use strict arg dt
  velocity~x=input~direction*speed
  if input~takeJump then body~jump(jumpSpeed)

::class PlatformFrame public
::constant module_version '0.1-dev3'
::constant module_lastChanged '2026-12-10'
::method init
  expose clock scene map camera player view
  use strict arg clock,scene,map,camera,player,view
::method advance
  expose clock scene camera player
  use strict arg ticks
  clock~advance(scene,ticks)
  camera~follow(player~position)
::method commands
  expose map camera player view
  return view~commands(map,camera,player)
