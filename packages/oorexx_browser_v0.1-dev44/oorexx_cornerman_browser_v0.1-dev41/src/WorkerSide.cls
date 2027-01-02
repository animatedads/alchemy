/* WorkerSide.cls - what separates a browser worker from the rest of the machine.
   Architecture: Tom Dyer. Code: Claude (Opus 5.6), 24 Dec 2026, lane
   cornerman-browser. No shell and no /proc is needed: an MI has neither.

   Started by root with a first user number, the host gives every account a
   user number of its own, for good (the file "uids" in the spool). A worker
   becomes that user before it meets the web. It cannot read root's keys, nor
   another account's folder. Whatever the host does in a worker's folder it does
   as that user, so a link that a bad page has planted there leads nowhere that
   the worker could not go itself.
   Without a first user number all is done by the user who started it: for a
   computer of one's own, not for a server.                                   */
::class WorkerSide public
::constant module_version "0.1-dev41"
::constant module_lastChanged "2027-01-02"
::constant KEEP "PATH HOME TZ LANG REXX REXX_PATH LD_LIBRARY_PATH REXXMAS_FOREIGN_DIR REXXMAS_HEAP_ROOM_MB WEB_TRANSPORT_CA_FILE WEB_TRANSPORT_BRIDGES XTP_ROUTE_FILE"

::method init
  expose spool first numbers inside
  use strict arg spool, first = ""
  numbers = .directory~new
  inside = 0
  if first == "" then return
  if \first~datatype("W") then do; raised = .array~of("the first user number is not a number:" first); raise syntax 93.900 additional (raised); end
  if first < 1000 | first > 2000000000 then do; raised = .array~of("the first user number must be 1000 or more"); raise syntax 93.900 additional (raised); end
  if SysGetuid() \== 0 then do; raised = .array~of("only root can give the workers users of their own"); raise syntax 93.900 additional (raised); end
  text = .BrowserFiles~read(spool || "/uids")
  if text~identityHash \== .nil~identityHash then do line over text~makeArray("0a"x)
    parse var line name n .
    if n~datatype("W") then numbers[name] = n
  end
/* for the approval command: as the host of this spool was started */
::method forSpool class
  use strict arg spool
  text = .BrowserFiles~read(spool || "/uids")
  if text~identityHash == .nil~identityHash then return self~new(spool)
  first = ""
  do line over text~makeArray("0a"x)
    n = line~word(2)
    if n~datatype("W") then if first == "" then first = n
    else first = min(first, n)
  end
  return self~new(spool, first)
::method separate
  expose first
  return first \== ""
/* the user number of a worker's name; "" when workers are not separated */
::method numberOf
  expose spool first numbers
  use strict arg name
  if first == "" then return ""
  if \numbers~hasIndex(name) then do
    top = first - 1
    do n over numbers~allItems
      top = max(top, n)
    end
    numbers[name] = top + 1
    text = ""
    do i over numbers~allIndexes~sort
      text = text || i numbers[i] || "0a"x
    end
    /* never the same number for two accounts: no number that is not written down */
    if \.BrowserFiles~write(spool || "/uids", text) then do; raised = .array~of("cannot write the user numbers"); raise syntax 93.900 additional (raised); end
  end
  return numbers[name]
/* from here on the host acts as that worker's user, until leave */
::method enter
  expose inside
  use strict arg number
  if number == "" then return
  if inside then do; raised = .array~of("already inside a worker's folder"); raise syntax 93.900 additional (raised); end
  inside = 1
  if SysSetegid(number) \== 0 then signal cannot
  if SysSeteuid(number) \== 0 then signal cannot
  if SysGeteuid() \== number % 1 then signal cannot
  return
  cannot:
  x = SysSeteuid(0)
  x = SysSetegid(0)
  inside = 0
  raised = .array~of("cannot act as user" number)
  raise syntax 93.900 additional (raised)
::method leave
  expose inside
  if \inside then return
  if SysSeteuid(0) \== 0 | SysSetegid(0) \== 0 then do; raised = .array~of("cannot become root again"); raise syntax 93.900 additional (raised); end
  inside = 0

/* in the worker, first of all */
::method becomeUser class
  use strict arg number, pidFile
  self~dropEnvironment
  if \.BrowserFiles~write(pidFile, SysGetpid()) then return "cannot write" pidFile
  x = SysUmask(63)                                    /* 077: for the owner only */
  if number == "" | number == "-" then return ""
  if \number~datatype("W") | number < 1000 then return "a bad user number"
  if SysSetgid(number) \== 0 then return "cannot set the group"
  if SysSetuid(number) \== 0 then return "cannot set the user"
  if SysGetuid() \== number % 1 | SysGeteuid() \== number % 1 | SysGetgid() \== number % 1 then return "the user did not change"
  if SysSetuid(0) == 0 then return "root can be had back"
  /* an MI has no /proc to ask; its init gives a program no other groups */
  status = .BrowserFiles~readProc("/proc/self/status")
  if status~identityHash \== .nil~identityHash then do line over status~makeArray("0a"x)
    if line~word(1) == "Groups:" then do g over line~subword(2)~space~makeArray(" ")
      if g \== "" & g \== number then return "the process is still in the group" g || ": start the host without other groups"
    end
  end
  return ""
/* no key or token of the host's environment stays for a page's process. Without
   /proc the names cannot be listed: an MI gives a service only the settings that
   its definition names, and none of them may be a key */
::method dropEnvironment class
  text = .BrowserFiles~readProc("/proc/self/environ")
  if text~identityHash == .nil~identityHash then return
  do entry over text~makeArray("00"x)
    parse var entry name "="
    if name \== "" & wordpos(name, self~KEEP) = 0 then x = value(name, .nil, "ENVIRONMENT")
  end
/* the real user and the memory in use, in kilobytes, of a process. "" and "" when
   it is gone, and always in an MI, which has no /proc */
::method look class
  use strict arg pid
  user = ""
  size = ""
  text = .BrowserFiles~readProc("/proc/" || pid || "/status")
  if text~identityHash \== .nil~identityHash then do line over text~makeArray("0a"x)
    if line~word(1) == "Uid:" then user = line~word(2)
    if line~word(1) == "VmRSS:" then size = line~word(2)
  end
  return .array~of(user, size)
::method canSeeMemory class
  return self~look(SysGetpid())[2] \== ""

/* waits for one worker, on an activity of its own; no shell between */
::class WorkerProcess public
::constant module_version "0.1-dev41"
::constant module_lastChanged "2027-01-02"
::attribute ended get unguarded
::attribute code get unguarded
::method init
  expose command file ended code
  use strict arg command, file
  ended = 0
  code = ""
::method go unguarded
  expose command file ended code
  signal on any name failed
  said = .array~new
  address path command with output using (said) error using (said)
  code = rc
  failed:
  ended = 1
  if var("said") then if said~items > 0 then do
    s = .stream~new(file)
    s~open("write append")
    do line over said~section(1, 200)
      s~lineOut(line~string~left(min(500, line~length)))
    end
    s~close
  end
::requires "rxunixsys" LIBRARY
::requires "BrowserFiles.cls"
