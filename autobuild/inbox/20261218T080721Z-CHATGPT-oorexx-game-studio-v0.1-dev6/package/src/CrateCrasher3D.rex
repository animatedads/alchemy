/* Architecture: Tom Dyer. Implementation: ChatGPT GPT-6.2.
   Original game: Meta MuSE. Renderer: Claude (Opus 5.5). */
dlg=.Crate3DDialog~new
if dlg~initCode\=0 then exit 1
dlg~create(30,30,340,200,'Crate Crasher 3D','CENTER')
dlg~execute('SHOWTOP')
return 0
::requires 'ooDialog.cls'
::requires 'ood3d.cls'
::requires 'Crate3DAdapter.cls'
::requires 'CratePlaySession.cls'
::requires 'CratePickSelection.cls'
::class Crate3DDialog subclass UserDialog
::method defineDialog
  self~createStaticText(101,5,5,218,150,'NOTIFY','')
  self~createStaticText(102,228,5,107,80,'NOTIFY','')
  self~createStaticText(103,5,158,330,12,,'')
  self~createPushButton(104,5,176,55,14,,'Left')
  self~createPushButton(105,64,176,55,14,,'Right')
  self~createPushButton(106,123,176,55,14,,'Launch')
  self~createPushButton(107,182,176,55,14,,'Pause')
  self~createPushButton(108,241,176,55,14,,'Restart')
  self~createPushButton(IDOK,228,102,60,14,,'Close')
::method initDialog
  expose session scene adapter front top keys clicks mouse selection running finished
  keys=.queue~new
  clicks=.queue~new
  selection=.CratePickSelection~new
  running=.true
  finished=.false
  session=.CratePlaySession~new
  scene=.OodScene3D~new
  adapter=.Crate3DAdapter~new(scene)
  scene~ambient(0.45,0.45,0.45)
  scene~light(1,'dir',0.8,0.8,0.8,0,-1,-1)
  front=.OodViewport3D~new(scene)
  front~showOn(self~newStatic(101))
  front~lookAt(6,10,11,6,0,3)
  front~perspective(45,0.1,100)
  top=.OodViewport3D~new(scene)
  top~showOn(self~newStatic(102))
  top~lookAt(6,20,3,6,0,3,0,0,-1)
  top~orthographic(10,0.1,100)
  self~renderFrame
  self~connectKeyPress('onKey','37, 38, 39, 32, 65, 68, 87, 80, 82')
  do i=104 to 108
    self~connectButtonEvent(i,'CLICKED',word('left right launch pause restart',i-103))
  end
  self~setupPicking
  self~start('gameLoop')
::method renderFrame unguarded
  expose session scene adapter front top selection
  adapter~update(session~commands,session~game)
  faults=scene~present(front,top)
  self~newStatic(103)~setText(session~status selection~text faults)
::method left unguarded
  expose keys
  keys~queue(37)
::method right unguarded
  expose keys
  keys~queue(39)
::method launch unguarded
  expose keys
  keys~queue(32)
::method pause unguarded
  expose keys
  keys~queue(80)
::method restart unguarded
  expose keys
  keys~queue(82)
::method onKey unguarded
  expose keys
  use arg key
  keys~queue(key)
::method setupPicking unguarded
  expose mouse
  signal on syntax name unavailable
  mouse=.Mouse~new(self)
  a=self~connectStaticEvent(101,'CLICK','onFrontClick',.true)
  b=self~connectStaticEvent(102,'CLICK','onTopClick',.true)
  if a\=0 | b\=0 then say '3D click connection unavailable:' a b
  return
unavailable:
  say '3D click connection unavailable:' condition('D')
::method onFrontClick unguarded
  self~queueClick(101)
  return 0
::method onTopClick unguarded
  self~queueClick(102)
  return 0
::method queueClick unguarded
  expose clicks mouse
  use strict arg id
  signal on syntax name unavailable
  p=mouse~getCursorPos
  control=self~newStatic(id)
  control~screen2client(p)
  r=control~clientRect
  if p~x<0 | p~y<0 | p~x>=r~right-r~left | p~y>=r~bottom-r~top then return
  clicks~queue(.array~of(id,p~x,p~y))
  return
unavailable:
  say '3D click coordinates unavailable:' condition('D')
::method gameLoop unguarded
  expose session keys clicks selection adapter front top running finished
  signal on syntax name fault
  do while running & self~isDialogActive
    direction=0; launch=.false
    do min(keys~items,64)
      key=keys~pull
      select
        when key=37 | key=65 then direction=-1
        when key=39 | key=68 then direction=1
        when key=80 then session~togglePause
        when key=82 then session~restart
        otherwise launch=.true
      end
    end
    session~advance(direction,launch)
    self~renderFrame
    do while clicks~items>0
      click=clicks~pull
      if click[1]=101 then view=front
      else view=top
      selection~pick(adapter,view,self~newStatic(click[1]),click[2],click[3])
    end
    call msSleep 50
  end
  finished=.true
  return
fault:
  finished=.true
  say 'Crate Crasher 3D loop failed:' condition('D')
::method stopLoop unguarded
  expose running finished front top
  running=.false
  do 40 while \finished
    call msSleep 25
  end
  if \finished then return .false
  front~hideFrom(self~newStatic(101))
  top~hideFrom(self~newStatic(102))
  return .true
::method ok unguarded
  if \self~stopLoop then return 0
  return self~ok:super
::method cancel unguarded
  if \self~stopLoop then return 0
  return self~cancel:super
