/* Architecture: Tom Dyer. Code: ChatGPT.
   ooDialog Designer v0.62 data-driven plugin view. */
::requires "OodPlugins.cls"
::requires "OodPluginViews.cls"
::requires "PCBPlanner.cls"

::class PCBPlugin public subclass OodPlugin
::method provides
  return "view"
::method init
  use strict arg id="pcb"
  self~init:super(id)
::method views
  return .array~of(.array~of("pcb","PCB board"))
::method openView
  use strict arg kind,context
  if kind \== "pcb" then raise syntax 93.900 array("Unknown PCB view")
  return .PCBBoardView~new(context)

::class PCBBoardView public subclass OodPluginView
::attribute board get
::attribute layer get
::method init
  expose board layer pending history modified
  use strict arg context
  self~init:super(context)
  self~label="PCB board"
  board=.nil; layer="F.CU"; pending=.nil; history=.array~new; modified=.false
  if .local~hasIndex("PCB.BOARD") then board=.local["PCB.BOARD"]
  if board \== .nil then self~label="PCB " || board~id
::method dirty
  expose modified
  return modified
::method columns
  return .array~of(.array~of("Footprint",100),.array~of("Side",55),-
    .array~of("X mm",60),.array~of("Y mm",60),.array~of("Rotation",60))
::method rows
  expose board
  a=.array~new
  if board==.nil then return a
  do p over board~placements
    if self~visible(p) then a~append(.array~of(p~footprint~id,p~side,p~xMm,p~yMm,p~rotationDeg))
  end
  return a
::method visible
  expose layer
  use strict arg p
  return (layer=="F.CU" & p~side=="TOP") | (layer=="B.CU" & p~side=="BOTTOM")
::method placement
  expose board
  use strict arg n
  if board==.nil then return .nil
  if \datatype(n,"W") then return .nil
  if n<1 then return .nil
  i=0
  do p over board~placements
    if \self~visible(p) then iterate
    i=i+1
    if i=n then return p
  end
  return .nil
::method detail
  expose board layer pending
  use strict arg n
  p=self~placement(n)
  s="Layer: " || layer
  if board==.nil then return s || " | Publish a PCBBoard in .local[PCB.BOARD]."
  s=s || " | Board " || board~id || " (" || board~widthMm || " x " || board~heightMm || " mm)"
  if p \== .nil then do
    s=s || " | " || p~footprint~id || " | pads " || p~footprint~pads~items
    do k over p~footprint~pads
      q=p~transformedPad(k)
      s=s || " | " || k || ": " || q["X_MM"] || "," || q["Y_MM"]
    end
  end
  if pending \== .nil then s=s || " | Move preview: " || pending[2] || "," || pending[3] || " @" || pending[4]
  return s
::method actions
  return .array~of(.array~of("front","Front"),.array~of("back","Back"),-
    .array~of("preview","Preview move"),.array~of("apply","Apply"),-
    .array~of("undo","Undo"),.array~of("refresh","Refresh"))
::method inputCue
  return "Move: X mm, Y mm, rotation (space separated)"
::method act
  expose board layer pending history modified
  use strict arg id,n,input
  select
    when id=="front" then do; layer="F.CU"; pending=.nil; return layer; end
    when id=="back" then do; layer="B.CU"; pending=.nil; return layer; end
    when id=="refresh" then do
      if board==.nil & .local~hasIndex("PCB.BOARD") then do
        board=.local["PCB.BOARD"]
        if board \== .nil then self~label="PCB " || board~id
      end
      return "Refreshed"
    end
    when id=="preview" then do
      pending=.nil
      p=self~placement(n)
      if p==.nil then return "Select a placement"
      if input~words \= 3 then return "Enter X Y rotation"
      x=input~word(1); y=input~word(2); r=input~word(3)
      if \datatype(x,"N") | \datatype(y,"N") | \datatype(r,"N") then return "Numbers required"
      if r\=0 & r\=90 & r\=180 & r\=270 then return "Use rotation 0, 90, 180 or 270"
      pending=.array~of(p,x+0,y+0,r+0,p~xMm,p~yMm,p~rotationDeg)
      return "Preview stored; Apply checks board bounds and routing"
    end
    when id=="apply" then do
      if pending==.nil then return "Preview a move first"
      p=pending[1]
      if p~xMm \= pending[5] | p~yMm \= pending[6] | p~rotationDeg \= pending[7] then do
        pending=.nil; return "Placement changed since preview"
      end
      signal on syntax name refused
      board~movePlacement(p,pending[2],pending[3],pending[4])
      history~append(pending); pending=.nil; modified=.true
      self~changed
      return "Placement moved; run board verification before manufacture"
    end
    when id=="undo" then do
      if history~items=0 then return "Nothing to undo"
      entry=history[history~items]; p=entry[1]
      if p~xMm \= entry[2] | p~yMm \= entry[3] | p~rotationDeg \= entry[4] then return "Placement changed since move"
      signal on syntax name refused
      board~movePlacement(p,entry[5],entry[6],entry[7])
      history~delete(history~items); pending=.nil; modified=.true
      self~changed
      return "Move undone"
    end
    otherwise return "Unknown action"
  end
refused:
  return "Move refused: " || condition("D")
