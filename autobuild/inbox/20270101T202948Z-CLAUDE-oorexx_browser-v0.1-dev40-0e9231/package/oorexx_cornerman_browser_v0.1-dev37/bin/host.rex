/* host.rex - the browser host for Cornerman.
   Architecture: Tom Dyer. Code: Claude (Opus 5.6), 23 Dec 2026.
   rexx host.rex PLUGINS_DATA SPOOL RULESFILE [SECONDS] [umi] [users=N] [workers=N] [memory=KB]
   PLUGINS_DATA is <Cornerman state>/plugins_data. SECONDS: stop after so
   long (tests). A file named stop in SPOOL ends it.
   umi       in an MI: page and JavaScript of each account run in a µMI, which has
             no network; this program is the network's side. The µMI's parent
             class, UmiHost.cls, is the grid's and is looked for on REXX_PATH.
             users= and memory= are not used then
   users=N   on a server without µMIs, always: each account's worker is a user of its own,
             N, N+1 and so on. Take numbers that nobody has, such as 620000.
             Needs root. See WorkerSide.cls
   workers=N at most so many at a time, 8 when it is not said
   memory=KB the most that one worker may use, 1500000 when it is not said   */
parse arg data spool rulesFile rest
seconds = ""
set = .directory~new
do o over rest~space~makeArray(" ")
  parse var o key "=" number
  if o == "" then iterate
  if key~datatype("W") & number == "" then seconds = key
  else if o == "umi" then set["umi"] = 1
  else if wordpos(key, "users workers memory") > 0 & number~datatype("W") then set[key] = number
  else do
    say "unknown option" o
    exit 2
  end
end
if rulesFile == "" then do
  say "rexx host.rex PLUGINS_DATA SPOOL RULESFILE [SECONDS] [umi] [users=N] [workers=N] [memory=KB]"
  exit 2
end
rules = .SessionRules~fromFile(rulesFile)
if rules~problem \== "" then do
  say "the rules file is refused:" rules~problem
  exit 2
end
settings = .ProxySettings~forRules(rules)
if settings~identityHash \== .nil~identityHash then if settings~problem \== "" then do
  say "the proxy cannot be used:" settings~problem
  exit 2
end
parse source . . me
here = me~left(me~lastPos("/") - 1)
if \.BrowserFiles~makeDir(spool) then do
  say "cannot make" spool
  exit 2
end
log = .BrowserLog~new(spool || "/host.log", 1)
first = ""
if set~hasIndex("users") then first = set["users"]
host = .BrowserHost~new(data, spool, rulesFile, here, log, first)
if set~hasIndex("workers") then host~maxWorkers = set["workers"]
if set~hasIndex("memory") then host~memoryKb = set["memory"]
if set~hasIndex("umi") then do
  signal on syntax name noUmi
  host~umiSource = .UmiMaker~find(log)
  signal off syntax
  log~logLine("page and JavaScript run in µMIs; this process is the network's side")
end
else if \.WorkerSide~canSeeMemory then log~logLine("no /proc here: the memory of a worker cannot be seen, only the machine's own size limits it")
if first == "" & \set~hasIndex("umi") then if SysGetuid() == 0 then log~logLine("WARNING the workers run as root: give users=N")
log~logLine("host starts; sites:" rules~policy~sitesText "effects:" rules~policy~effects "crypto:" .BrowserFiles~cryptoProvider)
if settings~identityHash \== .nil~identityHash then log~logLine("all traffic goes" settings~describe)
host~forgetWaiting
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
call SysFileDelete spool || "/stop"
log~logLine("host ends")
exit 0
noUmi:
say "there is no µMI to be had here:" condition("O")["MESSAGE"]
exit 3
::requires "TransportChoice.cls"
::requires "BrowserHost.cls"
::requires "BrowserLog.cls"
::requires "SessionRules.cls"
