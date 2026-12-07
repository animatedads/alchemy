/* Colab's current contract observes compute units, not remaining free GPU
   seconds. Do not infer an included-only authorization from CU balance. */
::class GpuColabIncludedCandidate public subclass GpuPlacementCandidate
::constant module_version "0.1-dev2"
::constant module_lastChanged "2026-12-04"
::method init
  use strict arg provider,routeKey,accountIdentity
  if \provider~isA(.ColabGpuProvider) then raise syntax 88.900 array("ColabGpuProvider required")
  if \accountIdentity~isA(.string) | accountIdentity=="" then raise syntax 88.900 array("Explicit stable account identity required")
  self~init:super(provider,routeKey,"INCLUDED",.GpuPlacementTaskKey~identity(.array~of(accountIdentity,provider~config~value("STATE_DIR"))))
::method observe
  use strict arg task
  return self~verdict(.false,"COLAB_INCLUDED_QUOTA_UNPROVEN")
::requires "GpuPlacement.cls"
::requires "ColabGpuProvider.cls"
