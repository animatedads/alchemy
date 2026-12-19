/* Architecture: Tom Dyer. Implementation: ChatGPT GPT-6.2. */
::requires 'CrateCrasher.cls'
::class CratePlaySession public
::attribute game get
::attribute paused get
::method init
  self~restart
::method restart
  expose game paused
  game=.CrateCrasher~new
  paused=.false
::method togglePause
  expose paused
  paused=\paused
::method advance
  expose game paused
  use strict arg direction=0,launch=.false
  if paused then return
  if direction\=0 then game~movePaddle(direction)
  if launch then game~launch
  game~step
::method commands
  expose game
  return game~commands
::method status
  expose game paused
  if paused then return 'Paused |' game~scoreText
  return game~scoreText

::method handleKey
  expose game paused
  use strict arg key
  select
    when key=80 then self~togglePause
    when key=82 then self~restart
    when key=37 | key=65 then do
      if \paused then game~movePaddle(-1)
    end
    when key=39 | key=68 then do
      if \paused then game~movePaddle(1)
    end
    when key=38 | key=87 | key=32 then do
      if \paused then game~launch
    end
    otherwise return .false
  end
  return .true
