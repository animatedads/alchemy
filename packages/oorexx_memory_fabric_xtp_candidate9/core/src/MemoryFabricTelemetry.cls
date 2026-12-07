/* MemoryFabricTelemetry.cls
 * ooRexx Memory Fabric v0.1-dev7
 * API: memory.fabric.telemetry/0.1
 *
 * Authoritative, read-only observations exported by Memory Fabric.  This file
 * deliberately has no dependency on Instrumentation Mesh; the mesh is a
 * consumer/projection layer, not the owner of Memory Fabric state.
 */

::class MemoryFabricTelemetry public

::method providerSnapshot class
  use strict arg fabric
  numeric digits 20
  answer=.directory~new
  providers=.array~new
  totalCapacity=0; totalCommitted=0; totalAvailable=0
  do p over fabric~providers
    d=.directory~new
    d["provider_id"]=p~providerId
    d["provider_kind"]=p~kind
    d["mu_id"]=p~muId
    d["mi_id"]=p~miId
    d["site_id"]=p~siteId
    d["machine_id"]=p~machineId
    d["provider_state"]=p~providerState
    d["allocation_state"]=p~allocationState
    d["membership_epoch"]=p~membershipEpoch
    d["provider_generation"]=p~providerGeneration
    d["capacity_bytes"]=p~capacityBytes
    d["committed_bytes"]=p~committedBytes
    d["available_bytes"]=p~availableBytes
    providers~append(d)
    totalCapacity+=p~capacityBytes
    totalCommitted+=p~committedBytes
    totalAvailable+=p~availableBytes
  end
  answer["providers"]=providers
  answer["provider_count"]=providers~items
  answer["capacity_bytes"]=totalCapacity
  answer["committed_bytes"]=totalCommitted
  answer["available_bytes"]=totalAvailable
  return answer

::method blockBagSnapshot class
  use strict arg bag
  numeric digits 20
  d=.directory~new
  d["bag_id"]=bag~bagId
  d["mu_id"]=bag~muId
  d["owner_epoch"]=bag~ownerEpoch
  d["provider_state"]=bag~providerState
  d["allocation_state"]=bag~allocationState
  d["capacity_bytes"]=bag~capacityBytes
  d["allocated_bytes"]=bag~allocatedBytes
  d["available_bytes"]=bag~availableBytes
  d["large_page_bytes"]=bag~largePageBytes
  d["attachment_count"]=bag~attachmentCount
  return d

::method pagingSnapshot class
  use strict arg space
  numeric digits 20
  d=.directory~new
  d["space_id"]=space~spaceId
  d["mi_id"]=space~miId
  d["mi_epoch"]=space~miEpoch
  d["space_epoch"]=space~spaceEpoch
  d["bag_id"]=space~bag~bagId
  d["bag_epoch"]=space~bag~ownerEpoch
  groups=space~allGroups
  residentGroups=0; swappedGroups=0; dirtyGroups=0; pinnedGroups=0
  residentBytes=0; swappedBytes=0; dirtyBytes=0; pinnedBytes=0
  do g over groups
    if g~residency=.MemoryFabricPageResidency~RESIDENT then do
      residentGroups+=1; residentBytes+=g~logicalBytes
    end
    else if g~residency=.MemoryFabricPageResidency~SWAPPED then do
      swappedGroups+=1; swappedBytes+=g~logicalBytes
    end
    if g~dirty then do; dirtyGroups+=1; dirtyBytes+=g~logicalBytes; end
    if g~isPinned then do; pinnedGroups+=1; pinnedBytes+=g~logicalBytes; end
  end
  receipts=space~allReceipts
  swapOutCount=0; swapInCount=0; cleanEvictCount=0
  swapOutBytes=0; swapInBytes=0; cleanEvictBytes=0
  do r over receipts
    select
      when r~operation="SWAP_OUT" then do; swapOutCount+=1; swapOutBytes+=r~byteCount; end
      when r~operation="SWAP_IN" then do; swapInCount+=1; swapInBytes+=r~byteCount; end
      when r~operation="EVICT_CLEAN" then do; cleanEvictCount+=1; cleanEvictBytes+=r~byteCount; end
      otherwise nop
    end
  end
  d["group_count"]=groups~items
  d["resident_groups"]=residentGroups
  d["swapped_groups"]=swappedGroups
  d["dirty_groups"]=dirtyGroups
  d["pinned_groups"]=pinnedGroups
  d["resident_bytes"]=residentBytes
  d["swapped_bytes"]=swappedBytes
  d["dirty_bytes"]=dirtyBytes
  d["pinned_bytes"]=pinnedBytes
  d["swap_out_total"]=swapOutCount
  d["swap_in_total"]=swapInCount
  d["clean_evict_total"]=cleanEvictCount
  d["swap_out_bytes_total"]=swapOutBytes
  d["swap_in_bytes_total"]=swapInBytes
  d["clean_evict_bytes_total"]=cleanEvictBytes
  return d

::requires "MemoryFabric.cls"
::requires "MemoryFabricMemoryBlock.cls"
::requires "MemoryFabricPaging.cls"
