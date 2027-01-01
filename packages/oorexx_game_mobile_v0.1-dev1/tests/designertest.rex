/* designertest.rex PLUGINS OUT -- the real ooDialog Designer makes a form with a game stage; the
   program goes to OUT.  Architecture: Tom Dyer.  Coding: Claude (Opus 5.6).  CPL 1.0.          */
parse arg plugins out .
c = .Checks~new("DESIGNERTEST")
p = .OodPluginHost~new(plugins)~enable("gamestage")
c~is("provides", p~provides, "component")
shelf = .OodComponentShelf~new(plugins)
d = .OodDesign~new("GameForm")
d~setProp("form", "h", 270)
name = shelf~place(d, "gamestage", 4, 4)
c~is("placed", name, "gamestage1")
c~is("its event", d~eventNames(name), "ANNOUNCED")
c~true("a path is refused", shelf~configure(d, name, "file" || "09"x || "../x.cls") \== "")
c~true("a wrong name is refused", shelf~configure(d, name, "game" || "09"x || "two words") \== "")
c~is("another game", shelf~configure(d, name, "game" || "09"x || "Doubles" || "0a"x || "file" || "09"x || "Doubles.cls"), "")
d~setProp("gamestage1Stage", "h", 240)
text = d~addControl("STATIC", 4, 250)
d~setProp(text, "name", "said"); d~setProp("said", "w", 180)
d~setEventCode(name, "ANNOUNCED", "use strict arg word, value" || "0a"x || "self~said~setText(word value)")
/* the form closes itself after two seconds (the test's own code, as a person would write it) */
d~setEventCode("form", "INIT", 'self~start("trial")')
trial = .array~of('call SysSleep 1.5', 'self~gamestage1~game~announce("over", 12)', 'call SysSleep 0.3', -
  'ticks = self~gamestage1~player~loop~ticks', 'loop = self~gamestage1~player~loop', 'say "FORM heard" self~said~getText "after" (ticks > 30)', -
  'self~cancel', 'call SysSleep 0.5', 'say "FORM closed, loop running:" loop~running')
d~setMethod("trial", trial~makeString("L", "0a"x))
source = d~generate
c~true("the component is made", source~pos("OodGameStageComponent~new") > 0)
c~is("read back", .OodDesign~fromSource(source)~getProp(name, "settings"), d~getProp(name, "settings"))
if out \== "" then do
  s = .stream~new(out); s~open("write replace"); s~charout(source); s~close
end
exit c~end
::requires "check.cls"
::requires "OodPlugins.cls"
::requires "OodComponents.cls"
::requires "OodDesigner.cls"
