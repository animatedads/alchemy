/* Bridgeworks. Architecture: Tom Dyer; implementation: ChatGPT GPT-6.2.
   SI physics from the estate. No standalone integrator or material catalogue. */
::requires "GameCore.cls"
::requires "MathsBootstrap.cls"
::requires "MathRxMathProvider.cls"
::requires "Deformable.cls"
::requires "Fracture.cls"
::requires "MaterialsCatalog.cls"

::class Bridgeworks public
::constant module_version "0.1-dev3"
::constant module_lastChanged "2026-12-12"
::attribute status get
::attribute cost get
::attribute budget get
::attribute ticks get
::attribute vehicleMass get
::attribute peakUtilisation get
::attribute failure get
::attribute changed get
::attribute mode get
::attribute mathContext get

::method init
  expose positions members status cost budget vehicleMass changed clock ticks failure peakUtilisation car nodes links
  use strict arg vehicleMass=120,budget=1000,requestedMode="REFERENCE"
  if vehicleMass<=0 | budget<=0 then raise syntax 93.900 array("positive mass and budget required")
  positions=.array~of(.array~of(0,0),.array~of(2,0),.array~of(4,0),.array~of(2,-1.5),.array~of(2,1.5))
  members=.array~new
  cost=0; ticks=0; status="BUILD"; failure=""; peakUtilisation=0
  nodes=.nil; links=.nil
  car=.GamePosition~new(0,0)
  changed=.GameSignal~new
  clock=.GameClock~new(1/60)
  if \self~setMode(requestedMode) then raise syntax 93.900 array("REFERENCE or RXMATH mode required")

::method setMode
  expose status mode mathContext
  use strict arg requestedMode
  if status<>"BUILD" then return .false
  select
    when requestedMode~upper="REFERENCE" then mathContext=.Maths~defaultContext
    when requestedMode~upper="RXMATH" then do
      mathContext=.MathContext~binary64("RXMATH")
      /* Probe the actual provider before accepting the mode. No fallback. */
      if abs(.Maths~sqrt(4,mathContext)-2)>1e-12 then raise syntax 93.900 array("RxMath provider probe failed")
    end
    otherwise return .false
  end
  mode=requestedMode~upper
  return .true

::method toggleMode
  if self~mode="REFERENCE" then return self~setMode("RXMATH")
  return self~setMode("REFERENCE")

::method reset
  expose status ticks failure peakUtilisation clock car nodes links
  status="BUILD"; ticks=0; failure=""; peakUtilisation=0
  clock=.GameClock~new(1/60)
  car~x=0; car~y=0
  nodes=.nil; links=.nil

::method clear
  expose members cost
  self~reset
  members=.array~new; cost=0

::method count
  expose members
  return members~items

::method vector private
  expose mathContext
  use strict arg x,y
  return .MathVector3~new(x,y,0,mathContext)

::method material private
  use strict arg kind
  if kind="ALUMINIUM" then do
    ref=.CommonMaterials~aluminium6061T6
    ys=ref~value("YIELD_STRESS")/ref~value("YOUNG_MODULUS")
    return .MechanicalMaterial~new("catalogue-6061-T6",ref~value("DENSITY"),ref~value("YOUNG_MODULUS"),ys,.MechanicalMaterial~aluminium~fractureStrain,1000000,0)
  end
  ref=.CommonMaterials~mildSteel
  mech=.MechanicalMaterial~mildSteel
  return .MechanicalMaterial~new("catalogue-mild-steel",ref~value("DENSITY"),ref~value("YOUNG_MODULUS"),mech~yieldStrain,mech~fractureStrain,mech~damping,0)

::method addMember
  expose positions members cost budget status
  use strict arg a,bb,kind
  numeric digits 20
  kind=kind~upper
  if status<>"BUILD" then return .false
  if \a~datatype("W") | \bb~datatype("W") then return .false
  if a<1 | bb<1 | a>positions~items | bb>positions~items | a=bb then return .false
  lo=min(a,bb); hi=max(a,bb)
  if kind<>"ROAD" & kind<>"STEEL" & kind<>"ALUMINIUM" then return .false
  if kind="ROAD" then do
    if lo>2 | hi<>lo+1 then return .false
    rate=80
  end
  else do
    /* No strut across an intermediate joint; only the level's permitted diagonals/verticals. */
    if lo<4 & hi<4 then return .false
    if lo=4 & hi=5 then return .false
    rate=55
    if kind="ALUMINIUM" then rate=90
  end
  do m over members
    if m[1]=lo & m[2]=hi then return .false
  end
  pa=positions[lo]; pb=positions[hi]
  length=(self~vector(pa[1],pa[2])-self~vector(pb[1],pb[2]))~norm
  price=(length*rate)~format(,2)
  if cost+price>budget then return .false
  members~append(.array~of(lo,hi,kind,length,price))
  cost=cost+price
  return .true

::method removeMember
  expose members cost status
  use strict arg a,bb
  if status<>"BUILD" then return .false
  do i=1 to members~items
    m=members[i]
    if m[1]=min(a,bb) & m[2]=max(a,bb) then do
      cost=cost-m[5]
      members~delete(i)
      /* Array delete may leave a hole; compact to maintain dense identity. */
      members=members~allItems
      return .true
    end
  end
  return .false

::method example
  self~clear
  if \self~addMember(1,2,"ROAD") then return .false
  if \self~addMember(2,3,"ROAD") then return .false
  if \self~addMember(1,4,"STEEL") then return .false
  if \self~addMember(2,4,"STEEL") then return .false
  return self~addMember(3,4,"STEEL")

::method fail private
  expose status failure changed
  status="FAILED"; failure=arg(1)
  changed~emit(status)
  return .false

::method start
  expose positions members nodes links capacities solver status ticks car failure peakUtilisation
  numeric digits 20
  if status<>"BUILD" then return .false
  road=0
  active=.set~of(1,2,3)
  masses=.array~of(50,50,50,50,50)
  specs=.array~new
  area=0.0005
  do m over members
    if m[3]="ROAD" then road+=1
    mat=self~material(m[3])
    mass=mat~density*area*m[4]
    masses[m[1]]+=mass/2; masses[m[2]]+=mass/2
    active~put(m[1]); active~put(m[2])
    /* Pinned circular equivalent strut. Euler limit is an explicit reduced
       order failure input; not a beam or post-buckling solution. */
    tensile=mat~yieldStress
    compressive=min(tensile,3.141592653589793*mat~youngModulus*area/(4*m[4]*m[4]))
    specs~append(.array~of(mat,tensile,compressive))
  end
  if road<>2 then return self~fail("Complete both road sections first")
  body=.DeformableBody~new("bridge")
  nodes=.directory~new
  do i=1 to positions~items
    if \active~hasItem(i) then iterate
    p=positions[i]
    nodes[i]=body~addNode(.DeformableNode~new(self~vector(p[1],p[2]),masses[i],.nil,(i=1 | i=3)))
  end
  links=.array~new; capacities=.array~new
  do i=1 to members~items
    m=members[i]; s=specs[i]
    law=.BrittleFractureLaw~new("game elastic limit",s[2],s[3])
    links~append(body~addLink(.DeformableLink~new(nodes[m[1]],nodes[m[2]],area,s[1],m[4],law)))
    capacities~append(.array~of(s[2],s[3]))
  end
  solver=.DeformableSolver~new(self~vector(0,-9.80665))
  solver~addBody(body)
  status="RUNNING"; ticks=0; car~x=0; car~y=0; failure=""; peakUtilisation=0
  return .true

::method advance
  expose clock status
  use strict arg count=1
  if status="RUNNING" then clock~advance(self,count)

::method tick
  expose status ticks solver nodes links capacities car vehicleMass peakUtilisation changed
  use strict arg dt
  numeric digits 20
  if status<>"RUNNING" then return
  /* Fixed 60 Hz game clock, 80 explicit physics substeps. The level's
     section/mass/length envelope is deliberately bounded. */
  subdt=dt/80
  do j=1 to 80
    x=min(4,(ticks+(j/80))/30)
    left=1+min(1,trunc(x/2)); right=left+1
    f=(x-2*(left-1))/2
    weight=vehicleMass*9.80665
    nodes[left]~applyForce(self~vector(0,-weight*(1-f)))
    nodes[right]~applyForce(self~vector(0,-weight*f))
    solver~step(subdt)
    if solver~fractureEvents~items>0 then do
      self~fail("Member fractured or reached its compression limit")
      return
    end
    do i=1 to links~items
      stress=links[i]~lastStress
      limit=capacities[i][1]
      if stress<0 then limit=capacities[i][2]
      peakUtilisation=max(peakUtilisation,abs(stress)/limit)
    end
    if abs(nodes[2]~position~y)>0.045 | abs(nodes[2]~position~x-2)>0.045 then do
      self~fail("Road deflection exceeds the level limit")
      return
    end
    car~x=x
    car~y=nodes[left]~position~y*(1-f)+nodes[right]~position~y*f
  end
  ticks+=1
  if ticks>=120 then do
    status="PASSED"
    changed~emit(status)
  end

/* A detached, deterministic observation, for reference/accelerated comparison. */
::method observation
  expose nodes links status ticks peakUtilisation car failure
  out=.directory~new
  out["STATUS"]=status; out["TICKS"]=ticks; out["PEAK"]=peakUtilisation
  out["FAILURE"]=failure; out["CAR"]=.array~of(car~x,car~y)
  out["NODES"]=.directory~new; out["STRESS"]=.array~new
  if nodes\==.nil then do i over nodes~allIndexes
    p=nodes[i]~position
    out["NODES"][i]=.array~of(p~x,p~y,p~z)
  end
  if links\==.nil then do link over links
    out["STRESS"]~append(.array~of(link~lastStress,link~broken))
  end
  return out

::method commands
  expose positions members status nodes links capacities car
  use strict arg width,height,selectedA=1,selectedB=2
  numeric digits 16
  out=.array~new
  scale=min(width/6,height/5)
  ox=(width-4*scale)/2; oy=height/2
  out~append(.array~of("water",0,oy+2*scale,width,max(1,height-oy-2*scale)))
  out~append(.array~of("ground",0,oy,ox,height-oy))
  out~append(.array~of("ground",ox+4*scale,oy,width-ox-4*scale,height-oy))
  pts=.array~new
  do i=1 to positions~items
    p=positions[i]; px=p[1]; py=p[2]
    if status<>"BUILD" & nodes\==.nil then do
      if nodes~hasIndex(i) then do
        pos=nodes[i]~position; px=pos~x; py=pos~y
      end
    end
    pts~append(.array~of(ox+px*scale,oy-py*scale))
  end
  do i=1 to members~items
    m=members[i]; colour=m[3]
    if status<>"BUILD" & links\==.nil then do
      if links~hasIndex(i) then do
        link=links[i]; stress=link~lastStress
        limit=capacities[i][1]
        if stress<0 then limit=capacities[i][2]
        if abs(stress)>0.6*limit then colour="warning"
        if link~broken then colour="broken"
      end
    end
    p=pts[m[1]]; q=pts[m[2]]
    dx=q[1]-p[1]; dy=q[2]-p[2]
    n=max(1,trunc(max(abs(dx),abs(dy))/4)+1)
    do j=0 to n
      if colour="broken" & j>n/3 & j<2*n/3 then iterate
      out~append(.array~of(colour,p[1]+dx*j/n-2,p[2]+dy*j/n-2,5,5))
    end
  end
  do i=1 to pts~items
    p=pts[i]; colour="joint"
    if i=1 | i=3 then colour="anchor"
    if i=selectedA | i=selectedB then colour="selected"
    out~append(.array~of(colour,p[1]-4,p[2]-4,9,9))
  end
  if status<>"BUILD" then out~append(.array~of("player",ox+car~x*scale-9,oy-car~y*scale-12,18,9))
  return out
