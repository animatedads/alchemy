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
