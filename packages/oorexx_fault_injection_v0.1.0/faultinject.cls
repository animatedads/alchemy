/* faultinject.cls - programmatic fault injection for ooRexx programs
 *
 * Architecture (Tom Dyer): a special security manager class,
 * FaultSecurityManager, constructed with a provided fault injector.
 * The injector decides, per event, whether a fault is injected.
 *
 *   plan = .FaultPlan~new
 *   plan~when("stream.write")~target("out.txt")~afterBytes(10) ,
 *       ~fail(.Fault~diskFull)
 *   mgr = .FaultSecurityManager~new(plan)
 *   runner = .FaultRunner~new(mgr)
 *   rc = runner~runFile("transform_file.rex", "in.txt out.txt")
 *
 * Or provide your own injector class:
 *
 *   ::class MyInjector subclass FaultInjector
 *   ::method decide
 *     use arg event
 *     if event~kind = "stream.write", event~data~pos("SECRET") > 0 ,
 *       then return .Fault~diskFull
 *     return .nil
 *
 *   mgr = .FaultSecurityManager~new(.MyInjector)   -- class or instance
 *
 * HEADLINE LIMIT, proved on ooRexx 5.3.0 r13938: the stock security
 * manager checkpoints (CALL, COMMAND, REQUIRES, LOCAL, ENVIRONMENT,
 * STREAM, METHOD) never see ".stream~new(...)" or the method sends on
 * the resulting stream.  STREAM fires only when a BIF (CHARIN,
 * CHAROUT, LINEIN, LINEOUT, CHARS, LINES, STREAM) resolves a stream
 * name, and METHOD only for protected methods.  Replacing the STREAM
 * entry in .local/.environment does not help: system class resolution
 * wins over both.  So this framework is a hybrid, and says so:
 *
 *   - FaultSecurityManager: the checkpoints that do exist.  CALL
 *     covers Sys* and RxSock* external functions (the socket layer),
 *     COMMAND covers host commands, STREAM covers the BIFs (by
 *     substituting a FaultStream), LOCAL covers .stdin/.stdout/.stderr,
 *     REQUIRES and METHOD are consulted and propagated.
 *   - FaultStream: a subclass of .stream (isA(.stream) is true) whose
 *     open/read/write/close/query methods consult the injector.
 *   - FaultRunner: runs a program file under the manager.  With
 *     rewrite=.true (the default) it rewrites the token .stream to
 *     .faultstream in the loaded source (strings and comments are not
 *     touched, line numbers are preserved, the count is reported), so
 *     an unmodified program such as transform_file.rex is faultable.
 *     With rewrite=.false the program runs exactly as written and
 *     only the native checkpoints apply.  A cooperative program can
 *     also ::requires this file and use .FaultStream directly.
 *   - attachImports: after loading, the runner attaches the manager
 *     to every method/routine of imported packages (socket.cls and
 *     friends), because ::REQUIRES is processed before a manager can
 *     be attached to the main routine and the REQUIRES checkpoint
 *     therefore does not fire for it (ooRexx bugs #1422/#1487 area).
 *     Attachments are removed after the run.  One more proved limit:
 *     functions loaded with ::REQUIRES ... LIBRARY (SockSend inside
 *     socket.cls) are package routines and do not reach the CALL
 *     checkpoint, unlike the same functions registered globally by
 *     SockLoadFuncs.  So .Socket sends are faulted one level up:
 *     options protectClasses=.array~of("SOCKET") marks that class's
 *     methods protected, and the METHOD checkpoint then sees every
 *     send/recv/connect/close from the program under test.  There is
 *     no un-protect in ooRexx, so that marking is irreversible in
 *     the process; non-secure callers are unaffected (proved), and
 *     later secure runs checkpoint those methods to their manager.
 *
 * This is a test harness, not a sandbox.  It injects faults into
 * programs you run on purpose; it does not isolate untrusted code.
 *
 * Faults are faithful where ooRexx has a faithful shape: a full disk
 * writes the allowed prefix for real, then raises NOTREADY with the
 * stream name as description and the stream as additional, exactly as
 * writing to /dev/full does once the buffer fills.  Untrapped, the
 * sender continues with the native return value (charout: bytes not
 * written, lineout: 1, open/close: "ERROR:28", read: ""), exactly as
 * native.  A program that traps only SYNTAX and ignores charout's
 * return therefore reports success over a partial file, which is
 * itself the finding fault injection exists to produce.
 */

::class FaultInjector public
/* Base class for provided injectors.  Override decide(event):
 * return .nil to let the operation proceed, or a fault directory
 * (see .Fault) to inject.  Event fields: kind, alias, operation,
 * target, targetKey, occurrence, bytesBefore, bytesAttempted,
 * arguments, data (write payload or .nil), checkpoint, info, stream.
 */
::method decide
  return .nil


::class FaultPlan subclass FaultInjector public
/* Declarative injector: a list of rules, first firing rule wins. */
::method init
  expose rules
  rules = .Array~new
::attribute rules get
::method when
  expose rules
  use arg kind
  rule = .FaultRule~new(kind)
  rules~append(rule)
  return rule
::method decide
  expose rules
  use arg event
  do rule over rules
    fault = rule~match(event)
    if \fault~isNil then return fault
  end
  return .nil
::method clear
  expose rules
  rules = .Array~new
::method disableAll
  expose rules
  do rule over rules
    rule~disable
  end


::class FaultRule public
/* One rule: when(kind) [target(pat)] [operation(name)]
 * [onOccurrence(n) | every(n) | afterBytes(n)] [once | times(n)]
 * fail(fault).  Kinds: stream.write, stream.read, stream.open,
 * stream.close, stream.query, stream.command, call, command,
 * requires, local, environment, method, socket.send, socket.recv,
 * socket.connect, socket.close, socket.accept, socket.bind,
 * socket.listen, or "*" for any.  Target patterns use * and ?
 * wildcards, match case-insensitively, and match the base name as
 * well as the full target, so "out.txt" matches a BIF's absolute
 * path and a relative .stream name alike.
 * Byte counts are per target across opens and stream objects, and
 * count attempted bytes (allowed prefix only, for a partial fault).
 */
::method init
  expose kind targetPat operationPat occurrence every afterBytes ,
         maxFires fired fault enabled
  use arg kind
  targetPat = "*"
  operationPat = "*"
  occurrence = 0
  every = 0
  afterBytes = -1
  maxFires = 0          /* 0 = unlimited */
  fired = 0
  fault = .nil
  enabled = .true
::attribute fired get
::method target
  expose targetPat
  use arg targetPat
  return self
::method operation
  expose operationPat
  use arg operationPat
  return self
::method onOccurrence
  expose occurrence
  use arg occurrence
  return self
::method every
  expose every
  use arg every
  return self
::method afterBytes
  expose afterBytes
  use arg afterBytes
  return self
::method once
  expose maxFires
  maxFires = 1
  return self
::method times
  expose maxFires
  use arg maxFires
  return self
::method fail
  expose fault
  use arg fault
  return self
::method inject
  forward message "FAIL"
::method disable
  expose enabled
  enabled = .false
  return self
::method enable
  expose enabled
  enabled = .true
  return self
::method match
  expose kind targetPat operationPat occurrence every afterBytes ,
         maxFires fired fault enabled
  use arg event
  if \enabled then return .nil
  if fault~isNil then return .nil
  if maxFires > 0, fired >= maxFires then return .nil
  if kind \= "*", kind~upper \= event~kind~upper, ,
     kind~upper \= event~alias~upper then return .nil
  if \.FaultRule~matchTarget(targetPat, event~target) then return .nil
  if \.FaultRule~wildcard(operationPat~upper, event~operation~upper) ,
    then return .nil
  if occurrence > 0, event~occurrence \= occurrence then return .nil
  if every > 0, event~occurrence // every \= 0 then return .nil
  if afterBytes >= 0 then do
    if event~bytesAttempted <= 0 then return .nil
    if event~bytesBefore + event~bytesAttempted <= afterBytes ,
      then return .nil
  end
  fired = fired + 1
  copy = fault~copy
  if afterBytes >= 0 then copy~afterBytes = afterBytes
  return copy
::method matchTarget class
  use arg pattern, target
  if .FaultRule~wildcard(pattern~upper, target~upper) then return .true
  base = filespec("N", target)
  if base \= "", .FaultRule~wildcard(pattern~upper, base~upper) ,
    then return .true
  return .false
::method wildcard class
  /* * = any run, ? = any single character.  Iterative, no recursion. */
  use arg pattern, text
  p = 1
  t = 1
  starP = 0
  starT = 0
  do while t <= text~length
    if p <= pattern~length, ,
       (pattern~substr(p, 1) = "?" | ,
        pattern~substr(p, 1) = text~substr(t, 1)) then do
      p = p + 1
      t = t + 1
    end
    else if p <= pattern~length, pattern~substr(p, 1) = "*" then do
      starP = p
      starT = t
      p = p + 1
    end
    else if starP > 0 then do
      p = starP + 1
      starT = starT + 1
      t = starT
    end
    else return .false
  end
  do while p <= pattern~length, pattern~substr(p, 1) = "*"
    p = p + 1
  end
  return p > pattern~length


::class Fault public
/* Constructors for fault directories.  A fault is a .Directory with
 * at least ACTION; the surface that receives it interprets it and
 * fails loudly (syntax 98.948) on a fault that makes no sense there,
 * rather than silently passing.
 */
::method make class private
  use arg action
  fault = .Directory~new
  fault~action = action
  fault~message = ""
  return fault
::method diskFull class
  /* Write the allowed prefix (rule afterBytes, or partial(n)), then
   * raise NOTREADY like a real full disk.  On open/close/query it is
   * a plain NOTREADY.  On a socket CALL it returns -1. */
  fault = .Fault~make("partialNotready")
  fault~message = "No space left on device (injected)"
  return fault
::method notready class
  use arg message = "Not ready (injected)"
  fault = .Fault~make("notready")
  fault~message = message
  return fault
::method closeFailure class
  /* The failure surfaces at close, after the real close: the classic
   * buffered-write disk-full. */
  fault = .Fault~make("notready")
  fault~message = "No space left on device at close (injected)"
  fault~afterClose = .true
  return fault
::method syntax class
  use arg code = 98.948, message = "Fault injected"
  fault = .Fault~make("syntax")
  fault~code = code
  fault~message = message
  return fault
::method returnValue class
  /* Substitute the operation's result: charout returns 1, a CALL
   * returns the value, query("exists") returns "", and so on.  On a
   * write, nothing is written unless partial(n) is also set. */
  use arg value
  fault = .Fault~make("return")
  fault~value = value
  return fault
::method partialReturn class
  /* Write n bytes (or the afterBytes allowance), then return value
   * instead of raising: for programs that check return codes. */
  use arg value = 1
  fault = .Fault~make("partialReturn")
  fault~value = value
  return fault
::method drop class
  /* Silently discard: a write reports success and writes nothing, a
   * command reports rc 0 and does not run, a CALL returns "". */
  return .Fault~make("drop")
::method corrupt class
  /* Flip the first byte of the data written or read. */
  return .Fault~make("corrupt")
::method truncate class
  /* Read: return at most n bytes.  Write: write at most n bytes and
   * report success. */
  use arg n
  fault = .Fault~make("truncate")
  fault~value = n
  return fault
::method eof class
  /* Read returns end-of-file now, whatever remains. */
  return .Fault~make("eof")
::method delay class
  /* Sleep milliseconds, then let the operation proceed. */
  use arg milliseconds
  fault = .Fault~make("delay")
  fault~value = milliseconds
  return fault
::method commandFailure class
  use arg rc = 1
  fault = .Fault~make("commandFailure")
  fault~value = rc
  return fault
::method commandError class
  use arg rc = 1
  fault = .Fault~make("commandError")
  fault~value = rc
  return fault
::method socketClosed class
  /* CALL surface (SockSend/SockRecv/...): really close the socket
   * handle in argument 1, then return -1, so later operations on it
   * fail for real.  Stream surface: close, then NOTREADY. */
  fault = .Fault~make("socketClosed")
  fault~message = "Socket closed (injected)"
  return fault
::method substitute class
  /* REQUIRES: load this file instead.  LOCAL/ENVIRONMENT: this is
   * the directory entry's value. */
  use arg value
  fault = .Fault~make("substitute")
  fault~value = value
  return fault


::class FaultController subclass FaultInjector public
/* A loadable fault controller: the thing you load up so faults can
 * be raised arbitrarily, not only where a fixed plan predicted.
 *
 * Clear ways to load one (see FaultControllerLoader):
 *   mgr = .FaultSecurityManager~new(.MyController)        -- class
 *   mgr = .FaultSecurityManager~new(.MyController~new(x)) -- instance
 *   ctl = mgr~loadController("controllers/gemnet_controller.cls", ,
 *                            .nil, .array~of("send-closes"))
 *   ctl = mgr~loadController("gemnet")   -- by name, controllers/
 *   ctl = mgr~loadController("controllers/disk_full.ctl") -- script
 *
 * A controller combines three sources of faults, in this order:
 *   1. dynamically armed one-shots: ctl~raiseNext("socket.send", ,
 *        .Fault~socketClosed), from any thread, at any time;
 *   2. onEvent(event), overridden with arbitrary ooRexx logic and
 *        state (inspect payloads, count, decide by scenario);
 *   3. a declarative FaultPlan: ctl~when(...)~...~fail(...).
 * Live commands: ctl~command("arm socket.send socketClosed"),
 * ctl~command("disarm"), ctl~command("status").  ctl~schedule(ms,
 * command) runs a command later from its own thread.
 *
 * Honest limit: a fault is raised at the next matching event the
 * framework can see (checkpoint, FaultStream operation, protected
 * method).  There is no way to raise a condition in another thread
 * at an arbitrary instruction in stock ooRexx.  What can act at
 * once is ctl~closeLive("socket*"), which really closes live
 * socket/stream objects the manager has seen, unblocking a thread
 * parked in recv/accept.
 */
::method init
  expose plan armed manager controllerName commandLog
  plan = .FaultPlan~new
  armed = .Array~new
  manager = .nil
  controllerName = self~class~id
  commandLog = .Array~new
::attribute plan get
::attribute manager get
::attribute commandLog get
::method name
  expose controllerName
  return controllerName
::method "name="
  expose controllerName
  use arg controllerName
::method onLoad
  expose manager
  use arg manager
  return self
::method when
  expose plan
  use arg kind
  return plan~when(kind)
::method onEvent
  /* Override in a provided controller class.  Return a fault or
   * .nil.  Called before the plan, after dynamically armed faults. */
  return .nil
::method decide
  expose plan armed
  use arg event
  do i = 1 to armed~items
    entry = armed[i]
    if self~armedMatches(entry, event) then do
      if entry~skip > 0 then do
        entry~skip = entry~skip - 1
        iterate
      end
      fault = entry~fault~copy
      if entry~remaining > 0 then do
        entry~remaining = entry~remaining - 1
        if entry~remaining = 0 then armed~delete(i)
      end
      return fault
    end
  end
  fault = self~onEvent(event)
  if \fault~isNil then return fault
  return plan~decide(event)
::method armedMatches private
  use arg entry, event
  if entry~kind \= "*", entry~kind~upper \= event~kind~upper, ,
     entry~kind~upper \= event~alias~upper then return .false
  if \.FaultRule~matchTarget(entry~target, event~target) ,
    then return .false
  if \.FaultRule~wildcard(entry~operation~upper, ,
                          event~operation~upper) then return .false
  return .true
::method armNext
  /* Raise this fault at the next matching event.  Options directory:
   * target, operation, skip (matching events to let pass first),
   * times (default 1; 0 = until disarmed). */
  expose armed
  use arg kind, fault, options = .nil
  entry = .Directory~new
  entry~kind = kind
  entry~fault = fault
  entry~target = "*"
  entry~operation = "*"
  entry~skip = 0
  entry~remaining = 1
  if \options~isNil then do
    if options~hasEntry("TARGET") then entry~target = options~target
    if options~hasEntry("OPERATION") then ,
      entry~operation = options~operation
    if options~hasEntry("SKIP") then entry~skip = options~skip
    if options~hasEntry("TIMES") then entry~remaining = options~times
  end
  armed~append(entry)
  return entry
::method raiseNext
  forward message "ARMNEXT"
::method raiseAt
  /* Raise at the nth matching event from now. */
  use arg kind, occurrence, fault, target = "*"
  options = .Directory~new
  options~target = target
  options~skip = occurrence - 1
  return self~armNext(kind, fault, options)
::method disarm
  expose armed
  use arg kind = "*"
  kept = .Array~new
  removed = 0
  do entry over armed
    if kind = "*" | entry~kind~upper = kind~upper then ,
      removed = removed + 1
    else kept~append(entry)
  end
  armed = kept
  return removed
::method clearAll
  expose plan armed
  plan~clear
  armed = .Array~new
::method armedCount
  expose armed
  return armed~items
::method closeLive
  expose manager
  use arg pattern = "*"
  if manager~isNil then do
    msg = "Fault controller" self~name "is not loaded into a" ,
          "security manager; closeLive has nothing to close"
    raise syntax 98.948 array (msg)
  end
  return manager~closeLive(pattern)
::method command
  /* One live command, as text.  Returns a status string; unknown
   * commands raise syntax 98.948 naming the command, never a
   * silent no-op.
   *   arm <kind> <faultName> [faultArg] [target <pattern>]
   *   raise-next <kind> <faultName> [faultArg] [target <pattern>]
   *   disarm [kind] | clear | close-live [pattern] | status
   */
  expose commandLog armed plan manager
  use arg text
  commandLog~append(text)
  words = text~makeArray(" ")
  if words~items = 0 then return self~status
  verb = words[1]~lower
  select
    when verb = "arm" | verb = "raise-next" then do
      if words~items < 3 then do
        msg = "Fault controller command needs kind and fault:" text
        raise syntax 98.948 array (msg)
      end
      kind = words[2]
      faultArg = ""
      target = "*"
      i = 4
      if words~items >= 4, words[4]~lower \= "target" then do
        faultArg = words[4]
        i = 5
      end
      if words~items >= i + 1, words[i]~lower = "target" then ,
        target = words[i + 1]
      fault = .FaultController~faultByName(words[3], faultArg)
      options = .Directory~new
      options~target = target
      self~armNext(kind, fault, options)
      return "armed" kind words[3] "target" target
    end
    when verb = "disarm" then do
      if words~items >= 2 then removed = self~disarm(words[2])
      else removed = self~disarm
      return "disarmed" removed
    end
    when verb = "clear" then do
      self~clearAll
      return "cleared"
    end
    when verb = "close-live" then do
      pattern = "*"
      if words~items >= 2 then pattern = words[2]
      return "closed" self~closeLive(pattern) "live object(s)"
    end
    when verb = "status" then return self~status
    otherwise do
      msg = "Unknown fault controller command:" text
      raise syntax 98.948 array (msg)
    end
  end
::method status
  expose armed plan manager controllerName
  injected = 0
  if \manager~isNil then injected = manager~injectedCount
  return "controller" controllerName "armed="armed~items ,
         "planRules="plan~rules~items "injected="injected
::method schedule
  /* Run a live command after a delay, from its own thread, while
   * the program under test keeps running. */
  use arg milliseconds, text
  return self~start("runScheduled", milliseconds, text)
::method runScheduled unguarded
  use arg milliseconds, text
  call SysSleep milliseconds / 1000
  return self~command(text)
::method faultByName class
  use arg name, argValue = ""
  select case name~lower
    when "diskfull" then return .Fault~diskFull
    when "socketclosed" then return .Fault~socketClosed
    when "notready" then return .Fault~notready
    when "eof" then return .Fault~eof
    when "drop" then return .Fault~drop
    when "corrupt" then return .Fault~corrupt
    when "closefailure" then return .Fault~closeFailure
    when "returnvalue" then return .Fault~returnValue(argValue)
    when "partialreturn" then return .Fault~partialReturn(argValue)
    when "truncate" then return .Fault~truncate(argValue)
    when "delay" then return .Fault~delay(argValue)
    when "commandfailure" then return .Fault~commandFailure(argValue)
    when "commanderror" then return .Fault~commandError(argValue)
    when "syntax" then return .Fault~syntax(argValue)
    otherwise do
      msg = "Unknown fault name:" name ,
            "(diskFull socketClosed notready eof drop corrupt" ,
            "closeFailure returnValue partialReturn truncate delay" ,
            "commandFailure commandError syntax)"
      raise syntax 98.948 array (msg)
    end
  end


::class FaultControllerLoader public
/* Clear ways to load up a fault controller.  Every failure raises
 * syntax 98.948 with the path/name searched and what was found;
 * loading never silently falls back to a no-fault controller.
 */
::method load class
  /* Dispatch on what was provided: a class, an instance with a
   * decide method, a .ctl script path, a .cls/.rex file path, or
   * a bare name looked up under controllers/ then . */
  use arg source, className = .nil, args = .nil
  if source~isA(.Class) then ,
    return .FaultControllerLoader~instantiate(source, args)
  if \source~isA(.String) then do
    if source~hasMethod("DECIDE") then return source
    msg = "Cannot load a fault controller from" source ,
          "- no decide method"
    raise syntax 98.948 array (msg)
  end
  lower = source~lower
  if lower~right(4) = ".ctl" then ,
    return .FaultControllerLoader~loadScript(source)
  if lower~right(4) = ".cls" | lower~right(4) = ".rex" | ,
     source~pos("/") > 0 then ,
    return .FaultControllerLoader~loadFile(source, className, args)
  return .FaultControllerLoader~loadName(source, .nil, args)
::method instantiate class
  use arg cls, args = .nil
  if args~isNil then controller = cls~new
  else if args~isA(.Array) then controller = cls~sendWith("NEW", args)
  else controller = cls~new(args)
  if \controller~hasMethod("DECIDE") then do
    msg = "Fault controller class" cls~id "has no decide method"
    raise syntax 98.948 array (msg)
  end
  return controller
::method loadFile class
  /* Load a controller class from a file.  The file should be
   * class-only (.cls): loadPackage runs any main code in it.
   * With no className, the file must define exactly one public
   * FaultController subclass; with several, name the one wanted. */
  use arg path, className = .nil, args = .nil
  if SysFileExists(path) = 0 then do
    msg = "Fault controller file not found:" path
    raise syntax 98.948 array (msg)
  end
  pkg = .context~package~loadPackage(path)
  if \className~isNil then do
    cls = pkg~findPublicClass(className)
    if cls~isNil then do
      msg = "No public class" className "in fault controller file" path
      raise syntax 98.948 array (msg)
    end
    controller = .FaultControllerLoader~instantiate(cls, args)
  end
  else do
    candidates = .Array~new
    names = ""
    do name over pkg~publicClasses
      cls = pkg~publicClasses[name]
      names = names name
      if cls~isSubclassOf(.FaultController), ,
         cls \== .FaultController then candidates~append(cls)
    end
    if candidates~items = 0 then do
      msg = "No public FaultController subclass in" path ,
            "- public classes:" names
      raise syntax 98.948 array (msg)
    end
    if candidates~items > 1 then do
      found = ""
      do cls over candidates
        found = found cls~id
      end
      msg = "Several FaultController subclasses in" path ":" found ,
            "- pass a class name to loadController"
      raise syntax 98.948 array (msg)
    end
    controller = .FaultControllerLoader~instantiate(candidates[1], args)
  end
  if controller~hasMethod("NAME=") then ,
    controller~name = filespec("N", path)
  return controller
::method loadName class
  /* By bare name: "gemnet" finds controllers/gemnet_controller.cls,
   * controllers/gemnet.cls, controllers/gemnet.ctl, then the same
   * in the current directory.  Hyphens become underscores. */
  use arg name, directories = .nil, args = .nil
  if directories~isNil then ,
    directories = .array~of("controllers", ".")
  base = name~lower~changeStr("-", "_")
  searched = ""
  do dir over directories
    do suffix over .array~of("_controller.cls", ".cls", ".ctl", ,
                             "_controller.rex", ".rex")
      path = dir || "/" || base || suffix
      searched = searched path
      if SysFileExists(path) = 1 then do
        if suffix = ".ctl" then ,
          return .FaultControllerLoader~loadScript(path)
        return .FaultControllerLoader~loadFile(path, .nil, args)
      end
    end
  end
  msg = "Fault controller not found by name:" name ,
        "- searched:" searched
  raise syntax 98.948 array (msg)
::method loadScript class
  /* A .ctl script: one rule per line, # comments.
   *   when <kind> [target <pat>] [operation <op>]
   *        [occurrence <n> | every <n> | afterBytes <n>]
   *        [once | times <n>] fail <faultName> [faultArg]
   *   arm-next <kind> [target <pat>] fail <faultName> [faultArg]
   * Parse errors name the file and line. */
  use arg path
  if SysFileExists(path) = 0 then do
    msg = "Fault controller script not found:" path
    raise syntax 98.948 array (msg)
  end
  controller = .FaultController~new
  controller~name = filespec("N", path)
  stream = .stream~new(path)
  stream~open("read")
  lines = stream~arrayIn
  stream~close
  lineNo = 0
  do line over lines
    lineNo = lineNo + 1
    text = line~strip
    if text = "" | text~left(1) = "#" then iterate
    problem = .FaultControllerLoader~tryParseScriptLine(controller, text)
    if problem \= "" then do
      msg = "Fault controller script" path "line" lineNo ":" ,
            problem "- ["text"]"
      raise syntax 98.948 array (msg)
    end
  end
  return controller
::method tryParseScriptLine class private
  use arg controller, text
  signal on syntax name parseFailed
  .FaultControllerLoader~parseScriptLine(controller, text)
  return ""
  parseFailed:
    return condition("O")~message
::method parseScriptLine class private
  use arg controller, text
  words = text~makeArray(" ")
  verb = words[1]~lower
  if verb \= "when", verb \= "arm-next" then do
    msg = "expected when or arm-next, found" words[1]
    raise syntax 98.948 array (msg)
  end
  if words~items < 2 then do
    msg = "missing kind"
    raise syntax 98.948 array (msg)
  end
  kind = words[2]
  target = "*"
  operation = "*"
  occurrence = 0
  every = 0
  afterBytes = -1
  times = 0
  faultName = ""
  faultArg = ""
  i = 3
  do while i <= words~items
    word = words[i]~lower
    select
      when word = "target" then do
        target = words[i + 1]
        i = i + 2
      end
      when word = "operation" then do
        operation = words[i + 1]
        i = i + 2
      end
      when word = "occurrence" then do
        occurrence = words[i + 1]
        i = i + 2
      end
      when word = "every" then do
        every = words[i + 1]
        i = i + 2
      end
      when word = "afterbytes" then do
        afterBytes = words[i + 1]
        i = i + 2
      end
      when word = "once" then do
        times = 1
        i = i + 1
      end
      when word = "times" then do
        times = words[i + 1]
        i = i + 2
      end
      when word = "fail" then do
        faultName = words[i + 1]
        if i + 2 <= words~items then faultArg = words[i + 2]
        i = words~items + 1
      end
      otherwise do
        msg = "unknown script word" words[i]
        raise syntax 98.948 array (msg)
      end
    end
  end
  if faultName = "" then do
    msg = "missing fail <faultName>"
    raise syntax 98.948 array (msg)
  end
  fault = .FaultController~faultByName(faultName, faultArg)
  if verb = "arm-next" then do
    options = .Directory~new
    options~target = target
    options~operation = operation
    controller~armNext(kind, fault, options)
  end
  else do
    rule = controller~when(kind)~target(target)~operation(operation)
    if occurrence > 0 then rule~onOccurrence(occurrence)
    if every > 0 then rule~every(every)
    if afterBytes >= 0 then rule~afterBytes(afterBytes)
    if times = 1 then rule~once
    else if times > 1 then rule~times(times)
    rule~fail(fault)
  end


::class FaultSecurityManager public
/* The special security manager.  Construct with a provided fault
 * injector or fault controller: an instance, or a class
 * (instantiated with no arguments).  Or construct with a plan and
 * load a controller later with loadController(source, className,
 * args), where source is a class, instance, .ctl script path,
 * .cls/.rex file path, or a bare controller name.
 * Options directory: wrapStdio (default .true), trace (a stream to
 * write ledger lines to, default .nil).
 */
::method init
  expose injector ledger counts totals streamCache wrapStdio trace seq closingForFault liveObjects
  use arg injector, options = .nil
  closingForFault = .false
  if injector~isA(.Class) then injector = injector~new
  ledger = .Array~new
  counts = .Directory~new
  totals = .Directory~new
  streamCache = .Directory~new
  liveObjects = .Directory~new
  wrapStdio = .true
  trace = .nil
  seq = 0
  if \options~isNil then do
    if options~hasEntry("WRAPSTDIO") then wrapStdio = options~wrapStdio
    if options~hasEntry("TRACE") then trace = options~trace
  end
  if injector~hasMethod("ONLOAD") then injector~onLoad(self)
::attribute injector get
::method controller
  expose injector
  return injector
::method loadController
  /* Load up a fault controller and make it the injector.  Returns
   * the controller, so the caller can arm faults and send live
   * commands while the program under test runs. */
  expose injector
  use arg source, className = .nil, args = .nil
  controller = .FaultControllerLoader~load(source, className, args)
  injector = controller
  if controller~hasMethod("ONLOAD") then controller~onLoad(self)
  return controller
::method armNext
  expose injector
  use arg kind, fault, options = .nil
  if \injector~hasMethod("ARMNEXT") then do
    msg = "Loaded injector" injector~class~id ,
          "cannot arm faults live; load a FaultController"
    raise syntax 98.948 array (msg)
  end
  return injector~armNext(kind, fault, options)
::method raiseNext
  forward message "ARMNEXT"
::method controllerCommand
  /* Not "command": that name is the COMMAND security checkpoint. */
  expose injector
  use arg text
  if \injector~hasMethod("COMMAND") then do
    msg = "Loaded injector" injector~class~id ,
          "takes no live commands; load a FaultController"
    raise syntax 98.948 array (msg)
  end
  return injector~command(text)
::method closeLive
  /* Really close live socket/stream objects the manager has seen
   * whose target matches the pattern, at once, from whatever
   * thread asks.  This is how a controller unblocks a program
   * parked in recv/accept.  Returns how many were closed. */
  expose liveObjects
  use arg pattern = "*"
  closed = 0
  do key over liveObjects
    entry = liveObjects[key]
    if .FaultRule~matchTarget(pattern, entry~target) | ,
       .FaultRule~wildcard(pattern~upper, key) then do
      self~closeObjectQuietly(entry~object)
      closed = closed + 1
    end
  end
  return closed
::attribute ledger get
::method injectedCount
  expose ledger
  n = 0
  do entry over ledger
    if entry~decision \= "pass" then n = n + 1
  end
  return n
::method reset
  expose ledger counts totals seq liveObjects
  ledger = .Array~new
  counts = .Directory~new
  totals = .Directory~new
  liveObjects = .Directory~new
  seq = 0
::method streamFor
  /* Cached FaultStream for a name, so BIF calls and .stdout share
   * state and byte budgets with each other. */
  expose streamCache
  use arg name
  key = self~targetKey(name)
  if streamCache~hasEntry(key) then return streamCache[key]
  stream = .FaultStream~new(name, self)
  streamCache[key] = stream
  return stream
::method targetKey
  use arg target
  t = target~string
  if t~pos("/") = 0, t~pos("\") = 0, t~pos(":") = 0 then do
    if t~upper = "STDIN" | t~upper = "STDOUT" | t~upper = "STDERR" ,
      then return t~upper
    t = directory() || "/" || t
  end
  return t~upper
::method decide
  /* Fill occurrence/byte counters, ask the injector, ledger the
   * decision, update byte totals, return the fault or .nil.
   * A delay fault is slept here and then treated as a pass. */
  expose injector ledger counts totals trace seq liveObjects
  use arg event
  countKey = event~kind~upper || "|" || event~operation~upper || "|" ,
             || event~targetKey
  occurrence = 1
  if counts~hasEntry(countKey) then occurrence = counts[countKey] + 1
  counts[countKey] = occurrence
  event~occurrence = occurrence
  totalKey = event~kind~upper || "|" || event~targetKey
  bytesBefore = 0
  if totals~hasEntry(totalKey) then bytesBefore = totals[totalKey]
  event~bytesBefore = bytesBefore
  if \event~object~isNil then do
    liveEntry = .Directory~new
    liveEntry~object = event~object
    liveEntry~target = event~target
    liveObjects[event~targetKey] = liveEntry
  end
  fault = injector~decide(event)
  seq = seq + 1
  entry = .Directory~new
  entry~seq = seq
  entry~kind = event~kind
  entry~alias = event~alias
  entry~operation = event~operation
  entry~target = event~target
  entry~occurrence = occurrence
  entry~bytesBefore = bytesBefore
  entry~bytesAttempted = event~bytesAttempted
  if fault~isNil then entry~decision = "pass"
  else entry~decision = fault~action
  if \fault~isNil, fault~hasEntry("MESSAGE") then ,
    entry~message = fault~message
  else entry~message = ""
  ledger~append(entry)
  if \trace~isNil then trace~lineout( ,
    "#"seq event~kind event~operation event~target ,
    "occ="occurrence "bytes="bytesBefore"+"event~bytesAttempted ,
    "->" entry~decision entry~message)
  if fault~isNil then do
    totals[totalKey] = bytesBefore + event~bytesAttempted
    return .nil
  end
  if fault~action = "delay" then do
    call SysSleep fault~value / 1000
    totals[totalKey] = bytesBefore + event~bytesAttempted
    return .nil
  end
  /* Work out the allowed prefix for partial faults. */
  allowed = 0
  if fault~hasEntry("PARTIAL") then allowed = fault~partial
  else if fault~hasEntry("AFTERBYTES") then ,
    allowed = fault~afterBytes - bytesBefore
  if allowed < 0 then allowed = 0
  if allowed > event~bytesAttempted then allowed = event~bytesAttempted
  fault~allowedBytes = allowed
  select
    when fault~action = "partialNotready" | ,
         fault~action = "partialReturn" then ,
      totals[totalKey] = bytesBefore + allowed
    when fault~action = "corrupt" then ,
      totals[totalKey] = bytesBefore + event~bytesAttempted
    when fault~action = "truncate", event~kind = "stream.write" then ,
      totals[totalKey] = bytesBefore + ,
        min(fault~value, event~bytesAttempted)
    otherwise nop
  end
  return fault
::method newEvent
  use arg kind, operation, target
  event = .Directory~new
  event~kind = kind
  event~alias = ""
  event~operation = operation
  event~target = target~string
  event~targetKey = self~targetKey(target)
  event~occurrence = 0
  event~bytesBefore = 0
  event~bytesAttempted = 0
  event~arguments = .nil
  event~data = .nil
  event~checkpoint = ""
  event~info = .nil
  event~stream = .nil
  event~object = .nil
  return event
/* NOTE on raising: RAISE raises in the immediate sender only, and
 * if that sender has no trap the condition is dropped and the sender
 * continues.  A helper method that raises on behalf of charout would
 * therefore inject nothing.  Every checkpoint method and every
 * FaultStream method below raises in its own body, on purpose. */

/* --- security manager checkpoints --- */

::method call
  use arg info
  name = info~name~upper
  event = self~newEvent("call", name, name)
  event~checkpoint = "CALL"
  event~info = info
  event~arguments = info~arguments
  select
    when name = "SOCKSEND" then event~alias = "socket.send"
    when name = "SOCKRECV" | name = "SOCKRECVFROM" then ,
      event~alias = "socket.recv"
    when name = "SOCKCONNECT" then event~alias = "socket.connect"
    when name = "SOCKCLOSE" | name = "SOCKSHUTDOWN" then ,
      event~alias = "socket.close"
    when name = "SOCKACCEPT" then event~alias = "socket.accept"
    when name = "SOCKBIND" then event~alias = "socket.bind"
    when name = "SOCKLISTEN" then event~alias = "socket.listen"
    otherwise nop
  end
  if event~alias \= "", info~arguments~items >= 1 then do
    /* Socket rules target the handle; byte rules count payload. */
    event~target = info~arguments[1]~string
    event~targetKey = "SOCKET:" || event~target
    if name = "SOCKSEND", info~arguments~items >= 2 then do
      event~data = info~arguments[2]~string
      event~bytesAttempted = event~data~length
    end
    if name = "SOCKRECV", info~arguments~items >= 3 then ,
      event~bytesAttempted = info~arguments[3]
  end
  fault = self~decide(event)
  if fault~isNil then return .false
  select
    when fault~action = "return" then do
      info~result = fault~value
      return .true
    end
    when fault~action = "drop" then do
      info~result = ""
      return .true
    end
    when fault~action = "socketClosed" then do
      if info~arguments~items >= 1 then ,
        self~closeSocketHandle(info~arguments[1])
      info~result = -1
      return .true
    end
    when fault~action = "partialNotready" | fault~action = "notready" ,
      then do
      /* A full disk under a socket-shaped call is a -1, not a
       * condition: that is the shape RxSock programs already check. */
      info~result = -1
      return .true
    end
    when fault~action = "syntax" then do
        raiseCode = 98.948
        if fault~hasEntry("CODE") then raiseCode = fault~code
        raise syntax (raiseCode) array (fault~message)
      end
    otherwise do
      msg = "Fault action" fault~action "makes no sense at CALL" name
      raise syntax 98.948 array (msg)
    end
  end
  return .true
::method closeSocketHandle private
  use arg handle
  signal on syntax name cannot
  call RxFuncAdd "SockLoadFuncs", "rxsock", "SockLoadFuncs"
  call SockLoadFuncs
  call SockClose handle
  return
  cannot:
    return
::method command
  expose streamName
  raiseReturn = "ERROR:28"
  use arg info
  event = self~newEvent("command", info~address~upper, info~command)
  event~checkpoint = "COMMAND"
  event~info = info
  fault = self~decide(event)
  if fault~isNil then return .false
  select
    when fault~action = "commandFailure" then do
      info~rc = fault~value
      info~failure = .true
      return .true
    end
    when fault~action = "commandError" then do
      info~rc = fault~value
      info~error = .true
      return .true
    end
    when fault~action = "return" then do
      info~rc = fault~value
      return .true
    end
    when fault~action = "drop" then do
      info~rc = 0
      return .true
    end
    when fault~action = "syntax" then do
        raiseCode = 98.948
        if fault~hasEntry("CODE") then raiseCode = fault~code
        raise syntax (raiseCode) array (fault~message)
      end
    otherwise do
      msg = "Fault action" fault~action "makes no sense at COMMAND"
      raise syntax 98.948 array (msg)
    end
  end
  return .true
::method stream
  /* BIF stream-name resolution: substitute a FaultStream so the
   * BIF's read/write consults the injector. */
  use arg info
  info~stream = self~streamFor(info~name)
  return .true
::method requires
  use arg info
  event = self~newEvent("requires", "REQUIRES", info~name)
  event~checkpoint = "REQUIRES"
  event~info = info
  fault = self~decide(event)
  if \fault~isNil then do
    select
      when fault~action = "substitute" | fault~action = "return" then ,
        info~name = fault~value
      when fault~action = "syntax" then do
        raiseCode = 98.948
        if fault~hasEntry("CODE") then raiseCode = fault~code
        raise syntax (raiseCode) array (fault~message)
      end
      otherwise do
        msg = "Fault action" fault~action "makes no sense at REQUIRES"
        raise syntax 98.948 array (msg)
      end
    end
  end
  /* Propagate into the loaded program where the checkpoint fires.
   * For ::REQUIRES in a file loaded with Routine~newFile it does not
   * fire (load happens before attach); FaultRunner's attachImports
   * covers that route. */
  info~securitymanager = self
  return .true
::method local
  expose wrapStdio
  use arg info
  name = info~name~upper
  if name = "FAULTSTREAM" | name = "FAULTMANAGER" then return .false
  event = self~newEvent("local", name, name)
  event~checkpoint = "LOCAL"
  event~info = info
  fault = self~decide(event)
  if \fault~isNil then do
    select
      when fault~action = "substitute" | fault~action = "return" then do
        info~result = fault~value
        return .true
      end
      when fault~action = "syntax" then do
        raiseCode = 98.948
        if fault~hasEntry("CODE") then raiseCode = fault~code
        raise syntax (raiseCode) array (fault~message)
      end
      otherwise do
        msg = "Fault action" fault~action "makes no sense at LOCAL"
        raise syntax 98.948 array (msg)
      end
    end
  end
  if wrapStdio, (name = "STDIN" | name = "STDOUT" | name = "STDERR") ,
    then do
    info~result = self~streamFor(name)
    return .true
  end
  return .false
::method environment
  use arg info
  name = info~name~upper
  event = self~newEvent("environment", name, name)
  event~checkpoint = "ENVIRONMENT"
  event~info = info
  fault = self~decide(event)
  if fault~isNil then return .false
  select
    when fault~action = "substitute" | fault~action = "return" then do
      info~result = fault~value
      return .true
    end
    when fault~action = "syntax" then do
        raiseCode = 98.948
        if fault~hasEntry("CODE") then raiseCode = fault~code
        raise syntax (raiseCode) array (fault~message)
      end
    otherwise do
      msg = "Fault action" fault~action "makes no sense at ENVIRONMENT"
      raise syntax 98.948 array (msg)
    end
  end
  return .false
::method method
  /* Only protected methods reach here; that is the stock limit.
   * With protectClasses, imported classes such as Socket are marked
   * protected so their methods reach here from the program under
   * test, and socket.* rules apply to them as they do to RxSock. */
  expose closingForFault
  use arg info
  if closingForFault then return .false
  name = info~name~upper
  event = self~newEvent("method", name, info~object~string)
  event~checkpoint = "METHOD"
  event~info = info
  event~arguments = info~arguments
  event~object = info~object
  if info~object~class~id~upper = "SOCKET" then do
    event~target = "socket#" || info~object~identityHash
    event~targetKey = event~target~upper
    select
      when name = "SEND" then do
        event~alias = "socket.send"
        if info~arguments~items >= 1 then do
          event~data = info~arguments[1]~string
          event~bytesAttempted = event~data~length
        end
      end
      when name = "RECV" | name = "RECVFROM" then do
        event~alias = "socket.recv"
        if info~arguments~items >= 1 then ,
          event~bytesAttempted = info~arguments[1]
      end
      when name = "CONNECT" then event~alias = "socket.connect"
      when name = "CLOSE" then event~alias = "socket.close"
      when name = "ACCEPT" then event~alias = "socket.accept"
      when name = "BIND" then event~alias = "socket.bind"
      when name = "LISTEN" then event~alias = "socket.listen"
      otherwise nop
    end
  end
  fault = self~decide(event)
  if fault~isNil then return .false
  select
    when fault~action = "return" | fault~action = "substitute" then do
      info~result = fault~value
      return .true
    end
    when fault~action = "socketClosed" then do
      self~closeObjectQuietly(info~object)
      info~result = self~socketFailureResult(name)
      return .true
    end
    when fault~action = "partialNotready" | fault~action = "notready" ,
      then do
      info~result = self~socketFailureResult(name)
      return .true
    end
    when fault~action = "drop" then do
      if name = "SEND" then info~result = event~bytesAttempted
      else info~result = self~socketFailureResult(name)
      return .true
    end
    when fault~action = "syntax" then do
        raiseCode = 98.948
        if fault~hasEntry("CODE") then raiseCode = fault~code
        raise syntax (raiseCode) array (fault~message)
      end
    otherwise do
      msg = "Fault action" fault~action "makes no sense at METHOD" name
      raise syntax 98.948 array (msg)
    end
  end
  return .false
::method socketFailureResult private
  use arg name
  if name = "RECV" | name = "RECVFROM" | name = "ACCEPT" then ,
    return .nil
  return -1
::method closeObjectQuietly private
  expose closingForFault
  use arg object
  signal on syntax name done
  signal on notready name done
  closingForFault = .true
  r = object~close
  closingForFault = .false
  return
  done:
    closingForFault = .false
    return
::method unknown
  /* Any future checkpoint: allow, and say nothing. */
  return .false


::class FaultStream subclass stream public
/* A .stream that consults the injector.  Subclassing .stream keeps
 * isA(.stream) true and inherits every method not overridden here
 * (seek, position, supplier, say, ...), which therefore cannot be
 * faulted in v0.1.  Constructed by the manager (BIF/.stdout route),
 * by the runner's .faultstream rewrite, or directly by a cooperative
 * program: .FaultStream~new(name) picks the manager up from
 * .local["FAULTMANAGER"] when the runner seeded it.
 */
::method init
  expose mgr streamName
  use arg name, mgr = .nil
  streamName = name~string
  if mgr~isNil, .local~hasEntry("FAULTMANAGER") then ,
    mgr = .local["FAULTMANAGER"]
  forward class (super) arguments (name) continue
::method faultEvent private
  expose mgr streamName
  use arg kind, operation, bytesAttempted = 0, data = .nil
  if mgr~isNil then return .nil
  event = mgr~newEvent(kind, operation, streamName)
  event~bytesAttempted = bytesAttempted
  event~data = data
  event~stream = self
  event~object = self
  return mgr~decide(event)
/* Raising is inlined in each method below: see the note above the
 * checkpoints.  A raiseHere helper would raise in charout, charout
 * has no trap, and the fault would vanish. */
::method flipFirst private
  use arg data
  if data~length = 0 then return data
  byte = data~left(1)~c2d
  if byte // 2 = 0 then flipped = byte + 1
  else flipped = byte - 1
  return flipped~d2c || data~substr(2)

::method open
  expose streamName
  raiseReturn = "ERROR:28"
  use arg options = .nil
  fault = self~faultEvent("stream.open", "OPEN")
  if \fault~isNil then do
    select
      when fault~action = "return" then return fault~value
      when fault~action = "drop" then return "READY:"
      otherwise do
        if fault~action = "syntax" then do
          raiseCode = 98.948
          if fault~hasEntry("CODE") then raiseCode = fault~code
          raise syntax (raiseCode) array (fault~message)
        end
        raise notready description (streamName) additional (self) return (raiseReturn)
      end
    end
  end
  if options~isNil then return self~open:super
  return self~open:super(options)
::method close
  expose streamName
  raiseReturn = "ERROR:28"
  fault = self~faultEvent("stream.close", "CLOSE")
  if \fault~isNil then do
    if fault~action = "return" then return fault~value
    if fault~action = "drop" then return "READY:"
    if fault~hasEntry("AFTERCLOSE"), fault~afterClose then do
      closeResult = self~close:super
      do
        if fault~action = "syntax" then do
          raiseCode = 98.948
          if fault~hasEntry("CODE") then raiseCode = fault~code
          raise syntax (raiseCode) array (fault~message)
        end
        raise notready description (streamName) additional (self) return (raiseReturn)
      end
    end
    do
        if fault~action = "syntax" then do
          raiseCode = 98.948
          if fault~hasEntry("CODE") then raiseCode = fault~code
          raise syntax (raiseCode) array (fault~message)
        end
        raise notready description (streamName) additional (self) return (raiseReturn)
      end
  end
  return self~close:super
::method query
  expose streamName
  raiseReturn = ""
  use arg what
  fault = self~faultEvent("stream.query", "QUERY")
  if \fault~isNil then do
    if fault~action = "return" | fault~action = "substitute" then ,
      return fault~value
    do
        if fault~action = "syntax" then do
          raiseCode = 98.948
          if fault~hasEntry("CODE") then raiseCode = fault~code
          raise syntax (raiseCode) array (fault~message)
        end
        raise notready description (streamName) additional (self) return (raiseReturn)
      end
  end
  return self~query:super(what)
::method chars
  expose streamName
  raiseReturn = 0
  fault = self~faultEvent("stream.query", "CHARS")
  if \fault~isNil then do
    if fault~action = "return" then return fault~value
    do
        if fault~action = "syntax" then do
          raiseCode = 98.948
          if fault~hasEntry("CODE") then raiseCode = fault~code
          raise syntax (raiseCode) array (fault~message)
        end
        raise notready description (streamName) additional (self) return (raiseReturn)
      end
  end
  return self~chars:super
::method lines
  expose streamName
  raiseReturn = 0
  fault = self~faultEvent("stream.query", "LINES")
  if \fault~isNil then do
    if fault~action = "return" then return fault~value
    do
        if fault~action = "syntax" then do
          raiseCode = 98.948
          if fault~hasEntry("CODE") then raiseCode = fault~code
          raise syntax (raiseCode) array (fault~message)
        end
        raise notready description (streamName) additional (self) return (raiseReturn)
      end
  end
  return self~lines:super
::method command
  use arg cmd
  fault = self~faultEvent("stream.command", cmd~word(1)~upper)
  if \fault~isNil then do
    if fault~action = "return" then return fault~value
    if fault~action = "drop" then return "READY:"
    do
        if fault~action = "syntax" then do
          raiseCode = 98.948
          if fault~hasEntry("CODE") then raiseCode = fault~code
          raise syntax (raiseCode) array (fault~message)
        end
        raise notready description (streamName) additional (self) return (raiseReturn)
      end
  end
  return self~command:super(cmd)

::method charout
  expose streamName
  raiseReturn = 0
  use arg data = "", pos = .nil
  raiseReturn = data~length
  fault = self~faultEvent("stream.write", "CHAROUT", data~length, data)
  if fault~isNil then do
    if pos~isNil then return self~charout:super(data)
    return self~charout:super(data, pos)
  end
  select
    when fault~action = "partialNotready" | ,
         fault~action = "partialReturn" then do
      prefix = data~left(fault~allowedBytes)
      if prefix~length > 0 then do
        if pos~isNil then r = self~charout:super(prefix)
        else r = self~charout:super(prefix, pos)
        self~flushQuietly
      end
      if fault~action = "partialReturn" then return fault~value
      raiseReturn = data~length - fault~allowedBytes
      do
        if fault~action = "syntax" then do
          raiseCode = 98.948
          if fault~hasEntry("CODE") then raiseCode = fault~code
          raise syntax (raiseCode) array (fault~message)
        end
        raise notready description (streamName) additional (self) return (raiseReturn)
      end
    end
    when fault~action = "return" then return fault~value
    when fault~action = "drop" then return 0
    when fault~action = "corrupt" then do
      if pos~isNil then return self~charout:super(self~flipFirst(data))
      return self~charout:super(self~flipFirst(data), pos)
    end
    when fault~action = "truncate" then do
      piece = data~left(fault~value)
      if pos~isNil then return self~charout:super(piece)
      return self~charout:super(piece, pos)
    end
    when fault~action = "socketClosed" then do
      self~closeQuietly
      do
        if fault~action = "syntax" then do
          raiseCode = 98.948
          if fault~hasEntry("CODE") then raiseCode = fault~code
          raise syntax (raiseCode) array (fault~message)
        end
        raise notready description (streamName) additional (self) return (raiseReturn)
      end
    end
    otherwise do
        if fault~action = "syntax" then do
          raiseCode = 98.948
          if fault~hasEntry("CODE") then raiseCode = fault~code
          raise syntax (raiseCode) array (fault~message)
        end
        raise notready description (streamName) additional (self) return (raiseReturn)
      end
  end
::method lineout
  expose streamName
  raiseReturn = 1
  use arg data = .nil, line = .nil
  if data~isNil then payload = ""
  else payload = data
  /* Native lineout appends a line end; count it. */
  fault = self~faultEvent("stream.write", "LINEOUT", ,
                          payload~length + 1, payload)
  if fault~isNil then do
    if data~isNil then return self~lineout:super
    if line~isNil then return self~lineout:super(data)
    return self~lineout:super(data, line)
  end
  select
    when fault~action = "partialNotready" | ,
         fault~action = "partialReturn" then do
      prefix = payload~left(min(fault~allowedBytes, payload~length))
      if prefix~length > 0 then do
        r = self~charout:super(prefix)
        self~flushQuietly
      end
      if fault~action = "partialReturn" then return fault~value
      do
        if fault~action = "syntax" then do
          raiseCode = 98.948
          if fault~hasEntry("CODE") then raiseCode = fault~code
          raise syntax (raiseCode) array (fault~message)
        end
        raise notready description (streamName) additional (self) return (raiseReturn)
      end
    end
    when fault~action = "return" then return fault~value
    when fault~action = "drop" then return 0
    when fault~action = "corrupt" then ,
      return self~lineout:super(self~flipFirst(payload))
    when fault~action = "truncate" then ,
      return self~lineout:super(payload~left(fault~value))
    when fault~action = "socketClosed" then do
      self~closeQuietly
      do
        if fault~action = "syntax" then do
          raiseCode = 98.948
          if fault~hasEntry("CODE") then raiseCode = fault~code
          raise syntax (raiseCode) array (fault~message)
        end
        raise notready description (streamName) additional (self) return (raiseReturn)
      end
    end
    otherwise do
        if fault~action = "syntax" then do
          raiseCode = 98.948
          if fault~hasEntry("CODE") then raiseCode = fault~code
          raise syntax (raiseCode) array (fault~message)
        end
        raise notready description (streamName) additional (self) return (raiseReturn)
      end
  end
::method arrayOut
  expose streamName
  raiseReturn = 0
  use arg array, start = 1, count = .nil
  if count~isNil then count = array~items - start + 1
  total = 0
  do i = start to start + count - 1
    total = total + array[i]~string~length + 1
  end
  raiseReturn = count
  fault = self~faultEvent("stream.write", "ARRAYOUT", total)
  if fault~isNil then return self~arrayOut:super(array, start, count)
  select
    when fault~action = "partialNotready" | ,
         fault~action = "partialReturn" then do
      budget = fault~allowedBytes
      writtenLines = 0
      do i = start to start + count - 1
        line = array[i]~string
        if budget >= line~length + 1 then do
          r = self~lineout:super(line)
          budget = budget - line~length - 1
          writtenLines = writtenLines + 1
        end
        else do
          if budget > 0 then r = self~charout:super(line~left(budget))
          leave
        end
      end
      self~flushQuietly
      if fault~action = "partialReturn" then return fault~value
      raiseReturn = count - writtenLines
      do
        if fault~action = "syntax" then do
          raiseCode = 98.948
          if fault~hasEntry("CODE") then raiseCode = fault~code
          raise syntax (raiseCode) array (fault~message)
        end
        raise notready description (streamName) additional (self) return (raiseReturn)
      end
    end
    when fault~action = "return" then return fault~value
    when fault~action = "drop" then return 0
    otherwise do
        if fault~action = "syntax" then do
          raiseCode = 98.948
          if fault~hasEntry("CODE") then raiseCode = fault~code
          raise syntax (raiseCode) array (fault~message)
        end
        raise notready description (streamName) additional (self) return (raiseReturn)
      end
  end
::method flushQuietly private
  signal on syntax name done
  signal on notready name done
  r = self~command:super("flush")
  done:
    return
::method closeQuietly private
  signal on syntax name done
  signal on notready name done
  r = self~close:super
  done:
    return

::method charin
  expose streamName
  raiseReturn = ""
  use arg pos = .nil, len = .nil
  if len~isNil then attempted = 1
  else attempted = len
  fault = self~faultEvent("stream.read", "CHARIN", attempted)
  if \fault~isNil then do
    select
      when fault~action = "eof" then return ""
      when fault~action = "return" then return fault~value
      when fault~action = "socketClosed" then do
        self~closeQuietly
        do
        if fault~action = "syntax" then do
          raiseCode = 98.948
          if fault~hasEntry("CODE") then raiseCode = fault~code
          raise syntax (raiseCode) array (fault~message)
        end
        raise notready description (streamName) additional (self) return (raiseReturn)
      end
      end
      when fault~action = "corrupt" | fault~action = "truncate" then nop
      otherwise do
        if fault~action = "syntax" then do
          raiseCode = 98.948
          if fault~hasEntry("CODE") then raiseCode = fault~code
          raise syntax (raiseCode) array (fault~message)
        end
        raise notready description (streamName) additional (self) return (raiseReturn)
      end
    end
  end
  if pos~isNil, len~isNil then data = self~charin:super
  else if len~isNil then data = self~charin:super(pos)
  else data = self~charin:super(pos, len)
  if \fault~isNil then do
    if fault~action = "truncate" then data = data~left(fault~value)
    if fault~action = "corrupt" then data = self~flipFirst(data)
  end
  return data
::method linein
  expose streamName
  raiseReturn = ""
  use arg line = .nil, count = .nil
  /* Attempted bytes for a line are not known in advance; occurrence
   * rules are the reliable tool here. */
  fault = self~faultEvent("stream.read", "LINEIN", 1)
  if \fault~isNil then do
    select
      when fault~action = "eof" then return ""
      when fault~action = "return" then return fault~value
      when fault~action = "socketClosed" then do
        self~closeQuietly
        do
        if fault~action = "syntax" then do
          raiseCode = 98.948
          if fault~hasEntry("CODE") then raiseCode = fault~code
          raise syntax (raiseCode) array (fault~message)
        end
        raise notready description (streamName) additional (self) return (raiseReturn)
      end
      end
      when fault~action = "corrupt" | fault~action = "truncate" then nop
      otherwise do
        if fault~action = "syntax" then do
          raiseCode = 98.948
          if fault~hasEntry("CODE") then raiseCode = fault~code
          raise syntax (raiseCode) array (fault~message)
        end
        raise notready description (streamName) additional (self) return (raiseReturn)
      end
    end
  end
  if line~isNil, count~isNil then data = self~linein:super
  else if count~isNil then data = self~linein:super(line)
  else data = self~linein:super(line, count)
  if \fault~isNil then do
    if fault~action = "truncate" then data = data~left(fault~value)
    if fault~action = "corrupt" then data = self~flipFirst(data)
  end
  return data
::method arrayIn
  expose streamName
  raiseReturn = .Array~new
  use arg count = .nil
  fault = self~faultEvent("stream.read", "ARRAYIN", 1)
  if \fault~isNil then do
    select
      when fault~action = "eof" then return .Array~new
      when fault~action = "return" then return fault~value
      when fault~action = "corrupt" | fault~action = "truncate" then nop
      otherwise do
        if fault~action = "syntax" then do
          raiseCode = 98.948
          if fault~hasEntry("CODE") then raiseCode = fault~code
          raise syntax (raiseCode) array (fault~message)
        end
        raise notready description (streamName) additional (self) return (raiseReturn)
      end
    end
  end
  if count~isNil then data = self~arrayIn:super
  else data = self~arrayIn:super(count)
  if \fault~isNil, fault~action = "truncate" then do
    trimmed = .Array~new
    do i = 1 to min(fault~value, data~items)
      trimmed~append(data[i])
    end
    return trimmed
  end
  return data


::class FaultRunner public
/* Runs a program under a FaultSecurityManager.
 * Options: rewrite (default .true: .stream -> .faultstream in the
 * loaded source), attachImports (default .true), protectClasses
 * (array of imported class names to mark protected, irreversible
 * in-process; see the header), chdir (default
 * .false: run in the program file's directory, restoring after;
 * relative argument paths then resolve there, not in the caller's
 * directory).
 * Returns the program's exit/return value.  An unhandled condition
 * in the program propagates to the caller after cleanup, with
 * lastCondition holding its directory.
 */
::method init
  expose mgr lastRewriteCount lastAttachedCount lastProtectedCount lastCondition
  use arg mgr
  lastRewriteCount = 0
  lastAttachedCount = 0
  lastProtectedCount = 0
  lastCondition = .nil
::attribute lastRewriteCount get
::attribute lastAttachedCount get
::attribute lastProtectedCount get
::attribute lastCondition get
::method runFile
  expose mgr lastRewriteCount
  use arg path, argString = "", options = .nil
  rewrite = .true
  if \options~isNil, options~hasEntry("REWRITE") then ,
    rewrite = options~rewrite
  if rewrite then do
    lines = self~readLines(path)
    lines = self~rewriteSource(lines)
    routine = .Routine~new(path, lines)
  end
  else do
    lastRewriteCount = 0
    routine = .Routine~newFile(path)
  end
  return self~runRoutine(routine, argString, options, path)
::method runSource
  use arg name, lines, argString = "", options = .nil
  rewrite = .true
  if \options~isNil, options~hasEntry("REWRITE") then ,
    rewrite = options~rewrite
  if rewrite then lines = self~rewriteSource(lines)
  routine = .Routine~new(name, lines)
  return self~runRoutine(routine, argString, options, name)
::method readLines private
  use arg path
  stream = .stream~new(path)
  stream~open("read")
  lines = stream~arrayIn
  stream~close
  return lines
::method rewriteSource
  /* Token rewrite .stream -> .faultstream, outside strings and
   * comments.  Line count and line numbers are preserved.  Only the
   * .stream class token is rewritten in v0.1; .inputStream and
   * friends are not. */
  expose lastRewriteCount
  use arg lines
  out = .Array~new
  lastRewriteCount = 0
  inBlock = .false
  do line over lines
    built = ""
    i = 1
    quote = ""
    do while i <= line~length
      ch = line~substr(i, 1)
      pair = line~substr(i, 2)
      if inBlock then do
        built = built || ch
        if pair = "*/" then do
          built = built || "/"
          i = i + 2
          inBlock = .false
        end
        else i = i + 1
        iterate
      end
      if quote \= "" then do
        built = built || ch
        if ch = quote then do
          if line~substr(i + 1, 1) = quote then do
            built = built || quote
            i = i + 2
            iterate
          end
          quote = ""
        end
        i = i + 1
        iterate
      end
      if pair = "/*" then do
        inBlock = .true
        built = built || pair
        i = i + 2
        iterate
      end
      if pair = "--" then do
        built = built || line~substr(i)
        i = line~length + 1
        iterate
      end
      if ch = '"' | ch = "'" then do
        quote = ch
        built = built || ch
        i = i + 1
        iterate
      end
      if line~substr(i, 7)~upper = ".STREAM" then do
        prev = ""
        if built~length > 0 then prev = built~right(1)
        next = line~substr(i + 7, 1)
        prevOk = prev = "" | \prev~datatype("A") & prev \= "_" & prev \= "."
        nextOk = next = "" | \next~datatype("A") & next \= "_"
        if prevOk, nextOk then do
          built = built || ".faultstream"
          lastRewriteCount = lastRewriteCount + 1
          i = i + 7
          iterate
        end
      end
      built = built || ch
      i = i + 1
    end
    out~append(built)
  end
  return out
::method runRoutine private
  expose mgr lastAttachedCount lastProtectedCount lastCondition
  use arg routine, argString, options, path
  attachImports = .true
  attachOwn = .true
  protectClasses = .Array~new
  chdir = .false
  if \options~isNil then do
    if options~hasEntry("ATTACHIMPORTS") then ,
      attachImports = options~attachImports
    if options~hasEntry("ATTACHOWN") then ,
      attachOwn = options~attachOwn
    if options~hasEntry("PROTECTCLASSES") then ,
      protectClasses = options~protectClasses
    if options~hasEntry("CHDIR") then chdir = options~chdir
  end
  lastCondition = .nil
  attached = .Array~new
  protected = .Array~new
  oldDir = directory()
  hadStream = .local~hasEntry("FAULTSTREAM")
  hadManager = .local~hasEntry("FAULTMANAGER")
  oldStream = .nil
  oldManager = .nil
  if hadStream then oldStream = .local["FAULTSTREAM"]
  if hadManager then oldManager = .local["FAULTMANAGER"]
  .local["FAULTSTREAM"] = .FaultStream
  .local["FAULTMANAGER"] = mgr
  routine~setSecurityManager(mgr)
  visited = .Directory~new
  if attachOwn then ,
    self~attachPackage(routine~package, attached, visited, ,
                       protectClasses, protected, attachImports)
  else if attachImports then do
    do pkg over routine~package~importedPackages
      self~attachPackage(pkg, attached, visited, protectClasses, ,
                         protected, .true)
    end
  end
  lastAttachedCount = attached~items
  lastProtectedCount = protected~items
  if chdir then do
    dir = filespec("P", path)
    if dir \= "" then call directory dir
  end
  signal on any name trapped
  runResult = routine~call(argString)
  signal off any
  self~cleanup(attached, hadStream, oldStream, hadManager, oldManager, ,
               oldDir)
  return runResult
  trapped:
    lastCondition = condition("O")
    signal off any
    self~cleanup(attached, hadStream, oldStream, hadManager, ,
                 oldManager, oldDir)
    raise propagate
::method cleanup private
  use arg attached, hadStream, oldStream, hadManager, oldManager, oldDir
  do methodObject over attached
    methodObject~setSecurityManager
  end
  if hadStream then .local["FAULTSTREAM"] = oldStream
  else .local~remove("FAULTSTREAM")
  if hadManager then .local["FAULTMANAGER"] = oldManager
  else .local~remove("FAULTMANAGER")
  call directory oldDir
::method attachPackage private
  expose mgr
  use arg pkg, attached, visited, protectClasses, protected, recurseImports = .true
  key = pkg~name~string || "#" || pkg~identityHash
  if visited~hasEntry(key) then return
  visited[key] = .true
  if pkg~name~string~upper~pos("FAULTINJECT") > 0 then return
  classes = pkg~classes
  do name over classes
    cls = classes[name]
    /* methods(cls) = instance methods defined in cls;
     * instanceMethods(cls) = class methods.  Both, or socket.cls's
     * send (instance) and a library's poke (class) each escape. */
    do supplier over .array~of(cls~methods(cls), ,
                               cls~instanceMethods(cls))
      do while supplier~available
        methodObject = supplier~item
        methodObject~setSecurityManager(mgr)
        if protectClasses~hasItem(name~upper) then do
          methodObject~setProtected
          protected~append(methodObject)
        end
        attached~append(methodObject)
        supplier~next
      end
    end
  end
  do table over .array~of(pkg~routines, pkg~publicRoutines)
    do name over table
      routineObject = table[name]
      routineObject~setSecurityManager(mgr)
      attached~append(routineObject)
    end
  end
  if recurseImports then do
    do imported over pkg~importedPackages
      self~attachPackage(imported, attached, visited, protectClasses, ,
                         protected, .true)
    end
  end
