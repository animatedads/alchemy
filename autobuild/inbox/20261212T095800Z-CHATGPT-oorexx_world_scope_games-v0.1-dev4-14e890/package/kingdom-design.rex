/* Architecture: Tom Dyer. Implementation: ChatGPT GPT-6.2.
   Generate via ooDialog Designer v0.31. */
parse arg outFile
if outFile = '' then outFile = 'LivingKingdom.rex'
d = .KingdomDesign~build
s = .stream~new(outFile)
s~open('write replace')
s~charOut(d~generate)
s~close
say 'Generated' outFile
exit 0
::requires 'OodDesigner.cls'
::class KingdomDesign public
::method build class
  nl = '0a'x
  d = .OodDesign~new('LivingKingdom')
  d~setProp('form','title','Living Kingdom - West vs East')
  d~setProp('form','w',280)
  d~setProp('form','h',165)
  d~addRequire('Kingdom.cls')
  d~addRequire('OodGame.cls')
  n = d~addControl('DRAWAREA',8,8)
  d~setProp(n,'name','stage')
  d~setGeometry('stage',8,8,264,105)
  d~setProp('stage','erase',.false)
  n = d~addControl('STATIC',8,116)
  d~setProp(n,'name','lblHelp')
  d~setGeometry('lblHelp',8,116,264,12)
  d~setProp('lblHelp','text','Left/Right: camera | B: build | F: fortify | R: raid')
  n = d~addControl('STATIC',8,130)
  d~setProp(n,'name','lblOrder')
  d~setGeometry('lblOrder',8,130,264,12)
  d~setProp('lblOrder','text','A: toggle auto build | T: advance 30 seconds')
  n = d~addControl('STATIC',8,144)
  d~setProp(n,'name','lblStatus')
  d~setGeometry('lblStatus',8,144,264,16)
  n = d~addControl('TIMER',0,0)
  d~setProp(n,'name','tick')
  d~setProp('tick','interval','1.0')
  d~setEventCode('form','INIT','expose game view painter' || nl || -
    'game = .KingdomSession~new' || nl || -
    'view = .KingdomView~new(game)' || nl || -
    'painter = .OodGameRenderer~new' || nl || -
    'painter~colours["WEST"] = 16; painter~colours["EAST"] = 13' || nl || -
    'painter~colours["HOUSE"] = 1; painter~colours["VILLAGER"] = 2; painter~colours["RESOURCE"] = 15' || nl || -
    'self~lblStatus~setText(game~status)')
  d~setEventCode('form','KEYDOWN','expose game view' || nl || -
    'use arg key, shift, control, alt, info' || nl || -
    'select' || nl || -
    'when key = 37 then view~pan(-40)' || nl || -
    'when key = 39 then view~pan(40)' || nl || -
    'when key = 66 then game~west~build' || nl || -
    'when key = 70 then game~west~fortify' || nl || -
    'when key = 82 then game~raid' || nl || -
    'when key = 65 then game~west~automatic = \game~west~automatic' || nl || -
    'when key = 84 then game~advance(30)' || nl || -
    'otherwise nop' || nl || -
    'end' || nl || -
    'self~lblStatus~setText(game~status)' || nl || -
    'self~stage_redraw')
  d~setEventCode('stage','DRAW','expose view painter' || nl || -
    'use arg dc, area' || nl || -
    'painter~draw(dc,area,view~commands,19)')
  d~setEventCode('tick','TICK','expose game' || nl || -
    'game~advance' || nl || -
    'self~lblStatus~setText(game~status)' || nl || -
    'self~stage_redraw')
  return d
