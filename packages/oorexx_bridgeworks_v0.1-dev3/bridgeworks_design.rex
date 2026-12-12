/* Bridgeworks Designer source. Architecture: Tom Dyer; code: ChatGPT. */
parse arg outFile
d=.BridgeworksDesign~build
if outFile<>"" then do
  st=.stream~new(outFile~strip)
  st~open("write replace")
  st~charOut(d~generate)
  st~close
end
return d

::requires "OodDesigner.cls"

::class BridgeworksDesign public
::method build class
  nl="0a"x
  d=.OodDesign~new("BridgeworksDialog")
  d~addRequire("Bridgeworks.cls")
  d~addRequire("OodGame.cls")
  d~setProp("form","title","Bridgeworks - build, test, rebuild")
  d~setProp("form","w",340)
  d~setProp("form","h",235)
  n=d~addControl("DRAWAREA",8,8)
  d~setProp(n,"name","stage")
  d~setGeometry("stage",8,8,324,141)
  d~setProp("stage","erase",0)
  n=d~addControl("STATIC",8,153)
  d~setProp(n,"name","lblStatus")
  d~setGeometry("lblStatus",8,153,324,12)
  d~setProp("lblStatus","text","BUILD")
  n=d~addControl("STATIC",8,167)
  d~setProp(n,"name","lblHelp")
  d~setGeometry("lblHelp",8,167,232,20)
  d~setProp("lblHelp","text","Nodes: 1/3 banks, 2 deck, 4 below, 5 above.")
  self~button(d,"btnA","Node A",8,188,50,"a=1+a//5")
  self~button(d,"btnB","Node B",62,188,50,"bb=1+bb//5")
  self~button(d,"btnRoad","Road",116,188,50,'ok=game~addMember(a,bb,"ROAD")')
  self~button(d,"btnSteel","Steel",170,188,50,'ok=game~addMember(a,bb,"STEEL")')
  self~button(d,"btnAl","Aluminium",224,188,50,'ok=game~addMember(a,bb,"ALUMINIUM")')
  self~button(d,"btnRemove","Remove",278,188,54,"ok=game~removeMember(a,bb)")
  self~button(d,"btnRun","Test bridge",8,207,62,"ok=game~start")
  self~button(d,"btnStep","Advance",74,207,62,"game~advance(3)")
  self~button(d,"btnReset","Edit again",140,207,62,"game~reset")
  self~button(d,"btnClear","Clear",206,207,62,"game~clear")
  self~button(d,"btnExample","Example",272,207,60,"ok=game~example")
  self~button(d,"btnMode","Maths mode",250,166,82,"ok=game~toggleMode")
  n=d~addControl("TIMER",0,0)
  d~setProp(n,"name","tick")
  d~setProp("tick","interval","0.05")
  code=.array~of("expose game painter a bb",-
    'game=.Bridgeworks~new(120,1000,"RXMATH")',-
    "a=1; bb=2",-
    "painter=.OodGameRenderer~new",-
    'painter~colours["ROAD"]=12',-
    'painter~colours["STEEL"]=16',-
    'painter~colours["ALUMINIUM"]=8',-
    'painter~colours["WATER"]=14',-
    'painter~colours["JOINT"]=0',-
    'painter~colours["ANCHOR"]=1',-
    'painter~colours["SELECTED"]=15',-
    'painter~colours["WARNING"]=13',-
    'painter~colours["BROKEN"]=1',-
    'self~lblStatus~setText("BUILD | A 1 B 2 | Budget 1000 | RXMATH")')
  d~setEventCode("form","INIT",code~makeString("L",nl))
  code=.array~of("expose game painter a bb","use arg dc, area",-
    'if \var("GAME") then return',-
    "r=area~clientRect",-
    "painter~draw(dc,area,game~commands(r~right-r~left,r~bottom-r~top,a,bb),19)")
  d~setEventCode("stage","DRAW",code~makeString("L",nl))
  /* Designer timers run on a separate thread. Model methods are guarded;
     keep the model class distinct from the generated dialog class. */
  code=.array~of("expose game a bb", 'if \var("GAME") then return',-
    'if game~status<>"RUNNING" then return',-
    "game~advance(3)",-
    'self~lblStatus~setText(game~status " | A" a "B" bb "| Cost" game~cost~format(,2) "| Stress" (100*game~peakUtilisation)~format(,0)"%" game~mode game~failure)',-
    "self~stage_redraw")
  d~setEventCode("tick","TICK",code~makeString("L",nl))
  return d

::method button class private
  use strict arg d,name,label,x,y,w,action
  n=d~addControl("PUSHBUTTON",x,y)
  d~setProp(n,"name",name)
  d~setGeometry(name,x,y,w,15)
  d~setProp(name,"text",label)
  code=.array~of("expose game a bb", 'if \var("GAME") then return',-
    "ok=.true",action,-
    'msg=""; if \ok then msg=" | rejected"',-
    'self~lblStatus~setText(game~status " | A" a "B" bb "| Cost" game~cost~format(,2) "/" game~budget game~mode msg game~failure)',-
    "self~stage_redraw")
  d~setEventCode(name,"CLICKED",code~makeString("L","0a"x))
