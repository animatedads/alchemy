# Rexxmas — a JavaScript engine written entirely in ooRexx

v0.9-dev1, 23 December 2026, Claude (Opus 5.6), architecture Tom Dyer: safe host
seam, time budget merged (Muse), depth limit, a budget that cannot be caught,
`setGlobalDelegate`, `setFilesystemModules`. Engine code otherwise by Muse.
dev22: dates, times and numbers in en-GB, en-US, de, el, fr and ru and in every IANA time zone (src/JSIntl.cls; its data,
src/JSIntlData.cls, is made by a program from the Unicode CLDR and the IANA database). Other languages are written as en-GB.
dev8: engine~dispose lets go of all that the engine made; before, about 45 MB stayed for each engine. REXXMAS_KEPT_PROGRAMS or
.JSInterpreter~keptMost(n): how many characters of parsed scripts are kept for the next page (0: none).
dev7: JSRound7 keeps its JavaScript in a resource and reads no file at run time: a µMI has none.
dev6: `interp~setStandIns(names, value)`: functions of the program with these names are not
made, value stands for them; `globalNames`; `typeof` of a proxy of a function.
dev5: 26 of 27 common JavaScript libraries load and work (dev4: 2);
two to four times faster; `eval`, `with`, `new Function`, tagged templates, the rest
of the standard functions; `.Rexxmas~heapRoom(purpose, megabytes)`.
dev4: scripts are read four times faster; a?.[b], names beyond ASCII.
dev3: targets of assignments are evaluated once and first; arrays hold at most 10 million elements.
dev2: parsed modules are kept between pages too, and the store has a limit.
Tests: `sh tests/run.sh`.

Christmas fun, 22 December 2026. The idea originated with **Gemini**;
architecture and invitation by **Tom Dyer**; code by **Muse** (Meta Muse);
dispatch architecture designed by Tom (see below).

JavaScript is interpreted and has cool objects. ooRexx is interpreted and
has cool objects. So Rexxmas parses JavaScript and pops it into ooRexx
objects, which it then executes — every JS value is an ooRexx object,
every JS method call is an ooRexx message, and JS operator semantics live
in operator methods on the value classes.

```sh
REXX_PATH=src rexx js.rex examples/christmas.js
REXX_PATH=src rexx js.rex -e 'console.log([1,2,3].map(x => x * x).join("-"));'
echo 'console.log("from stdin");' | REXX_PATH=src rexx js.rex
REXX=~/workspace/oorexx-local/bin/rexx sh tests/run.sh
```

From ooRexx:

```rexx
engine = .Rexxmas~new
engine~run("console.log(1 + 2);")
obj = engine~eval("({ greet: function(n) { return 'hi ' + n; } })")
say obj~greet("tom")              -- ooRexx message dispatch into JS
say (engine~value(5) + .JSString~new("3"))~value   -- "53", JS semantics
engine~registerHost("counter", .MyCounter~new)     -- host seam
```

## Dispatch architecture (Tom's design)

A single registered dispatch class, `JSMethodDispatch`, owns the registry.
Every JS function assigned as a property is registered under a generated,
very long id — `jsmethod` followed by an 18-digit counter — mapping to
{exact JS name (case preserved), JSFunction, owning object}. Every JS
object likewise has a unique id (`jsobj<18 digits>`). Method invocation,
from the evaluator and from ooRexx alike, sends the generated-id message
to the object:

```
obj~jsmethod000000000000000042(args)
```

`JSObject`'s `::method unknown` intercepts all such messages, looks the id
up in the registry by exact string match, and invokes the registered JS
function with `this` = receiver. (The ooRexx message name arrives
uppercased, so the canonical lowercase id is recovered by lowercasing;
the digits are exact.)

No human-named ooRexx methods are installed for JS properties. Installing
methods on the fly with `setMethod` under their JS names was considered
and rejected: ooRexx method names are case-insensitive, so JS `foo` and
`Foo` — distinct properties — would collide on one installed method, and
JS properties named `string`, `class`, `copy`, `init`, `unknown` etc.
would clobber ooRexx machinery. Generated ids eliminate both collisions
by construction: `foo`/`Foo` get different ids, and a generated id never
matches `STRING`/`CLASS`/etc.

Rexx-side convenience: `obj~mymethod` arrives uppercased in `unknown` and
works when it matches exactly one JS property case-insensitively. If both
`foo` and `Foo` exist, that send is ambiguous and raises, naming the
variants and pointing at generated-id dispatch (see
`obj~methodDispatchTable`) or `obj~jsCall("foo", args)` with the exact
name. JS-side property access is exact-case always.

Reassignment registers a fresh generated id and removes the old one, so
stale-id dispatch fails cleanly. Deletion removes the registry entry.
The registry is inspectable: `.JSMethodDispatch~describe`,
`obj~methodDispatchTable` (exact name -> generated id).

## Operator methods

In ooRexx, `C = A + B` is `C = A~"+"(B)`. JS value classes define the
operator methods themselves — `+ - * / % // ** = \= == \== < > <= >=`
(plus `<>`, `><`, `\>`, `\<`, prefix `+`/`-`/`\`, and `& | && ||`,
blank and abuttal concatenation) — implementing JavaScript coercion
inside the value objects: `"5" + 3 === "53"`, `[] + [] === ""`,
`[] + {} === "[object Object]"`, loose vs strict equality, ToPrimitive
with hint honouring user `valueOf`/`toString`. The evaluator dispatches
binary operations as literal operator messages on the left operand, so
JS code and ooRexx host code share one semantics. Comparison operators
return `JSBoolean` objects; host code writes `(jsA < jsB)~value` in an
ooRexx `IF`. Note JS `%` is remainder; on JS values ooRexx `%` and `//`
both mean JS remainder.

Boundary asymmetry, honestly: plain ooRexx `"5" + jsNumber(3)` is Rexx
`String` arithmetic (8), because the left operand's class is in charge.
Wrap first: `engine~value(5) + .JSString~new("3")` is `"53"`.
`engine~value(x)` / `.JSValue~wrap(x)` convert plain Rexx values to JS
values; a numeric Rexx string wraps as a JS number (Rexx cannot tell
`"5"` the string from `5` the number), so use `.JSString~new("5")` for a
JS string. Results crossing back: undefined -> `.nil`, null -> the
`JSNull` singleton, boolean -> `.true`/`.false`, number/string ->
native, object -> itself.

## Host seam (DOM/CSS contract)

Another Muse is building a DOM and CSS against this engine.
This section is the precise contract that work can rely on.
`tests/test_round4.rex` contains a mini-DOM fixture (test only,
not a DOM implementation) exercising every clause below:
`document.createElement`, element `tagName`/`id`/`className`,
`appendChild`/`children`/`parentNode`, a nested `style` host
object, `addEventListener`, and event dispatch from ooRexx
invoking the JS callback with an event object.

### Registering and wrapping

- `engine~registerHost(name, hostObj [, protoWrapper])`
  registers a host ooRexx object as a JS global and returns its
  wrapper. `engine~wrapHost(hostObj [, protoWrapper])` wraps
  without registering a name.
- Wrapping is **identity-cached**: the same ooRexx host object
  always yields the same wrapper, however it arrives
  (registered, returned from a host method, read through
  `jsHostGet`, inside a returned Rexx array). So host objects
  are `===` in JS: `el.style === el.style`,
  `child.parentNode === parent`, `children[0] === child` all
  hold in the fixture. Distinct host objects are distinct
  wrappers. The cache is per-engine and never evicts; a DOM
  that creates unbounded transient host objects should reuse
  them or expect the cache to grow.
- `protoWrapper` sets the wrapper's prototype, for host class
  hierarchies: wrap a prototype host object, use it as a JS
  constructor's `prototype`, wrap instances with it, and
  `instance instanceof Element` works. There is no automatic
  host-class-to-JS-constructor generation; constructors are JS
  functions (or host objects with methods) wired by hand.

### Property reads from JS

For `el.foo`, in order:

1. An own JS property/descriptor on the wrapper (including
   JS-defined getters, which run with `this` = wrapper).
2. `host~jsHostGet("foo")` if the host implements it. Return
   `.nil` for "absent". It is called on **every** read, so it
   behaves as a getter: return current state, not a snapshot.
   The key is the exact-case JS string; symbol keys never reach
   `jsHostGet` (they are own JS properties on the wrapper).
3. A host ooRexx method named `foo` (ooRexx method names are
   case-insensitive), surfaced as a native JS function, **if the host
   class allows it** (changed in v0.9-dev1 by Claude (Opus 5.6)): a host
   with a `jsHostMethods` method answers a blank-separated list, and only
   those names are callable. A host without one offers the methods that
   are written in its own ooRexx source, and never a method of ooRexx's
   own classes. For untrusted scripts give every host class a list.
   `this` inside JS callers is the wrapper; the host method receives
   converted arguments (below) and its return value converts back.
4. The wrapper's prototype chain (so JS-side prototype methods
   and `Object.prototype` work on host objects).

### Property writes from JS

For `el.foo = v`, in order:

1. An own JS accessor/data descriptor on the wrapper.
2. `host~jsHostSet("foo", rexValue)` if implemented **and** it
   returns true — setter behaviour (`el.id = "x"`,
   `el.style.color = "red"`). Return false/`.nil` to decline.
3. Otherwise an ordinary own JS property on the wrapper
   (expandos work: `el.myData = {...}`).

Optional hooks: `jsHostHas(key)` for the `in` operator and
`hasOwnProperty` (default: `jsHostGet` non-`.nil` or a visible
method), `jsHostDelete(key)` for `delete el.foo` (default:
host properties refuse deletion, absent keys delete true),
`jsHostKeys()` returning a Rexx array of string keys merged
into `Object.keys`/`getOwnPropertyNames` (the fixture lists
`tagName,id,className,style,children,parentNode`).
`Object.getOwnPropertyDescriptor` on a host property
synthesises `{value, writable:true, enumerable:true,
configurable:true}` (methods: non-enumerable). Defining a
descriptor on a wrapper shadows the host property from then on.

### Value conversion across the boundary

Host → JS (`jsHostGet` returns, host method returns):

- `.nil` → `undefined` (and "absent" for `jsHostGet`),
  `.true`/`.false` → boolean, Rexx number → JS number
  (`"-0"` → negative zero), Rexx string → JS string.
- Rexx `Array` → a **new** JS array each time, elements
  converted (host elements identity-cached, so
  `children[0] === child` even though the array is a copy).
  For a live array-like, return a host object with `length`
  and numeric keys via `jsHostGet` instead; `for-of`,
  spread and `Array.from` honour `length`/index access, and a
  `Symbol.iterator` JS property can be defined on the wrapper.
- Rexx `Directory` → a plain JS object with converted entries.
- Any other ooRexx object → identity-cached host wrapper.
- JS values pass through unchanged.

JS → host (host method arguments, `jsHostSet` value):

- `undefined` → `.nil`, boolean → `.true`/`.false`,
  number/string → native Rexx values.
- A host wrapper **unwraps** to the original ooRexx object, so
  `parent.appendChild(child)` hands the host its own element.
- JS functions and other JS objects pass through as ooRexx
  objects (the `JSFunction`/`JSObject` itself), to be stored
  and later invoked with `engine~callJS` (below) or read via
  `jsGet`/`jsSet` from ooRexx.
- JS arrays pass through as `JSArray` objects, not Rexx arrays.

### Callbacks and events

`engine~callJS(func, thisArg, argsArray)` invokes a JS
function from ooRexx: `func` is a `JSFunction`/Proxy obtained
from JS or passed to a host method (e.g. stored by
`addEventListener`); `thisArg` may be a JS value, a host
object (wrapped identity-cached, so `this === el` inside the
listener), or `.nil`; `argsArray` is a Rexx array of
Rexx/JS values, converted. It returns a Rexx-converted value.
`engine~callJSRaw(func, jsThis, jsArgsArray)` takes and
returns JS values directly. Event objects are ordinary JS
objects: build one with `engine~eval("({type:'click'})")` or
`engine~interpreter~makeObject`, set `target` to
`engine~wrapHost(element)`, and pass it in the args array.
JS exceptions thrown by callbacks propagate as ooRexx syntax
93.900 with the thrown JS value in `ADDITIONAL` (an array
holding the value); `engine~runSafe` shows the pattern for
catching them.

### Getters/setters for host state

There are three layers, in precedence order: a JS accessor
defined on the wrapper (full descriptor semantics), then
`jsHostGet`/`jsHostSet` (called per access), then plain own
properties. A CSS style object is just a nested host object
returned from `jsHostGet("style")` whose own
`jsHostGet`/`jsHostSet` map property names to values; identity
caching makes `el.style === el.style` hold. Computed style,
cascading and layout are the DOM/CSS layer's business; the
engine provides property access, callbacks and identity.

### Event loop, timers and the window object (Round 5)

The engine now owns an event loop. `setTimeout`, `setInterval`,
`clearTimeout`, `clearInterval`, `queueMicrotask` and `Promise`
are ordinary globals, so a browser `window` host object gets
them for free if page scripts run in the engine's global scope;
a window that shadows globals can surface the same functions
through `jsHostGet` by returning
`engine~eval("setTimeout")` etc. Timer callbacks run with
`this` = the global object and receive extra arguments
(`setTimeout(fn, ms, a, b)`); timer ids are numbers
(browser-style, not Node objects); string callbacks are not
evaluated. Microtasks (promise reactions, `queueMicrotask`)
drain after each script and between timer callbacks.

Loop modes, via the facade: `engine~setLoopMode("virtual")`
(the default) advances a deterministic virtual clock to the
next timer whenever the loop drains, so tests never wait on
wall time; `"manual"` only fires timers when the host calls
`engine~advanceTime(ms)`; `"real"` sleeps in real time (the
`js.rex` runner uses it). `engine~drainEventLoop` runs
microtasks and due timers on demand; `runSafe` drains after
every script and reports `unhandledRejections` in its result
directory. A drain caps timer firings (10,000) so a runaway
interval cannot hang the host. Call `engine~dispose` when
finished with an engine that may hold suspended generators or
pending async functions: each runs on its own ooRexx thread
(see below) and an abandoned thread would otherwise block
process exit.

## Security manager (v0.8, Tom's design)

A security-manager policy can be put on the dispatch flow itself.
Every JS invocation passes one of three examined entry points:
`callMethod` (method calls, with the dispatch registry record),
`callFunction` (plain and captured-reference calls, examined
against the registry by function identity), and `UNKNOWN`
(Rexx-side dispatch by generated id, and host-object unknown).
The manager examines the method against the registry records
naming that exact function, and adjusts its own policy from what
it observes: a watched function crossing its call limit is
throttled **by identity**, so capturing the reference beforehand,
renaming the property, or reaching it from ooRexx does not evade
the decision. Adjustments and denials go in a ledger.

```rexx
manager = .JSSecurityManager~new
manager~watch("mine", 100)      -- allow 100, then throttle identity
manager~deny("secret")          -- refuse from the first call
manager~setLoopLimit(100000)    -- loops that never dispatch
manager~setTimeLimit(2)         -- wall-clock seconds per window
manager~setTotalCallLimit(0)    -- 0 = no total budget
manager~setAction("deny")       -- or "stub" (return stub value)
engine~setSecurityManager(manager)
say manager~report["throttledFunctions"]
do entry over manager~ledger
  say entry["seq"] entry["event"] entry["name"] entry["reason"]
end
engine~setSecurityManager(.nil) -- remove; ordinary semantics
```

No manager installed means no examination and unchanged
semantics. `setPerFunctionLimit(n)` applies a limit to every
function, natives and internal helpers included — aggressive;
prefer `watch(name, n)` for named suspects.
The time budget arms on the first examined call or loop
iteration after construction or `resetCounts` -- a resident
host resets per query, so each query gets its own allowance --
and is checked every 128 loop iterations and 128 examined
calls, so a runaway loop stops near the limit whatever its
iteration rate. A long stretch of plain statements with
neither loops nor calls is caught only at its next loop or
call, and deep recursion trips on time but unwinding the
ooRexx stack is itself slow; recursion wants a depth limit
as well. `resetCounts` clears observation counts; `resetPolicyAdjustments`
undoes learned throttles/identity denials; explicit
`deny`/`watch` policy stands until `pardonName`. Nothing relaxes
itself silently. Deny raises a JS `TypeError` naming the manager
(loop budget: `RangeError`); stub returns the configured JS value
(undefined by default) without running the function. This is the
sandbox primitive for the planned Cornerman MCP browser mode:
policy as an object on the machinery, graduated and attributable,
instead of kill-or-allow at a process boundary.

## Supported

- Literals: numbers (decimal, float, exponent, hex), strings with
  escapes, template literals with `${}` interpolation, `true`/`false`/
  `null`/`undefined`, array and object literals (shorthand, computed
  keys, shorthand methods, spread), regex literals (see below).
- Sparse arrays are genuinely sparse: a `JSHole` sentinel marks
  absent elements, so `1 in [1,,3]` is `false`, `map`/`filter`/
  `forEach`/`reduce`/`some`/`every` skip holes (`map` preserves
  them), `indexOf` skips them while `includes` reads them as
  `undefined`, `join` renders them empty, JSON renders them `null`,
  and `for-of`/spread yield `undefined` for them.
- Signed zero: `JSNumber` carries an explicit negative-zero flag
  (ooRexx decimal normalises `-0` away). `String(-0)` is `"0"`,
  `1 / -0` is `-Infinity`, `-0 === 0`, and `Object.is` (SameValue)
  distinguishes them and equates `NaN` with itself.
- `var`/`let`/`const` (block scoping, per-iteration `let` in loops),
  assignment and compound assignment, `++`/`--`.
- Operators: `+ - * / % **`, unary `- + ! ~`, `== != === !== < <= > >=`,
  `&& || ??` (short-circuit, value-returning), ternary, `typeof`, `in`,
  `instanceof`, `delete`, `void`, bitwise `& | ^ << >>`, comma.
  JS coercion for the common cases, NaN/Infinity.
- `if/else`, `while`, `do-while`, `for`, `for-of`, `for-in`, `break`,
  `continue`, `return`, `throw`/`try`/`catch`/`finally`, `switch`,
  labelled statements with labelled `break`/`continue`.
- ASI restricted productions are enforced from the lexer's
  `newlineBefore` token flag: no LineTerminator after `return`,
  `throw`, `break`/`continue` (before the label), before postfix
  `++`/`--`, or before `=>`. So the classic trap
  `return` newline `{ a: 1 }` returns `undefined`, the block being
  a labelled statement.
- Functions: declarations (hoisted), expressions, arrow functions
  (lexical `this`), closures by reference, recursion, `arguments`,
  rest and default parameters, `this` binding (non-strict: detached
  method gets the global object), `new` with constructor return rule,
  prototype inheritance.
- Classes: `class`, `extends`, `super(...)` in constructors,
  `super.method()` (also in object-literal methods, via the
  home object), static and instance methods, getters/setters
  (instance and static), computed method/accessor keys,
  public and private (`#x`) fields and methods with brand
  checks, static fields.
- Getters/setters everywhere: object-literal `get`/`set`, class
  accessors, prototype accessors invoked with the instance as
  `this`, setter-only reads as `undefined`, getter-only writes
  silently ignored (sloppy mode).
- Full descriptors: `Object.defineProperty`/`defineProperties`
  (data and accessor, spec defaults), `getOwnPropertyDescriptor(s)`,
  `getOwnPropertyNames`/`getOwnPropertySymbols`,
  `freeze`/`seal`/`preventExtensions` + `isFrozen`/`isSealed`/
  `isExtensible`, non-writable/non-configurable/non-enumerable
  invariants enforced, array `length` descriptor
  (non-enumerable, non-configurable, writable until frozen).
- `Symbol`: unique primitives, `Symbol.for`/`keyFor`,
  `description`, well-known symbols (`iterator`, `toPrimitive`,
  `toStringTag`, `hasInstance` honoured; others present),
  symbol-keyed properties (excluded from `Object.keys`/for-in/
  JSON, returned by `getOwnPropertySymbols`/`Reflect.ownKeys`,
  copied by spread/`Object.assign`), `String(symbol)` works
  while `"" + symbol` and template interpolation throw
  TypeError, custom iterables via `Symbol.iterator` in
  for-of/spread/`Array.from`.
- `Proxy` with get/set/has/deleteProperty/ownKeys/
  getOwnPropertyDescriptor/defineProperty/getPrototypeOf/
  setPrototypeOf/isExtensible/preventExtensions/apply/construct
  traps and `Proxy.revocable`; `Reflect` get/set/has/
  deleteProperty/ownKeys/apply/construct/
  getOwnPropertyDescriptor/defineProperty/getPrototypeOf/
  setPrototypeOf/isExtensible/preventExtensions. Method calls
  through a proxy get `this` = proxy; a proxy of a function is
  callable and constructable.
- `try`/`catch`/`finally` completion semantics: return, throw,
  break and continue in `finally` override the try/catch
  completion; optional catch binding; catch binding scoped.
- Builtins: `console.log` (+error/warn/info), `Math` (incl. trig/log/exp
  implemented in ooRexx), `String`/`Number`/`Boolean` conversions and
  prototype methods, Array methods (`push pop shift unshift join indexOf
  includes slice concat map filter reduce forEach find some every sort
  reverse fill flat at`, `Array.isArray/from/of`), String methods
  (`charAt charCodeAt indexOf includes slice substring split case trim
  repeat replace padStart padEnd startsWith endsWith at`),
  `Object.keys/values/assign/entries/create/getPrototypeOf/
  setPrototypeOf/defineProperty/defineProperties/
  getOwnPropertyDescriptor(s)/getOwnPropertyNames/
  getOwnPropertySymbols/freeze/seal/preventExtensions/isFrozen/
  isSealed/isExtensible/is`, `JSON.stringify/parse`,
  `RegExp` with `test`/`exec`/`toString`, `source`/`flags`/
  `global`/`ignoreCase`/`multiline`/`dotAll`/`lastIndex`, and
  `String.prototype.match/search/replace/replaceAll/split`
  accepting regexes (with `$1`, `$&`, `` $` ``, `$'`, `$$`
  replacement patterns and function replacements).
- `delete` follows the spec's shape: `var`/function globals are
  non-configurable properties of the global object (`delete` returns
  `false`), bare-assignment globals are configurable (`true`, and
  the binding goes), `let`/`const`/`class`/parameter/local bindings
  refuse, non-configurable properties refuse, and
  deleting an absent property or unresolvable name is `true`.
  `parseInt/parseFloat/isNaN/isFinite`, `Function.prototype.call/apply/
  bind`, Error/TypeError/ReferenceError/SyntaxError/RangeError,
  `globalThis`, `encodeURIComponent/decodeURIComponent`.

- Promise: executor, `then`/`catch`/`finally` chaining,
  thenable assimilation, `Promise.resolve`/`reject`/`all`/
  `race`/`allSettled`/`any` (rejection is an `Error` named
  `AggregateError` with an `errors` array), unhandled
  rejections reported at drain. `async`/`await` (functions,
  arrows, methods), `queueMicrotask`.
- Event loop: `setTimeout`/`setInterval`/`clearTimeout`/
  `clearInterval` with virtual (default, deterministic),
  manual-advance and real-time modes; microtasks drain after
  the script and between timer callbacks.
- `Map`/`Set` (insertion order, SameValueZero keys — `NaN`
  is a key, `-0`/`+0` are the same key — `keys`/`values`/
  `entries`/`forEach`, iterable constructors, spread/for-of)
  and `WeakMap`/`WeakSet` (object keys only, no iteration).
- Destructuring: array/object patterns in declarations,
  assignments (including swap), parameters, defaults, rest,
  nesting, computed keys, for-of/for-in heads and catch
  bindings; logical assignment `&&=`/`||=`/`??=`.
- Generators: `function*`, `yield`, `yield*`, `next(value)`
  sending in, `throw`/`return` into the generator (finally
  blocks run), iterator protocol, for-of and spread.
- Strict mode: `"use strict"` at script and function level,
  class bodies always strict. Detached `this` stays
  `undefined`, assignment to an undeclared variable throws
  `ReferenceError`, `delete name` and legacy octal literals
  are parse-time `SyntaxError`s, `arguments`/`caller` access
  on strict functions throws, writes to frozen/getter-only/
  non-extensible properties throw `TypeError`. Sloppy mode
  keeps the old behaviour (detached `this` = global object,
  bare assignment creates a global, `0123` is octal 83).
- `Date`: `Date.now`, `new Date(ms | ISO string | fields)`,
  `getTime`, `toISOString`, UTC getters/setters and friends.
  UTC-only (see deviations).
- `BigInt`: literals (`123n`, `0x10n`, `0b101n`, separators),
  exact arbitrary-precision arithmetic beyond 2^53
  (`9007199254740993n + 1n` is exact; ooRexx decimal carries
  it), truncating division, `**`, bitwise `& | ^ << >> ~`
  (two's-complement), comparisons/equality with numbers and
  strings, mixing with Number in arithmetic throws TypeError,
  `BigInt()` conversion, `toString(radix)`, `asIntN`/`asUintN`,
  `JSON.stringify(1n)` throws TypeError.
- Modules: `import`/`export` (default, named, namespace,
  side-effect, re-export, `export *`), live bindings (imported
  names and namespace getters read the exporting env; assignment
  to an import throws), circular imports with hoisted function
  exports and TDZ for module-level `let`/`const`, top-level
  `await`, dynamic `import()`, `import.meta` (`{url, resolve}`).
  Resolution: `engine~defineModule(spec, source)` string registry,
  then a host resolver (`engine~setModuleResolver(obj)` with
  `resolve(spec, referrer)` returning `{source, url}`), then the
  filesystem relative to the referrer (`.js`/`.mjs`/`index`
  variants). `engine~loadModule`/`runModule` return a Promise of
  the namespace; the runner runs `.mjs` files (or `--module`) as
  modules. Modules are strict, top-level `this` is `undefined`.
- Async generators: `async function*` (also class/object
  methods), `yield`/`yield*` delegation to async or sync
  iterables, queued `next`/`throw`/`return` each returning a
  Promise, `for await...of` over async iterables, sync
  iterables and arrays of promises, iterator closing on
  break/return.
- Typed arrays, full family: `Int8/16/32Array`,
  `Uint8/16/32Array`, `Uint8ClampedArray` (round-half-even),
  `Float32/64Array` (exact IEEE 754 encode/decode, `-0`/NaN/
  subnormals), `BigInt64/BigUint64Array`, plus `DataView`
  (all get/set types, endianness). Views alias their
  `ArrayBuffer` (shared byte store, little-endian elements);
  methods `set/subarray/slice/map/filter/reduce/find/sort/
  reverse/fill/copyWithin/at/toSorted/toReversed/with`,
  iteration/spread, `ArrayBuffer.isView`. Index accessors are
  per-index natives, so large arrays are slow.
- Streams: `ReadableStream` (pull/cancel, reader, async
  iteration, tee, pipeTo/pipeThrough, `ReadableStream.from`),
  `WritableStream`, `TransformStream`,
  `TextEncoderStream`/`TextDecoderStream`; `Response`/`Request`
  `.body` is a `ReadableStream`, `.blob()` exists. `Blob`/`File`
  (parts, slice, text/arrayBuffer/stream), `FormData` with
  Blob/File values and real multipart encoding (boundary +
  `Content-Type`) when passed to `fetch`/`Request`/`Response`.
- `MessageChannel`/`MessagePort` and `BroadcastChannel`
  (async delivery, structured-clone-ish payloads, no transfer
  lists), `URLPattern` basics, `DisposableStack`/
  `AsyncDisposableStack`.
- `using` / `await using` declarations (explicit resource
  management): disposal in reverse order on every exit path,
  `Symbol.dispose`/`Symbol.asyncDispose`, errors chained via
  `SuppressedError`; `AggregateError` constructor too.
- Import attributes: `import data from "./data.json" with
  { type: "json" }` (legacy `assert` accepted, dynamic
  `import(spec, {with:{type:"json"}})` too). JSON modules have
  a deep-frozen default export only; other types reject.
- Language leftovers: `Array.fromAsync`, `Promise.try`/
  `withResolvers`, Iterator helpers (`map/filter/take/drop/
  flatMap/toArray/...`), ES2025 Set methods
  (`union/intersection/difference/symmetricDifference/
  isSubsetOf/isSupersetOf/isDisjointFrom`), `Object.hasOwn`/
  `groupBy`, `Map.groupBy`, Array `toSorted/toReversed/with/
  toSpliced/findLast/findLastIndex`, String
  `isWellFormed/toWellFormed`.
- WebSocket client via host seam:
  `engine~registerWebSocketFactory(factory)` where
  `factory~connect(url, protocols, events)` returns a transport
  with `sendData(data)`/`close(code, reason)` (`send` is
  reserved by ooRexx Object machinery); the host signals via
  `engine~callJS(events~jsGet("onOpen"), .nil, .array~new)` and
  `onMessage(data, isBinary)`/`onClose(code, reason, wasClean)`/
  `onError(message)`. `readyState/send/close/onopen/onmessage/
  onclose/onerror` + `addEventListener`, `binaryType`
  `arraybuffer`/`blob`. No factory = constructor throws; the
  engine does no network. Contract in `src/JSExtra.cls`.
- Storage: `localStorage`/`sessionStorage` (`Storage` class,
  `getItem/setItem/removeItem/clear/key/length`, named-property
  access via Proxy), in-memory by default, host-backed via
  `engine~registerStorage("local"|"session", host)` with
  `storageGet/Set/Remove/Clear/Keys`.
- `crypto.subtle.digest`: SHA-1/256/384/512, pure JS
  (constants derived from prime roots via BigInt, no tables;
  a digest of a small input takes seconds in this engine).
  `importKey`/`exportKey`/sign/verify/encrypt not implemented.
- Unicode over the byte-string model (see deviations):
  `codePointAt`/`String.fromCodePoint`, code-point iteration
  (spread/for-of yield whole code points, Greek/Cyrillic/
  Turkish/emoji correct), boundary-snapped `slice`/`at`,
  `normalize` NFC/NFD (Latin-1 + Greek tonos table;
  NFKC/NFKD accepted, compatibility mappings not applied),
  `Intl.Segmenter` grapheme/word/sentence basics,
  `toLocaleUpperCase/LowerCase` with Turkish/Azeri `i/I/ı/İ`,
  Greek final sigma, Cyrillic case mapping.
- Platform classes (engine-level, no DOM): `URL` +
  `URLSearchParams` (relative resolution, live searchParams),
  `Headers`, `Request`/`Response` (`text()`/`json()`/
  `arrayBuffer()`, clone), `fetch` returning
  `Promise<Response>` backed by a host fetcher seam
  (`engine~registerFetcher(hostObj)`; ooRexx object with
  `fetch(directory) -> directory`, or a JS function — contract
  in `src/JSPlatform.cls` header; no fetcher registered means
  fetch rejects TypeError, the engine itself does no network),
  `AbortController`/`AbortSignal` (incl. `timeout`, honoured by
  fetch), `Event`/`CustomEvent`/`EventTarget`, `FormData`,
  `TextEncoder`/`TextDecoder`, `atob`/`btoa`,
  `structuredClone` (cycles, Map/Set/Date/RegExp/typed arrays),
  `crypto.getRandomValues`/`randomUUID` (no `subtle`),
  `performance.now`, `Uint8Array`/`ArrayBuffer`,
  `DOMException`, `console.table`/`assert`/`count`/`dir`.
- `Intl` (dates and numbers: see dev22): `NumberFormat`/`DateTimeFormat`
  (grouping, currency, percent, `formatToParts`,
  `formatRange`), `Collator`, `PluralRules`,
  `RelativeTimeFormat`, `ListFormat`, `DisplayNames`,
  `Segmenter`. Other locales fall back to en-GB.
- `Temporal` lite: `PlainDate`/`PlainTime`/`PlainDateTime`/
  `Duration`/`Now` with correct Gregorian calendar maths
  (leap/century rules, month-end clamping, `until`/`since`,
  ISO parse/format). No zones, `Instant`, `ZonedDateTime` or
  non-ISO calendars. `Date` is complete within its UTC model
  (ISO parse variants, `toISOString`/`toUTCString`/`toString`,
  `getTimezoneOffset()` = 0).

## How suspension works (generators and async/await)

A tree-walking interpreter cannot suspend a Rexx call stack,
so each generator or async function body runs on its own
ooRexx thread (`.Message~start`) and blocks on an
`EventSemaphore` at `yield`/`await`; the resuming side posts
and waits for the next suspension or completion. Exactly one
thread executes JS at a time — the handshake is cooperative,
not parallel — which is why every engine method is declared
`unguarded`: a suspended thread must hold no ooRexx object
locks. Async resumption is a promise reaction, so `await`
always yields to the microtask queue, even on an
already-resolved promise. The cost: an abandoned generator
or never-resumed async function leaves a thread parked on a
semaphore, which blocks process exit; `engine~dispose`
aborts all live continuations. Hosts that hand generators to
page code should dispose the engine at teardown.

## Regular expressions

Regex literals and `new RegExp` run on a small backtracking
matcher written in pure ooRexx (`src/JSRegExp.cls`), deliberately
not translated to `rxregexp.cls`, whose syntax and capture
behaviour diverge from ECMAScript. Division vs regex is decided
in the lexer from the previous token, so `20 / 2 / 2` is division
and `/a\/b/` is a literal. Supported: literals, `.`, classes
`[a-z]`/`[^...]` (including `\d \D \w \W \s \S` inside and
out; `[]` matches nothing, `[^]` matches anything), anchors `^ $`,
`\b`/`\B`, alternation, capturing and non-capturing groups,
lookahead `(?=...)`/`(?!...)`, named groups `(?<name>...)`
(with `groups` object, `$<name>` in replace, `\k<name>`),
variable-length lookbehind `(?<=...)`/`(?<!...)`, unicode
property escapes `\p{...}`/`\P{...}` (common categories and
scripts incl. Greek/Latin/Cyrillic; range tables approximate
beyond Latin-1), backreferences, greedy and non-greedy
`* + ? {n} {n,} {n,m}`, escapes, and flags `d g i m s u v y`
(sticky `y`, indices `d`, unicode `u`, unicode-sets `v` with
nested classes/`&&`/`--`/`\q{...}` basics) with JS `lastIndex`
behaviour for `g`/`y`. `String.prototype.matchAll` and
`RegExp.escape` included. The matcher decodes UTF-8 code
points; match indices/`lastIndex` are byte offsets (exact for
ASCII/Latin-1). Lookbehind matches forwards from the earliest
boundary, so which capture an ambiguous lookbehind yields can
differ from spec (match/no-match is exact). Captures inside a
repeated group are not reset between iterations as the spec
requires in some cases. A step budget turns catastrophic
backtracking into a catchable `RangeError` instead of a hang.

## Not supported / deviations

- No DOM in the engine (another Muse is building DOM/CSS
  and dialog controls against the host seam contract above);
  the JS side is this engine's scope. No `eval` scope tricks
  beyond running the string as a script. Modules: no import
  `node_modules` walk for bare specifiers, TDZ only at module
  top level, duplicate-declaration checks partial, import
  attributes other than `type: "json"` rejected. Platform:
  fetch/WebSocket do no network themselves (host seams only),
  no BYOB/byte streams, no MessagePort transfer lists,
  EventTarget is a single target (no bubbling tree), typed
  array indices are served by an index hook (descriptor:
  writable, enumerable, non-configurable, as spec; out-of-range
  index assignment is ignored, as spec),
  no `ArrayBuffer` transfer/detach/resize, species constructors
  not honoured for typed-array map/filter/slice, URL knows
  xn-- names but not IDNA's table of look-alikes, Intl writes six languages (see dev22), no
  IndexedDB, no Worker, no decorators (stage 3). See
  `src/JSPlatform.cls`, `src/JSRound7.cls` and `src/JSExtra.cls`
  headers for the full deviation lists.
- Derived-class field initialisation runs before the
  constructor body (spec: after `super()` returns); private
  brand checks are runtime `TypeError`s; `#x in obj` works.
- `Date` is UTC-only: local getters/setters alias the UTC
  ones, `getTimezoneOffset()` is 0, zone-less ISO date-times
  read as UTC, and only the ISO string subset parses.
- `Map`/`Set` iterators are snapshots taken when
  `keys()`/`values()`/`entries()` is called (the spec
  iterator is live); `forEach` walks the live list.
  `WeakMap`/`WeakSet` hold strong references (ooRexx has no
  weak refs) and reject symbol keys.
- Timer ids are numbers; a drain fires at most 10,000 timers.
  Abandoned generators/async functions need
  `engine~dispose` before process exit (see above).
- Proxy invariants are enforced only lightly: revoked proxies
  throw, but trap results are mostly taken as given (ownKeys
  need not include non-configurable target keys, a get trap may
  lie about a non-writable non-configurable property, etc.).
  `Object.freeze` on a proxy works through the traps.
- Mutating Array methods (`push`, `pop`, `sort`, ...) operate on
  the backing store; they refuse frozen arrays and
  non-extensible push/unshift, but do not honour per-index
  descriptors or prototype setters in full. An accessor index
  defined with `defineProperty` reads/writes correctly but is
  a hole to `map`/`forEach`.
- `Symbol.toPrimitive`/`toStringTag`/`hasInstance`/`iterator`
  are honoured; `match`/`replace`/`search`/`split`/`species`
  well-known symbols exist but do not drive RegExp/String
  behaviour.
- Numbers are ooRexx decimal, not IEEE doubles: `0.1 + 0.2 === 0.3` is
  **true** here (exact decimal), where JS doubles give
  `0.30000000000000004`. Very large/small magnitudes and number
  formatting approximate JS.
- Strings are held as UTF-8; `length`, indices, `charCodeAt`,
  cutting and the positions of a RegExp match count units of
  UTF-16, as JavaScript does (from dev20; before, bytes). Half of
  a surrogate pair is carried as three bytes and joined again
  with its other half by `+`, `concat` and `fromCharCode`, not
  within a template literal. `.` in a RegExp without the `u`
  flag takes a whole character of two units.
- Semicolons are largely optional; the restricted productions
  above are exact, but general ASI is still approximate — write
  semicolons.
- `let`/`const` have block scope but no temporal dead zone.
- One active interpreter is registered for ooRexx-side dispatch
  (`JSMethodDispatch`); creating a second engine re-registers it.
- `JSON.parse` uses a direct JSON parser, falling back to the
  JS expression parser on failure, so it still accepts a
  superset of JSON.

## Performance

v0.7 is the performance round (Tom: "use foreign runtime where
possible to get those speeds up"). Profile first
(`tests/bench.rex`), FFI overhead measured, then accelerate
only where bulk wins.

### Foreign Runtime acceleration

`crypto.subtle.digest` (SHA-1/256/384/512) goes to OpenSSL
one-shot functions through the estate Foreign Runtime
(`src/JSForeign.cls`, fixed bridge definition
`src/bridge/libcrypto.bridge.json`, libcrypto sonames only —
no library path or symbol ever comes from JS). Estate pattern:
accelerator when present, fallback always, provider reported,
never required. The digest path verifies a known vector at
load and fails closed to the pure-JS implementation on any
mismatch; lengths are validated in Rexx before every call;
buffers are reused.

Discovery: `REXXMAS_NO_FOREIGN=1` disables; otherwise
`REXXMAS_FOREIGN_DIR`, then `vendor/foreign` in the package
(shipped in the zip), then `REXX_PATH` entries. `foreign.cls`
requires the `foreign_runtime` native library, so the host
must put its directory on `LD_LIBRARY_PATH` (or install it
system-wide):

```sh
LD_LIBRARY_PATH=$PWD/vendor/foreign REXX_PATH=src rexx js.rex app.js
REXXMAS_NO_FOREIGN=1 REXX_PATH=src rexx js.rex app.js   # fallback
```

The shipped `vendor/foreign/libforeign_runtime.so` is
**x86-64 Linux**. On other platforms supply a matching Foreign
Runtime build via `REXXMAS_FOREIGN_DIR`; without one the
engine runs identically on the fallback path, which is the
portable one. `engine~accelerationInfo` reports
`{disabled, foreignPresent, foreignVersion, foreignDir,
error, features}` with the provider per feature
(`digest = foreign:libcrypto` or `fallback:js`, etc.).

Measured FFI overhead (Foreign Runtime 0.22.6, this VM):
10-48 us per call depending on arity, versus ~0.15 us for
native Rexx string operations; libm double returns are
truncated to 9 significant digits. So, deliberately **not**
FFI: scalar `Math.*` (would lose precision and lose time),
string search (`pos()` is ~100x cheaper than memmem through
FFI), small copies. Bulk digest is where one foreign call
replaces seconds of interpreted SHA (~40 us for 4 KiB
through OpenSSL versus ~42 s of pure JS in the bench).

### ooRexx bulk and hot paths

The bigger wins were native ooRexx bulk operations and
removing per-element object churn: typed-array indices via an
index hook instead of an accessor pair per index (creation of
`Uint8Array(50000)` no longer defines 100,000 accessors);
merge sort instead of insertion sort for `Array.prototype.sort`
and typed-array sort (stable, comparator or default);
`encodeBase64`/`decodeBase64` string methods behind
`btoa`/`atob` (with forgiving-decode normalisation);
ASCII-run bulk copying in TextEncoder/TextDecoder; a direct
JSON parser and plain-object stringify fast path; scaled
Newton `sqrt`, quadrant-reduced `sin`/`cos`, exponent-reduced
`ln`; fast prototype-chain property get/set/has without
descriptor allocation; method calls without the UNKNOWN
round-trip when the registry verifies the function; iterative
scope-chain lookup; hot expression kinds dispatched first.

### Before/after

`tests/bench.rex`, development VM (ooRexx 5.3.0, shared CPU,
noisy — order-of-magnitude; ratios within a run are the
reliable part), 22 December 2026. Before = v0.6; after = v0.7
with Foreign Runtime present.

| bench | v0.6 | v0.7 | speedup |
|---|---|---|---|
| engine-create-first | 6763 ms | 6394 ms | ~1x |
| engine-create-second | 959 ms | 989 ms | ~1x |
| loop-10000 | 2848 ms | 2731 ms | ~1x |
| fib-17 | 2037 ms | 1938 ms | ~1x |
| property-10000 | 5398 ms | 4646 ms | 1.2x |
| method-call-5000 | 3594 ms | 2830 ms | 1.3x |
| array-map-reduce-5000 | 2945 ms | 2736 ms | 1.1x |
| string-concat-5000 | 1685 ms | 1697 ms | ~1x |
| string-search | 5 ms | 5 ms | ~1x |
| json-roundtrip | 3325 ms | 668 ms | 5x |
| regex-search | 134 ms | 18 ms | 7x |
| typed-fill-sort-2000 | 23412 ms | 2658 ms | 9x |
| array-sort-500 | 21020 ms | 344 ms | 61x |
| text-encode-decode | 18161 ms | 162 ms | 112x |
| base64 | 10693 ms | 15 ms | 713x |
| digest-sha256-4k | 42003 ms | 163 ms | 258x |
| math-10000 | 13548 ms | 5393 ms | 2.5x |

Interpreter core (loop/fib) is barely moved: it is a
tree-walking interpreter over ooRexx objects, for correctness
and fun, not speed. Engine creation is dominated by parsing
and running the Round 7 + Extra JS bootstraps (~6.5 s first
engine, ~1 s subsequent, ASTs cached). Bulk platform
operations are now 5-700x faster. `performance.now()` is
millisecond-resolution epoch difference.

## Layout

- `src/JSValues.cls` — JS value objects, operator methods, conversions
- `src/JSObject.cls` — JSObject/JSArray/JSFunction, UNKNOWN dispatch,
  `JSMethodDispatch` registry, environments, host wrapper
- `src/JSLexer.cls`, `src/JSParser.cls` — lexer, Pratt parser
- `src/JSRegExp.cls` — pure-ooRexx backtracking regex matcher
- `src/JSInterpreter.cls` — tree-walking evaluator
- `src/JSBuiltins.cls` — native functions
- `src/JSCollections.cls` — Map/Set/WeakMap/WeakSet/Date
- `src/JSPlatform.cls` — URL/fetch/Event/FormData/encoding/Intl
  platform classes, typed arrays/DataView
- `src/JSRound7.cls` — Round 7 JS bootstrap (streams, Blob/File,
  MessageChannel, Intl extras, Temporal-lite, language leftovers)
- `src/JSExtra.cls` — WebSocket/Storage/subtle.digest/Unicode
  bootstrap and host-seam contracts
- `src/JSForeign.cls` — Foreign Runtime acceleration layer
  (OpenSSL digest, provider reporting, fallback);
  `src/bridge/libcrypto.bridge.json` — fixed bridge definition;
  `vendor/foreign/` — vendored Foreign Runtime 0.22.6
  (`foreign.cls` + x86-64 Linux `libforeign_runtime.so`)
- `src/Rexxmas.cls` — facade; `js.rex` — runner (file, `-e`, stdin)
- `tests/test_rexxmas.rex` (238 asserts), `tests/test_laugh.rex`
  (105 nasty-snippet asserts, including Tom's 22 December rounds),
  `tests/test_round4.rex` (86 asserts: accessors, descriptors,
  Symbol, Proxy/Reflect, finally completions, mini-DOM host
  fixture), `tests/test_round5.rex` (109 asserts: Promise,
  async/await, virtual-clock timers, destructuring,
  generators, super/private, strict mode),
  `tests/test_collections.rex` (180 asserts: Map/Set/Weak*/
  Date), `tests/test_round6.rex` (68 asserts: BigInt),
  `tests/test_modules.rex` (105 asserts: modules, async
  generators, for-await), `tests/test_platform.rex`
  (252 asserts: URL/fetch/Event/encoding/Intl),
  `tests/test_round7_core.rex` (23: using/JSON modules),
  `tests/test_round7_typed.rex` (235: typed arrays/DataView),
  `tests/test_round7_regexp.rex` (117: named groups/lookbehind/
  unicode/sticky/indices), `tests/test_round7_platform.rex`
  (247: streams/Blob/MessageChannel/Intl/Temporal/language),
  `tests/test_round7_extra.rex` (32: WebSocket/Storage/digest),
  `tests/test_round7_unicode.rex` (46: Unicode audit),
  `tests/test_perf.rex` (40: acceleration reporting, digest
  vectors, index-hook/sort/JSON/codec/Math semantics),
  `tests/test_security.rex` (28: security-manager dispatch
  policy, captured references, UNKNOWN, loop/total budgets,
  host unknown) — 1,911 asserts in total, run with acceleration on and off;
  `tests/bench.rex` — benchmark suite (not in `run.sh`);
  `examples/christmas.js`

Attribution: idea Gemini; architecture/invitation, dispatch design
and security-manager design Tom Dyer; code Muse (Meta Muse). Merry Christmas.
