/* Architecture: Tom Dyer. Code: ChatGPT.
   OodSurfaceControl adapter. The v0.62 plugin tab is data driven; a host
   must explicitly attach this control through OodSurfaceHost for canvas use. */
::requires "OodSurface.cls"
::requires "PCBEditorView.cls"
::class PCBBoardSurface public subclass OodSurfaceControl
::attribute selected get
::attribute lastError get
::method init
  expose projection selected dragging lastError width height target startPoint
  use strict arg board
  self~init:super
  projection=.PCBEditorView~new(board)
  selected=.nil; dragging=.false; lastError=""; width=0; height=0
  target=.nil; startPoint=.nil
::method paint
  expose projection selected dragging target width height
  use strict arg gfx,w,h
  width=w; height=h
  if w<=20 | h<=20 then return
  dark=40+256*45+65536*50; copper=180+256*100+65536*35
  gfx~fill(0,0,w,h,245+256*245+65536*240)
  do line over projection~renderLines(w,h)
    gfx~line(line[1],line[2],line[3],line[4],copper,line[5])
  end
  if selected \== .nil then do
    t=projection~viewport(w,h)
    do k over selected~footprint~pads
      p=selected~transformedPad(k)
      xy=projection~pixel(p["X_MM"],p["Y_MM"],t)
      gfx~frame(xy[1]-5,xy[2]-5,11,11,dark)
    end
    if dragging & target \== .nil then do
      ghost=.PCBPlacement~new(selected~component,selected~footprint,target[1],target[2],selected~rotationDeg,selected~side)
      do k over ghost~footprint~pads
        p=ghost~transformedPad(k)
        xy=projection~pixel(p["X_MM"],p["Y_MM"],t)
        gfx~frame(xy[1]-4,xy[2]-4,9,9,dark)
      end
    end
  end
::method mouseDown
  expose projection selected dragging width height target startPoint lastError
  use strict arg x,y,keys
  if width<=20 | height<=20 then return
  hit=projection~hitPad(x,y,width,height)
  selected=.nil; dragging=.false; target=.nil; lastError=""
  if hit \== .nil then do
    selected=hit[4]; dragging=.true
    startPoint=projection~boardPoint(x,y,width,height)
    target=.array~of(selected~xMm,selected~yMm)
    if self~link \== .nil then self~link~capture
  end
  self~redraw
::method mouseMove
  expose projection selected dragging width height target startPoint
  use strict arg x,y,keys,buttonDown
  if \dragging | \buttonDown then return
  p=projection~boardPoint(x,y,width,height)
  target=.array~of(selected~xMm+p[1]-startPoint[1],selected~yMm+p[2]-startPoint[2])
  self~redraw
::method mouseUp
  expose selected dragging target lastError projection
  use strict arg x,y,keys
  if \dragging then return
  self~mouseMove(x,y,keys,.true)
  dragging=.false
  if self~link \== .nil then self~link~release
  if target \== .nil then do
    signal on syntax name refused
    projection~board~movePlacement(selected,target[1],target[2],selected~rotationDeg)
  end
  target=.nil
  self~redraw
  return
refused:
  lastError=condition("D"); target=.nil
  self~redraw
::method takeEscape
  expose dragging target
  if \dragging then return .false
  dragging=.false; target=.nil
  if self~link \== .nil then self~link~release
  self~redraw
  return .true
