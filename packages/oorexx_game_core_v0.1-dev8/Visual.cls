/* Architecture: Tom Dyer. Implementation: ChatGPT GPT-6.2. */
::requires 'Input.cls'
::class SpriteFrame public
::constant module_version '0.1-dev4'
::constant module_lastChanged '2026-12-10'
::attribute asset get
::attribute duration get
::method init
  expose asset duration
  use strict arg asset,duration
  if duration<=0 | \duration~datatype('W') then raise syntax 93.900 array('Positive integer duration required')

::class SpriteAnimation public
::constant module_version '0.1-dev4'
::constant module_lastChanged '2026-12-10'
::method init
  expose frames index elapsed
  use strict arg frames
  if frames~items=0 then raise syntax 93.900 array('Animation needs frames')
  frames=frames~copy
  index=1; elapsed=0
::method asset
  expose frames index
  return frames[index]~asset
::method tick
  expose frames index elapsed
  use strict arg dt
  elapsed=elapsed+1
  if elapsed>=frames[index]~duration then do
    elapsed=0
    index=index//frames~items+1
  end

::class SceneLayer public
::constant module_version '0.1-dev4'
::constant module_lastChanged '2026-12-10'
::method init
  expose factor items
  use strict arg factor=1
  items=.array~new
::method add
  expose items
  use strict arg visual
  items~append(visual)
::method commands
  expose factor items
  use strict arg camera
  commands=.array~new
  do visual over items~copy
    b=visual~bounds
    sx=b~position~x-camera~x*factor
    if sx+b~width<=0 | sx>=camera~width then iterate
    commands~append(.array~of(visual~appearance,sx,b~position~y,b~width,b~height))
  end
  return commands

::class SpriteVisual public
::constant module_version '0.1-dev4'
::constant module_lastChanged '2026-12-10'
::attribute bounds get
::method init
  expose bounds animation
  use strict arg bounds,animation
::method appearance
  expose animation
  return animation~asset
::method tick
  expose animation
  use strict arg dt
  animation~tick(dt)

::class LayeredView subclass PlatformView public
::constant module_version '0.1-dev4'
::constant module_lastChanged '2026-12-10'
::method init
  expose behind ahead
  behind=.array~new; ahead=.array~new
::method addBehind
  expose behind
  use strict arg layer
  behind~append(layer)
::method addAhead
  expose ahead
  use strict arg layer
  ahead~append(layer)
::method commands
  expose behind ahead
  use strict arg map,camera,player
  output=.array~new
  do layer over behind~copy
    do cmd over layer~commands(camera)
      output~append(cmd)
    end
  end
  do cmd over self~commands:super(map,camera,player)
    output~append(cmd)
  end
  do layer over ahead~copy
    do cmd over layer~commands(camera)
      output~append(cmd)
    end
  end
  return output
