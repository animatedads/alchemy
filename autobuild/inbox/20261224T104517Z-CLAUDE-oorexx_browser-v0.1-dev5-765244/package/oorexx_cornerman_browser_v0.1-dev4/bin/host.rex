/* host.rex - the browser host for Cornerman.
   Architecture: Tom Dyer. Code: Claude (Opus 5.6), 23 Dec 2026.
   rexx host.rex PLUGINS_DATA SPOOL RULESFILE [SECONDS]
   PLUGINS_DATA is <Cornerman state>/plugins_data. SECONDS: stop after so
   long (tests). A file named stop in SPOOL ends it.                      */
parse arg data spool rulesFile seconds .
if rulesFile == "" then do
  say "rexx host.rex PLUGINS_DATA SPOOL RULESFILE [SECONDS]"
  exit 2
end
rules = .SessionRules~fromFile(rulesFile)
if rules~problem \== "" then do
  say "the rules file is refused:" rules~problem
  exit 2
end
parse source . . me
here = me~left(me~lastPos("/") - 1)
if \.BrowserFiles~makeDir(spool) then do
  say "cannot make" spool
  exit 2
end
log = .BrowserLog~new(spool || "/host.log", 1)
host = .BrowserHost~new(data, spool, rulesFile, here, log)
log~logLine("host starts; sites:" rules~policy~sitesText "effects:" rules~policy~effects "crypto:" .BrowserFiles~cryptoProvider)
began = .DateTime~new~ticks
tidied = 0
do forever
  if host~turn = 0 then call SysSleep 0.1
  now = .DateTime~new~ticks
  if now - tidied > 60 then do
    host~tidy
    tidied = now
  end
  if seconds \== "" then if now - began > seconds then leave
  if .File~new(spool || "/stop")~exists then leave
end
host~stopAll
log~logLine("host ends")
exit 0
::requires "BrowserHost.cls"
::requires "BrowserLog.cls"
::requires "SessionRules.cls"
