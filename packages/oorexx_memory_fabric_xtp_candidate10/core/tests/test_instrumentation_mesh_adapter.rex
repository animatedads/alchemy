fabric=.MemoryFabricRegistry~new("fabric-i")
p=.MemoryFabricProvider~new("mu-p","MU","mu-a","","site","machine","",67108864,16777216)
call must fabric~registerProvider(p), "provider register"

bag=.MemoryBlockBag~new("bag-i","mu-a","./memory-fabric-instrumentation.bin",16777216,2097152,1,.true)
a=bag~attachMI("mi-a",1)
space=.MemoryFabricPagingSpace~new("space-i","mi-a",1,bag,a)
g=space~registerGroup("g1",2097152,"RECONSTRUCTABLE","obj://g1")
call must g<>.nil, "group register"
call must space~markDirty("g1"), "dirty"
r=space~swapOutBytes("g1",copies("I",2097152))
call must r<>.nil, "swap out"

identity=.InstrumentationCodec~identity("estate","memory-fabric","instance","node","mi-a","MEMORY_FABRIC")
source=.MemoryFabricDeepInstrumentationSource~new(identity,fabric,.array~of(bag),.array~of(space))
snap=source~snapshot("2026-10-08T10:00:00Z")
call must snap["schema"]="instrumentation.snapshot/1", "snapshot schema"
call must snap["samples"]~items>10, "rich sample set"
call must hasMetric(snap["samples"],"memory.block.allocated.bytes"), "block allocation metric"
call must hasMetric(snap["samples"],"memory.paging.swapped.bytes"), "paging swapped metric"
call must hasMetricValue(snap["samples"],"memory.paging.swap_out.total",1), "swap out counter"

call must bag~close, "close"
call SysFileDelete "./memory-fabric-instrumentation.bin"
say "PASS Memory Fabric -> Instrumentation Mesh v0.1-dev3 projection"
exit 0

hasMetric: procedure
  use arg samples,name
  do s over samples
    if s["name"]=name then return .true
  end
  return .false

hasMetricValue: procedure
  use arg samples,name,value
  do s over samples
    if s["name"]=name & s["value"]=value then return .true
  end
  return .false

must: procedure
  use arg condition,message
  if \condition then do
    say "FAIL:" message
    exit 1
  end
  return

::requires "MemoryFabric.cls"
::requires "MemoryFabricMemoryBlock.cls"
::requires "MemoryFabricPaging.cls"
::requires "MemoryFabricTelemetry.cls"
::requires "InstrumentationMesh.cls"
::requires "InstrumentationFabricAdapters.cls"
::requires "MemoryFabricInstrumentationAdapter.cls"
