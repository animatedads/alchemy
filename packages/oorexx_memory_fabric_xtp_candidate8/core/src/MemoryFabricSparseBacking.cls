/* MemoryFabricSparseBacking.cls
 * ooRexx Memory Fabric v0.1-dev10
 * memory.fabric.sparse-backing/0.1
 *
 * Sparse physical-backing metadata for enormous logical objects. Logical gaps
 * are represented by absence or compact descriptors, never by one object/page
 * per logical position. Crunch publishes a new immutable extent-map generation;
 * previously captured snapshots remain valid.
 */

::class MemoryFabricBackingExtent public
::method init
  expose logicalRange kind backingRef physicalBytes
  use strict arg first, last, kindArg, backingRefArg="", physicalBytesArg=0
  logicalRange=.MemoryFabricLogicalRange~new(first,last)
  kind=kindArg~string~upper
  if pos(" "||kind||" "," DATA HOLE ZERO REFERENCE RECONSTRUCTABLE SHARED ")=0 then -
    raise syntax 88.900 array("invalid sparse backing extent kind")
  backingRef=backingRefArg~string
  numeric digits 30
  physicalBytes=physicalBytesArg+0
  if physicalBytes<0 then raise syntax 88.900 array("physical bytes must be non-negative")
  if kind<>"DATA" & kind<>"SHARED" then physicalBytes=0
::attribute logicalRange get
::attribute kind get
::attribute backingRef get
::attribute physicalBytes get

::method copy
  expose logicalRange kind backingRef physicalBytes
  return .MemoryFabricBackingExtent~new(logicalRange~first,logicalRange~last,kind,backingRef,physicalBytes)

::method transferAction
  expose kind
  select
    when kind="DATA" then return "DMA_DATA"
    when kind="ZERO" then return "SYNTH_ZERO"
    when kind="REFERENCE" then return "RESOLVE_REFERENCE"
    when kind="RECONSTRUCTABLE" then return "RECONSTRUCT"
    when kind="SHARED" then return "MAP_SHARED"
    otherwise return "NO_TRANSFER"
  end

::method mergeCompatible
  expose logicalRange kind backingRef physicalBytes
  use strict arg other
  if kind<>other~kind then return .false
  if backingRef<>other~backingRef then return .false
  if wordpos(kind,"ZERO REFERENCE RECONSTRUCTABLE HOLE")>0 then return logicalRange~overlapsOrAdjacent(other~logicalRange)
  return .false

::method mergedWith
  expose logicalRange kind backingRef
  use strict arg other
  if \self~mergeCompatible(other) then return .nil
  merged=logicalRange~merge(other~logicalRange)
  return .MemoryFabricBackingExtent~new(merged~first,merged~last,kind,backingRef,0)


::class MemoryFabricSparseBackingSnapshot public
::method init
  expose objectId generation extents
  use strict arg objectIdArg, generationArg, sourceExtents
  objectId=objectIdArg~string
  generation=generationArg+0
  extents=.Array~new
  do e over sourceExtents
    extents~append(e~copy)
  end
::attribute objectId get
::attribute generation get
::method extents
  expose extents
  answer=.Array~new
  do e over extents; answer~append(e~copy); end
  return answer
::method extentCount
  expose extents
  return extents~items
::method stateAt
  expose extents
  use strict arg ordinal
  x=.MemoryFabricOrdinal~new(ordinal)
  do e over extents
    if e~logicalRange~contains(x) then return e~kind
  end
  return "HOLE"


::class MemoryFabricTransferSegment public
::method init
  expose logicalRange action backingRef physicalBytes
  use strict arg rangeArg, actionArg, backingRefArg="", physicalBytesArg=0
  logicalRange=rangeArg
  action=actionArg~string
  backingRef=backingRefArg~string
  numeric digits 30
  physicalBytes=physicalBytesArg+0
::attribute logicalRange get
::attribute action get
::attribute backingRef get
::attribute physicalBytes get


::class MemoryFabricSparseBackingMap public
::method init
  expose objectId generation extents lastCrunch
  use strict arg objectIdArg, generationArg=1
  objectId=objectIdArg~string~strip
  generation=generationArg+0
  if objectId="" | generation<1 then raise syntax 88.900 array("invalid sparse backing identity")
  extents=.Array~new
  lastCrunch=.nil
::attribute objectId get
::attribute generation get
::attribute lastCrunch get

::method addExtent
  expose extents generation
  use strict arg first, last, kind, backingRef="", physicalBytes=0
  e=.MemoryFabricBackingExtent~new(first,last,kind,backingRef,physicalBytes)
  extents~append(e)
  generation+=1
  return e

::method extents
  expose extents
  answer=.Array~new
  do e over extents; answer~append(e~copy); end
  return answer

::method snapshot
  expose objectId generation extents
  return .MemoryFabricSparseBackingSnapshot~new(objectId,generation,extents)

::method extentCount
  expose extents
  return extents~items

::method physicalBytes
  expose extents
  numeric digits 30
  total=0
  do e over extents
    total+=e~physicalBytes
  end
  return total

::method stateAt
  expose extents
  use strict arg ordinal
  x=.MemoryFabricOrdinal~new(ordinal)
  do e over extents
    if e~logicalRange~contains(x) then return e~kind
  end
  return "HOLE"

/* Copy-on-publish sparse crunch. Explicit HOLE descriptors are removed and
 * adjacent metadata-only extents with identical semantics are coalesced.
 * DATA/SHARED extents are never merged here because physical contiguity is a
 * native-backing fact and must not be guessed by the Rexx metadata layer. */
::method crunch
  expose objectId generation extents lastCrunch
  oldGeneration=generation
  beforeCount=extents~items
  numeric digits 30
  beforeBytes=self~physicalBytes
  compact=.Array~new
  holesElided=0
  do e over extents
    if e~kind="HOLE" then do
      holesElided+=1
      iterate
    end
    if compact~items=0 then do
      compact~append(e~copy)
      iterate
    end
    previous=compact[compact~items]
    merged=previous~mergedWith(e)
    if merged=.nil then compact~append(e~copy)
    else compact[compact~items]=merged
  end
  extents=compact
  generation+=1
  r=.Directory~new
  r["schema"]="memory.fabric.sparse-backing-crunch/0.1"
  r["object_id"]=objectId
  r["generation_before"]=oldGeneration
  r["generation_after"]=generation
  r["extents_before"]=beforeCount
  r["extents_after"]=extents~items
  r["holes_elided"]=holesElided
  r["backed_bytes_before"]=beforeBytes
  r["backed_bytes_after"]=self~physicalBytes
  r["bytes_released"]=beforeBytes-self~physicalBytes
  lastCrunch=r
  return r

/* Return only transfer work intersecting the requested logical range. Holes
 * require no segment. This is metadata planning only; payload stays on the
 * native QEMU/shared-memory/DMA path. */
::method transferPlan
  expose extents
  use strict arg first, last
  wanted=.MemoryFabricLogicalRange~new(first,last)
  answer=.Array~new
  do e over extents
    er=e~logicalRange
    if er~last~compare(wanted~first)<0 then iterate
    if er~first~compare(wanted~last)>0 then iterate
    if e~kind="HOLE" then iterate
    f=er~first
    l=er~last
    if f~compare(wanted~first)<0 then f=wanted~first
    if l~compare(wanted~last)>0 then l=wanted~last
    answer~append(.MemoryFabricTransferSegment~new(.MemoryFabricLogicalRange~new(f,l),e~transferAction,e~backingRef,e~physicalBytes))
  end
  return answer

::requires "MemoryFabricSparseArray.cls"
