/* Architecture: Tom Dyer. Implementation: ChatGPT GPT-6.2. */
::requires 'ood3dScene.cls'
::class Crate3DAdapter public
::method init
  expose scene mesh ballMesh materials pools counts owners crateIndex indexedGame
  use strict arg scene
  mesh=scene~box
  ballMesh=scene~sphere
  materials=.directory~new
  materials['background']=scene~material('unlit',0.13,0.16,0.19)
  materials['steel']=scene~material('lit',0.7,0.7,0.75)
  materials['steel-cracked']=scene~material('lit',0.4,0.4,0.45)
  materials['normal']=scene~material('lit',0.7,0.4,0.18)
  materials['paddle']=scene~material('lit',0.15,0.3,0.8)
  materials['ball']=scene~material('lit',0.85,0.85,0.85)
  materials['bonus']=scene~material('lit',0.9,0.7,0.1)
  pools=.directory~new
  counts=.directory~new
  owners=.directory~new
  crateIndex=.directory~new
  indexedGame=.nil
  do kind over materials~allIndexes
    pools[kind]=.array~new
    counts[kind]=0
  end
::method update
  expose scene mesh ballMesh materials pools counts owners crateIndex indexedGame
  use strict arg commands, game=.nil
  if game \== indexedGame then do
    crateIndex=.directory~new
    indexedGame=game
    if game \== .nil then do
      total=game~brokenCount + game~cratesLeft
      do n=1 to total
        b=game~brickAt(n)
        crateIndex[b['x'] || ',' || b['y']]=n
      end
    end
  end
  owners=.directory~new
  do kind over pools~allIndexes
    counts[kind]=0
  end
  do cmd over commands
    kind=cmd[1]
    if \materials~hasIndex(kind) then iterate
    counts[kind]+=1
    idx=counts[kind]
    pool=pools[kind]
    if idx>pool~items then do
      shape=mesh
      if kind=='ball' then shape=ballMesh
      pool~append(scene~node(shape,materials[kind]))
    end
    node=pool[idx]
    owner=.directory~new
    owner['KIND']=kind
    owner['X']=cmd[2]
    owner['Y']=cmd[3]
    if kind=='normal' | kind=='steel' | kind=='steel-cracked' then do
      owner['KIND']='crate'
      key=cmd[2] || ',' || cmd[3]
      if crateIndex~hasIndex(key) then owner['INDEX']=crateIndex[key]
    end
    owners[node]=owner
    w=cmd[4]/20; h=cmd[5]/20
    x=cmd[2]/20+w/2; z=cmd[3]/20+h/2
    elevation=0.25; depth=0.5
    if kind=='background' then do
      elevation=-0.1; depth=0.2
    end
    if kind=='ball' then do
      elevation=w/2; depth=w
    end
    scene~place(node,x,elevation,z,0,0,0,w,depth,h)
    scene~show(node)
  end
  do kind over pools~allIndexes
    pool=pools[kind]
    do idx=counts[kind]+1 to pool~items
      scene~hide(pool[idx])
    end
  end
::method allocated
  expose pools
  total=0
  do pool over pools~allItems
    total+=pool~items
  end
  return total
/* Resolve only nodes visible in the most recent update. */
::method ownerOf
  expose owners
  use strict arg node
  if node == .nil then return .nil
  if \owners~hasIndex(node) then return .nil
  return owners[node]~copy

::method pickOwner
  use strict arg view, control, x, y
  hit=view~pick(control,x,y)
  if hit == .nil then return .nil
  return self~ownerOf(hit~node)
