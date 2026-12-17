/* Local owner-operated accelerator admission, no cloud service. */
::options digits 30
::class GpuIntelLocalCandidate public subclass GpuPlacementCandidate
::constant module_version "0.1-dev2"
::constant module_lastChanged "2026-12-04"
::method init
  expose allowUnmetered
  use strict arg provider,routeKey,nodeIdentity,allowUnmetered=.false
  if \provider~isA(.IntelAcceleratorProvider) then raise syntax 88.900 array("IntelAcceleratorProvider required")
  if \nodeIdentity~isA(.string) | nodeIdentity=="" then raise syntax 88.900 array("Explicit stable node identity required")
  if allowUnmetered\==.true & allowUnmetered\==.false then raise syntax 88.900 array("Explicit local limit policy required")
  self~init:super(provider,routeKey,"LOCAL",.GpuPlacementTaskKey~identity(.array~of(nodeIdentity,provider~config~value("STATE_DIR"),allowUnmetered)))
::method observe
  expose allowUnmetered
  use strict arg task
  choice=self~provider~choose(task)
  if choice["ENGINE"]==.nil then return self~verdict(.false,"LOCAL_TASK_INELIGIBLE")
  if choice["PRECISION"]\==task~computePrecision then return self~verdict(.false,"LOCAL_PRECISION_MISMATCH")
  q=self~provider~quota
  if \datatype(q["CHARGED_SECONDS"],"N") then return self~verdict(.false,"LOCAL_BILLING_UNKNOWN")
  if q["CHARGED_SECONDS"]\=0 then return self~verdict(.false,"LOCAL_BILLING_UNKNOWN")
  available=q["AVAILABLE_SECONDS"]
  if available=="UNKNOWN" then do
    if \allowUnmetered then return self~verdict(.false,"LOCAL_LIMIT_UNKNOWN")
    return self~verdict(.true,"LOCAL_UNMETERED_AUTHORIZED")
  end
  if \datatype(available,"N") then return self~verdict(.false,"LOCAL_LIMIT_UNKNOWN")
  if available<task~maxGpuSeconds then return self~verdict(.false,"LOCAL_LIMIT_INSUFFICIENT")
  return self~verdict(.true,"LOCAL_ELIGIBLE")
::requires "GpuPlacement.cls"
::requires "IntelAccelerator.cls"
