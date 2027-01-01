/* OodGameStageComponent.cls -- a game on a form made with the ooDialog Designer.  On the form's code:
     self~gamestage1~begin      ~pause   ~resume   ~finish   ~game
   and its event ANNOUNCED gives what the game announces: use strict arg word, value.
   Architecture: Tom Dyer.  Code: Claude (Opus 5.6).  CPL 1.0. */
::requires "OodComponent.cls"
::requires "GameDialog.cls"
::class OodGameStageComponent public subclass OodComponent
::constant module_version "0.1-dev6"
::constant module_lastChanged "2027-01-01"
::attribute player get unguarded
::method init
  expose player
  use strict arg dialog, name, settingsText, membersText, residency = "ANY"
  self~init:super(dialog, name, settingsText, membersText, residency)
  player = .nil
  if self~setting("start", 1) == 1 then self~begin
::method begin unguarded
  expose player
  if player \== .nil then return .false
  file = self~setting("file")
  package = .context~package~loadPackage(file)
  class = package~findClass(self~setting("game"))
  if class == .nil then raise syntax 93.900 array(self~name": the file" file "has no class" self~setting("game"))
  game = class~new
  game~audience = self
  player = .GamePlayer~new(self~dialog, self~member("stage"), game)
  player~start
  return .true
::method game unguarded
  expose player
  if player == .nil then return .nil
  return player~game
::method pause unguarded
  expose player
  if player \== .nil then player~loop~pause
::method resume unguarded
  expose player
  if player \== .nil then player~loop~resume
::method finish unguarded
  expose player
  if player == .nil then return .true
  done = player~stop
  if done then player = .nil
  return done
::method announced unguarded             -- the game says something: the form's event
  use strict arg word, value
  self~fire("ANNOUNCED", word, value)
