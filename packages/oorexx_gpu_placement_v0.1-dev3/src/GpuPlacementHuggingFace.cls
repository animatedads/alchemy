/* Native included-only admission. It observes, never reserves or dispatches;
   the HF provider rechecks inside its own exclusive account admission. */
::options digits 30
::class GpuHFIncludedCandidate public subclass GpuPlacementCandidate
::constant module_version "0.1-dev2"
::constant module_lastChanged "2026-12-04"
::method init
  use strict arg provider,routeKey,accountIdentity
  if \provider~isA(.HFGpuProvider) then raise syntax 88.900 array("HFGpuProvider required")
  if \accountIdentity~isA(.string) | accountIdentity=="" then raise syntax 88.900 array("Explicit stable account identity required")
  cfg=provider~config
  if provider~executionMode=="LIVE" then if cfg~value("ACCOUNT_EXCLUSIVE")\=="YES" then raise syntax 88.900 array("Exclusive HF account required")
  self~init:super(provider,routeKey,"INCLUDED",.GpuPlacementTaskKey~identity(.array~of(accountIdentity,cfg~value("STATE_DIR"),cfg~value("REPO"),cfg~value("TOKEN_FILE"))))
::method observe
  use strict arg task
  signal on syntax name invalid
  ignore=.HFGpuMatrix~validate(task)
  signal off syntax
  q=self~provider~quota
  if self~provider~executionMode=="LIVE" then do
    if q["SOURCE"]\=="HF_ZERO_GPU_QUOTA_API" then return self~verdict(.false,"HF_QUOTA_SOURCE_UNVERIFIED")
  end
  else if q["SOURCE"]\=="FIXTURE" then return self~verdict(.false,"HF_QUOTA_SOURCE_UNVERIFIED")
  if q["STATUS"]\=="OK" then return self~verdict(.false,"HF_QUOTA_UNKNOWN")
  do key over "AVAILABLE_SECONDS OVERQUOTA_USED_SECONDS RESERVED_SECONDS"~makeArray(" ")
    if \datatype(q[key],"N") then return self~verdict(.false,"HF_QUOTA_UNKNOWN")
    if q[key]<0 then return self~verdict(.false,"HF_QUOTA_UNKNOWN")
  end
  if q["OVERQUOTA_USED_SECONDS"]\=0 then return self~verdict(.false,"HF_PAID_OVERAGE")
  if q["RESERVED_SECONDS"]\=0 then return self~verdict(.false,"HF_ACCOUNT_BUSY")
  needed=.HFZeroGpuQuotaReader~new("placement","placement")~includedCost(task~maxGpuSeconds,task~minVramBytes)
  if q["AVAILABLE_SECONDS"]<needed then return self~verdict(.false,"HF_INCLUDED_INSUFFICIENT")
  return self~verdict(.true,"HF_INCLUDED_OBSERVED")
invalid:
  return self~verdict(.false,"HF_TASK_INELIGIBLE")
::requires "GpuPlacement.cls"
::requires "HFGpuProvider.cls"
