/* Rexxmas - a JavaScript engine written entirely in ooRexx.
   Idea originated by Gemini; architecture/invitation Tom Dyer;
   code Muse (Meta Muse). Christmas 2026.

   Usage from ooRexx:
     engine = .Rexxmas~new
     engine~run("console.log(1 + 2);")
     value = engine~eval("40 + 2")          -- a JS value object
     obj = engine~eval("({ greet: function(n) { return 'hi ' + n; } })")
     say obj~greet("tom")                   -- ooRexx message dispatch
     engine~registerHost("counter", .MyCounter~new)  -- host seam

   JS values are ooRexx objects with JS operator methods, so
   engine~value("5") + engine~value(3) is JS "53". Plain ooRexx
   "5" + jsValue is Rexx arithmetic; wrap first. See README. */

::class Rexxmas public
::constant module_version "0.9-dev24"
::constant module_lastChanged "2027-01-02"
::method init unguarded
  expose interp
  interp = .JSInterpreter~new

/* Room for the values of a script. Every step of a script makes short-lived
   objects; when the interpreter has little free memory it clears them away
   so often that three quarters of the time goes there. Asking for megabytes
   and giving them back leaves them free for this process.
   .Rexxmas~heapRoom("engine", 128): once per process for each purpose. */
::method heapRoom class unguarded
  use strict arg purpose, megabytes
  flag = "REXXMAS.HEAPROOM."purpose
  if megabytes < 1 | .local~hasIndex(flag) then return 0
  .local[flag] = megabytes
  pieces = .array~new(megabytes * 330)
  do i = 1 to megabytes * 330
    pieces[i] = right(i, 3000)
  end
  return megabytes

::method interpreter unguarded
  expose interp
  return interp

::method run unguarded
  expose interp
  use strict arg source
  return interp~run(source)

::method runSafe unguarded
  expose interp
  use strict arg source
  return interp~runSafe(source)

::method eval unguarded
  expose interp
  use strict arg source
  return interp~evalExpression(source)

::method value unguarded
  expose interp
  use strict arg o
  return interp~value(o)

::method registerHost unguarded
  expose interp
  use arg name, hostObj, protoArg = .nil
  return interp~registerHost(name, hostObj, protoArg)

/* The host object whose properties are global names too (a window). */
::method setGlobalDelegate unguarded
  expose interp
  use strict arg wrapped
  interp~setGlobalDelegate(wrapped)
  return self

/* Page scripts must not load modules from this computer's disk. */
::method setFilesystemModules unguarded
  expose interp
  use strict arg allowed
  interp~setFilesystemModules(allowed)
  return self

/* A global binding's JS value, or .nil. */
::method globalValue unguarded
  expose interp
  use strict arg name
  return interp~globalEnv~getOwn(name)

/* Wrap a host object (identity-cached) without registering a
   global name; optional prototype wrapper for instanceof. */
::method wrapHost unguarded
  expose interp
  use arg hostObj, protoArg = .nil
  return interp~wrapHost(hostObj, protoArg)

/* Call a JS function from ooRexx: event dispatch / callbacks.
   thisArg: JS value, host object, or .nil. args: Rexx array of
   Rexx/JS values. Returns a Rexx-converted value. */
::method callJS unguarded
  expose interp
  use arg func, thisArg = .nil, args = .nil
  return interp~callJS(func, thisArg, args)

::method callJSRaw unguarded
  expose interp
  use strict arg func, thisArg, args
  return interp~callJSRaw(func, thisArg, args)

/* callJS that never raises for a JS exception: returns a directory
   {status: "ok", value: ...} or {status: "error", message: ...,
   error: <JS value or .nil>}. Event dispatch and other host
   callbacks should use this (or catch syntax 93.900): an uncaught
   JS throw in a page handler must not kill the host process
   (Google "I'm Feeling Lucky" click, 22 Dec 2026). */
::method callJSSafe unguarded
  expose interp
  use arg func, thisArg = .nil, args = .nil
  signal on syntax name callJSError
  out = .directory~new
  out["status"] = "ok"
  out["value"] = interp~callJS(func, thisArg, args)
  return out
  callJSError:
  co = condition("O")
  out = .directory~new
  out["status"] = "error"
  out["error"] = .nil
  out["message"] = "uncaught JS exception"
  if co~hasIndex("ADDITIONAL") then do
    add = co["ADDITIONAL"]
    if add~isA(.array), add~items > 0 then do
      out["error"] = add[1]
      out["message"] = add[1]~string
    end
    else out["message"] = add~string
  end
  return out

/* Install a JSSecurityManager policy on the dispatch flow
   (callMethod/callFunction/UNKNOWN), or .nil to remove it.
   See JSSecurityManager in JSObject.cls. */
::method setSecurityManager unguarded
  expose interp
  use arg manager = .nil
  interp~setSecurityManager(manager)
  return self

::method securityManager unguarded
  expose interp
  return interp~securityManager

::method globalObject unguarded
  expose interp
  return interp~globalObject

::method drainEventLoop unguarded
  expose interp
  return interp~drainEventLoop
/* the same, but no new task begins once the scripts of this load or click have had
   that many seconds; 1 when tasks were left for that reason, they go on with the
   next drain. pageTime: how far the page's own time may go, in milliseconds */
::method drainEventLoopUntil unguarded
  expose interp
  use strict arg seconds, pageTime = 0
  interp~drainEventLoop(seconds, pageTime)
  return interp~pendingTimerCount > 0 & \interp~scriptsStopped & interp~timeUsed(seconds)

::method advanceTime unguarded
  expose interp
  use strict arg ms
  return interp~advanceTime(ms)

::method setPageClockRate unguarded
  /* milliseconds of work for one millisecond of performance.now(); 1 is the real clock */
  expose interp
  use strict arg rate
  interp~pageClockRate = rate
  return self

::method setTasksWait unguarded
  /* 1: runSafe runs a script and its microtasks; timers and messages wait for a drain */
  expose interp
  use strict arg yes
  interp~tasksWait = yes
  return self

::method setLoopMode unguarded
  expose interp
  use strict arg mode
  return interp~setLoopMode(mode)

::method unhandledRejections unguarded
  expose interp
  return interp~unhandledRejections

::method dispose unguarded
  expose interp
  return interp~dispose

/* Register host fetcher for JS fetch(): ooRexx object with
   fetch(directory) -> directory {status,statusText,headers,body},
   or a JSFunction. See JSPlatform.cls contract. */
::method registerFetcher unguarded
  expose interp
  use strict arg fetcher
  if interp~hasMethod("SETFETCHER") then return interp~setFetcher(fetcher)
  return .JSPlatform~setFetcher(interp, fetcher)

/* Module seams: define a string module, set resolver host object,
   load/run a module (returns JS Promise of namespace). */
::method defineModule unguarded
  expose interp
  use strict arg spec, source
  return interp~defineModule(spec, source)

::method setModuleResolver unguarded
  expose interp
  use strict arg resolver
  return interp~setModuleResolver(resolver)

::method loadModule unguarded
  expose interp
  use arg spec, referrer = ""
  return interp~loadModule(spec, referrer)

::method runModule unguarded
  expose interp
  use arg source, url = ""
  return interp~runModule(source, url)

/* WebSocket host seam: factory~connect(url, protocols, events)
   -> transport {send, close}; see JSExtra.cls contract. */
::method registerWebSocketFactory unguarded
  expose interp
  use strict arg factory
  return interp~registerHost("__rexxmasWebSocketFactory", factory)

/* Storage host seam: registerStorage("local"|"session", host)
   with storageGet/Set/Remove/Clear/Keys; see JSExtra.cls. */
::method registerStorage unguarded
  expose interp
  use strict arg name, host
  if name \= "local", name \= "session" then do
    raised = .array~of("registerStorage name must be local or session")
    raise syntax 93.900 additional (raised)
  end
  return interp~registerHost("__rexxmasStorage_"name, host)

/* Acceleration provider report (Foreign Runtime / fallbacks).
   Returns a directory {disabled, foreignPresent,
   foreignVersion, foreignDir, error, features}. */
::method accelerationInfo unguarded
  return .JSForeign~accelerationInfo

::method setOutput unguarded
  expose interp
  use strict arg sink
  interp~setOutput(sink)
  return self

::requires "JSForeign.cls"
::requires "JSValues.cls"
::requires "JSObject.cls"
::requires "JSLexer.cls"
::requires "JSParser.cls"
::requires "JSRegExp.cls"
::requires "JSInterpreter.cls"
::requires "JSCollections.cls"
::requires "JSPlatform.cls"
::requires "JSBuiltins.cls"
::requires "JSExtra.cls"
::requires "JSStandard.cls"
::requires "JSRound7.cls"
