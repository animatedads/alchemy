/*----------------------------------------------------------------------------*/
/* Copyright (c) 2026 Tom Dyer, Rasen Falcon, Alchemy project.                */
/* This program and the accompanying materials are made available under the   */
/* terms of the Common Public License v1.0 which accompanies this             */
/* distribution. A copy is also available at https://www.oorexx.org/license.html */
/*                                                                            */
/* Architecture: Tom Dyer.  Coding: Claude (Fable 5.2), 2026-12-30.           */
/*----------------------------------------------------------------------------*/
/* js.cls for ooDialog in the Android app's web view.
 *
 * oodWeb.cls (ooDialog/WASM) is written for ooRexx/WASM, where js.cls is
 * Josep Maria Blasco's bridge to the browser.  It uses four things of it
 * (the ooDialog Qt6 renderer's js.cls, by Claude (Opus 5.5), lists them, and
 * this file follows that one):
 *     .js~page["__ood"]               the renderer object
 *     .js~undefined                   "not loaded yet"
 *     .js~handler(target, message)    where the renderer's events go
 *     .js~nextEvent(seconds)          wait for one event; ~dispatch delivers it
 * and, when the renderer is not loaded yet, page~js.invokeStrict("eval", source)
 * with the page runtime's own source, which oodWeb.cls carries.
 *
 * Here the renderer is that same runtime, unchanged, in a web view.  Rexx is
 * native and outside the page: every call is one line of JavaScript, sent
 * with AndroidWebEval and answered as text; events are taken with
 * AndroidWebNext.  The page side is assets/web/oodbridge.js.  This is not a
 * general JavaScript bridge and offers nothing else of the real js.cls.
 */

::class "JS" public
/* Locks: a program's own thread asks for the page while another waits for events, so nothing
   here holds a lock while it calls anything (0.1-dev65: it ended programs with "Deadlock
   detected").  The page and the answer of ~native are made once, before any program runs. */
::method page class unguarded
  expose page
  return page

::method undefined class unguarded
  expose undefined
  return undefined

::method handler class unguarded
  use strict arg target, message
  return .AndroidJsHandler~new(target, message)

/* Wait up to SECONDS for an event of the page; .nil, or the event. */
::method nextEvent class unguarded
  use arg seconds = 0
  if self~native then return self~page~renderer~nextEvent(seconds)
  record = AndroidWebNext(trunc(seconds * 1000))
  if record == "" then return .nil
  return .AndroidJsEvent~new(self~page~renderer~handler, record)

/* Which renderer draws the dialogs: the page in the web view, or native Android
   views (oodnative.cls) when the environment has OOD_RENDERER=native.  The app's
   menu sets it; it is read once, when the first dialog is made. */
::method init class
  expose native undefined
  .local~alchemy.js = self          -- for a host that must clear up after a halted program
  native = (value("OOD_RENDERER", , "ENVIRONMENT")~upper == "NATIVE")
  undefined = .object~new
::method activate class              -- (every class of this file and of those it requires is there now)
  expose page
  page = .AndroidJsPage~new

/* The layer (0.44.0) asks its host for a reader of binary Windows resources when a program needs one. */
::method resourceProvider class unguarded
  return .AndroidResources~new

::method native class unguarded
  expose native
  return native

::method module_version class
  return "0.1-dev65"
::method module_lastChanged class
  return "2026-12-30"


/* The page: only its __ood is offered. */
::class AndroidJsPage public
::method init
  expose renderer
  if .js~native then renderer = .OodNativeRenderer~new
  else renderer = .AndroidOodRenderer~new
::attribute renderer get unguarded

::method "[]" unguarded
  expose renderer
  use strict arg name
  if name == "__ood" then do
    if .js~native then return renderer
    if AndroidWebEval("window.__ood ? '1' : '0'") == "1" then do
      -- (a page that was loaded before this interpreter started keeps its runtime: its events must come here)
      call AndroidWebEval "__oodAndroid.hook()"
      return renderer
    end
    return .js~undefined
  end
  /* another object that a program has put into the page, as ood3d's __ood3d: its functions can be called */
  if \.js~native then if AndroidWebEval("typeof window[" || AndroidJsString(name) || "] === 'object' ? '1' : '0'") == "1" then
    return .AndroidPageObject~new(name)
  return .js~undefined

/* js.invokeStrict("eval", source): the runtime's source goes into the page. */
::method "js.invokeStrict" unguarded
  use strict arg function, source
  if function \== "eval" then raise syntax 98.900 array ("js.cls on Android offers only eval, not" function)
  if AndroidWebEval("window.__ood ? '1' : '0'") == "1" then do      -- the runtime is there: this is a further script
    answer = AndroidWebEval("(function (s) { try { (0, eval)(s); return '1'; } catch (e) { return String(e && e.message || e); } })(" || AndroidJsString(source) || ")")
    if answer \== "1" then raise syntax 98.900 array ("the script failed in the web view:" answer)
    return "1"
  end
  if AndroidWebEval("__oodAndroid.load(" || AndroidJsString(source) || ")") \== "1" then
    raise syntax 98.900 array ("the ooDialog page runtime did not load in the web view")
  return "1"

::method module_version
  return "0.1-dev31"
::method module_lastChanged
  return "2026-12-30"


/* (lane game-mobile, REQ-00018713, Claude (Opus 5.6).)  An object of the page other than the runtime: a message is a call of its function of that name. */
::class AndroidPageObject public subclass AndroidOodRenderer
::method init
  expose name
  use strict arg name
  self~init:super
::method typeof unguarded
  expose name
  use strict arg member
  return AndroidWebEval("typeof window[" || AndroidJsString(name) || "][" || AndroidJsString(member) || "]")
::method unknown unguarded
  expose name
  use arg member, arguments
  list = .array~new
  if arguments~last \== .nil then do i = 1 to arguments~last
    if arguments~hasIndex(i) then list~append(self~literal(arguments[i]))
    else list~append("undefined")
  end
  answer = AndroidWebEval("(function (o, n, a) { try { var k = Object.keys(o).find(function (x) { return x.toUpperCase() === n.toUpperCase(); });" -
    "if (!k || typeof o[k] !== 'function') return '\x01the page object has no function ' + n;" -
    "var v = o[k].apply(o, a); return v === undefined || v === null ? '' : String(v); }" -
    "catch (e) { return '\x01' + (e && e.message || e); } })(window[" || AndroidJsString(name) || "]," || AndroidJsString(member) || ",[" || list~makeString("L", ",") || "])")
  if answer~left(1) == "01"x then raise syntax 98.900 array (name":" answer~substr(2))
  return answer
::method module_version
  return "0.1-dev31"
::method module_lastChanged
  return "2027-01-01"


::class AndroidJsHandler public
::attribute target get unguarded
::attribute message get unguarded
::method init
  expose target message
  use strict arg target, message
::method module_version
  return "0.1-dev31"
::method module_lastChanged
  return "2026-12-30"


::class AndroidJsEvent public
::method init
  expose handler fields
  use strict arg handler, record
  -- key, kind, id, code, then the extra, which keeps its own separators (a NOTIFY's parts)
  fs = "1F"x
  parse var record key (fs) kind (fs) id (fs) code (fs) extra
  fields = .array~of(key, kind, id, code, extra)
::method dispatch unguarded
  expose handler fields
  if handler == .nil then return
  handler~target~sendWith(handler~message, fields)
::method module_version
  return "0.1-dev31"
::method module_lastChanged
  return "2026-12-30"


/* The renderer: every message that is not one of its own goes to the page
 * runtime's function of that name (whatever its case), so a call a later
 * oodWeb.cls makes needs nothing new here. */
::class AndroidOodRenderer public
::attribute handler get unguarded

::method init
  expose handler
  handler = .nil

::method setHandler unguarded
  expose handler
  use strict arg handler
  return "1"

/* what the runtime has: oodWeb.cls asks before it uses a call that came later */
::method typeof unguarded
  use strict arg name
  return AndroidWebEval("__oodAndroid.kind(" || AndroidJsString(name) || ")")

::method unknown unguarded
  use arg name, arguments
  script = .mutableBuffer~new("__oodAndroid.call(")
  script~append(AndroidJsString(name), ",[")
  argumentCount = arguments~last
  if argumentCount == .nil then argumentCount = 0     -- (a call with no arguments: the array has no last index)
  do i = 1 to argumentCount
    if i > 1 then script~append(",")
    if arguments~hasIndex(i) then script~append(self~literal(arguments[i]))
    else script~append("undefined")
  end
  script~append("])")
  answer = AndroidWebEval(script~string)
  if answer~left(1) == "01"x then raise syntax 98.900 array ("ooDialog page:" answer~substr(2))
  return answer

/* a Rexx value as JavaScript source: a string, an array of them, or a table
 * of them (a StringTable or Directory becomes an object) */
::method literal unguarded
  use strict arg value
  if value~isA(.string) then return AndroidJsString(value)
  if value == .nil then return "null"
  out = .mutableBuffer~new
  if value~isA(.MapCollection) then do
    out~append("{")
    first = .true
    do index over value~allIndexes
      if \first then out~append(",")
      first = .false
      item = value[index]
      if item == .nil then item = ""
      out~append(AndroidJsString(index~string), ":", self~literal(item))
    end
    out~append("}")
    return out~string
  end
  if value~isA(.OrderedCollection) then do
    out~append("[")
    first = .true
    do item over value
      if \first then out~append(",")
      first = .false
      out~append(self~literal(item))
    end
    out~append("]")
    return out~string
  end
  return AndroidJsString(value~string)

::method module_version
  return "0.1-dev31"
::method module_lastChanged
  return "2026-12-30"

::routine AndroidWebEval public external "LIBRARY orxhost AndroidWebEval"
::routine AndroidWebNext public external "LIBRARY orxhost AndroidWebNext"
::routine AndroidJsString public external "LIBRARY orxhost AndroidJsString"

::requires "oodnative.cls"


/* Dialogs, menus and pictures kept in a Windows .dll, .exe or .res file: the reader is
   WinResources.cls (oorexx_win_resources v0.3, unchanged), loaded when one is asked for. */
::class AndroidResources
::method init
  expose reader
  reader = .nil
/* (each by its name: ooDialog looks for them with hasMethod) */
::method dialogTemplate unguarded;  forward to (self~reader)
::method menuTemplate unguarded;    forward to (self~reader)
::method resourceData unguarded;    forward to (self~reader)
::method reader unguarded
  expose reader
  if reader == .nil then
    reader = .context~package~loadPackage("WinResources.cls")~findClass("WinResourceProvider")~new
  return reader
