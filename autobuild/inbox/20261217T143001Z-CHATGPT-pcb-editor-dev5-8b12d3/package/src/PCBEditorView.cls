/* Architecture: Tom Dyer. Code: ChatGPT. Read-only live board projection. */
::class PCBEditorView public
::attribute board get
::attribute layer get
::method init
  expose board layer
  use strict arg board
  layer='F.CU'
::method selectLayer
  expose board layer
  use strict arg name
  name=name~upper
  if \board~layers~hasIndex(name) then return .false
  layer=name
  return .true
::method segments
  expose board layer
  rows=.array~new
  do t over board~tracks
    if t~layer \== layer then iterate
    p=t~routePoints
    do i=2 to p~items
      rows~append(.array~of(p[i-1]~xMm,p[i-1]~yMm,p[i]~xMm,p[i]~yMm,t~widthMm))
    end
  end
  return rows
::method pads
  expose board layer
  rows=.array~new
  do placement over board~placements
    if placement~side='TOP' & layer\=='F.CU' then iterate
    if placement~side='BOTTOM' & layer\=='B.CU' then iterate
    do key over placement~footprint~pads
      p=placement~transformedPad(key)
      rows~append(.array~of(p['X_MM'],p['Y_MM'],key,placement))
    end
  end
  return rows
::method viewport
  expose board
  use strict arg w,h
  if w<=20 | h<=20 | board~widthMm<=0 | board~heightMm<=0 then raise syntax 93.900 array('Invalid viewport')
  scale=min((w-20)/board~widthMm,(h-20)/board~heightMm)
  return .array~of(scale,(w-board~widthMm*scale)/2,(h-board~heightMm*scale)/2)
::method pixel
  use strict arg x,y,transform
  return .array~of((transform[2]+x*transform[1]+0.5)~trunc,(transform[3]+y*transform[1]+0.5)~trunc)
::method renderLines
  expose board
  use strict arg w,h
  t=self~viewport(w,h)
  rows=.array~new
  a=self~pixel(0,0,t); b=self~pixel(board~widthMm,board~heightMm,t)
  rows~append(.array~of(a[1],a[2],b[1],a[2],1))
  rows~append(.array~of(b[1],a[2],b[1],b[2],1))
  rows~append(.array~of(b[1],b[2],a[1],b[2],1))
  rows~append(.array~of(a[1],b[2],a[1],a[2],1))
  do s over self~segments
    a=self~pixel(s[1],s[2],t); b=self~pixel(s[3],s[4],t)
    rows~append(.array~of(a[1],a[2],b[1],b[2],max(1,(s[5]*t[1]+0.5)~trunc)))
  end
  do p over self~pads
    a=self~pixel(p[1],p[2],t)
    rows~append(.array~of(a[1]-3,a[2],a[1]+3,a[2],1))
    rows~append(.array~of(a[1],a[2]-3,a[1],a[2]+3,1))
  end
  return rows
::method hitPad
  use strict arg x,y,w,h,radius=6
  if radius<0 then raise syntax 93.900 array('Invalid hit radius')
  t=self~viewport(w,h)
  best=.nil
  distance=radius*radius
  do p over self~pads
    a=self~pixel(p[1],p[2],t)
    d=(a[1]-x)**2+(a[2]-y)**2
    if d>distance then iterate
    if best\==.nil & d=distance then iterate
    best=p
    distance=d
  end
  return best
::method boardPoint
  use strict arg x,y,w,h
  t=self~viewport(w,h)
  return .array~of((x-t[2])/t[1],(y-t[3])/t[1])
::requires 'PCBPlanner.cls'
