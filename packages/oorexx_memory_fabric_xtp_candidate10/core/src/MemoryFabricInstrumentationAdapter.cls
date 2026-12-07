/* MemoryFabricInstrumentationAdapter.cls
 * Optional Instrumentation Mesh v0.1-dev3 projection for Memory Fabric dev7.
 *
 * Memory Fabric owns the observations. Instrumentation Mesh owns metric
 * vocabulary, publication, history and query semantics.
 */

::class MemoryFabricDeepInstrumentationSource public
::method init
  expose identity fabric bags pagingSpaces sequence
  use strict arg identityArg,fabricArg,bagsArg=.nil,pagingSpacesArg=.nil
  if identityArg==.nil | fabricArg==.nil then raise syntax 88.900 array("Memory instrumentation requires identity and fabric")
  identity=identityArg; fabric=fabricArg
  if bagsArg==.nil then bags=.array~new; else bags=bagsArg
  if pagingSpacesArg==.nil then pagingSpaces=.array~new; else pagingSpaces=pagingSpacesArg
  sequence=0

::method snapshot
  expose identity fabric bags pagingSpaces sequence
  use strict arg observedAt=""
  numeric digits 20
  sequence+=1
  samples=.array~new
  provider=.MemoryFabricTelemetry~providerSnapshot(fabric)
  samples~append(.InstrumentationAdapterSupport~sample("memory.provider.count",.InstrumentationMetricKind~GAUGE,"providers",provider["provider_count"],observedAt))
  samples~append(.InstrumentationAdapterSupport~sample("memory.capacity.bytes",.InstrumentationMetricKind~GAUGE,"bytes",provider["capacity_bytes"],observedAt))
  samples~append(.InstrumentationAdapterSupport~sample("memory.committed.bytes",.InstrumentationMetricKind~GAUGE,"bytes",provider["committed_bytes"],observedAt))
  samples~append(.InstrumentationAdapterSupport~sample("memory.available.bytes",.InstrumentationMetricKind~GAUGE,"bytes",provider["available_bytes"],observedAt))

  do bag over bags
    b=.MemoryFabricTelemetry~blockBagSnapshot(bag)
    dims=.InstrumentationAdapterSupport~dims(.array~of("bag_id",b["bag_id"],"mu_id",b["mu_id"],"bag_epoch",b["owner_epoch"],"provider_state",b["provider_state"],"allocation_state",b["allocation_state"]))
    samples~append(.InstrumentationAdapterSupport~sample("memory.block.capacity.bytes",.InstrumentationMetricKind~GAUGE,"bytes",b["capacity_bytes"],observedAt,dims))
    samples~append(.InstrumentationAdapterSupport~sample("memory.block.allocated.bytes",.InstrumentationMetricKind~GAUGE,"bytes",b["allocated_bytes"],observedAt,dims))
    samples~append(.InstrumentationAdapterSupport~sample("memory.block.available.bytes",.InstrumentationMetricKind~GAUGE,"bytes",b["available_bytes"],observedAt,dims))
    samples~append(.InstrumentationAdapterSupport~sample("memory.block.attachment.count",.InstrumentationMetricKind~GAUGE,"attachments",b["attachment_count"],observedAt,dims))
  end

  do space over pagingSpaces
    p=.MemoryFabricTelemetry~pagingSnapshot(space)
    dims=.InstrumentationAdapterSupport~dims(.array~of("space_id",p["space_id"],"mi_id",p["mi_id"],"mi_epoch",p["mi_epoch"],"space_epoch",p["space_epoch"],"bag_id",p["bag_id"],"bag_epoch",p["bag_epoch"]))
    samples~append(.InstrumentationAdapterSupport~sample("memory.paging.group.count",.InstrumentationMetricKind~GAUGE,"groups",p["group_count"],observedAt,dims))
    samples~append(.InstrumentationAdapterSupport~sample("memory.paging.resident.bytes",.InstrumentationMetricKind~GAUGE,"bytes",p["resident_bytes"],observedAt,dims))
    samples~append(.InstrumentationAdapterSupport~sample("memory.paging.swapped.bytes",.InstrumentationMetricKind~GAUGE,"bytes",p["swapped_bytes"],observedAt,dims))
    samples~append(.InstrumentationAdapterSupport~sample("memory.paging.dirty.bytes",.InstrumentationMetricKind~GAUGE,"bytes",p["dirty_bytes"],observedAt,dims))
    samples~append(.InstrumentationAdapterSupport~sample("memory.paging.pinned.bytes",.InstrumentationMetricKind~GAUGE,"bytes",p["pinned_bytes"],observedAt,dims))
    samples~append(.InstrumentationAdapterSupport~sample("memory.paging.swap_out.total",.InstrumentationMetricKind~COUNTER,"operations",p["swap_out_total"],observedAt,dims))
    samples~append(.InstrumentationAdapterSupport~sample("memory.paging.swap_in.total",.InstrumentationMetricKind~COUNTER,"operations",p["swap_in_total"],observedAt,dims))
    samples~append(.InstrumentationAdapterSupport~sample("memory.paging.clean_evict.total",.InstrumentationMetricKind~COUNTER,"operations",p["clean_evict_total"],observedAt,dims))
    samples~append(.InstrumentationAdapterSupport~sample("memory.paging.swap_out.bytes.total",.InstrumentationMetricKind~COUNTER,"bytes",p["swap_out_bytes_total"],observedAt,dims))
    samples~append(.InstrumentationAdapterSupport~sample("memory.paging.swap_in.bytes.total",.InstrumentationMetricKind~COUNTER,"bytes",p["swap_in_bytes_total"],observedAt,dims))
  end

  health=.InstrumentationHealth~HEALTHY
  if provider["provider_count"]=0 then health=.InstrumentationHealth~UNKNOWN
  return .InstrumentationCodec~snapshot(.InstrumentationCodec~copyDirectory(identity),health,samples,observedAt,.array~new,sequence)

::requires "InstrumentationMesh.cls"
::requires "InstrumentationFabricAdapters.cls"
::requires "MemoryFabricTelemetry.cls"
