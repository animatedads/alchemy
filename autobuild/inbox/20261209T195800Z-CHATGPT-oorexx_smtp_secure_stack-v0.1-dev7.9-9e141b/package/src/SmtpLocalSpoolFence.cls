/* Local Linux spool ownership only. The kernel holds the flock on the
 * actual directory inode until close/process death. No timeout can grant
 * concurrent ownership, no stale lockfile is removed or recreated.
 * Queue Fabric still owns claims/ACK/RELEASE and deployment owns node fencing.
 * The trusted host must keep the spool root on one local filesystem. */
::class SmtpLocalSpoolFence public
::method init
  expose lib root
  use strict arg root,bridgeDirectory
  if root="" | bridgeDirectory="" then raise syntax 88.900 array("Trusted spool root and bridge required")
  lib=.foreign~load(bridgeDirectory||"/posix_spool_fence.bridge.json")
::method acquire
  expose lib root
  fd=-1
  signal on any name failed
  /* Linux O_RDONLY | O_DIRECTORY | O_NOFOLLOW | O_CLOEXEC.  No O_CREAT,
     so the two-argument open ABI is sufficient. */
  fd=lib~open_directory(root,720896)
  if fd<0 then return .SmtpResult~failure("DISPATCH_FENCE_UNAVAILABLE")
  /* LOCK_EX | LOCK_NB. Never block a worker or steal a live lease. */
  if lib~flock(fd,6)<>0 then do
    ignore=lib~close_fd(fd)
    return .SmtpResult~failure("DISPATCH_FENCE_BUSY")
  end
  return .SmtpResult~success(.SmtpLocalSpoolLease~new(lib,fd),"DISPATCH_FENCE_ACQUIRED")
failed:
  if fd>=0 then ignore=lib~close_fd(fd)
  return .SmtpResult~failure("DISPATCH_FENCE_UNAVAILABLE")
::method close
  expose lib
  lib~close

::class SmtpLocalSpoolLease
::method init
  expose lib fd
  use strict arg lib,fd
::method release
  expose lib fd
  if fd<0 then return .true
  /* Do not retry close on EINTR: Linux may already have freed the fd. */
  handle=fd; fd=-1
  signal on any name failed
  return lib~close_fd(handle)=0
failed:
  return .false
::method uninit
  self~release

::requires "foreign.cls"
::requires "SmtpCore.cls"
