/* GameStagePlugin.cls -- Architecture: Tom Dyer.  Code: Claude (Opus 5.6).  CPL 1.0. */
::requires "OodPlugins.cls"
::class GameStagePlugin public subclass OodPlugin
::constant module_version "0.1-dev3"
::constant module_lastChanged "2027-01-01"
::method provides
  return "component"
::method resources
  return .resources
::resource strings.en
 title = Game stage
::END
::resource strings.de
 title = Spielbühne
::END
