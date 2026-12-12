/* Architecture: Tom Dyer. Implementation: ChatGPT GPT-6.2. */
::requires 'GameCore.cls'

::class KingdomVillager public subclass GameActor
::method init
  use strict arg home, number
  p = .GamePosition~new(home~position~x, home~position~y + 22 + number * 7)
  self~init:super(home~name || '-' || number, p)
  self~add(.KingdomGather~new(self, home))

::class KingdomGather public
::method init
  expose actor home direction cargo
  use strict arg actor, home
  direction = 1
  cargo = 0
::method tick
  expose actor home direction cargo
  use strict arg dt
  p = actor~position
  start = home~position~x
  p~x = max(start, min(start + 50, p~x + direction * 10 * dt))
  if direction = 1 & p~x = start + 50 then do
    cargo = 5
    direction = -1
  end
  else if direction = -1 & p~x = start then do
    direction = 1
    home~delivered~emit(cargo)
    cargo = 0
  end

::class KingdomSettlement public subclass GameActor
::attribute stock get
::attribute gathered get
::attribute houses get
::attribute population get
::attribute guard get
::attribute raids get
::attribute delivered get
::attribute constructed get
::attribute spawned get
::attribute attacked get
::attribute automatic
::method init
  expose scene stock gathered houses population guard raids delivered constructed spawned attacked automatic
  use strict arg name, x, scene
  self~init:super(name, .GamePosition~new(x, 20))
  stock = 0; gathered = 0; houses = 0; population = 0; guard = 20; raids = 0
  automatic = .true
  delivered = .GameSignal~new
  constructed = .GameSignal~new
  spawned = .GameSignal~new
  attacked = .GameSignal~new
  delivered~subscribe(self, 'receive')
  constructed~subscribe(self, 'recruit')
  spawned~subscribe(self, 'spawn')
  attacked~subscribe(self, 'defend')
  spawned~emit(1)
::method receive
  expose stock gathered automatic
  use strict arg amount
  stock += amount
  gathered += amount
  if automatic then self~build
::method build
  expose stock houses constructed
  if houses >= 4 | stock < 20 then return .false
  stock -= 20
  houses += 1
  constructed~emit(houses)
  return .true
::method recruit
  expose spawned
  use strict arg house
  spawned~emit(1)
::method spawn
  expose scene population
  use strict arg count
  do count
    population += 1
    scene~add(.KingdomVillager~new(self, population))
  end
::method fortify
  expose stock guard
  if stock < 15 then return .false
  stock -= 15
  guard += 5
  return .true
::method defend
  expose stock guard raids
  use strict arg damage
  raids += 1
  guard = max(0, guard - damage)
  stock = max(0, stock - damage)
::method state
  expose stock gathered houses population guard raids
  return stock gathered houses population guard raids

::class KingdomRaid public
::method init
  expose source target elapsed
  use strict arg source, target
  elapsed = 0
::method tick
  expose source target elapsed
  use strict arg dt
  elapsed += dt
  if elapsed >= 30 then do
    elapsed -= 30
    if source~guard > 0 then self~strike
  end
::method strike
  expose source target
  target~attacked~emit(source~population)

::class KingdomSession public
::attribute scene get
::attribute clock get
::attribute west get
::attribute east get
::method init
  expose scene clock west east raid
  scene = .GameScene~new
  clock = .GameClock~new(1)
  west = .KingdomSettlement~new('WEST', 20, scene)
  east = .KingdomSettlement~new('EAST', 420, scene)
  scene~add(west); scene~add(east)
  raid = .KingdomRaid~new(west, east)
  west~add(raid)
  east~add(.KingdomRaid~new(east, west))
::method advance
  expose clock scene
  use strict arg ticks=1
  clock~advance(scene, ticks)
::method raid
  expose raid west
  if west~guard > 0 then raid~strike
::method status
  expose clock west east
  return 'Time:' clock~ticks ' West:' west~state ' East:' east~state

::class KingdomView public
::attribute camera get
::method init
  expose session camera
  use strict arg session
  camera = 0
::method pan
  expose camera
  use strict arg dx
  camera = max(0, min(400, camera + dx))
::method commands
  expose session camera
  commands = .array~new
  do actor over session~scene~snapshot
    x = actor~position~x - camera
    y = actor~position~y
    if actor~isA(.KingdomSettlement) then do
      appearance = 'WEST'
      if actor~name = 'EAST' then appearance = 'EAST'
      call rectangle appearance, x, y, 24, 18
      do i = 1 to actor~houses
        call rectangle 'HOUSE', x + 30 + (i-1)*12, y, 10, 12
      end
      call rectangle 'RESOURCE', x+50, y+75, 15, 15
    end
    else if actor~isA(.KingdomVillager) then call rectangle 'VILLAGER', x, y, 5, 5
  end
  return commands
  rectangle: procedure expose commands
    use strict arg appearance, x, y, w, h
    if x+w > 0 & x < 180 then commands~append(.array~of(appearance,x,y,w,h))
    return
