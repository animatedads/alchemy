/* CageHome.cls - builds the one cage builder of an MI, for the plugin's surface class.  Architecture: Tom Dyer.  Code: Claude (Opus 5.6), 29 December 2026.
 * The operator's file is the one that Cornerman's host program reads; the environment variable CAGE_CONFIG names it.  Its lines for the cage:
 *   cage.run=FOLDER     where the keeper (bin/keeper.rex) starts the networks.  This MI writes orders there and starts nothing itself
 *   cage.cards=FOLDERS  more cards, separated by colons (optional)
 *   logs=FOLDER         cage.log goes there */
::requires "CageService.cls"
::requires "CageLog.cls"
::class CageHome public
::method service class guarded; expose service; if \var("service") then service = self~build; return service
::method build class private
  f = value("CAGE_CONFIG", , "ENVIRONMENT"); t = .nil; if f \== "" then t = cageRead(f); if t == .nil then call cageRefuse "PLUGIN_UNAVAILABLE", "the cage has no configuration"
  c = .directory~new; do l over t~makeArray("0A"x); parse var l k "=" v; if k \== "" & l~left(1) \== "#" then c[k~strip~lower] = v~strip; end; if c["cage.run"] == .nil then call cageRefuse "PLUGIN_UNAVAILABLE", "no cage.run"
  here = filespec("location", .context~package~name)~strip("T", "/"); home = here~left(here~lastPos("/") - 1); cards = home"/cards"; if c["cage.cards"] \== .nil then cards = c["cage.cards"]":"cards; log = .nil; if c["logs"] \== .nil then log = .CageLog~new(c["logs"])
  return .CageService~new(.CageCards~new(cards), .CagePluginStore~new, .CageLabs~new(c["cage.run"]), home, log)
