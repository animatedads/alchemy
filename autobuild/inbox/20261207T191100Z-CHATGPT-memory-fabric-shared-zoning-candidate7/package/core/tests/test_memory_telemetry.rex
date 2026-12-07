call addPath

fabric=.MemoryFabricRegistry~new("fabric-a")
p=.MemoryFabricProvider~new("mu-p","MU","mu-a","","site","machine","",67108864,16777216)
call must fabric~registerProvider(p), "provider register"

bag=.MemoryBlockBag~new("bag-a","mu-a","./memory-fabric-telemetry.bin",16777216,2097152,1,.true)
a=bag~attachMI("mi-a",1)
call must a<>.nil, "MI attach"
space=.MemoryFabricPagingSpace~new("space-a","mi-a",1,bag,a)
g=space~registerGroup("g1",2097152,"RECONSTRUCTABLE","obj://g1")
call must g<>.nil, "group register"
call must space~markDirty("g1"), "dirty"
call must space~pin("g1")=1, "pin"

provider=.MemoryFabricTelemetry~providerSnapshot(fabric)
call must provider["provider_count"]=1, "provider count"
call must provider["capacity_bytes"]=67108864, "provider capacity"

block=.MemoryFabricTelemetry~blockBagSnapshot(bag)
call must block["capacity_bytes"]=16777216, "bag capacity"
call must block["attachment_count"]=1, "attachment count"

paging=.MemoryFabricTelemetry~pagingSnapshot(space)
call must paging["group_count"]=1, "group count"
call must paging["resident_bytes"]=2097152, "resident bytes"
call must paging["dirty_bytes"]=2097152, "dirty bytes"
call must paging["pinned_bytes"]=2097152, "pinned bytes"

call must space~unpin("g1"), "unpin"
bytes=copies("T",2097152)
r=space~swapOutBytes("g1",bytes)
call must r<>.nil, "swap out"
paging=.MemoryFabricTelemetry~pagingSnapshot(space)
call must paging["swapped_bytes"]=2097152, "swapped bytes"
call must paging["swap_out_total"]=1, "swap out count"
call must paging["swap_out_bytes_total"]=2097152, "swap out bytes"

call must bag~close, "close"
call sysFileDelete "./memory-fabric-telemetry.bin"
say "PASS memory.fabric.telemetry/0.1"
exit 0

must: procedure
  use arg condition,message
  if \condition then do
    say "FAIL:" message
    exit 1
  end
  return

addPath: procedure
  return

::requires "MemoryFabric.cls"
::requires "MemoryFabricMemoryBlock.cls"
::requires "MemoryFabricPaging.cls"
::requires "MemoryFabricTelemetry.cls"
