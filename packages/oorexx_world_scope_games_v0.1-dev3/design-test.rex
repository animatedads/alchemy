/* Run the Designer's actual event scripts against its real renderer, with only
   the ooDialog device context and controls replaced by recording stand-ins. */
do kind over .array~of('KINGDOM','REALM')
  d=.WorldGamesDesign~build(kind)
  program=d~generate
  call check kind 'generated ooDialog source', program~lower~pos('::class')>0 & program~lower~pos('::resource ooddesign')>0
  call check kind 'Boolean false omits automatic erase', program~lower~pos('stage_white')=0
  d~setProp('stage','erase',.true)
  call check kind 'Boolean true enables automatic erase', d~generate~lower~pos('stage_white')>0
  d~setProp('stage','erase',.false)
  src=.array~of('::requires "KingdomPresenter.cls"','::requires "RealmGame.cls"','::requires "OodGame.cls"', -
    '::class TestDialog public','::attribute stage','::attribute lblStatus', -
    '::method init','  expose stage lblStatus','  stage=.local["TEST_STAGE"]; lblStatus=.local["TEST_LABEL"]', -
    '::method stage_redraw','  self~stage~reset; self~on_stage_draw("DC",self~stage)')
  do ev over .array~of('form INIT','form KEYDOWN','stage DRAW','tick TICK')
    parse var ev ctl action
    src~append('::method on_'ctl'_'action~lower)
    do line over d~getEventCode(ctl,action)~makeArray('0a'x)
      src~append('  'line)
    end
  end
  .local['TEST_STAGE']=.TestStage~new; .local['TEST_LABEL']=.TestLabel~new
  pkg=.Package~new(kind'-events.rex',src)
  dlg=pkg~findClass('TestDialog')~new
  dlg~on_form_init; dlg~stage_redraw
  call check kind 'initial drawing and status', dlg~stage~rects~items=3 & dlg~lblStatus~text\==''
  call check kind 'background filled', dlg~stage~fills>0
  if kind='KINGDOM' then do
    do 300
      dlg~on_tick_tick
    end
    call check 'kingdom timer five minutes', dlg~lblStatus~text~pos('Time: 300')=1
    do 10
      dlg~on_form_keydown(39,0,0,0,'')
    end
    call check 'kingdom camera shows east', dlg~stage~lastColours~hasItem(13)
    call check 'kingdom offscreen development visible', dlg~lblStatus~text~pos('East: 475 595 4 5 0 10')>0
  end
  else do
    dlg~on_form_keydown(39,0,0,0,'')
    dlg~on_tick_tick; dlg~on_tick_tick
    call check 'realm preparation via timer', dlg~lblStatus~text~pos('Elder READY')>0 & dlg~stage~rects~items=3
    do 7
      dlg~on_tick_tick
    end
    call check 'realm activation via timer', dlg~lblStatus~text~pos('Elder ACTIVE')>0 & dlg~stage~rects~items=4
    dlg~on_form_keydown(71,0,0,0,''); dlg~on_form_keydown(68,0,0,0,'')
    call check 'realm quest via keyboard', dlg~lblStatus~text~pos('Thank you')>0
    dlg~on_form_keydown(37,0,0,0,'')
    do 5
      dlg~on_tick_tick
    end
    call check 'realm departure via timer', dlg~lblStatus~text~pos('Elder DORMANT')>0 & dlg~stage~rects~items=3
    dlg~on_form_keydown(39,0,0,0,'')
    do 5
      dlg~on_tick_tick
    end
    call check 'realm restored via timer', dlg~lblStatus~text~pos('Thank you')>0
  end
end
say 'PASS 18 Designer/renderer event checks'
exit 0
check: procedure
  use strict arg label,ok
  if \ok then do
    say 'FAIL' label; exit 1
  end
  say 'PASS' label
  return
::requires 'WorldGamesDesign.cls'
::class TestLabel
::attribute text
::method init
  expose text
  text=''
::method setText
  expose text
  use strict arg text
::class TestStage
::attribute rects get
::attribute fills get
::attribute lastColours get
::method init
  expose rects fills lastColours colour
  rects=.array~new; fills=0; lastColours=.array~new; colour=0
::method createBrush
  use strict arg colour
  return colour
::method objectToDC
  expose colour
  use strict arg dc,newColour
  old=colour; colour=newColour
  return old
::method rectangle
  expose rects lastColours colour
  rects~append(arg(1,'A')); lastColours~append(colour)
::method clientRect
  return .TestRect~new(0,0,360,240)
::method fillRect
  expose fills
  fills+=1
::method reset
  expose rects fills lastColours
  rects~empty; lastColours~empty; fills=0
::class TestRect
::attribute left
::attribute top
::attribute right
::attribute bottom
::method init
  expose left top right bottom
  use strict arg left,top,right,bottom
