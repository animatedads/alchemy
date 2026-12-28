/* v2.1 web GUI stub, no real server */
sw=.CiscoSwitch~new
call check sw~cli(.array~of("enable","configure terminal","ip http server"))~makeString("L")~pos("module not loaded")>0, "gui module not loaded"
gui=.WebGuiStub~new; sw~registerWebGui(gui)
call check gui~handleRequest(.HttpRequest~new("GET","/","",""),sw)~pos("503")>0, "gui disabled 503"
sw~cli(.array~of("end","configure terminal","ip http server","ip http authentication aaa"))
call check gui~handleRequest(.HttpRequest~new("GET","/","alice","x"),sw)~pos("authentication aaa mismatch")>0, "auth aaa mismatch cannot login"
sw~cli(.array~of("ip http authentication local"))
call check gui~handleRequest(.HttpRequest~new("GET","/sdm","alice","x"),sw)~pos("404 Java plugin")>0, "java plugin 404 cli enabled"
tick0=sw~tickNow
out=sw~cli(.array~of("ip http secure-server"))~makeString("L")
call check out~pos("CPU spike 30 ticks")>0, "self-signed cert cpu spike"
call check sw~tickNow>=tick0+30, "cert ticks advanced"
req=.HttpRequest~new("POST","/config","alice","x","hostname GUIHOST")
call check gui~handleRequest(req,sw)~pos("ugly CLI block journalled")>0, "gui change journalled"
call check sw~hostname="GUIHOST", "gui change applied"
call check sw~journal~makeString("L")~pos("gui:alice")>0, "journal gui session"
call check gui~expressSetupWipe(sw)~pos("10.0.0.1")>0, "express setup wipe"
call check gui~generatedAclParse("ip access-list extended SDM_IN")~pos("Refuse parse")>0, "ccp sdm acl refuse hand-edited"
call check gui~asdmPreview("access-list 100 permit ip any any")~pos("ASDM preview")>0, "asdm preview commands"
say "ALL PASS webgui"
exit 0
check: procedure; parse arg cond, label
  if \cond then do; say "FAIL" label; exit 1; end
  say "ok" label; return
::requires "CiscoSwitch.cls"
::requires "WebGui.cls"
