/* Architecture: Tom Dyer. Implementation: ChatGPT GPT-6.2. */
::requires 'Kingdom.cls'
::class KingdomPresenter public
::method init
  expose game view
  game = .KingdomSession~new
  view = .KingdomView~new(game)
::method tick
  expose game
  game~advance
::method key
  expose game view
  use strict arg code
  select
    when code = 37 then view~pan(-40)
    when code = 39 then view~pan(40)
    when code = 66 then game~west~build
    when code = 70 then game~west~fortify
    when code = 82 then game~raid
    when code = 65 then game~west~automatic = \game~west~automatic
    when code = 84 then game~advance(30)
    otherwise return .false
  end
  return .true
::method status
  expose game view
  return game~status ' Camera:' view~camera
::method commands
  expose view
  use strict arg w=180,h=110
  if w <= 0 | h <= 0 then return .array~new
  sx = w/180; sy = h/110
  cmds = .array~new
  do c over view~commands
    left = max(0,c[2]); top = max(0,c[3])
    right = min(180,c[2]+c[4]); bottom = min(110,c[3]+c[5])
    if right <= left | bottom <= top then iterate
    cmds~append(.array~of(c[1],left*sx,top*sy,(right-left)*sx,(bottom-top)*sy))
  end
  return cmds
