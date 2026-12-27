#!/usr/bin/env rexx
/* cornerman_plugin_host.rex -- runs one Cornerman plugin in an MI of its own (dev38).
 * Architecture: Tom Dyer.  Code: Claude (Opus 5.6), Cornerman chat, 2026-12-24.
 *
 *   rexx tools/cornerman_plugin_host.rex --config FILE
 *
 * FILE has key=value lines and no secret:
 *   id=bench                the plugin
 *   manifest=SHA256         of its cornerman.plugin.json, as in the core's signed plugins.book
 *   plugins=FOLDER  dir=NAME   where its folder is
 *   root=FOLDER             its own state, on its own share
 *   key=FILE                the key of the link: 64 hex digits, the same as the core's secrets/link-ID.key
 *   zone=US                 or UKEU
 *   listen=IP:PORT          where this host takes calls
 *   to=IP:PORT              the core's end; only its IP may connect
 *   atonce=1                calls at the same time (1 to 16); never two of one tenant
 *   logs=FOLDER             the log file is host.log
 *   cryptobridge=FILE       crypto's Foreign Runtime bridge (default: crypto's own)
 *   stopfile=FILE           when this file appears the host ends (default ROOT/host.stop)
 * It prints "host READY ..." when it takes calls.  Exit 0 after a stop, 1 when it cannot start. */
parse arg a file .
if a \== "--config" | file == "" then do
  say "usage: rexx tools/cornerman_plugin_host.rex --config FILE"
  exit 1
end
if \.File~new(file)~exists then do
  say "host REFUSED no such file:" file
  exit 1
end
cfg = .directory~new
do l over .stream~new(file)~arrayIn
  l = l~strip
  if l == "" | l~left(1) == "#" then iterate
  parse var l k "=" v
  cfg[k~strip~upper] = v~strip
end
bridge = ""
if cfg["CRYPTOBRIDGE"] \== .nil then bridge = cfg["CRYPTOBRIDGE"]
if .CmCrypto~install(bridge) \== .CmCrypto~PROVIDER then do
  say "host REFUSED crypto:" .CmCrypto~reason
  exit 1
end
log = .HostLog~new(cfg["LOGS"])
h = .CmPluginHost~new(cfg, log, .HostClock~new)
if h~problem \== "" then do
  log~logLine("host REFUSED" h~problem)
  say "host REFUSED" h~problem
  exit 1
end
stop = cfg["STOPFILE"]
if stop == .nil then stop = cfg["ROOT"] || "/host.stop"
if .File~new(stop)~exists then call SysFileDelete stop
if \h~open then do
  log~logLine("host REFUSED" h~problem)
  say "host REFUSED" h~problem
  exit 1
end
say "host READY plugin" cfg["ID"] "listening on" cfg["LISTEN"]
signal on halt name ended
do until .File~new(stop)~exists
  call SysSleep 1
end
ended:
h~close
log~logLine("host STOPPED")
say "host STOPPED"
if h~stuck then x = SysKill(SysGetpid(), 9)      /* dev43 (HS02): an activity that does not end would keep the port */
exit 0

::class HostClock
::method now
  return .DateTime~new

/* the estate's own logging, one file */
::class HostLog
::method init
  expose log
  use strict arg folder
  log = .nil
  if folder == .nil then return
  x = .CmFs~makeDirs(folder)
  svc = .LogService~new("cornerman_host")
  svc~addTarget(.FactGuardProgressTarget~new("file", folder || "/host.log", .false))
  svc~addRule(.LogRule~new("host-1", "cornerman_host", "HOSTLOG", "LOGLINE", .Log~INTERNAL, .Log~INTERNAL, .Log~INFO, .nil, .array~of("file"), .nil))
  log = svc~loggerFor(self, "LOGLINE")
::method logLine
  expose log
  use strict arg text
  if log \== .nil then log~log(.Log~INFO, text)
  return .true

::requires "CornermanHost.cls"
::requires "CornermanCrypto.cls"
::requires "FactGuardLog.cls"
