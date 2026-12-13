/*----------------------------------------------------------------------------*/
/*                                                                            */
/* Copyright (c) 2026 Rexx Language Association. All rights reserved.         */
/*                                                                            */
/* This program and the accompanying materials are made available under       */
/* the terms of the Common Public License v1.0 which accompanies this         */
/* distribution. A copy is also available at the following address:           */
/* https://www.oorexx.org/license.html                                        */
/*                                                                            */
/* Redistribution and use in source and binary forms, with or                 */
/* without modification, are permitted provided that the following            */
/* conditions are met:                                                        */
/*                                                                            */
/* Redistributions of source code must retain the above copyright             */
/* notice, this list of conditions and the following disclaimer.              */
/* Redistributions in binary form must reproduce the above copyright          */
/* notice, this list of conditions and the following disclaimer in            */
/* the documentation and/or other materials provided with the distribution.   */
/*                                                                            */
/* Neither the name of Rexx Language Association nor the names                */
/* of its contributors may be used to endorse or promote products             */
/* derived from this software without specific prior written permission.      */
/*                                                                            */
/* THIS SOFTWARE IS PROVIDED BY THE COPYRIGHT HOLDERS AND CONTRIBUTORS        */
/* "AS IS" AND ANY EXPRESS OR IMPLIED WARRANTIES, INCLUDING, BUT NOT          */
/* LIMITED TO, THE IMPLIED WARRANTIES OF MERCHANTABILITY AND FITNESS          */
/* FOR A PARTICULAR PURPOSE ARE DISCLAIMED. IN NO EVENT SHALL THE COPYRIGHT   */
/* OWNER OR CONTRIBUTORS BE LIABLE FOR ANY DIRECT, INDIRECT, INCIDENTAL,      */
/* SPECIAL, EXEMPLARY, OR CONSEQUENTIAL DAMAGES (INCLUDING, BUT NOT LIMITED   */
/* TO, PROCUREMENT OF SUBSTITUTE GOODS OR SERVICES; LOSS OF USE, DATA,        */
/* OR PROFITS; OR BUSINESS INTERRUPTION) HOWEVER CAUSED AND ON ANY THEORY     */
/* OF LIABILITY, WHETHER IN CONTRACT, STRICT LIABILITY, OR TORT (INCLUDING    */
/* NEGLIGENCE OR OTHERWISE) ARISING IN ANY WAY OUT OF THE USE OF THIS         */
/* SOFTWARE, EVEN IF ADVISED OF THE POSSIBILITY OF SUCH DAMAGE.               */
/*                                                                            */
/*----------------------------------------------------------------------------*/
/*
 * JavaScript objects as Rexx objects, in ooRexx/WASM (browser and Node):
 *
 *    ::requires "js.cls"
 *    say .js~Math~max(3, 7)                      -- 7
 *    m = .js~Map~new; m~set("a", 1); say m~size  -- 1
 *    say .js~Object~keys(.js~newObject(d))~join  -- d: a Directory
 *    resp = .js~fetch("data.json")~await         -- a Promise, waited for
 *    fs = .js~require("node:fs")                 -- Node
 *
 * .js is the realm's globalThis (the Web Worker that runs ooRexx in the
 * browser, Node's main thread under Node); .js~page is the page's window in
 * the browser (the DOM):
 *
 *    doc = .js~page~document
 *    p = doc~createElement("p"); p~textContent = "Hola"; doc~body~appendChild(p)
 *
 * In the browser the page that runs ooRexx must grant each realm (run option
 * js: {worker: true, page: true}): it gives the program everything
 * JavaScript can do there.  Objects of different realms do not mix (an
 * argument must belong to the realm of the object that gets the message).
 *
 * Every JavaScript object, function, array or Promise is a .JSObject (by
 * reference, never copied).  Messages to it:
 *   o~name          property name; if it is a function, called with this = o
 *                   (but a constructor, Capitalized with a prototype, is
 *                   returned as is: .js~Map~new)
 *   o~name(a, b)    method name called with a, b
 *   o~name = v      property name set (it must exist; else o["name"] = v)
 Names are case-insensitive (ooRexx uppercases them); exact, with no guessing:
 *   o["name"]       property name; o[i] for an array's (or typed array's)
 *                   element i, from 1 as in a Rexx Array (o[1] is JavaScript's
 *                   o[0]); past the end, an array grows (.js~undefined, a
 *                   write appends), a typed array cannot (an error); a
 *                   list (NodeList...) keeps JavaScript's o[0]
 *   o["name"] = v   property name set (created if need be)
 *   o~at(i), o~put(v, i)   the same as o[i] and o[i] = v, as in Rexx's
 *                   collections (JavaScript's own Array at(): o~js.invokeStrict("at", i));
 *                   an array also answers ITEMS, SIZE, DIMENSION, DIMENSIONS
 *                   and HASINDEX as a Rexx Array
 *   o~js.invokeStrict("name", args...)   method name called; o~call(.nil, args...)
 *                   calls o itself (a function)
 * and o~new(args...) (new o(...)), o~await (a Promise's value; a rejection is
 * an error), o~js.typeOf, o~js.className, o~js.instanceOf(c), o~js.hasProperty("name"),
 * o~js.propertyNames (Object.keys), o~makeArray (DO x OVER o: the values of an
 * iterable, as JavaScript's for...of, so a Map's [key, value] pairs; an error
 * for anything else), o~supplier (DO WITH INDEX i ITEM v OVER o: a Map's keys
 * and values, an array's 1..n and items (as o[i]), a list's 0..n-1 (as its
 * o[i]), any other iterable's 1..n and values, any other object's own
 * properties), o~js.byteString (an ArrayBuffer's or typed array's bytes as a
 * Rexx string).  These names were
 * chosen not to hide common JavaScript ones (Map's get/set/has/keys, ...).
 * Methods of Rexx's Object (send, start, copy, run, request, ...) and at/put
 * are not passed on: use o~js.invokeStrict("send", x).
 *
 * Values: JavaScript strings, numbers and bigints come back as Rexx strings,
 * booleans as .LogicalWrapper~true and .LogicalWrapper~false (ooRexx's
 * logicalwrapper.cls: "1" and "0" for Rexx), null as .nil and
 * undefined as .js~undefined (one object, so
 * x == .js~undefined; a property that does not exist gives it, and
 * o~js.hasProperty("name") tells the two apart).  A number's text is what
 * ooRexx writes for x + 0 under NUMERIC DIGITS 17, on the shortest digits
 * (1E+17, 0.0000001, 1E-35; no .0), -0 is kept, and NaN and the infinities
 * are nan, +infinity and -infinity; .js~num reads them back (and NaN,
 * Infinity, -Infinity).  A Rexx number that does not fit a JavaScript
 * number (1E+999, 1E-999) is an error for .js~num and .js~box: a RangeError,
 * SYNTAX 98.900 in Rexx.  Rexx strings go as strings,
 * always (also "42"), and a .LogicalWrapper (any subclass: json.cls's
 * .JSONBoolean, yaml.cls's .YamlBoolean) as a boolean; .js~bool(x) is
 * .LogicalWrapper~of(x) (x a Rexx logical value), .js~true and .js~false
 * are .LogicalWrapper~true and .LogicalWrapper~false; .js~num(x),
 * .js~bigint(x), .js~bytes(x) (a Uint8Array), .js~undefined force a type, and
 * so does .js~box(type, x) with BSF4ooRexx's type indicators (BOolean, BYte,
 * Char, Double, Float, Int, Long, Object, SHort, STring; also Number, BIgint;
 * caseless, shortened down to the capitals; whole numbers checked against
 * Java's ranges); .js~unbox(o) gives a box's Rexx value back; an
 * Array goes as an array, a Directory or StringTable as a plain object (copies),
 * a multi-dimensional Array as arrays nested by dimension (m[i, j] is
 * a[i-1][j-1]), keeping cycles and sharing (an Array that contains itself
 * is an array that contains itself; at most 1000 deep), .nil as null; their
 * subclasses too, read with SUPPLIER, as DO WITH ... OVER sees them (and
 * DIMENSIONS, an Array's shape: what a subclass only computes is not
 * copied), and keys as stored (d~name stores NAME, d["name"] keeps the
 * case); .js~ref(x) sends any object by reference, as a RexxProxy; .js~newArray(items...) and .js~newObject(directory) make them
 * in JavaScript (.js~Array and .js~Object are JavaScript's own).  Any other
 * Rexx object goes by reference, as a RexxProxy (below).  A string goes as
 * text: a Rexx string must be UTF-8 and a JavaScript string well-formed (no
 * lone surrogate), else it is SYNTAX 23.900, an invalid data string
 * (nothing is replaced by U+FFFD);
 * binary data goes as .js~bytes(x).  A JavaScript exception is SYNTAX 98.900
 * "JavaScript error: TypeError: ..."; condition("O")~additional is [1] that
 * message, [2] what was thrown, [3] its stack (text), when it has one.
 *
 * A Rexx condition in JavaScript is a RexxError (an Error): its message as
 * before ("Error 41.1: ..."), and condition, code ("41.1"), rc, errorText,
 * program, line, traceback (the lines, joined by "\n"), as far as the
 * condition has them; a JavaScript exception that went through Rexx and back
 * (SYNTAX 98.900) is its cause, the very object thrown.
 *
 * Rexx objects in JavaScript: a RexxProxy, with BSF4ooRexx's names:
 * o.sendMessage(name, [args]), o.sendMessage0(name) ... sendMessage5(name,
 * a1, ..., a5), o.sendMessageScope(name, scope, [args]) (scope a Rexx
 * class); and any other property is a function that sends that message,
 * upper-cased (o.deposit(50)).  String(o) is the object's string when it last
 * came over (o.string() asks now).  A call runs as a synchronous handler
 * (a condition is a RexxError; called by JavaScript on its own, it gives
 * undefined).  In the page, which cannot wait, a call is queued as an event
 * and gives a Promise: the Rexx thread taking events (.js~runEventLoop,
 * .js~nextEvent) runs it, and the Promise gets its result (rejected with a
 * RexxError for a condition; while nobody takes events, it waits; when the
 * run ends, it is rejected).  The same Rexx object
 * is the same proxy, and a proxy back in Rexx is the object itself; the
 * object lives while JavaScript holds its proxy.
 *
 * Handlers: .js~handler(object, message [, options]) is a .JSHandler; given
 * to JavaScript, it is a function there (the same one each time, so
 * removeEventListener works) that sends the message to the object with the
 * call's arguments.  In the worker's realm and under Node it is synchronous,
 * as .net~handler: the method runs at once.  Called while a Rexx thread waits
 * for JavaScript (a comparator, forEach, map, dispatchEvent), it runs on that
 * thread, and JavaScript gets its result (a condition is thrown as a
 * RexxError); meanwhile it cannot wait for JavaScript in turn (~await, the
 * page).  Called by JavaScript on its own (a timer, a Node server, a Promise
 * settling), it runs on a thread of its own, one call at a time, and may wait
 * for JavaScript; JavaScript does not wait for it (it gets undefined), and a
 * condition is written on the standard error:
 *
 *    a~sort(.js~handler(self, "COMPARE"))      -- COMPARE answers each comparison
 *
 * With option "queued" (implied by latest and max), and always in the
 * page (whose thread cannot wait), the function queues the call and returns
 * undefined at once, and a Rexx thread takes the calls:
 *
 *    btn~addEventListener("click", .js~handler(self, "CLICKED"))   -- the page
 *    .js~runEventLoop                     -- until .js~stopEventLoop
 *    ::method clicked
 *      use arg event                   -- the arguments of the JavaScript call
 *
 * A queued handler cannot answer anything (no sort comparators), and by the
 * time Rexx sees an event the browser has dispatched it (event~currentTarget
 * is .nil; event~target is fine): what must happen during the dispatch goes
 * in the options, words "preventDefault", "stopPropagation" and
 * "stopImmediatePropagation" (for synchronous handlers too).  Option "latest" keeps at most one event of
 * the handler waiting, the newest (for mousemove, scroll, resize, ...), and
 * "max n" at most n, the newest n (older ones are dropped).  .js~nextEvent([seconds]) waits for the next
 * event (none given: as long as it takes) and returns a .JSEvent (or .nil
 * when the time is over); event~dispatch sends the handler's message to its
 * object with the call's arguments.  .js~runEventLoop does that over and over,
 * on the thread that called it, until .js~stopEventLoop (from a handler or
 * another thread); an error in a handler ends it, as any error.  Several
 * threads may wait: each event goes to one.  A handler is kept alive from
 * the first time it goes to JavaScript until handler~release (its calls still
 * waiting, and later ones, are dropped) or the end of the run; in the browser the functions do
 * nothing once the run is over.
 *
 * Classes: a Rexx class can extend a JavaScript class, as with .net~extend
 * in ooRexx/.NET (only where JavaScript can wait for Rexx: the worker's
 * realm, Node):
 *
 *    ::class MyCar subclass JSObject
 *    ::method activate class
 *      .js~extend(self, "Car")             -- a JavaScript class, or its name
 *    ::method init
 *      use arg name, year
 *      self~init:super(name, year)         -- new Car(name, year)
 *    ::method age                          -- JavaScript's calls of age() come here
 *      return self~age:super + 1           -- Car's age()
 *
 * .js~extend(class, base [, names...]) makes a JavaScript class extending
 * base, named as the Rexx class, and answers it.  Every method, getter
 * (NAME) and setter ("NAME=") of base's prototype chain whose name matches,
 * case-insensitively, a public method of the class (or of its superclasses
 * below JSObject; not INIT, UNINIT, UNKNOWN) is overridden: JavaScript calls
 * the Rexx method as a synchronous handler.  names: exact JavaScript names
 * the base does not have, added as methods.  .MyCar~new(args...) makes the
 * JavaScript object (a base constructor that calls an override reaches the
 * Rexx method, with self usable); self~name:super is the base's member (a
 * mixin's private methods); the instance comes back from JavaScript as the
 * Rexx object itself.  The pair lives while Rexx holds the Rexx object or
 * JavaScript holds its object, and is released by the two collectors
 * (web-js.cpp, Classes: the instance has a .JSPeerSentinel instead of an
 * UNINIT, and its class's UNINIT runs when the pair is over).  For instances
 * JavaScript makes itself, the base's members run.
 *
 * Command environments written in JavaScript: a .JSCommandHandler is one of
 * the interpreter's .CommandHandlers (RFE #882) whose COMMAND runs
 * fn(command, ctx), a JavaScript function of any realm; its result is RC
 * (undefined or null: 0; a Promise, or any thenable, is waited for).  ctx is
 * the command's .CommandContext, with its names (getVar, setVar, hasVar,
 * dropVar, variables, input, output, error, raise, raiseError, raiseFailure,
 * environment, isRedirected, isValid, ...); its tests answer booleans.
 *
 *    calc = .js~Function~new("command", "ctx", "return eval(command)")
 *    .CommandHandler~register("CALC", .JSCommandHandler~new(calc))
 *    address calc "6 * 7"; say rc                 -- 42
 *    .CommandHandler~deregister("CALC")           -- CALC: FAILURE, RC 30
 *
 * Sessions (the browser): ooRexx.js's start() runs .js~session, which hands
 * the page a .JSSession (a RexxProxy there) and takes events for good, so
 * the page's calls run one at a time, in order:
 *
 *    s~eval(source, args...)        -- source as a routine (USE ARG, RETURN): its result
 *    s~routine(name, source)        -- a Routine (r.call(args...) in JavaScript)
 *    s~loadPackage(name [, source]) -- a Package (its prolog run): from source, or a file
 *    s~addCommandEnvironment(name, fn) -- .CommandHandler~register(name, .JSCommandHandler~new(fn)):
 *                                   -- fn a function of the page; the handler it covers, or .nil
 *    s~removeCommandEnvironment(name)  -- .CommandHandler~deregister(name): the handler removed
 *
 * What these make sees js.cls and the public classes and routines of what
 * the session made before (later code sees earlier definitions, as the
 * scripts of a page share their globals).
 */
call JsSetup .JSObject, .JSTyped, .JSHandler, .JSEvent, .JSTyped~undefined, .LogicalWrapper
.environment~js = .JSGlobal~new(JsDefaultRealm(), 0, "global")

::requires "js" LIBRARY
-- .LogicalWrapper: JavaScript's booleans
::requires "logicalwrapper.cls"

/** A JavaScript object (or function, array, Promise, symbol) of a realm. */
::class JSObject public
::method jsExtension class          -- the JavaScript class of this class (.js~extend), or .nil
  expose jsextension                -- (kept in the class itself: nothing else holds the class)
  if var("JSEXTENSION") then return jsextension
  return .nil
::method jsSetExtension class       -- for .js~extend
  expose jsextension
  use strict arg jsextension
::method extensionOf class          -- the JavaScript class of a class or of a superclass, or .nil
  use strict arg cls
  do while cls \== .JSObject, cls~isSubclassOf(.JSObject)
    ext = cls~jsExtension
    if ext \== .nil then return ext
    cls = cls~superClass
  end
  return .nil
::method init
  expose jsref jsrealm jsdisplay jsuninit
  if self~class \== .JSObject then do
    ext = .JSObject~extensionOf(self~class)
    if ext \== .nil then do        -- .MyClass~new(args...): new MyClass(...args) in JavaScript
      -- a pair (see Classes above): its class's UNINIT runs when the pair is
      -- over (jsFinal), not when Rexx no longer holds it
      jsuninit = self~instanceMethod("UNINIT")
      if jsuninit == .JSObject~method("UNINIT") then jsuninit = .nil
      self~setMethod("UNINIT", "nop")         -- (an object's own UNINIT cannot be removed)
      do
        self~jsBind(JsConstruct(self, ext, arg(1, "A")))
        self~jsArm
      catch syntax
        raise propagate
      end
      return
    end
  end
  use strict arg jsrealm, id, jsdisplay
  jsref = jsrealm || "09"x || id
  return
::method jsBind unguarded           -- for the bridge: the JavaScript object of an extending class's instance
  expose jsref jsrealm jsdisplay
  use strict arg ref
  if var("JSREF") then return
  parse var ref realm "09"x id "09"x display
  jsdisplay = display
  jsrealm = realm
  jsref = realm || "09"x || id
::method jsArm unguarded            -- for the bridge: a new sentinel for a pair's Rexx object (Rexx holds it)
  expose jssentinel
  jssentinel = .JSPeerSentinel~new(self, JsPeerArm(self))
  return self
::method jsFinal unguarded          -- for the bridge: a pair is over: its class's UNINIT, and the handle
  expose jsuninit jssentinel
  drop jssentinel
  do
    if var("JSUNINIT") then if jsuninit \== .nil then do
      u = jsuninit
      drop jsuninit
      -- sent with its class as the scope: it then runs in that scope (it sees
      -- the variables of that class), the object's "nop" is passed over, and a
      -- method of the class named RUN is not in the way (self~run(u) had both
      -- problems; setMethod(name, u, "OBJECT") would run it in the scope of the
      -- object's class, not of a superclass that defines it)
      .Message~new(self, .array~of("UNINIT", u~scope))~send
    end
  catch syntax
    nop                    -- an error in that UNINIT: the handle goes all the same
  finally
    self~jsRelease         -- however that UNINIT ends (an error, a HALT)
  end
::method jsRelease unguarded external "LIBRARY js js_uninit"
::method jsRef                      -- realm<tab>id, for the bridge
  expose jsref
  return jsref
::method realm                      -- worker, node (page)
  expose jsrealm
  return jsrealm
::method string                     -- a JSObject (HTMLDivElement #12, worker)
  expose jsdisplay jsrealm
  return "a JSObject ("jsdisplay"," jsrealm")"
::method "=="                       -- the same JavaScript object
  expose jsref
  use strict arg other
  if \other~isA(.JSObject) then return .false
  return other~jsRef == jsref
::method "\=="
  use strict arg other
  return \(self == other)
::method "="
  forward message "=="
::method "\="
  forward message "\=="
::method "<>"
  forward message "\=="
::method "><"
  forward message "\=="
::method hashCode
  expose jsref
  return jsref~hashCode
::method unknown unguarded          external "LIBRARY js js_unknown"
::method "[]" unguarded             external "LIBRARY js js_get"
::method "[]=" unguarded            external "LIBRARY js js_put"
::method at unguarded               external "LIBRARY js js_get"   -- AT is [] in Rexx
::method put unguarded              external "LIBRARY js js_put"   -- PUT is []=
::method js.invokeStrict unguarded external "LIBRARY js js_call"
::method new unguarded              external "LIBRARY js js_new"
::method await unguarded            external "LIBRARY js js_await"
::method js.typeOf unguarded           external "LIBRARY js js_typeof"
::method js.className unguarded        external "LIBRARY js js_classname"
::method js.propertyNames unguarded    external "LIBRARY js js_keys"
::method makeArray unguarded        external "LIBRARY js js_makearray"
-- an array or typed array answers ITEMS, SIZE, DIMENSION, DIMENSIONS and
-- HASINDEX as a Rexx Array; any other object, as before (its property or
-- method of that name, through UNKNOWN)
::method jsInfo private unguarded   external "LIBRARY js js_info"
::method isFromOne private unguarded
  expose fromOne
  if \var("FROMONE") then fromOne = self~jsInfo("fromone")
  return fromOne
::method items unguarded
  do
    if \self~isFromOne then forward message "UNKNOWN" arguments (.array~of("ITEMS", arg(1, "A")))
    use strict arg
    return self~jsInfo("items")
  catch syntax
    raise propagate
  end
::method size unguarded
  do
    if \self~isFromOne then forward message "UNKNOWN" arguments (.array~of("SIZE", arg(1, "A")))
    use strict arg
    return self~jsInfo("size")
  catch syntax
    raise propagate
  end
::method dimension unguarded
  do
    if \self~isFromOne then forward message "UNKNOWN" arguments (.array~of("DIMENSION", arg(1, "A")))
    use strict arg n = .nil
    if n == .nil then return self~jsInfo("dimension")
    return self~jsInfo("dimension", n)
  catch syntax
    raise propagate
  end
::method dimensions unguarded
  do
    if \self~isFromOne then forward message "UNKNOWN" arguments (.array~of("DIMENSIONS", arg(1, "A")))
    use strict arg
    return self~jsInfo("dimensions")
  catch syntax
    raise propagate
  end
::method hasIndex unguarded
  do
    if \self~isFromOne then forward message "UNKNOWN" arguments (.array~of("HASINDEX", arg(1, "A")))
    use strict arg i
    return self~jsInfo("hasindex", i)~string == "1"
  catch syntax
    raise propagate
  end
::method supplierData private unguarded external "LIBRARY js js_supplier"
::method supplier unguarded         -- DO WITH INDEX i ITEM v OVER o
  do
    data = self~supplierData
    return .supplier~new(data[2], data[1])
  catch syntax
    raise propagate
  end
::method js.byteString unguarded       external "LIBRARY js js_bytes"
::method js.instanceOf unguarded       external "LIBRARY js js_instanceof"
::method js.hasProperty unguarded      external "LIBRARY js js_has"
::method js.getStrict unguarded    -- the property name, exact (also of an array)
  do
    use strict arg name
    return JsGlobal(self~realm)["Reflect"]~js.invokeStrict("get", self, name)
  catch syntax
    raise propagate
  end
::method js.setStrict unguarded    -- set or make the property name, exact
  do
    use strict arg name, value
    reflect = JsGlobal(self~realm)["Reflect"]
    reflect~js.invokeStrict("set", self, name, value)
    return
  catch syntax
    raise propagate
  end
::method uninit unguarded           external "LIBRARY js js_uninit"

/** .js: the default realm's globalThis, and the bridge's helpers.  Their
    errors are raised in the caller (RAISE PROPAGATE), not in this file. */
::class JSGlobal public subclass JSObject
::method worker unguarded           -- the realm of the Web Worker running ooRexx (browser)
  do
    return JsGlobal("worker")
  catch syntax
    raise propagate
  end
::method node unguarded             -- Node's realm
  do
    return JsGlobal("node")
  catch syntax
    raise propagate
  end
::method page unguarded             -- the page's window (browser; the page must grant it)
  do
    return JsGlobal("page")
  catch syntax
    raise propagate
  end
::method require unguarded          -- Node's require(name), from the current directory
  do
    use strict arg name
    return JsRequire(name)
  catch syntax
    raise propagate
  end
::method import unguarded           -- import(name): a Promise of the module
  do
    use strict arg name
    return JsImport(name)
  catch syntax
    raise propagate
  end
::method new unguarded              -- .js~new(constructor, args...)
  do
    use arg ctor
    if \ctor~isA(.JSObject) then raise syntax 98.900 array(".js~new: the constructor must be a JSObject")
    return ctor~sendWith("NEW", arg(2, "A"))
  catch syntax
    raise propagate
  end
::method num unguarded              -- force a JavaScript number
  use strict arg x
  return .JSTyped~new("F", x)
::method bool unguarded             -- a boolean: .LogicalWrapper~of(x), x a Rexx logical value
  use strict arg x
  return .LogicalWrapper~of(x)
::method true unguarded
  return .LogicalWrapper~true
::method false unguarded
  return .LogicalWrapper~false
::method bigint unguarded
  use strict arg x
  return .JSTyped~new("I", x)
::method bytes unguarded            -- a Uint8Array with these bytes
  use strict arg x
  return .JSTyped~new("Y", x)
::method undefined unguarded       -- JavaScript's undefined: always the same object
  return .JSTyped~undefined
::method str unguarded              -- x as a string
  use strict arg x
  return x~string
::method box unguarded              -- .js~box(type, x): x as a JavaScript value of that type
  -- the type indicators of BSF4ooRexx's box(), caseless and shortened down
  -- to their capitals (BOolean, BYte, Char, Double, Float, Int, Long, Object,
  -- SHort, STring), and JavaScript's own Number and BIgint
  do
    use strict arg type, x
    t = type~strip~upper
    names = .array~of("BOolean", "BYte", "Char", "Double", "Float", "Int", "Long", -
                      "Object", "SHort", "STring", "Number", "BIgint")
    name = ""
    do n over names
      if abbrev(n~upper, t, n~verify("ABCDEFGHIJKLMNOPQRSTUVWXYZ") - 1) then do
        name = n; leave
      end
    end
    if name == "" then raise syntax 98.900 array(".js~box: unknown type" type"; one of" -
      names~makeString("L", ", "))
    whole = .array~of("BYte", -128, 127, "SHort", -32768, 32767, -
                      "Int", -2147483648, 2147483647, "Long", -9007199254740991, 9007199254740991)
    select
      when name == "Object" then do
        if x == .nil | x~isA(.JSObject) | x == .JSTyped~undefined then return x
        raise syntax 98.900 array(".js~box: an Object must be a JSObject, .nil or .js~undefined")
      end
      when name == "BOolean" then return self~bool(x)
      when name == "STring" then return x~string
      when name == "Char" then do
        -- one character: one byte, or one UTF-8 sequence
        if x~string~length > 0 & x~string~substr(2)~verify(xrange("80"x, "BF"x)) == 0 -
           & (x~string~length == 1 | x~string~left(1) >= "C0"x) then return x~string
        raise syntax 98.900 array(".js~box:" x "cannot be a Char")
      end
      when name == "BIgint" then do
        if datatype(x, "W") then return self~bigint(x)
        numeric digits 40
        if datatype(x, "W") then return self~bigint(x)
        raise syntax 98.900 array(".js~box:" x "cannot be a BigInt")
      end
      when name == "Number" | name == "Double" | name == "Float" then do
        if datatype(x, "N") | wordpos(x~string~strip~upper, "NAN INFINITY +INFINITY -INFINITY") > 0 then
          return self~num(x)
        raise syntax 98.900 array(".js~box:" x "cannot be a" name)
      end
      otherwise do                      -- BYte, SHort, Int, Long: a whole number in range
        i = whole~index(name)
        numeric digits 20
        if datatype(x, "W") then if x >= whole[i + 1] & x <= whole[i + 2] then return self~num(x)
        raise syntax 98.900 array(".js~box:" x "cannot be a" name -
          "(a whole number from" whole[i + 1] "to" whole[i + 2]")")
      end
    end
  catch syntax
    raise propagate
  end
::method unbox unguarded            -- .js~unbox(o): the Rexx value of a box or of a JavaScript wrapper
  use strict arg o
  if o~isA(.LogicalWrapper) then return o~value
  if o~isA(.JSTyped) then return o~string
  if o~isA(.JSObject) then do
    c = o~js.className
    if wordpos(c, "Number String BigInt") > 0 then return o~js.invokeStrict("valueOf")
    if c == "Boolean" then return o~js.invokeStrict("valueOf")~value
  end
  return o
::method ref unguarded              -- x by reference, a RexxProxy, even an Array, Directory or StringTable
  use strict arg x
  return .JSTyped~new("P", x)
::method newArray unguarded         -- a new JavaScript array of the arguments
  do
    return JsValue(arg(1, "A"))
  catch syntax
    raise propagate
  end
::method newObject unguarded        -- a new plain JavaScript object: from a Directory/StringTable, or names and values
  do
    if arg() <= 1 then do
      use strict arg d = (.directory~new)
      return JsValue(d)
    end
    -- .js~newObject(name, value, ...): the names exact (a StringTable keeps them)
    if arg() // 2 \= 0 then raise syntax 98.900 array(".js~newObject: names and values go in pairs, found" arg() "arguments")
    d = .StringTable~new
    do i = 1 to arg() by 2
      if \arg(i, "E") then raise syntax 98.900 array(".js~newObject: argument" i "(a name) is missing")
      d[arg(i)] = arg(i + 1)
    end
    return JsValue(d)
  catch syntax
    raise propagate
  end
::method extend unguarded           -- .js~extend(class, base [, names...]): see Classes above
  do
    use strict arg cls, base, ...
    if \cls~isA(.Class) then raise syntax 98.900 array(".js~extend: the first argument must be a class, found" cls)
    if \cls~isSubclassOf(.JSObject) | cls == .JSGlobal then
      raise syntax 98.900 array(".js~extend:" cls~id "must be a subclass of JSObject")
    if cls~jsExtension \== .nil then
      raise syntax 98.900 array(".js~extend:" cls~id "already extends" cls~jsExtension)
    if \base~isA(.JSObject) & \base~isA(.String) then
      raise syntax 98.900 array(".js~extend: the base must be a JSObject (a class) or the name of one, found" base)
    -- the methods of the class and of its superclasses below JSObject, public
    names = .Set~new
    c = cls
    do while c \== .JSObject
      sup = c~methods(.nil)
      do while sup~available
        if sup~item \== .nil, \sup~item~isPrivate then names~put(sup~index)
        sup~next
      end
      c = c~superClass
    end
    names~removeItem("INIT"); names~removeItem("UNINIT"); names~removeItem("UNKNOWN")
    exact = .array~new
    do i = 3 to arg()
      exact~append(arg(i)~string)
    end
    r = JsExtend(base, cls~id, names~makeArray, exact)
    ext = r[1]
    -- self~name:super, the base's member: a mixin's private methods, after
    -- JSObject in the search order (so found before its UNKNOWN)
    mixin = .Object~mixinClass(cls~id "BASE")
    extref = "'" || ext~jsRef~changeStr("09"x, "'||'09'x||'") || "'"
    do o over r[2]
      parse var o kind "09"x jsname "09"x rexxname "09"x hasBase
      jsname = jsname~changeStr("'", "''")
      if hasBase \== 1 then iterate
      -- the class's own JavaScript class (ext), not that of the instance's class
      if kind == "S" then
        src = "do; use arg v; call JsSuper self," extref", 'S', '"jsname"', .array~of(v);" -
              "return; catch syntax; raise propagate; end"
      else
        src = "do; return JsSuper(self," extref", '"kind"', '"jsname"', arg(1, 'A'));" -
              "catch syntax; raise propagate; end"
      m = .Method~new(rexxname, src, .context~package)
      m~setPrivate
      mixin~define(rexxname, m)
    end
    cls~inherit(mixin)
    cls~jsSetExtension(ext)
    return ext
  catch syntax
    raise propagate
  end
::method handler unguarded          -- .js~handler(object, message [, options]): see Events above
  do
    use strict arg target, message, options = ""
    return .JSHandler~new(target, message, options)
  catch syntax
    raise propagate
  end
::method nextEvent unguarded        -- the next event (a .JSEvent), or .nil after seconds
  do
    use strict arg seconds = (-1)
    if \datatype(seconds, "N") then raise syntax 98.900 array(".js~nextEvent: seconds must be a number, found" seconds)
    if seconds < 0 then return JsNextEvent()
    return JsNextEvent(seconds)
  catch syntax
    raise propagate
  end
::method runEventLoop unguarded     -- take and dispatch events until .js~stopEventLoop
  generation = JsLoopGeneration()
  do forever
    event = JsNextEvent(, generation)
    if event == .nil then return
    event~dispatch
  end
::method stopEventLoop unguarded    -- end every .js~runEventLoop running now
  call JsStopLoops
::method session unguarded          -- (ooRexx.js's start()) give the page a .JSSession and take events, for good
  call JsSession .JSSession~new
  do forever
    self~runEventLoop
  end
::method value unguarded            -- x as JavaScript sees it (a .JSObject unless a string)
  do
    use strict arg x
    return JsValue(x)
  catch syntax
    raise propagate
  end

/** A Rexx object and message for JavaScript to call (.js~handler). */
/** The sentinel of a pair's Rexx object (.js~extend): only the Rexx object
    holds it, and it holds the Rexx object, so that its UNINIT runs when Rexx
    no longer holds the Rexx object (web-js.cpp, Classes). */
::class JSPeerSentinel
::method init
  expose peer n
  use strict arg peer, n
::method uninit
  expose peer n
  if JsPeerUninit(peer, n) == "REARM" then peer~jsArm

::class JSHandler public
::attribute target get
::attribute message get
::attribute options get
::attribute id get
::method init
  expose target message options id
  use strict arg target, message, options = ""
  message = message~upper
  known = "preventDefault stopPropagation stopImmediatePropagation latest max queued"
  opts = ""
  words = options~space~makeArray(" ")
  do i = 1 to words~items
    word = words[i]
    p = wordPos(word~upper, known~upper)
    if p = 0 then raise syntax 98.900 array(".js~handler: unknown option" word "(known:" known")")
    opts = opts known~word(p)
    if word~upper == "MAX" then do          -- max n: n a whole number > 0
      i += 1
      n = words[i]
      if n == .nil then n = ""
      if \datatype(n, "W") then raise syntax 98.900 array(".js~handler: max needs a whole number > 0, found" n)
      if n < 1 then raise syntax 98.900 array(".js~handler: max needs a whole number > 0, found" n)
      opts = opts (n + 0)
    end
  end
  -- latest and max n are about the queue: they make the handler queued
  if (wordPos("latest", opts) > 0 | wordPos("max", opts) > 0) & wordPos("queued", opts) = 0 then opts = opts "queued"
  options = opts~strip
  id = JsHandlerId()
  if wordPos("queued", options) = 0 then call JsSyncSetup
::method release                    -- no more events from it (also when JavaScript collects its function)
  expose id
  call JsHandlerRelease id
::method string
  expose target message
  return "a JSHandler ("target"~"message")"

/** What ooRexx.js's start() gives the page: Rexx code to run (see Sessions above). */
::class JSSession public
::method init
  expose context
  -- the parent package of what the session makes: sees js.cls, and every
  -- package made gets added to it
  context = .Routine~new("session", "nop")~package
  context~addPackage(.context~package)
::method eval unguarded             -- eval(source, args...): source as a routine, its result
  use strict arg source, ...
  r = self~routine("eval", source)
  args = arg(2, "A")
  drop result
  r~callWith(args)
  if var("RESULT") then return result
::method routine unguarded          -- routine(name, source): a Routine
  expose context
  use strict arg name, source
  r = .Routine~new(name, self~lines(source), context)
  p = r~package                     -- kept if it defines anything for later code
  if p~publicClasses~items + p~publicRoutines~items > 0 then context~addPackage(p)
  return r
::method loadPackage unguarded      -- loadPackage(name [, source]): a Package, its prolog run
  expose context
  use strict arg name, source = .nil
  if source == .nil then p = .Package~new(name)
  else p = .Package~new(name, self~lines(source), context)
  context~addPackage(p)
  return p
::method addCommandEnvironment unguarded -- (from the page) register(name, .JSCommandHandler~new(fn))
  use strict arg name, fn
  return .CommandHandler~register(name, .JSCommandHandler~new(fn))
::method removeCommandEnvironment unguarded -- (from the page) deregister(name): the handler removed
  use strict arg name
  return .CommandHandler~deregister(name)
::method lines private              -- source text (a string, maybe with line ends) as an Array of lines
  use arg source
  if source~isA(.String) then return source~makeArray
  return source
::method string
  return "a JSSession"

/** A command environment (ADDRESS) written in JavaScript: one of the
    interpreter's .CommandHandlers, registered with .CommandHandler~register.
    COMMAND calls fn(command, ctx) on the Rexx thread that issued the command;
    what fn returns is RC (undefined or null: 0; a Promise of any realm or
    context, or any thenable, is waited for).  A JavaScript exception is
    SYNTAX 98.900 where the command was issued; a condition of Rexx that fn
    lets through is raised there as itself. */
::class JSCommandHandler public inherit CommandHandler
::method init
  expose fn
  use strict arg fn
  if fn == .nil then
    raise syntax 93.900 array("JSCommandHandler: the function is .nil")
  ok = fn~isA(.JSObject)
  if ok then ok = fn~js.typeOf == "function"
  if \ok then
    raise syntax 93.900 array("JSCommandHandler: the handler must be a JavaScript function, not" fn~string)
::method function
  expose fn
  return fn
::method command external "LIBRARY js js_command"             -- native: no Rexx activation
                                     -- between the issuer and JavaScript (web-js.cpp)
::method string
  return "a JSCommandHandler"

/** The .CommandContext as JavaScript gets it: every message forwarded with
    its name, and the tests (hasVar, isRedirected, isValid) answering
    booleans (.LogicalWrapper: JavaScript's true and false). */
::class JSCommandContext
::method init
  expose caller
  use strict arg caller
::method hasVar
  expose caller
  use strict arg name
  return .js~bool(caller~hasVar(name))
::method isRedirected
  expose caller
  use strict arg which
  return .js~bool(caller~isRedirected(which))
::method isValid
  expose caller
  return .js~bool(caller~isValid)
::method unknown
  expose caller
  use arg name, args
  forward to (caller) message (name) arguments (args)

/** One call of a handler's JavaScript function (.js~nextEvent). */
::class JSEvent public
::attribute handler get
::attribute arguments get
::method init
  expose handler arguments
  use strict arg handler, arguments
::method target
  expose handler
  return handler~target
::method message
  expose handler
  return handler~message
::method dispatch                   -- the handler's message to its object, with the call's arguments
  expose handler arguments
  if var("RESULT") then drop result
  handler~target~sendWith(handler~message, arguments)
  if var("RESULT") then return result
::method string
  expose handler arguments
  return "a JSEvent ("handler~target"~"handler~message", "arguments~items "arguments)"

/** A Rexx value with a JavaScript type forced (.js~num, .js~bool, ...). */
::class JSTyped public
::attribute kind get
::attribute value get
::method undefined class unguarded  -- the one .js~undefined
  expose undefined
  if var("UNDEFINED") then return undefined
  undefined = self~new("U", "")
  return undefined
::method init
  expose kind value
  use strict arg kind, value
::method string
  expose kind value
  if kind == "U" then return "undefined"
  return value~string
