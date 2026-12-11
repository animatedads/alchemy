/* Architecture: Tom Dyer. Implementation: ChatGPT GPT-6.2. */
::requires 'GameCore.cls'
::class PlatformTile public
::constant module_version '0.1-dev2'
::constant module_lastChanged '2026-12-10'
::attribute bounds get
::attribute appearance get
::method init
  expose bounds appearance
  use strict arg bounds,appearance='brick'
::method hitBelow
  use strict arg actor

::class RewardTile subclass PlatformTile public
::constant module_version '0.1-dev2'
::constant module_lastChanged '2026-12-10'
::attribute rewarded get
::method init
  expose rewarded spent
  use strict arg bounds
  self~init:super(bounds,'reward')
  rewarded=.GameSignal~new
  spent=.false
::method appearance
  expose spent
  if spent then return 'spent'
  return 'reward'
::method hitBelow
  expose spent rewarded
  use strict arg actor
  if spent then return
  spent=.true
  rewarded~emit(actor)

::class PlatformMap public
::constant module_version '0.1-dev2'
::constant module_lastChanged '2026-12-10'
::method init
  expose tiles
  tiles=.array~new
::method add
  expose tiles
  use strict arg tile
  tiles~append(tile)
::method snapshot
  expose tiles
  return tiles~copy

::class AxisSweep public
::constant module_version '0.1-dev2'
::constant module_lastChanged '2026-12-10'
::method move
  use strict arg body,map,axis,delta
  if delta=0 then return .nil
  p=body~position
  if axis='X' then do
    start=p~x; span=body~width; cross=p~y; crossSpan=body~height
  end
  else do
    start=p~y; span=body~height; cross=p~x; crossSpan=body~width
  end
  travel=delta
  hit=.nil
  do tile over map~snapshot
    b=tile~bounds; q=b~position
    if axis='X' then do
      near=q~x; far=near+b~width; low=q~y; high=low+b~height
    end
    else do
      near=q~y; far=near+b~height; low=q~x; high=low+b~width
    end
    if cross>=high | cross+crossSpan<=low then iterate
    if delta>0 then do
      gap=near-start-span
      if gap>=0 & gap<=travel then do
        if hit==.nil | gap<travel then hit=tile
        travel=gap
      end
    end
    else do
      gap=far-start
      if gap<=0 & gap>=travel then do
        if hit==.nil | gap>travel then hit=tile
        travel=gap
      end
    end
  end
  if axis='X' then p~x=start+travel
  else p~y=start+travel
  return hit

::class PlatformBody public
::constant module_version '0.1-dev2'
::constant module_lastChanged '2026-12-10'
::attribute grounded get
::method init
  expose actor body velocity map gravity sweep grounded
  use strict arg actor,body,velocity,map,gravity=900
  sweep=.AxisSweep~new
  grounded=.false
::method jump
  expose grounded velocity
  use strict arg speed
  if \grounded then return .false
  velocity~y=-abs(speed)
  grounded=.false
  return .true
::method tick
  expose actor body velocity map gravity sweep grounded
  use strict arg dt
  if sweep~move(body,map,'X',velocity~x*dt)\==.nil then velocity~x=0
  velocity~y=velocity~y+gravity*dt
  dy=velocity~y*dt
  hit=sweep~move(body,map,'Y',dy)
  grounded=.false
  if hit\==.nil then do
    velocity~y=0
    if dy>0 then grounded=.true
    if dy<0 then hit~hitBelow(actor)
  end

::class PlatformCamera public
::constant module_version '0.1-dev2'
::constant module_lastChanged '2026-12-10'
::attribute x get
::attribute width get
::method init
  expose x width worldWidth
  use strict arg width,worldWidth
  x=0
::method follow
  expose x width worldWidth
  use strict arg position
  x=max(0,min(max(0,worldWidth-width),position~x-width/2))
::method screenX
  expose x
  use strict arg worldX
  return worldX-x

::class PlatformView public
::constant module_version '0.1-dev2'
::constant module_lastChanged '2026-12-10'
::method commands
  use strict arg map,camera,player
  resultList=.array~new
  do tile over map~snapshot
    b=tile~bounds
    sx=camera~screenX(b~position~x)
    if sx+b~width<=0 | sx>=camera~width then iterate
    resultList~append(.array~of(tile~appearance,sx,b~position~y,b~width,b~height))
  end
  resultList~append(.array~of('player',camera~screenX(player~position~x),player~position~y,player~width,player~height))
  return resultList
