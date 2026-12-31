/* OcChild.cls -- pipes, other programs and other machines: NSPipe, NSTask, NSHost, pipe, popen, system.
 *  The interpreter starts nothing by itself. A program finds only the programs that the host gave before the run,
 *  e~programs = an object with has(path) and run(job), as .OcHostPrograms in OcHost.cls has them, and only the
 *  machines of e~hosts. What the programs answered is in the recording, and a run can be fed that instead of them.
 *  Another program begins when its input is known, and its output is there when it ends, so a run is the same every time.
 *  Architecture: Tom Dyer (the host decides before the run, as with the clock).  Code: Claude (Opus 5.6), 2026-12-30. */
::requires "OcTables.cls"
::requires "OcRecord.cls"
::options digits 60

::class OcPipe public                                      /* 65,536 bytes between who writes and who reads */
::constant module_version "0.32"
::constant module_lastChanged "2026-12-30"
::attribute text unguarded
::attribute writers unguarded
::attribute readers unguarded
::attribute child unguarded                                /* the program that waits for the end of it as its input */
::attribute full unguarded                                 /* the program that cannot end before somebody reads */
::attribute heard unguarded                                /* the handles that want to be told */
::attribute queue unguarded
::method init unguarded
  self~text = ""; self~writers = 1; self~readers = 1; self~child = .nil; self~full = .array~new; self~heard = .array~new; self~queue = .OcQueue~new("a pipe", .false)
::class OcEnd public                                       /* one end of it, for an NSFileHandle or a number */
::attribute pipe unguarded
::attribute way unguarded
::attribute open unguarded
::method init unguarded
  self~open = .true; use strict arg pipe, way; self~pipe = pipe; self~way = way

::class OcChild public subclass OcTables
::constant module_version "0.32"
::constant module_lastChanged "2026-12-30"
::constant childNames "pipe=1 popen=2 pclose=1 system=1 WIFEXITED=1 WEXITSTATUS=1 WIFSIGNALED=1 WTERMSIG=1"
::constant NC_NSPipe "pipe"
::constant NI_NSPipe "init fileHandleForReading fileHandleForWriting"
::constant NC_NSHost "currentHost hostWithName: hostWithAddress:"
::constant NI_NSHost "name names address addresses localizedName isEqualToHost: isEqual: hash description"
::constant NC_NSTask "launchedTaskWithLaunchPath:arguments: launchedTaskWithExecutableURL:arguments:error:terminationHandler: currentTask"
::constant NI_NSTask "init setLaunchPath: launchPath setExecutableURL: executableURL setArguments: arguments setEnvironment: environment setCurrentDirectoryPath: currentDirectoryPath setCurrentDirectoryURL: currentDirectoryURL setStandardInput: standardInput setStandardOutput: standardOutput setStandardError: standardError setTerminationHandler: terminationHandler setQualityOfService: qualityOfService launch launchAndReturnError: waitUntilExit isRunning terminationStatus terminationReason processIdentifier terminate interrupt suspend resume"
::constant NI_NSFileHandle "initWithFileDescriptor: initWithFileDescriptor:closeOnDealloc: fileDescriptor readInBackgroundAndNotify readInBackgroundAndNotifyForModes: readToEndOfFileInBackgroundAndNotify readToEndOfFileInBackgroundAndNotifyForModes: waitForDataInBackgroundAndNotify waitForDataInBackgroundAndNotifyForModes: setReadabilityHandler: readabilityHandler setWriteabilityHandler: writeabilityHandler closeAndReturnError:"
::method nativeList unguarded
  use strict arg cls, ofClass
  l = self~nativeList:super(cls, ofClass); k = "NI_"; if ofClass then k = "NC_"
  if self~hasMethod(k || cls) then l~appendAll(self~sendWith(k || cls, .array~new)~makeArray(" ")); return l
::method clibCount unguarded
  expose mine
  use strict arg w
  if \var("mine") then do; mine = .stringTable~new; do x over self~childNames~makeArray(" "); parse var x n "=" c; mine[n] = c; end; end
  if mine~hasIndex(w) then return mine[w]; return self~clibCount:super(w)
::method moreConstant unguarded
  use strict arg w
  if wordpos(w, "NSTaskDidTerminateNotification NSFileHandleReadCompletionNotification NSFileHandleReadToEndOfFileCompletionNotification NSFileHandleDataAvailableNotification NSFileHandleNotificationDataItem") > 0 then do; o = self~newString(w); self~forGood(o); return .OcV~new("@NSString", o); end
  k = wordpos(w, "NSTaskTerminationReasonExit NSTaskTerminationReasonUncaughtSignal"); if k > 0 then return .OcV~new("long", k); return self~moreConstant:super(w)

/* ---- what the host gives ---- */
::attribute programs unguarded                             /* .nil, or an object with has(path) and run(job) */
::attribute programAnswers unguarded                       /* .nil, or what a recording says the programs of its run did */
::attribute hosts unguarded                                /* "", or a line for each machine: name address address ..; the first is this one */
::method childBegin unguarded                              /* before anything runs */
  expose told next
  told = .array~new; next = 0
  if self~programs \== .nil & self~programAnswers \== .nil then raise syntax 88.900 array("a run has programs of the host or the answers of an earlier run, not both")
  if \self~hosts~isA(.string) then raise syntax 88.900 array("hosts is a text, a line for each machine: its name and its addresses")
::method childTold unguarded
  expose told
  if \var("told") then return .array~new; return told
::method replayed private unguarded                        /* the next answer of the recording, if it is for this question */
  expose next
  use strict arg asked
  l = self~programAnswers; if next < l~items then do; f = .OcRecording~split(l[next + 1]); if f[1] == asked then do; next = next + 1; return f; end; end
  self~note("PROGRAM_ANSWERS", "the program asks for something else of other programs than in the run that was recorded: from here on nothing answers"); next = l~items; return .nil
::method programThere private unguarded
  expose told
  use strict arg path
  asked = "HAS" path
  if self~programAnswers \== .nil then do; f = self~replayed(asked); if f == .nil then return .false; told~append(.OcRecording~fields(f)); return f[2] = 1; end
  if self~programs == .nil then do; self~note("PROGRAMS", "no other program can be started here unless the host gives it (e~programs, or programs= of bin/objc.rex)"); return .false; end
  y = self~programs~has(path) = 1; told~append(.OcRecording~fields(.array~of(asked, y + 0))); return y
/* what a program does: [status, signal, seconds, output, error] */
::method programRun private unguarded
  expose told
  use strict arg path, args, env, dir, input
  asked = "RUN" path; do x over args; asked = asked || "0a"x || x; end
  if self~programAnswers \== .nil then do
    f = self~replayed(asked); if f \== .nil then if f[2] \== input then do; self~note("PROGRAM_ANSWERS", path "is given another input than in the run that was recorded: from here on nothing answers"); f = .nil; end
    if f == .nil then return .array~of(127, 0, 0, "", path || ": nothing answers" || "0a"x)
  end
  else do
    job = .directory~new; job["path"] = path; job["arguments"] = args; job["environment"] = env; job["directory"] = dir; job["input"] = input; job["files"] = self~files~copy
    a = self~programs~run(job); if a == .nil then do; a = .directory~new; a["status"] = 127; end
    f = .array~of(asked, input); do k over .array~of("status", "signal", "seconds"); v = a[k]; if v == .nil then v = 0; if k == "seconds" & a[k] == .nil then v = 0.01; if \v~datatype("N") then raise syntax 88.900 array("a program of the host answers with a" k "that is no number:" v); f~append(v); end
    do k over .array~of("output", "error"); v = a[k]; if v == .nil then v = ""; f~append(v~string); end
    if a["files"] \== .nil then do n over a["files"]~allIndexes~sort; v = a["files"][n]; if v == .nil then f~append("-" || n); else do; f~append("=" || n); f~append(v~string); end; end
  end
  told~append(.OcRecording~fields(f))
  i = 8; do while i <= f~items; n = f[i]~substr(2); if f[i]~left(1) == "=" then do; i = i + 1; self~files[n] = f[i]; end; else self~files~remove(n); i = i + 1; end
  return .array~of(f[3], f[4], f[5], f[6], f[7])
::method envHere private unguarded                         /* what a program of its own finds around it */
  t = .stringTable~new; t["HOME"] = "/home/user"; t["PATH"] = "/usr/bin:/bin:/usr/sbin:/sbin"; t["USER"] = "user"
  d = self~xi_nsprocessinfo_environment(.nil, .array~new)~v~data; do i = 1 to d~keys~items; t[self~text(d~keys[i])] = self~text(d~values[i]); end; return t

/* ---- pipes ---- */
::method pipeNo private unguarded                          /* a number for an end: the program may read and write by it */
  use strict arg e
  do n over self~numbers~allIndexes; if self~numbers[n]["e"] == e then return n; end
  n = 3; do while self~numbers~hasIndex(n); n = n + 1; end; f = .directory~new; f["e"] = e; f["how"] = e~way == "w"; f["path"] = ""; f["at"] = 0; f["end"] = .false; self~numbers[n] = f; return n
::method endShut private unguarded
  use strict arg e
  if \e~open then return; do n over self~numbers~allIndexes; if self~numbers[n]["e"] == e then self~numbers~remove(n); end
  e~open = .false; p = e~pipe; self~join(p~queue~clock, self~taskNow~clock); self~tickOn
  if e~way == "w" then do; p~writers = p~writers - 1; if p~writers = 0 then self~pipeOver(p); end; else do; p~readers = p~readers - 1; if p~readers = 0 then self~pipeRoom(p); end
::method pipeOver private unguarded                        /* nobody writes any more */
  use strict arg p
  self~pipeNews(p); if p~child \== .nil then do; c = p~child; p~child = .nil; s = p~text; p~text = ""; self~childStart(c, s); end
::method pipeRoom private unguarded                        /* somebody has read: a program that waits for room may end */
  use strict arg p
  if p~readers > 0 & p~text~length > 65536 then return; do while p~full~items > 0; c = p~full[1]; p~full~delete(1); self~childOver(c); end
::method pipeNews private unguarded                        /* there is something to read, or there never will be */
  use strict arg p
  if p~text == "" & p~writers > 0 then return
  do o over p~heard~copy
    d = o~data; if d["waits"] == "all" & p~writers > 0 then iterate
    p~heard~delete(p~heard~index(o)); self~pipeSay(o); self~unheard(o)
  end
::method hears private unguarded                           /* while it waits for a pipe a handle is kept, and is no leak at the end */
  expose hearing
  use strict arg p, o
  if \var("hearing") then hearing = .array~new; self~keep(o); hearing~append(o); p~heard~append(o); self~pipeNews(p)
::method unheard private unguarded
  expose hearing
  use strict arg o
  hearing~delete(hearing~index(o)); self~drop(o)
::method roots unguarded
  expose hearing
  r = self~roots:super; if var("hearing") then r~appendAll(hearing); do c over self~children; if c["task"] \== .nil then r~append(c["task"]); end; do w over self~performers; do k over .array~of("target", "arg"); if w[k]~isA(.OcObject) then r~append(w[k]); end; end; return r
::method timerLeft unguarded                                /* what another program still had to say when main returned is no news */
  use strict arg t
  if t~block~isA(.OcObject) then if t~block~data~isA(.directory) then if wordpos(t~block~data["work"], "pipesays pipeasks childends childsays") > 0 then return .true; return self~timerLeft:super(t)
::method pipeSay private unguarded                         /* what a handle was asked to tell, on the queue it is told on */
  use strict arg o
  w = self~work("pipesays", o); q = self~mainQueue; if o~data["waits"] == "handler" then q = self~aside; self~submit(q, w)
::method aside private unguarded
  return self~f_dispatch_get_global_queue(.array~of(.OcV~new("long", 0), .OcV~new("ulong", 0)))~v~data
::method pipeWrite private unguarded                       /* .false: nobody reads it any more */
  use strict arg p, s
  do forever
    if p~readers = 0 then return .false; if s == "" then return .true
    n = 65536 - p~text~length; if p~child \== .nil then n = s~length
    if n > 0 then do; p~text = p~text || s~left(min(n, s~length)); s = s~substr(min(n, s~length) + 1); self~join(p~queue~clock, self~taskNow~clock); self~tickOn; self~pipeNews(p); if s == "" then return .true; end
    if \self~runOne then self~stuck("a pipe is full (it holds 65,536 bytes), and who writes waits for somebody to read. That is a wait")
  end
::method pipeRead private unguarded                        /* up to n bytes; all: to the end */
  use strict arg p, n, all = .false
  if n = 0 then return ""; r = ""
  do forever
    if p~text \== "" then do; k = min(n - r~length, p~text~length); r = r || p~text~left(k); p~text = p~text~substr(k + 1); self~join(self~taskNow~clock, p~queue~clock); self~pipeRoom(p); if \all | r~length = n then leave; end
    if p~writers = 0 then do; self~join(self~taskNow~clock, p~queue~clock); leave; end
    if \self~runOne then self~pipeStuck(p, all)
  end
  return r
::method pipeStuck private unguarded
  use strict arg p, all
  if p~full~items = 0 then do c over self~children; if c["state"] == "input" then self~stuck(c["path"] "waits for the end of its input and this program for its answer, while the writing end of that pipe is still open. That is a wait") ; end
  if all then self~stuck("reading to the end of a pipe waits until its writing end is closed. That is a wait"); self~stuck("reading from an empty pipe waits for somebody to write. That is a wait")
::method handleFor private unguarded
  use strict arg e
  o = self~create("NSFileHandle"); o~data = .directory~new; o~data["e"] = e; return o
::method endOf private unguarded                           /* the end that a handle stands for, open; or it throws */
  use strict arg o, way, sel
  e = o~data["e"]; if \e~open then self~throwNew("NSFileHandleOperationException", "*** -[NSConcreteFileHandle" sel || "]: Bad file descriptor"); if way \== "" & e~way \== way then self~throwNew("NSFileHandleOperationException", "*** -[NSConcreteFileHandle" sel || "]: Bad file descriptor"); return e
::method piped private unguarded
  use strict arg o
  return o~data~hasIndex("e")
::method xc_nspipe_pipe unguarded
  use strict arg c, args
  o = self~boxFor("NSPipe"); return self~xi_nspipe_init(o, args)
::method xi_nspipe_init unguarded
  use strict arg o, args
  o~data = .directory~new; p = .OcPipe~new; do w over .array~of("r", "w"); h = self~handleFor(.OcEnd~new(p, w)); h~data["owned"] = .true; o~data[w] = h; self~markTouched(o); end; return .OcV~new("@NSPipe", o)
::method xi_nspipe_fileHandleForReading unguarded
  use strict arg o, args
  return .OcV~new("@NSFileHandle", o~data["r"])
::method xi_nspipe_fileHandleForWriting unguarded
  use strict arg o, args
  return .OcV~new("@NSFileHandle", o~data["w"])
::method finishing unguarded                               /* a handle that goes closes its end */
  use strict arg o
  self~finishing:super(o); if o~cls~name == "NSFileHandle" then if o~data~isA(.directory) then if o~data~hasIndex("owned") then if o~data["owned"] then self~endShut(o~data["e"])
::method xi_nsfilehandle_initWithFileDescriptor_ unguarded
  use strict arg o, args
  return self~xi_nsfilehandle_initWithFileDescriptor_closeOnDealloc_(o, .array~of(args[1], self~bool(.false)))
::method xi_nsfilehandle_initWithFileDescriptor_closeOnDealloc_ unguarded
  use strict arg o, args
  n = self~convert(args[1], "int"); o~data = .directory~new
  if n >= 0 & n < 3 then do; o~data["which"] = word("in out err", n + 1); return .OcV~new("@NSFileHandle", o); end
  if \self~numbers~hasIndex(n) then do; self~note("FILE_NUMBER", "an NSFileHandle is made with" n || ", which is no open file"); e = .OcEnd~new(.OcPipe~new, "r"); e~open = .false; o~data["e"] = e; return .OcV~new("@NSFileHandle", o); end
  f = self~numbers[n]; if f~hasIndex("e") then do; o~data["e"] = f["e"]; o~data["owned"] = self~truth(args[2]); end; else do; o~data["path"] = f["path"]; o~data["at"] = f["at"]; o~data["how"] = word("r w rw", f["how"] + 1); o~data["number"] = n; end
  return .OcV~new("@NSFileHandle", o)
::method xi_nsfilehandle_fileDescriptor unguarded
  use strict arg o, args
  d = o~data; if d~hasIndex("which") then return self~intOf(wordpos(d["which"], "in out err") - 1); if self~piped(o) then return self~intOf(self~pipeNo(self~endOf(o, "", "fileDescriptor")))
  if d~hasIndex("number") then return self~intOf(d["number"]); self~refuse("NOT_HERE", "fileDescriptor of a file that was opened by its path")
::method xi_nsfilehandle_readDataToEndOfFile unguarded
  use strict arg o, args
  if \self~piped(o) then return self~xi_nsfilehandle_readDataToEndOfFile:super(o, args); return self~dataOf(self~pipeRead(self~endOf(o, "r", "readDataToEndOfFile")~pipe, 10 ** 18, .true))
::method xi_nsfilehandle_availableData unguarded
  use strict arg o, args
  if \self~piped(o) then return self~xi_nsfilehandle_availableData:super(o, args); return self~dataOf(self~pipeRead(self~endOf(o, "r", "availableData")~pipe, 65536))
::method xi_nsfilehandle_readDataOfLength_ unguarded
  use strict arg o, args
  if \self~piped(o) then return self~xi_nsfilehandle_readDataOfLength_:super(o, args); return self~dataOf(self~pipeRead(self~endOf(o, "r", "readDataOfLength:")~pipe, self~convert(args[1], "ulong"), .true))
::method xi_nsfilehandle_writeData_ unguarded
  use strict arg o, args
  if \self~piped(o) then return self~xi_nsfilehandle_writeData_:super(o, args); e = self~endOf(o, "w", "writeData:"); if args[1]~v == .nil then self~throwNew("NSInvalidArgumentException", "*** -[NSConcreteFileHandle writeData:]: data argument is nil")
  if \self~pipeWrite(e~pipe, args[1]~v~data~string) then do; self~note("BROKEN_PIPE", "a pipe is written to whose reading end is closed: a program that does not ignore SIGPIPE ends there"); self~throwNew("NSFileHandleOperationException", "*** -[NSConcreteFileHandle writeData:]: Broken pipe"); end; return self~void
::method xi_nsfilehandle_closeFile unguarded
  use strict arg o, args
  if \self~piped(o) then return self~xi_nsfilehandle_closeFile:super(o, args); self~endShut(o~data["e"]); return self~void
::method xi_nsfilehandle_closeAndReturnError_ unguarded
  use strict arg o, args
  self~xi_nsfilehandle_closeFile(o, .array~new); return self~bool(.true)
::method byPath unguarded
  use strict arg o
  if self~piped(o) then self~throwNew("NSFileHandleOperationException", "*** -[NSConcreteFileHandle seekToFileOffset:]: Illegal seek"); return self~byPath:super(o)
/* told in the background */
::method tellLater private unguarded
  use strict arg o, how
  if o~data~hasIndex("which") then if o~data["which"] \== "in" then self~throwNew("NSFileHandleOperationException", "*** -[NSConcreteFileHandle readInBackgroundAndNotify]: Bad file descriptor")
  if o~data["waits"] \== .nil & how \== "handler" then self~refuse("NOT_HERE", "a second reading in the background while the first is not over"); o~data["waits"] = how
  if \self~piped(o) then do; self~pipeSay(o); return self~void; end; p = self~endOf(o, "r", "readInBackgroundAndNotify")~pipe; self~hears(p, o); return self~void
::method xi_nsfilehandle_readInBackgroundAndNotify unguarded
  use strict arg o, args
  return self~tellLater(o, "some")
::method xi_nsfilehandle_readInBackgroundAndNotifyForModes_ unguarded
  use strict arg o, args
  return self~tellLater(o, "some")
::method xi_nsfilehandle_readToEndOfFileInBackgroundAndNotify unguarded
  use strict arg o, args
  return self~tellLater(o, "all")
::method xi_nsfilehandle_readToEndOfFileInBackgroundAndNotifyForModes_ unguarded
  use strict arg o, args
  return self~tellLater(o, "all")
::method xi_nsfilehandle_waitForDataInBackgroundAndNotify unguarded
  use strict arg o, args
  return self~tellLater(o, "wait")
::method xi_nsfilehandle_waitForDataInBackgroundAndNotifyForModes_ unguarded
  use strict arg o, args
  return self~tellLater(o, "wait")
::method xi_nsfilehandle_readabilityHandler unguarded
  use strict arg o, args
  b = .nil; if o~data~hasIndex("onread") then b = o~data["onread"]; return .OcV~new("@", b)
::method xi_nsfilehandle_setReadabilityHandler_ unguarded
  use strict arg o, args
  if args[1]~v == .nil then do; self~put2(o, "onread", .nil); if o~data["waits"] == "handler" then do; o~data["waits"] = .nil; if self~piped(o) then do; p = o~data["e"]~pipe; i = p~heard~index(o); if i \== .nil then do; p~heard~delete(i); self~unheard(o); end; end; end; return self~void; end
  self~putCopy(o, "onread", args[1]~v); o~data["empty"] = 0; if o~data["waits"] == "handler" then return self~void; return self~tellLater(o, "handler")
::method xi_nsfilehandle_writeabilityHandler unguarded
  use strict arg o, args
  b = .nil; if o~data~hasIndex("onwrite") then b = o~data["onwrite"]; return .OcV~new("@", b)
::method xi_nsfilehandle_setWriteabilityHandler_ unguarded
  use strict arg o, args
  if args[1]~v == .nil then do; self~put2(o, "onwrite", .nil); return self~void; end; self~putCopy(o, "onwrite", args[1]~v); self~submit(self~aside, self~work("pipeasks", o)); return self~void
::method carryWork unguarded
  use strict arg w
  d = w~data; if wordpos(d["work"], "pipesays pipeasks childends childsays") = 0 then return self~carryWork:super(w); o = .nil; if d~hasIndex("a") then o = d["a"]
  select case d["work"]
    when "childends" then self~childOver(d["child"])
    when "childsays" then do; if o~data~hasIndex("handler") then do; b = o~data["handler"]; self~keep(b); self~put2(o, "handler", .nil); self~callBlock(b, .array~of(.OcV~new("@NSTask", o))); self~drop(b); end; else self~saidAbout(o, "NSTaskDidTerminateNotification", .OcV~new("@NSDictionary", .nil)); end
    when "pipeasks" then if o~data~hasIndex("onwrite") then do; if self~piped(o) then if \o~data["e"]~open then return self~void; self~callBlock(o~data["onwrite"], .array~of(.OcV~new("@NSFileHandle", o))); if o~data~hasIndex("onwrite") then self~submit(self~aside, self~work("pipeasks", o)); end
    when "pipesays" then self~pipeSaid(o)
  end
  return self~void
::method saidAbout private unguarded
  use strict arg o, name, info
  self~send(self~send(.OcV~new("#", self~classNamed("NSNotificationCenter")), "defaultCenter", .array~new), "postNotificationName:object:userInfo:", .array~of(.OcV~new("@NSString", self~strObj(name)), .OcV~new("@", o), info))
::method pipeSaid private unguarded
  use strict arg o
  d = o~data; how = d["waits"]; piped = self~piped(o); if how == .nil then return; if piped then if \d["e"]~open then do; d["waits"] = .nil; return; end
  if how == "handler" then do
    if \d~hasIndex("onread") then do; d["waits"] = .nil; return; end
    ends = \piped; if piped then ends = d["e"]~pipe~text == "" & d["e"]~pipe~writers = 0
    self~callBlock(d["onread"], .array~of(.OcV~new("@NSFileHandle", o))); if \d~hasIndex("onread") then return
    if ends then do; d["empty"] = d["empty"] + 1; if d["empty"] = 3 then do; self~note("READABILITY_LEFT", "at the end of the file the readabilityHandler is called again and again until it is set to nil: a Mac spends all its time with that"); d["waits"] = .nil; return; end; end
    if \piped then do; self~pipeSay(o); return; end; if \d["e"]~open then do; d["waits"] = .nil; return; end; self~hears(d["e"]~pipe, o); return
  end
  d["waits"] = .nil; if how == "wait" then do; self~saidAbout(o, "NSFileHandleDataAvailableNotification", .OcV~new("@NSDictionary", .nil)); return; end
  if how == "all" then do; x = self~xi_nsfilehandle_readDataToEndOfFile(o, .array~new); n = "NSFileHandleReadToEndOfFileCompletionNotification"; end; else do; x = self~xi_nsfilehandle_availableData(o, .array~new); n = "NSFileHandleReadCompletionNotification"; end
  t = self~create("NSDictionary"); t~data = .OcTable~new(self); self~fresh(t); self~tablePut(t, self~strObj("NSFileHandleNotificationDataItem"), x~v); self~saidAbout(o, n, .OcV~new("@NSDictionary", t))

/* ---- pipes by number ---- */
::method u_pipe private unguarded
  use strict arg a
  if self~isNull(a[1]) then return self~wrong(14); q = self~convert(a[1], "^int"); if q~at + 1 > q~cells~items then self~refuse("OUT_OF_BOUNDS", "pipe puts two numbers into" q~cells[q~at]~name || ", which has room for one")
  p = .OcPipe~new; do i = 0 to 1; self~store(q~cells[q~at + i], self~intOf(self~pipeNo(.OcEnd~new(p, "rw"~subchar(i + 1))))); end; return self~intOf
::method endByNo private unguarded
  use strict arg x
  n = self~convert(x, "int"); if self~numbers~hasIndex(n) then return self~numbers[n]["e"]; return .nil
::method u_read unguarded
  use strict arg a
  e = self~endByNo(a[1]); if e == .nil then return self~u_read:super(a); if e~way \== "r" then return self~wrong(9, .OcV~new("long", -1))
  s = self~pipeRead(e~pipe, self~convert(a[3], "ulong")); if s \== "" then self~putBytes(self~byteSpot(a[2], "read"), s); return .OcV~new("long", s~length)
::method u_write unguarded
  use strict arg a
  e = self~endByNo(a[1]); if e == .nil then return self~u_write:super(a); if e~way \== "w" then return self~wrong(9, .OcV~new("long", -1))
  s = self~someBytes(a[2], self~convert(a[3], "ulong"), "write"); if \self~pipeWrite(e~pipe, s) then do; self~note("BROKEN_PIPE", "a pipe is written to whose reading end is closed: a program that does not ignore SIGPIPE ends there"); return self~wrong(32, .OcV~new("long", -1)); end; return .OcV~new("long", s~length)
::method u_close unguarded
  use strict arg a
  e = self~endByNo(a[1]); if e == .nil then return self~u_close:super(a); self~endShut(e); return self~intOf
::method u_lseek unguarded
  use strict arg a
  if self~endByNo(a[1]) \== .nil then return self~wrong(29, .OcV~new("long", -1)); return self~u_lseek:super(a)

/* ---- another program ---- */
::method children private unguarded
  expose kids
  if \var("kids") then kids = .array~new; return kids
::method childNew private unguarded
  use strict arg path, args, env, dir
  c = .directory~new; c["path"] = path; c["args"] = args; c["env"] = env; c["dir"] = dir; c["state"] = "input"; c["task"] = .nil; c["out"] = "="; c["err"] = "="; c["killed"] = 0; c["held"] = 0; c["polls"] = 0; self~children~append(c); c["pid"] = 500 + self~children~items; return c
::method childStart private unguarded                      /* its input is known: it runs, and will end */
  use strict arg c, input
  if c["state"] \== "input" then return; c["state"] = "runs"; c["answer"] = self~programRun(c["path"], c["args"], c["env"], c["dir"], input); self~childEnds(c, self~moment(c["answer"][3]))
::method childEnds private unguarded
  use strict arg c, at
  w = self~work("childends", c["task"]); w~data["child"] = c; self~submit(.OcQueue~new("a program", .true), w, .nil, at)
::method childPut private unguarded                        /* where its words go: a pipe's end, a handle, or where this program's go */
  use strict arg to, s, err
  if to == .nil | s == "" then return
  if to~isA(.OcEnd) then do; p = to~pipe; if p~readers > 0 then do; p~text = p~text || s; self~pipeNews(p); end; return; end
  if to~isA(.OcObject) then do; self~xi_nsfilehandle_writeData_(to, .array~of(self~dataOf(s))); return; end
  if err then self~errorText(s); else self~write(s)
::method childOver private unguarded
  use strict arg c
  if c["state"] == "done" | c["state"] == "input" & c["killed"] = 0 then return; if c["held"] > 0 & c["killed"] \= 9 then do; c["late"] = .true; return; end
  if c["state"] \== "full" & c["killed"] = 0 then do
    a = c["answer"]; self~childPut(c["out"], a[4], .false); self~childPut(c["err"], a[5], .true); c["state"] = "full"
  end
  if c["killed"] = 0 then do to over .array~of(c["out"], c["err"]); if to~isA(.OcEnd) then do; p = to~pipe; if p~text~length > 65536 & p~readers > 0 then do; if p~full~index(c) == .nil then p~full~append(c); return; end; end; end
  c["state"] = "done"; t = c["task"]; c["task"] = .nil; self~tickOn; do to over .array~of(c["out"], c["err"], c["in"]); if to~isA(.OcEnd) then self~endShut(to); end
  if t \== .nil then do; w = self~work("childsays", t); q = self~mainQueue; if t~data~hasIndex("handler") then q = self~aside; if t~data~hasIndex("handler") | self~anybodyListens then self~submit(q, w); else self~takenOver(w); self~drop(t); end
::method childWait private unguarded
  use strict arg c, loop
  do while c["state"] \== "done"
    if loop then ran = self~runLoop(10 ** 30, .true); else ran = self~runOne
    if \ran & c["state"] \== "done" then do
      if c["state"] == "input" then self~stuck(c["path"] "waits for the end of its input and this program for its end, while the writing end of that pipe is still open. That is a wait")
      if c["state"] == "full" then self~stuck(c["path"] "has written more into a pipe than the 65,536 bytes it holds and waits for somebody to read, and this program waits for its end before it reads. That is a wait")
      self~stuck(c["path"] "is suspended, and its end is waited for. That is a wait")
    end
  end
::method childStatus private unguarded                     /* status and reason, as NSTask has them */
  use strict arg c
  if c["killed"] > 0 then return .array~of(c["killed"], 2); a = c["answer"]; if a[2] > 0 then return .array~of(a[2], 2); return .array~of(a[1] // 256, 1)

/* ---- NSTask ---- */
::method xi_nstask_init unguarded
  use strict arg o, args
  o~data = .directory~new; o~data["child"] = .nil; return .OcV~new("@NSTask", o)
::method taskGet private unguarded
  use strict arg o, k, t
  x = .nil; if o~data~hasIndex(k) then x = o~data[k]; return .OcV~new(t, x)
::method taskSet private unguarded
  use strict arg o, k, x, sel, copy = .true
  if o~data["child"] \== .nil then self~throwNew("NSInvalidArgumentException", "*** -[NSConcreteTask" sel || "]: task already launched"); if x~v == .nil | \copy then self~put2(o, k, x~v); else self~putCopy(o, k, x~v); return self~void
::method xi_nstask_setLaunchPath_ unguarded
  use strict arg o, args
  if args[1]~v == .nil then self~throwNew("NSInvalidArgumentException", "*** -[NSConcreteTask setLaunchPath:]: launch path is nil"); return self~taskSet(o, "path", args[1], "setLaunchPath:")
::method xi_nstask_launchPath unguarded
  use strict arg o, args
  return self~taskGet(o, "path", "@NSString")
::method xi_nstask_setExecutableURL_ unguarded
  use strict arg o, args
  p = args[1]; if p~v \== .nil then p = self~send(p, "path", .array~new); return self~taskSet(o, "path", p, "setExecutableURL:")
::method asURL private unguarded
  use strict arg x
  if x~v == .nil then return .OcV~new("@NSURL", .nil); return self~send(.OcV~new("#", self~classNamed("NSURL")), "fileURLWithPath:", .array~of(x))
::method xi_nstask_executableURL unguarded
  use strict arg o, args
  return self~asURL(self~taskGet(o, "path", "@NSString"))
::method xi_nstask_setArguments_ unguarded
  use strict arg o, args
  return self~taskSet(o, "args", args[1], "setArguments:")
::method xi_nstask_arguments unguarded
  use strict arg o, args
  return self~taskGet(o, "args", "@NSArray")
::method xi_nstask_setEnvironment_ unguarded
  use strict arg o, args
  return self~taskSet(o, "env", args[1], "setEnvironment:")
::method xi_nstask_environment unguarded
  use strict arg o, args
  return self~taskGet(o, "env", "@NSDictionary")
::method xi_nstask_setCurrentDirectoryPath_ unguarded
  use strict arg o, args
  return self~taskSet(o, "dir", args[1], "setCurrentDirectoryPath:")
::method xi_nstask_currentDirectoryPath unguarded
  use strict arg o, args
  if \o~data~hasIndex("dir") then return self~ns("/home/user"); return self~taskGet(o, "dir", "@NSString")
::method xi_nstask_setCurrentDirectoryURL_ unguarded
  use strict arg o, args
  p = args[1]; if p~v \== .nil then p = self~send(p, "path", .array~new); return self~taskSet(o, "dir", p, "setCurrentDirectoryURL:")
::method xi_nstask_currentDirectoryURL unguarded
  use strict arg o, args
  return self~asURL(self~xi_nstask_currentDirectoryPath(o, args))
::method streamSet private unguarded
  use strict arg o, k, x, sel
  if x~v \== .nil then if \self~kindOf(x~v, "NSPipe") & \self~kindOf(x~v, "NSFileHandle") then self~throwNew("NSInvalidArgumentException", "*** -[NSConcreteTask" sel || "]: unrecognized object")
  return self~taskSet(o, k, x, sel, .false)
::method xi_nstask_setStandardInput_ unguarded
  use strict arg o, args
  return self~streamSet(o, "in", args[1], "setStandardInput:")
::method xi_nstask_standardInput unguarded
  use strict arg o, args
  if \o~data~hasIndex("in") then return self~handle("in"); return self~taskGet(o, "in", "@")
::method xi_nstask_setStandardOutput_ unguarded
  use strict arg o, args
  return self~streamSet(o, "out", args[1], "setStandardOutput:")
::method xi_nstask_standardOutput unguarded
  use strict arg o, args
  if \o~data~hasIndex("out") then return self~handle("out"); return self~taskGet(o, "out", "@")
::method xi_nstask_setStandardError_ unguarded
  use strict arg o, args
  return self~streamSet(o, "err", args[1], "setStandardError:")
::method xi_nstask_standardError unguarded
  use strict arg o, args
  if \o~data~hasIndex("err") then return self~handle("err"); return self~taskGet(o, "err", "@")
::method xi_nstask_setTerminationHandler_ unguarded
  use strict arg o, args
  if args[1]~v == .nil then self~put2(o, "handler", .nil); else self~putCopy(o, "handler", args[1]~v); return self~void
::method xi_nstask_terminationHandler unguarded
  use strict arg o, args
  return self~taskGet(o, "handler", "@")
::method xi_nstask_setQualityOfService_ unguarded
  use strict arg o, args
  o~data["qos"] = args[1]~v; return self~void
::method xi_nstask_qualityOfService unguarded
  use strict arg o, args
  n = -1; if o~data["qos"] \== .nil then n = o~data["qos"]; return .OcV~new("long", n)
::method goesTo private unguarded                          /* the end a program gets of what it was given; ours is closed, as NSTask does with a pipe */
  use strict arg o, k, way
  if \o~data~hasIndex(k) then return "="; x = o~data[k]
  if x~cls~name == "NSPipe" then do; h = x~data[way]; if h~data["e"]~open then do; h~data["given"] = 1; end; e = h~data["e"]; end
  else do; if \self~piped(x) then return x; e = x~data["e"]; end
  if e~way \== way then self~refuse("TYPE", "the" word("reading writing", 1 + (e~way == "w")) "end of a pipe is given to a program where the other is wanted")
  n = .OcEnd~new(e~pipe, way); if way == "r" then e~pipe~readers = e~pipe~readers + 1; else e~pipe~writers = e~pipe~writers + 1; return n
::method launchNow private unguarded                       /* "" or why not */
  use strict arg o, sel
  d = o~data; if d["child"] \== .nil then self~throwNew("NSInvalidArgumentException", "*** -[NSConcreteTask" sel || "]: task already launched"); if \d~hasIndex("path") then self~throwNew("NSInvalidArgumentException", "*** -[NSConcreteTask" sel || "]: launch path not set")
  path = self~text(d["path"]); l = .array~new; if d~hasIndex("args") then do x over d["args"]~data; if \self~kindOf(x, "NSString") then self~throwNew("NSInvalidArgumentException", "*** -[NSConcreteTask setArguments:]: array element is not a string"); l~append(self~text(x)); end
  if d~hasIndex("env") then do; env = .stringTable~new; t = d["env"]~data; do i = 1 to t~keys~items; env[self~text(t~keys[i])] = self~text(t~values[i]); end; end; else env = self~envHere
  dir = "/home/user"; if d~hasIndex("dir") then dir = self~text(d["dir"])
  if \self~programThere(path) then return "launch path not accessible"
  c = self~childNew(path, l, env, dir); d["child"] = c; self~keep(o); self~takenOver(o); c["task"] = o; self~markTouched(o)
  c["in"] = self~goesTo(o, "in", "r"); c["out"] = self~goesTo(o, "out", "w"); c["err"] = self~goesTo(o, "err", "w")
  do k over .array~of("in r", "out w", "err w"); parse var k k way; if d~hasIndex(k) then if d[k]~cls~name == "NSPipe" then self~endShut(d[k]~data[way]~data["e"]); end
  s = c["in"]; if s~isA(.OcEnd) then do; p = s~pipe; if p~writers = 0 then do; t = p~text; p~text = ""; self~childStart(c, t); end; else p~child = c; end
  else if s~isA(.OcObject) then self~childStart(c, self~xi_nsfilehandle_readDataToEndOfFile(s, .array~new)~v~data~string); else self~childStart(c, "")
  return ""
::method xi_nstask_launch unguarded
  use strict arg o, args
  why = self~launchNow(o, "launch"); if why \== "" then self~throwNew("NSInvalidArgumentException", why); return self~void
::method xi_nstask_launchAndReturnError_ unguarded
  use strict arg o, args
  why = self~launchNow(o, "launchAndReturnError:"); if why == "" then return self~bool(.true)
  p = self~text(o~data["path"]); self~failed(args[1], "NSCocoaErrorDomain", 4, "The file" "e2809c"x || p~substr(p~lastPos("/") + 1) || "e2809d"x "doesn" || "e28099"x || "t exist."); return self~bool(.false)
::method xc_nstask_launchedTaskWithLaunchPath_arguments_ unguarded
  use strict arg c, args
  o = self~boxFor("NSTask"); o~data["child"] = .nil; self~xi_nstask_setLaunchPath_(o, .array~of(args[1])); self~xi_nstask_setArguments_(o, .array~of(args[2])); self~xi_nstask_launch(o, .array~new); return .OcV~new("@NSTask", o)
::method xc_nstask_launchedTaskWithExecutableURL_arguments_error_terminationHandler_ unguarded
  use strict arg c, args
  o = self~boxFor("NSTask"); o~data["child"] = .nil; self~xi_nstask_setExecutableURL_(o, .array~of(args[1])); self~xi_nstask_setArguments_(o, .array~of(args[2])); self~xi_nstask_setTerminationHandler_(o, .array~of(args[4]))
  if self~xi_nstask_launchAndReturnError_(o, .array~of(args[3]))~v = 0 then return .OcV~new("@NSTask", .nil); return .OcV~new("@NSTask", o)
::method xc_nstask_currentTask unguarded
  use strict arg c, args
  self~refuse("NOT_HERE", "[NSTask currentTask]")
::method launched private unguarded
  use strict arg o, sel
  c = o~data["child"]; if c == .nil then self~throwNew("NSInvalidArgumentException", "*** -[NSConcreteTask" sel || "]: task not launched"); return c
::method xi_nstask_waitUntilExit unguarded
  use strict arg o, args
  c = o~data["child"]; if c == .nil then return self~void; self~childWait(c, self~taskNow~id = 1); return self~void
::method xi_nstask_isRunning unguarded
  use strict arg o, args
  c = o~data["child"]; if c == .nil then return self~bool(.false); if c["state"] == "done" then return self~bool(.false)
  c["polls"] = c["polls"] + 1; if c["polls"] // 100 = 0 then self~runOne; return self~bool(c["state"] \== "done")      /* who only asks and asks lets the time pass */
::method endedChild private unguarded
  use strict arg o, sel
  c = self~launched(o, sel); if c["state"] \== "done" then self~throwNew("NSInvalidArgumentException", "*** -[NSConcreteTask" sel || "]: task still running"); return self~childStatus(c)
::method xi_nstask_terminationStatus unguarded
  use strict arg o, args
  return self~intOf(self~endedChild(o, "terminationStatus")[1])
::method xi_nstask_terminationReason unguarded
  use strict arg o, args
  return .OcV~new("long", self~endedChild(o, "terminationReason")[2])
::method xi_nstask_processIdentifier unguarded
  use strict arg o, args
  if o~data["child"] == .nil then return self~intOf; self~note("PROCESS", "the number of a process is made up here"); return self~intOf(o~data["child"]["pid"])
::method taskKill private unguarded
  use strict arg o, sel, n
  c = self~launched(o, sel); if c["state"] == "done" | c["killed"] > 0 then return self~void
  c["killed"] = n; do p over .array~of(c["in"], c["out"], c["err"]); if p~isA(.OcEnd) then do; if p~pipe~child == c then p~pipe~child = .nil; i = p~pipe~full~index(c); if i \== .nil then p~pipe~full~delete(i); end; end
  self~childEnds(c, 0); return self~void
::method xi_nstask_terminate unguarded
  use strict arg o, args
  return self~taskKill(o, "terminate", 15)
::method xi_nstask_interrupt unguarded
  use strict arg o, args
  return self~taskKill(o, "interrupt", 2)
::method xi_nstask_suspend unguarded
  use strict arg o, args
  c = self~launched(o, "suspend"); if c["state"] == "done" then return self~bool(.false); c["held"] = c["held"] + 1; return self~bool(.true)
::method xi_nstask_resume unguarded
  use strict arg o, args
  c = self~launched(o, "resume"); if c["state"] == "done" then return self~bool(.false); if c["held"] > 0 then do; c["held"] = c["held"] - 1; if c["held"] = 0 & c~hasIndex("late") then do; c~remove("late"); self~childEnds(c, 0); end; end; return self~bool(.true)

/* ---- popen, system: a line for the shell ---- */
::method shell private unguarded                           /* what the shell makes of it */
  use strict arg line, input
  return self~programRun("/bin/sh", .array~of("-c", line), self~envHere, "/home/user", input)
::method shellThere private unguarded
  use strict arg who
  if \self~programThere("/bin/sh") then self~refuse("NOT_HERE", who "needs a shell, /bin/sh, and the host gives this run none (e~programs, or programs= of bin/objc.rex)")
::method waitWord private unguarded
  use strict arg a
  if a[2] > 0 then return a[2]; return a[1] // 256 * 256
::method u_system private unguarded
  use strict arg a
  if self~isNull(a[1]) then do; if self~programs == .nil & self~programAnswers == .nil then return self~intOf; return self~intOf(self~programThere("/bin/sh") + 0); end
  l = self~txt(a[1]); self~shellThere("system(" || '"' || l || '")'); r = self~shell(l, ""); self~write(r[4]); if r[5] \== "" then self~errorText(r[5]); self~clockTo(self~moment(r[3])); return self~intOf(self~waitWord(r))
::method popened private unguarded
  expose popened
  if \var("popened") then popened = .directory~new; return popened
::method u_popen private unguarded
  use strict arg a
  l = self~txt(a[1]); m = self~txt(a[2]); if wordpos(m, "r w") = 0 then return self~wrong(22, .OcV~new("^FILE", .nil)); self~shellThere("popen(" || '"' || l || '")')
  n = self~popened~items + 1; path = "/dev/popen/" || n; d = .directory~new; d["line"] = l; d["way"] = m; self~files[path] = ""; if m == "r" then do; d["answer"] = self~shell(l, ""); self~files[path] = d["answer"][4]; if d["answer"][5] \== "" then self~errorText(d["answer"][5]); end
  self~popened[path] = d; return self~openedAs("popen" || n, path, m)
::method u_pclose private unguarded
  use strict arg a
  f = self~opened(a[1], "pclose"); d = .nil; if f \== .nil then if self~popened~hasIndex(f["path"]) then d = self~popened[f["path"]]; if d == .nil then self~refuse("ARGUMENTS", "pclose is for what popen gave")
  if d["way"] == "w" then do; r = self~shell(d["line"], self~files[f["path"]]); self~write(r[4]); if r[5] \== "" then self~errorText(r[5]); end; else r = d["answer"]
  f["shut"] = .true; self~files~remove(f["path"]); self~clockTo(self~moment(r[3])); return self~intOf(self~waitWord(r))
::method u_WIFEXITED private unguarded
  use strict arg a
  return self~intOf((self~convert(a[1], "int") // 128 = 0) + 0)
::method u_WEXITSTATUS private unguarded
  use strict arg a
  return self~intOf(self~convert(a[1], "int") % 256 // 256)
::method u_WIFSIGNALED private unguarded
  use strict arg a
  n = self~convert(a[1], "int") // 128; return self~intOf((n > 0 & n < 127) + 0)
::method u_WTERMSIG private unguarded
  use strict arg a
  return self~intOf(self~convert(a[1], "int") // 128)

/* ---- performers of a run loop: those due in a pass go in their order, and what they add waits for the next one ---- */
::method performers private unguarded
  expose asked
  if \var("asked") then asked = .array~new; return asked
::method xi_nsrunloop_performSelector_target_argument_order_modes_ unguarded
  use strict arg o, args
  if args[2]~v == .nil then return self~void; w = .directory~new; w["loop"] = o; w["sel"] = args[1]~v; if w["sel"] == .nil then self~throwNew("NSInvalidArgumentException", "*** -[NSRunLoop performSelector:target:argument:order:modes:]: null selector"); w["target"] = args[2]~v; w["arg"] = args[3]~v; w["order"] = self~convert(args[4], "ulong"); w["modes"] = self~modesOf(args[5])
  do k over .array~of("target", "arg"); if w[k]~isA(.OcObject) then self~keep(w[k]); end; self~performers~append(w); return self~void
::method performerGone private unguarded
  use strict arg w
  l = self~performers; i = l~index(w); if i == .nil then return .false; l~delete(i); return .true
::method performerFree private unguarded
  use strict arg w
  do k over .array~of("target", "arg"); if w[k]~isA(.OcObject) then self~drop(w[k]); end
::method performersDue private unguarded
  r = .array~new; if self~performers~items = 0 then return r; o = self~xc_nsrunloop_currentRunLoop(.nil, .array~new)~v
  do w over self~performers; if w["loop"] == o then if self~servedNow(w["modes"]) then r~append(w); end; return r~stableSortWith(.OcByOrder~new)
::method perform private unguarded
  use strict arg due
  mq = self~mainQueue; mine = self~taskNow~id = 1; if mine then self~join(self~taskNow~clock, mq~clock)
  do w over due
    if \self~performerGone(w) then iterate                  /* cancelled meanwhile, or a loop inside of this one had it */
    l = .array~new; if w["sel"]~pos(":") > 0 then l~append(.OcV~new("@", w["arg"])); self~send(.OcV~new("@", w["target"]), w["sel"], l); self~performerFree(w)
  end
  if mine then do; self~join(mq~clock, self~taskNow~clock); self~tickOn; end
::method xi_nsrunloop_cancelPerformSelectorsWithTarget_ unguarded
  use strict arg o, args
  do w over self~performers~copy; if w["loop"] == o & w["target"] == args[1]~v then do; self~performerGone(w); self~performerFree(w); end; end; return self~void
::method xi_nsrunloop_cancelPerformSelector_target_argument_ unguarded
  use strict arg o, args
  do w over self~performers~copy; if w["loop"] == o & w["target"] == args[2]~v & w["sel"] == args[1]~v then if w["arg"] == args[3]~v | (w["arg"] \== .nil & args[3]~v \== .nil) then if w["arg"] == args[3]~v | self~same(w["arg"], args[3]~v) then do; self~performerGone(w); self~performerFree(w); end; end; return self~void
::method runLoop unguarded
  expose passing
  use strict arg until = (10 ** 30), once = .false
  was = 0; if var("passing") then was = passing; passing = 0; if self~performers~items > 0 then self~perform(self~performersDue); if \once then passing = self~taskNow~id
  r = self~runLoop:super(until, once); passing = was; return r
::method runOne unguarded
  expose passing
  use strict arg until = (10 ** 30)
  if var("passing") then if passing = self~taskNow~id & passing > 0 then if self~performers~items > 0 then do; due = self~performersDue; if due~items > 0 then do; self~perform(due); return .true; end; end
  return self~runOne:super(until)

/* ---- NSHost ---- */
::method hostRows private unguarded                        /* [name, addresses], this machine first */
  l = .array~new; do x over self~hosts~makeArray("0a"x); if x~strip == "" then iterate; l~append(.array~of(x~word(1), x~subWord(2)~space~makeArray(" "))); end
  if l~items = 0 then l~append(.array~of("localhost", .array~of("127.0.0.1", "::1"))); do r over l; if r[1] == "localhost" then return l; end; l~append(.array~of("localhost", .array~of("127.0.0.1", "::1"))); return l
::method hostMade private unguarded
  use strict arg names, addresses
  o = self~boxFor("NSHost"); o~data["names"] = names; o~data["addresses"] = addresses; return .OcV~new("@NSHost", o)
::method xc_nshost_currentHost unguarded
  use strict arg c, args
  s = self~singles; if s~hasIndex("NSHost") then return .OcV~new("@NSHost", s["NSHost"]); if self~hosts == "" then self~note("MACHINE", "the name of the machine is made up here"); r = self~hostRows; a = .array~new; names = .array~new
  do x over .array~of(r[1], r[r~items]); if x[1] \== "localhost" & x \== r[1] then iterate; if \names~hasItem(x[1]) then names~append(x[1]); do y over x[2]; if \a~hasItem(y) then a~append(y); end; end; v = self~hostMade(names, a); self~keep(v~v); s["NSHost"] = v~v; return v
::method isAddress private unguarded                       /* 1 an address, 0 a name, -1 neither */
  use strict arg n
  if n == "" then return -1; if n~pos(":") > 0 then do; if n~verify("0123456789abcdefABCDEF:.") = 0 then return 1; return -1; end; if n~verify("0123456789.") > 0 then return 0
  l = n~makeArray("."); if l~items \= 4 | n~right(1) == "." then return -1; do x over l; if x == "" | x~length > 3 then return -1; if x > 255 then return -1; end; return 1
::method xc_nshost_hostWithName_ unguarded
  use strict arg c, args
  if args[1]~v == .nil then return .OcV~new("@NSHost", .nil); n = self~text(args[1]~v); k = self~isAddress(n); if k < 0 then return .OcV~new("@NSHost", .nil); if k = 1 then return self~xc_nshost_hostWithAddress_(c, args); do r over self~hostRows; if r[1]~caselessEquals(n) then return self~hostMade(.array~of(r[1]), r[2]); end
  self~note("HOST_UNKNOWN", "nobody here knows the machine" n || ": the host of the run gives names and addresses before it (e~hosts, or hosts= of bin/objc.rex)"); return self~hostMade(.array~of(n), .array~new)
::method xc_nshost_hostWithAddress_ unguarded
  use strict arg c, args
  if args[1]~v == .nil then return .OcV~new("@NSHost", .nil); n = self~text(args[1]~v); if self~isAddress(n) < 1 then return .OcV~new("@NSHost", .nil); do r over self~hostRows; if r[2]~hasItem(n) then return self~hostMade(.array~of(r[1]), r[2]); end; return self~hostMade(.array~new, .array~of(n))
::method hostFirst private unguarded
  use strict arg l
  if l~items = 0 then return .OcV~new("@NSString", .nil); return self~ns(l[1])
::method hostTexts private unguarded
  use strict arg l
  r = .array~new; do x over l; r~append(self~strObj(x)); end; return self~arrayOf(r)
::method xi_nshost_name unguarded
  use strict arg o, args
  return self~hostFirst(o~data["names"])
::method xi_nshost_names unguarded
  use strict arg o, args
  return self~hostTexts(o~data["names"])
::method xi_nshost_address unguarded
  use strict arg o, args
  return self~hostFirst(o~data["addresses"])
::method xi_nshost_addresses unguarded
  use strict arg o, args
  return self~hostTexts(o~data["addresses"])
::method xi_nshost_localizedName unguarded
  use strict arg o, args
  if \o~data["addresses"]~hasItem("127.0.0.1") then return .OcV~new("@NSString", .nil); return self~hostFirst(o~data["names"])
::method xi_nshost_isEqualToHost_ unguarded                /* one address or name in common is enough, says Apple */
  use strict arg o, args
  h = args[1]~v; if h == .nil then return self~bool(.false); if \self~kindOf(h, "NSHost") then return self~bool(.false); do k over .array~of("addresses", "names"); do x over o~data[k]; if h~data[k]~hasItem(x) then return self~bool(.true); end; end; return self~bool(.false)
::method xi_nshost_isEqual_ unguarded
  use strict arg o, args
  return self~xi_nshost_isEqualToHost_(o, args)
::method xi_nshost_hash unguarded
  use strict arg o, args
  return .OcV~new("ulong", 1)
::method xi_nshost_description unguarded
  use strict arg o, args
  return self~ns("<NSHost" self~address(o) || ">" o~data["names"]~toString("L", ",") "(" || o~data["names"]~toString("L", " ") o~data["addresses"]~toString("L", " ") || ")")
::class OcByOrder mixinclass Comparator
::method compare unguarded
  use strict arg a, b
  return (a["order"] - b["order"])~sign
