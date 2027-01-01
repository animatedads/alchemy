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
::method page class
  expose page
  if \var("PAGE") then page = .AndroidJsPage~new
  return page

::method undefined class
  expose undefined
  if \var("UNDEFINED") then undefined = .object~new
  return undefined

::method handler class
  use strict arg target, message
  return .AndroidJsHandler~new(target, message)

/* Wait up to SECONDS for an event of the page; .nil, or the event. */
::method nextEvent class
  use arg seconds = 0
  if self~native then return self~page~renderer~nextEvent(seconds)
  record = AndroidWebNext(trunc(seconds * 1000))
  if record == "" then return .nil
  return .AndroidJsEvent~new(self~page~renderer~handler, record)

/* Which renderer draws the dialogs: the page in the web view, or native Android
   views (oodnative.cls) when the environment has OOD_RENDERER=native.  The app's
   menu sets it; it is read once, when the first dialog is made. */
::method init class
  .local~alchemy.js = self          -- for a host that must clear up after a halted program
  /* ooDialog's reader of Windows resource files has to be there before the program's first
     line: a ResDialog asks for it before it asks for anything of the page, and oodWeb.cls has
     no place to ask a host for one.  Its first lines make .oodn and then look at .rexxInfo:
     until then .local has an entry of that name which is a method, and the one that first
     finds .oodn there gives it the reader and takes itself away.  It is the program's own
     thread that does it, so nothing depends on time.  (0.1-dev55 waited on a thread of its
     own, which now and then came too late: one run in six.)  */
  self~before = .local~entry("OODN")        -- (that of a program run before this one: not the one awaited)
  .local~setMethod("REXXINFO", .array~of("if .local~hasIndex('OODN') then .local~alchemy.js~giveReader", -
                                         "return .environment~rexxInfo"))

::attribute before class
::method giveReader class
  if .oodn == self~before then return
  .local~setMethod("REXXINFO")
  if .oodn~resourceProvider == .nil then .oodn~resourceProvider = .AndroidResources~new

::method native class
  expose native
  if \var("NATIVE") then native = (value("OOD_RENDERER", , "ENVIRONMENT")~upper == "NATIVE")
  return native

::method module_version class
  return "0.1-dev31"
::method module_lastChanged class
  return "2026-12-30"


/* The page: only its __ood is offered. */
::class AndroidJsPage public
::method init
  expose renderer
  if .js~native then renderer = .OodNativeRenderer~new
  else renderer = .AndroidOodRenderer~new
::attribute renderer get

::method "[]"
  expose renderer
  use strict arg name
  if name == "__ood" then do
    if .js~native then return renderer
    if AndroidWebEval("window.__ood ? '1' : '0'") == "1" then do
      -- (a page that was loaded before this interpreter started keeps its runtime: its events must come here)
      call AndroidWebEval "__oodAndroid.hook()"
      return renderer
    end
  end
  return .js~undefined

/* js.invokeStrict("eval", source): the runtime's source goes into the page. */
::method "js.invokeStrict"
  use strict arg function, source
  if function \== "eval" then raise syntax 98.900 array ("js.cls on Android offers only eval, not" function)
  if AndroidWebEval("__oodAndroid.load(" || AndroidJsString(source) || ")") \== "1" then
    raise syntax 98.900 array ("the ooDialog page runtime did not load in the web view")
  return "1"

::method module_version
  return "0.1-dev31"
::method module_lastChanged
  return "2026-12-30"


::class AndroidJsHandler public
::attribute target get
::attribute message get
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
::method dispatch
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
::attribute handler get

::method init
  expose handler
  handler = .nil

::method setHandler
  expose handler
  use strict arg handler
  return "1"

/* what the runtime has: oodWeb.cls asks before it uses a call that came later */
::method typeof
  use strict arg name
  return AndroidWebEval("__oodAndroid.kind(" || AndroidJsString(name) || ")")

::method unknown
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
::method literal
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
