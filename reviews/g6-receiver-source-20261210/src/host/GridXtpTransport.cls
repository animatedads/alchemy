/* GridXtpTransport.cls -- how the grid's programs make their Queue Fabric XTP client (G6, no helper).
 *
 * Architecture: Tom Dyer.  Coding: Claude (Opus 5.5), 9 Dec 2026.
 *
 *   tr=.GridXtpTransport~client          -- a QueueXTPClientTransport over in-process XTP sessions
 *
 * Service: QF_XTP_SERVICE (default queue.transport).  Minimum XTP protection: QF_XTP_SESSION_PROTECTION;
 * unset means 'encrypt', which fails at the first send while the grid has no XTP service keys, so the
 * grid's launchers set it on purpose.  Queue Fabric's own seal (HMAC-SHA512 and ChaCha20 under the
 * commissioned pairwise key) protects every frame end to end whatever this is.
 * In an MI (/etc/grid/mu-mac and /etc/grid/mu present) the MU is named as the forwarder: routes to MIs
 * on other MUs go through the dev18 forwarder, which carries no sessions, and are refused
 * (XTP_SESSION_FORWARDING_UNAVAILABLE) instead of being sent to the MU.
 */
::class GridXtpTransport public
::method client class
  use strict arg ignoredLegacyHelper=""
  service=value("QF_XTP_SERVICE",,"ENVIRONMENT"); if service="" then service="queue.transport"
  protection=value("QF_XTP_SESSION_PROTECTION",,"ENVIRONMENT"); if protection="" then protection="encrypt"
  tr=.QueueXTPClientTransport~new(service,"admin",.nil,.nil,protection)
  mac=self~line("/etc/grid/mu-mac"); mu=self~line("/etc/grid/mu")
  if mac<>"" & mu<>"" then tr~forwarder(mac,"GRID.MU."||mu~upper)
  return tr

::method line class private
  use strict arg path
  if stream(path,"c","query exists")="" then return ""
  s=.stream~new(path)
  if s~open("read")<>"READY:" then return ""
  t=s~linein~strip; s~close
  return t

/* rm -rf without a shell: files first, then directories deepest first */
::method removeTree class
  use strict arg dir
  if dir="" | dir="/" then raise syntax 88.900 array("GridXtpTransport~removeTree refuses" dir)
  if \SysIsFileDirectory(dir) then do; if SysIsFile(dir) then call SysFileDelete dir; return 0; end
  call SysFileTree dir||"/*","f.","FSO"
  do i=1 to f.0; call SysFileDelete f.i; end
  call SysFileTree dir||"/*","d.","DSO"
  do i=d.0 to 1 by -1; call SysRmDir d.i; end
  call SysRmDir dir
  return 0

::requires "ObjectQueueXTPTransport.cls"
