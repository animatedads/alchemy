/*
 * Adapter between the native .GpuTask contract and Job-to-Node Allocator.
 * Architecture: Tom Dyer. Code: ChatGPT.
 *
 * This object only builds a hard requirement and tests durable capability.
 * The signed zonal policy digest must come from the current Storage/Memory
 * authority. GPU availability and provider admission remain the selected
 * node's responsibility immediately before dispatch.
 */
::class GpuJobNodeAdapter public
::constant module_version "0.1-dev5"
::constant module_lastChanged "2026-12-17"

::method request class
  use strict arg task, jobId, ownerNodeId, zonePolicyDigest, baseRequirement=.nil, -
    expectedMicroWlu=0, requestedRateMicroWluPerSecond=0, deadlineEpochMs=0, policyTags=.nil
  if \task~isA(.GpuTask) then raise syntax 88.900 array("GpuTask required")
  if \jobId~isA(.String) | jobId=="" then raise syntax 88.900 array("Stable job ID required")
  if \ownerNodeId~isA(.String) | ownerNodeId=="" then raise syntax 88.900 array("Owner node ID required")
  if \zonePolicyDigest~isA(.String) then raise syntax 88.900 array("Current zone policy digest required")
  zonePolicyDigest=translate(zonePolicyDigest)
  if length(zonePolicyDigest)\=64 | verify(zonePolicyDigest,"0123456789ABCDEF")\=0 then raise syntax 88.900 array("Current zone policy digest must be SHA-256")
  if baseRequirement\==.nil then if \baseRequirement~isA(.JobNodeRequirement) then raise syntax 88.900 array("Base JobNodeRequirement required")
  if policyTags\==.nil then if \policyTags~isA(.Array) then raise syntax 88.900 array("Policy tags must be an Array")

  req=.JobNodeRequirement~new
  if baseRequirement\==.nil then req=baseRequirement
  abilities=self~copySet(req~abilities)
  abilities~append("GPU_ACCELERATOR")
  tags=self~copySet(req~tags)
  requirement=.JobNodeRequirement~new(self~copySet(req~jurisdictions), -
    self~copySet(req~legalDomains), self~copySet(req~trustDomains), -
    self~copySet(req~authorities), abilities, self~copySet(req~runtimes), tags, -
    req~architecture, req~minimumMemoryMiB, req~minimumDiskMiB, req~minimumCpuUnits, -
    req~minimumFreeMemoryMiB, req~minimumFreeDiskMiB, req~minimumAvailableCpuUnits, -
    req~minimumAvailableMicroWluPerSecond, req~apiRouteRequirement, req~exactRuntimeGeneration)

  policy=self~copyArray(policyTags)
  do entry over policy
    if left(entry,9)=="GPU.TASK." then raise syntax 88.900 array("Caller cannot set GPU task policy tags")
  end
  policy~append("GPU.TASK.REQ.V1")
  policy~append("GPU.TASK.OPERATION="||translate(task~operation))
  policy~append("GPU.TASK.PRECISION="||translate(task~computePrecision))
  policy~append("GPU.TASK.MODEL="||translate(task~model))
  policy~append("GPU.TASK.MIN_VRAM_BYTES="||task~minVramBytes)
  return .JobPlacementRequest~new(jobId, requirement, ownerNodeId, expectedMicroWlu, -
    requestedRateMicroWluPerSecond, deadlineEpochMs, policy, zonePolicyDigest)

::method copySet class private
  use strict arg values
  copied=.array~new
  if values==.nil then return copied
  indexes=values~allIndexes
  do i=1 to indexes~size
    copied~append(indexes[i]~string)
  end
  return copied

::method copyArray class private
  use strict arg values
  copied=.array~new
  if values==.nil then return copied
  do value over values
    copied~append(value~string)
  end
  return copied

/*
 * Register this as a JobNodeHardConstraintAssessor. Node capability tags
 * use one complete profile per accelerator, keeping GPU and NPU facts from
 * different devices from being accidentally combined:
 *   GPU.PROFILE.<id>.KIND=GPU|NPU
 *   GPU.PROFILE.<id>.OPERATION=<operation@version>
 *   GPU.PROFILE.<id>.PRECISION=<precision>
 *   GPU.PROFILE.<id>.MODEL=<model>
 *   GPU.PROFILE.<id>.VRAM_BYTES=<integer>
 * A node capability is durable evidence only. The selected provider must
 * still admit/reserve the live engine and quota before dispatch.
 */
::class GpuJobNodeCapabilityAssessor public subclass JobNodeHardConstraintAssessor
::constant module_version "0.1-dev5"
::method assess
  use strict arg placementRequest, capability, capacity, nowEpochMs
  requestTags=placementRequest~policyTags
  if \requestTags~hasIndex("GPU.TASK.REQ.V1") then return .array~new
  operation=self~value(requestTags,"GPU.TASK.OPERATION=")
  precision=self~value(requestTags,"GPU.TASK.PRECISION=")
  model=self~value(requestTags,"GPU.TASK.MODEL=")
  minText=self~value(requestTags,"GPU.TASK.MIN_VRAM_BYTES=")
  if operation=="" | precision=="" | model=="" | \datatype(minText,"W") then return .array~of("GPU_TASK_REQUIREMENT_INVALID")
  minimum=minText+0
  if capability==.nil then return .array~of("GPU_CAPABILITY_UNAVAILABLE")
  nodeTags=capability~tags
  profiles=.directory~new
  do key over nodeTags~allIndexes
    if left(key,12)=="GPU.PROFILE." then do
      rest=substr(key,13)
      parse var rest profile "."
      if profile\=="" then profiles[profile]=.true
    end
  end
  if profiles~items=0 then return .array~of("GPU_CAPABILITY_UNAVAILABLE")
  do profile over profiles~allIndexes
    kind=translate(self~value(nodeTags,"GPU.PROFILE."||profile||".KIND="))
    supportedOp=translate(self~value(nodeTags,"GPU.PROFILE."||profile||".OPERATION="))
    supportedPrecision=translate(self~value(nodeTags,"GPU.PROFILE."||profile||".PRECISION="))
    supportedModel=translate(self~value(nodeTags,"GPU.PROFILE."||profile||".MODEL="))
    vramText=self~value(nodeTags,"GPU.PROFILE."||profile||".VRAM_BYTES=")
    if kind\=="GPU" & kind\=="NPU" then iterate
    if supportedOp\==translate(operation) | supportedPrecision\==translate(precision) then iterate
    if model\=="ANY" & model\=="ANY_GPU" & supportedModel\==translate(model) then iterate
    if \datatype(vramText,"W") then iterate
    if vramText+0<minimum then iterate
    return .array~new
  end
  return .array~of("GPU_TASK_CAPABILITY_UNAVAILABLE")

::method value private
  use strict arg values, prefix
  found=""
  count=0
  do key over values~allIndexes
    if left(key,length(prefix))==prefix then do
      count+=1
      found=substr(key,length(prefix)+1)
    end
  end
  if count\=1 then return ""
  return found

::requires "Gpu.cls"
::requires "JobNodeAllocator.cls"
