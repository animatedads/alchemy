/* Architecture: Tom Dyer. Implementation: ChatGPT GPT-6.2. */
::requires 'OodDesigner.cls'
::class WorldGamesDesign public
::method build class
  use strict arg kind
  nl='0a'x
  select
    when kind='KINGDOM' then do
      title='Living Kingdom'; program='LivingKingdom'; cls='KingdomPresenter'; source='KingdomPresenter.cls'
      help='Left/Right camera | B build | F fortify | R raid | A auto | T +30s'
    end
    when kind='REALM' then do
      title='Forgotten Realm'; program='ForgottenRealm'; cls='RealmPresenter'; source='RealmGame.cls'
      help='Arrows set direction | Space stop | G greet | D deliver supplies'
    end
    otherwise raise syntax 93.900 array('Unknown game')
  end
  d=.OodDesign~new(program)
  d~setProp('form','title',title)
  d~setProp('form','w',340); d~setProp('form','h',185)
  d~addRequire(source); d~addRequire('OodGame.cls')
  n=d~addControl('DRAWAREA',8,8)
  d~setProp(n,'name','stage'); d~setGeometry('stage',8,8,324,140)
  d~setProp('stage','erase',.false)
  n=d~addControl('STATIC',8,150)
  d~setProp(n,'name','lblHelp'); d~setGeometry('lblHelp',8,150,324,10)
  d~setProp('lblHelp','text',help)
  n=d~addControl('STATIC',8,162)
  d~setProp(n,'name','lblStatus'); d~setGeometry('lblStatus',8,162,324,19)
  n=d~addControl('TIMER',0,0)
  d~setProp(n,'name','tick'); d~setProp('tick','interval','1.0')
  d~setEventCode('form','INIT','expose presenter painter' || nl || -
    'presenter = .'cls'~new' || nl || -
    'painter = .OodGameRenderer~new' || nl || -
    'painter~colours["WEST"] = 16; painter~colours["EAST"] = 13' || nl || -
    'painter~colours["HOUSE"] = 1; painter~colours["VILLAGER"] = 2; painter~colours["RESOURCE"] = 15' || nl || -
    'self~lblStatus~setText(presenter~status)')
  d~setEventCode('form','KEYDOWN','expose presenter' || nl || -
    'use arg key, shift, control, alt, info' || nl || -
    'presenter~key(key)' || nl || -
    'self~lblStatus~setText(presenter~status)' || nl || -
    'self~stage_redraw')
  d~setEventCode('stage','DRAW','expose presenter painter' || nl || -
    'use arg dc, area' || nl || -
    'cr = area~clientRect' || nl || -
    'painter~draw(dc,area,presenter~commands(cr~right-cr~left,cr~bottom-cr~top),19)')
  d~setEventCode('tick','TICK','expose presenter' || nl || -
    'presenter~tick' || nl || -
    'self~lblStatus~setText(presenter~status)' || nl || -
    'self~stage_redraw')
  return d
