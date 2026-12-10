/* qf-xtp-session-server.rex -- the Queue Fabric XTP receiver of an MU or an MI, in one process (G6).
 *
 * Architecture: Tom Dyer.  Coding: Claude (Opus 5.5), 9 Dec 2026.
 *
 * Replaces "qf-xtp-rpc server --handler ...", which forked a program for every request.  Environment, as
 * the old server and handler took it:
 *   QF_XTP_MANAGER_NAME QF_XTP_ROOT QF_XTP_PEERS [QF_XTP_ADMIN]   the receiving manager and its peers
 *   QF_XTP_LISTEN_PEERS   route names whose carrier and interface to listen on (comma list)
 *   XTP_ROUTE_FILE        the unit's XTP routes
 *   QF_XTP_SERVICE        default queue.transport
 *   QF_XTP_SESSION_PROTECTION   minimum XTP protection of an accepted session (default encrypt)
 *   QF_XTP_REQUEST_MS     default 10000: one request must arrive within this
 * and the grid's QF_XTP_GRID_* service variables.  Runs until stopped (init or systemd restart it).
 */
fast=.RexxOSFastCryptoProbe~require("grid-qf-server")
managerName=env("QF_XTP_MANAGER_NAME"); root=env("QF_XTP_ROOT"); manifest=env("QF_XTP_PEERS")
admin=env("QF_XTP_ADMIN"); if admin="" then admin="admin"
listen=env("QF_XTP_LISTEN_PEERS")
service=env("QF_XTP_SERVICE"); if service="" then service="queue.transport"
protection=env("QF_XTP_SESSION_PROTECTION"); if protection="" then protection="encrypt"
requestMs=env("QF_XTP_REQUEST_MS"); if requestMs="" then requestMs=10000
if managerName="" | root="" | manifest="" | listen="" | env("XTP_ROUTE_FILE")="" then do
  call lineout "STDERR", "QF XTP SESSION SERVER: QF_XTP_MANAGER_NAME, QF_XTP_ROOT, QF_XTP_PEERS, QF_XTP_LISTEN_PEERS and XTP_ROUTE_FILE are required"
  exit 64
end
call SysMkDir root
handler=.QueueXtpRequestHandler~new(managerName,root,manifest,admin)
server=.QueueXtpSessionService~new(listen,service,handler,requestMs,5000,,protection)
call lineout "STDERR", "QF XTP SESSION SERVER manager="||managerName||" service="||service||" listen="||listen||" protection="||protection
served=server~run
exit 0

env: return value(arg(1),,"ENVIRONMENT")

::requires "RexxOSFastCryptoProbe.cls"
::requires "QueueXtpRequestHandler.cls"
::requires "QueueXtpSessionService.cls"
