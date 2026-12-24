/* Rexxmas test suite. Asserts RAISE on failure (genuinely fatal);
   EXIT inside a routine would only return from the routine.
   Run from package root: REXX_PATH=src rexx tests/test_rexxmas.rex */
signal on syntax name testFailed
engine = .Rexxmas~new
.TestState~setup(engine)

call section "arithmetic and coercion"
call check "1 + 2 * 3", "7"
call check "(1 + 2) * 3", "9"
call check "10 / 4", "2.5"
call check "10 % 3", "1"
call check "-10 % 3", "-1"
call check "2 ** 10", "1024"
call check "2 ** -1", "0.5"
call check "'5' + 3", "53"
call check "5 + '3'", "53"
call check "'5' - 3", "2"
call check "'5' * '2'", "10"
call check "3 + true", "4"
call check "3 + null", "3"
call check "isNaN(3 + undefined)", "true"
call check "1 / 0", "Infinity"
call check "-1 / 0", "-Infinity"
call check "isNaN(0 / 0)", "true"
call check "0x10 + 0xff", "271"
call check "1e3 + 0.5", "1000.5"
call check "5 & 3", "1"
call check "5 | 3", "7"
call check "5 ^ 3", "6"
call check "1 << 8", "256"
call check "-5 >> 1", "-3"
call check "~5", "-6"
call check "typeof 42", "number"
call check "typeof 'x'", "string"
call check "typeof true", "boolean"
call check "typeof undefined", "undefined"
call check "typeof null", "object"
call check "typeof {}", "object"
call check "typeof []", "object"
call check "typeof function() {}", "function"
call check "typeof notDeclaredAnywhere", "undefined"

call section "comparison and equality"
call check "1 < 2", "true"
call check "'10' < '2'", "true"
call check "'10' < 2", "false"
call check "null == undefined", "true"
call check "null === undefined", "false"
call check "'' == 0", "true"
call check "'0' == false", "true"
call check "[] == false", "true"
call check "NaN === NaN", "false"
call check "NaN !== NaN", "true"
call check "1 == '1'", "true"
call check "1 === '1'", "false"
call check "0 || 'x'", "x"
call check "1 && 2", "2"
call check "0 && 2", "0"
call check "null ?? 'dflt'", "dflt"
call check "0 ?? 'dflt'", "0"
call check "!''", "true"
call check "!'x'", "false"
call check "true ? 'y' : 'n'", "y"

call section "strings"
call check "'hello'.length", "5"
call check "'hello'.toUpperCase()", "HELLO"
call check "'HELLO'.toLowerCase()", "hello"
call check "'hello world'.indexOf('world')", "6"
call check "'hello'.slice(1, 3)", "el"
call check "'hello'.slice(-2)", "lo"
call check "'a,b,c'.split(',').length", "3"
call check "'a,b,c'.split(',')[1]", "b"
call check "'  pad  '.trim()", "pad"
call check "'ha'.repeat(3)", "hahaha"
call check "'hello'.replace('l', 'L')", "heLlo"
call check "'hello'.charAt(1)", "e"
call check "'hello'[1]", "e"
call check "'hello'.includes('ell')", "true"
call check "'hello'.startsWith('he')", "true"
call check "'hello'.endsWith('lo')", "true"
call check "`sum=${1 + 2}`", "sum=3"
call check "`nested ${`inner ${40 + 2}`}`", "nested inner 42"
call check "String(42)", "42"
call check "Number('42') + 1", "43"
call check "parseInt('42px')", "42"
call check "parseInt('ff', 16)", "255"
call check "parseFloat('2.5em')", "2.5"

call section "arrays"
call check "[1,2,3].length", "3"
call check "[1,2,3].join('-')", "1-2-3"
call check "[1,2,3].map(x => x * 2).join(',')", "2,4,6"
call check "[1,2,3,4].filter(x => x % 2 === 0).join(',')", "2,4"
call check "[1,2,3,4].reduce((a, b) => a + b, 0)", "10"
call check "[3,1,2].sort().join(',')", "1,2,3"
call check "[10,9,1].sort((a, b) => a - b).join(',')", "1,9,10"
call check "[1,2,3].indexOf(2)", "1"
call check "[1,2,3].includes(3)", "true"
call check "[1,2,3].slice(1).join(',')", "2,3"
call check "[1,2].concat([3], 4).join(',')", "1,2,3,4"
call check "Array.isArray([])", "true"
call check "Array.isArray({})", "false"
call checkRun "let a = [1,2]; a.push(3); a.length", "3"
call checkRun "let a = [1,2,3]; a.pop()", "3"
call checkRun "let a = [1,2,3]; a.shift(); a.join(',')", "2,3"
call checkRun "let a = [2,3]; a.unshift(1); a.join(',')", "1,2,3"
call checkRun "let s = 0; [1,2,3].forEach(x => { s += x; }); s", "6"
call check "[1,2,3].find(x => x > 1)", "2"
call check "[1,2,3].some(x => x > 2)", "true"
call check "[1,2,3].every(x => x > 0)", "true"
call check "[...[1,2], 3].join(',')", "1,2,3"
call check "[[1,[2]],3].flat(2).join(',')", "1,2,3"

call section "objects and prototypes"
call checkRun "let o = {a: 1, b: 2}; o.a + o.b", "3"
call checkRun "let o = {}; o.x = 5; o.x", "5"
call checkRun "let o = {a: 1}; delete o.a; o.a", "undefined"
call check "'a' in {a: 1}", "true"
call check "Object.keys({a: 1, b: 2}).join(',')", "a,b"
call check "Object.values({a: 1, b: 2}).join(',')", "1,2"
call checkRun "function Animal(name) { this.name = name; } " ,
  "Animal.prototype.speak = function() { return this.name + ' makes a noise'; }; " ,
  "let a = new Animal('cat'); a.speak()", "cat makes a noise"
call checkRun "function Animal() {} let a = new Animal(); a instanceof Animal", "true"
call checkRun "function Animal() {} let a = new Animal(); a instanceof Object", "true"
call checkRun "let proto = {greet: function() { return 'hi ' + this.name; }}; " ,
  "let o = Object.create(proto); o.name = 'tom'; o.greet()", "hi tom"
call checkRun "let o = {n: 5, get: function() { return this.n; }}; o.get()", "5"
call checkRun "let o = {n: 5, get() { return this.n; }}; o.get()", "5"
call checkRun "let k = 'dyn'; let o = {[k]: 7}; o.dyn", "7"
call checkRun "let x = 3; let o = {x}; o.x", "3"
call checkRun "let o = {a: 1}; let p = {...o, b: 2}; p.a + p.b", "3"

call section "constructor return rule"
call checkRun "function Foo() { this.a = 1; return {b: 2}; } let f = new Foo(); f.b", "2"
call checkRun "function Foo() { this.a = 1; return 42; } let f = new Foo(); f.a", "1"
call checkRun "function Foo() { this.a = 1; } let f = new Foo(); f.a", "1"

call section "functions, closures, hoisting"
call checkRun "function fib(n) { return n < 2 ? n : fib(n-1) + fib(n-2); } fib(15)", "610"
call checkRun "let c = (() => { let n = 0; return () => ++n; })(); c(); c(); c()", "3"
call checkRun "function later() { return 1; } later()", "1"
call checkRun "var hoisted; typeof hoisted", "undefined"
call checkRun "function add(a, b = 10) { return a + b; } add(5)", "15"
call checkRun "function sum(...xs) { return xs.reduce((a, b) => a + b, 0); } sum(1,2,3,4)", "10"
call checkRun "function f() { return arguments.length; } f(1,2,3)", "3"
call checkRun "let o = {n: 7, make: function() { return () => this.n; }}; o.make()()", "7"
call checkRun "function greet(g) { return g + ' ' + this.name; } " ,
  "greet.call({name: 'tom'}, 'hi')", "hi tom"
call checkRun "function greet(g) { return g + ' ' + this.name; } " ,
  "greet.apply({name: 'tom'}, ['hi'])", "hi tom"
call checkRun "function greet() { return 'hi ' + this.name; } " ,
  "let bound = greet.bind({name: 'tom'}); bound()", "hi tom"
call checkRun "let fns = []; for (var i = 0; i < 3; i++) fns.push(() => i); " ,
  "fns.map(f => f()).join(',')", "3,3,3"
call checkRun "let fns = []; for (let i = 0; i < 3; i++) fns.push(() => i); " ,
  "fns.map(f => f()).join(',')", "0,1,2"

call section "control flow"
call checkRun "let s = 0; for (let i = 1; i <= 10; i++) s += i; s", "55"
call checkRun "let s = ''; for (const c of 'abc') s += c + '.'; s", "a.b.c."
call checkRun "let s = ''; for (const k in {a: 1, b: 2}) s += k; s", "ab"
call checkRun "let n = 0; while (n < 5) n++; n", "5"
call checkRun "let n = 0; do { n++; } while (n < 3); n", "3"
call checkRun "let s = 0; for (let i = 0; i < 10; i++) { if (i === 3) continue; if (i === 6) break; s += i; } s", "12"
call checkRun "function classify(n) { switch (n) { case 1: return 'one'; case 2: return 'two'; default: return 'many'; } } classify(2)", "two"
call checkRun "let x = 5; x += 3; x *= 2; x", "16"
call checkRun "let x = 5; let y = x++; x + ',' + y", "6,5"
call checkRun "let x = 5; let y = ++x; x + ',' + y", "6,6"

call section "exceptions"
call checkRun "try { throw new Error('boom'); } catch (e) { e.message }", "boom"
call checkRun "try { throw 'plain'; } catch (e) { e }", "plain"
call checkRun "let log = ''; try { log += 'a'; } finally { log += 'b'; } log", "ab"
call checkRun "let log = ''; try { throw 1; } catch (e) { log += 'c'; } finally { log += 'f'; } log", "cf"
call checkThrows "notDeclaredAnywhere + 1", "ReferenceError"
call checkThrows "let o = {}; o.missing()", "TypeError"
call checkThrows "let x = null; x.y", "TypeError"
call checkThrows "let x = ;", "SyntaxError"

call section "classes"
call checkRun "class Animal { constructor(name) { this.name = name; } " ,
  "speak() { return this.name + ' speaks'; } } new Animal('cat').speak()", "cat speaks"
call checkRun "class Animal { constructor(name) { this.name = name; } } " ,
  "class Dog extends Animal { constructor(name) { super(name); this.good = true; } } " ,
  "let d = new Dog('rex'); d.name + ':' + d.good + ':' + (d instanceof Animal)", "rex:true:true"
call checkRun "class Counter { static make() { return new Counter(); } " ,
  "constructor() { this.n = 0; } inc() { return ++this.n; } } " ,
  "let c = Counter.make(); c.inc(); c.inc()", "2"

call section "JSON and Math"
call check "JSON.stringify({a: [1, 'x', null, true]})", '{"a":[1,"x",null,true]}'
call check "JSON.parse('{""a"": 42}').a", "42"
call checkRun "let o = JSON.parse(JSON.stringify({x: [1, {y: 2}]})); o.x[1].y", "2"
call check "JSON.stringify([undefined, function() {}])", "[null,null]"
call check "Math.floor(3.7)", "3"
call check "Math.ceil(3.2)", "4"
call check "Math.round(3.5)", "4"
call check "Math.max(1, 9, 3)", "9"
call check "Math.min(1, 9, 3)", "1"
call check "Math.pow(2, 10)", "1024"
call check "Math.sqrt(144)", "12"
call check "Math.abs(-5)", "5"
call checkRun "let r = Math.random(); r >= 0 && r < 1", "true"
call check "(3.14159).toFixed(2)", "3.14"
call check "(255).toString(16)", "ff"

call section "ToPrimitive hints"
call checkRun "let o = {valueOf: function() { return 40; }}; o + 2", "42"
call checkRun "let o = {toString: function() { return 'hi'; }}; String(o)", "hi"
call checkRun "let o = {valueOf: function() { return 1; }, " ,
  "toString: function() { return 'str'; }}; o + ''", "1"
call checkRun "let o = {valueOf: function() { return 1; }, " ,
  "toString: function() { return 'str'; }}; String(o)", "str"
call check "[] + []", ""
call check "[] + {}", "[object Object]"

call section "ooRexx operator dispatch"
a = .JSString~new("5")
b = engine~value(3)
call assertEq (a + b)~value, "53", "wrapped '5' + 3 is JS string concat"
call assertEq (engine~value(5) + .JSString~new("3"))~value, "53", "5 + '3'"
call assertEq (.JSString~new("5") - engine~value(3))~value, 2, "'5' - 3 numeric"
call assertEq (engine~value(2) ** engine~value(10))~value, 1024, "operator **"
call assertEq (engine~value(1) < engine~value(2))~value, 1, "operator < JSBoolean"
call assertEq (engine~value(1) = .JSString~new("1"))~value, 1, "operator = loose"
call assertEq (engine~value(1) == .JSString~new("1"))~value, 0, "operator == strict"
call assertEq (-.JSString~new("5"))~value, -5, "prefix -"
call assertEq (\engine~value(0))~value, 1, "prefix not"
call assertEq (.JSValue~wrap(5) + .JSString~new("3"))~value, "53", "JSValue~wrap helper"
plain = "5" + engine~value(3)
call assertEq plain, 8, "asymmetry: plain Rexx '5' + jsNumber is Rexx arithmetic"

call section "generated-id dispatch (Tom's design)"
obj = engine~eval("({ greet: function(n) { return 'hello ' + n; }, count: 7 })")
call assertTrue obj~jsObjId~left(5) = "jsobj", "object has jsobj id"
greetId = obj~jsDispatchId("greet")
call assertTrue greetId~left(8) = "jsmethod", "greet registered under generated id"
call assertEq length(greetId), 26, "generated id is very long"
table = obj~methodDispatchTable~toString("L", ";")
call assertTrue pos("greet -> "greetId, table) > 0, "dispatch table shows exact name -> id"
call assertEq obj~sendWith(upper(greetId), .array~of("tom")), "hello tom", "dispatch by generated id from ooRexx"
call assertEq obj~greet("tom"), "hello tom", "Rexx-side convenience unique match"
call assertEq obj~count, 7, "data property via unknown"
call assertEq obj~missing, .nil, "missing property via unknown is .nil"
call assertThrowsRexx obj, "nosuchmethod", .array~of(1), "calling missing method raises"

call section "case variants foo/Foo"
caseObj = engine~eval("({ foo: function() { return 'lower'; }, Foo: function() { return 'upper'; } })")
fooId = caseObj~jsDispatchId("foo")
capId = caseObj~jsDispatchId("Foo")
call assertTrue fooId \== capId, "foo and Foo get distinct generated ids"
call assertEq caseObj~sendWith(upper(fooId), .array~new), "lower", "exact dispatch foo"
call assertEq caseObj~sendWith(upper(capId), .array~new), "upper", "exact dispatch Foo"
call checkRun "let o = {foo: 1, Foo: 2}; o.foo + ',' + o.Foo", "1,2"
call assertThrowsRexx caseObj, "foo", .array~new, "ambiguous Rexx-side send raises"

call section "reassignment, stale id, deletion"
thing = engine~eval("({ act: function() { return 'v1'; } })")
engine~registerHost("thing", thing)
oldId = thing~jsDispatchId("act")
call assertEq thing~act, "v1", "v1 dispatch"
engine~run("thing.act = function() { return 'v2'; };")
newId = thing~jsDispatchId("act")
call assertTrue newId \== oldId, "reassignment gets fresh generated id"
call assertEq thing~act, "v2", "v2 dispatch"
call assertThrowsRexx thing, upper(oldId), .array~new, "stale id dispatch fails cleanly"
engine~run("delete thing.act;")
call assertEq .JSMethodDispatch~lookup(newId), .nil, "deletion removes registry entry"
call assertThrowsRexx thing, upper(newId), .array~new, "deleted id dispatch fails"

call section "built-in-named JS properties"
builtinObj = engine~eval("({ toString: function() { return 'custom'; }, " ,
  "string: function() { return 'js-string'; }, class: 'js-class' })")
call checkRun "let o = {toString: function() { return 'custom'; }}; String(o)", "custom"
call assertEq builtinObj~jsCall("string"), "js-string", "JS string property via jsCall"
call assertEq builtinObj~jsGet("class")~value, "js-class", "JS class property exact"
call assertTrue builtinObj~string \== "js-string", "ooRexx STRING machinery not clobbered"
call assertTrue builtinObj~class~identityHash == .JSObject~identityHash, "ooRexx CLASS machinery not clobbered"

call section "prototype method dispatch from ooRexx"
engine~run("function Greeter(name) { this.name = name; } " ,
  "Greeter.prototype.hello = function() { return 'hi ' + this.name; };")
greeter = engine~eval("new Greeter('tom')")
call assertEq greeter~hello, "hi tom", "prototype method via unknown convenience"
helloId = greeter~jsDispatchId("hello")
call assertEq greeter~sendWith(upper(helloId), .array~new), "hi tom", "prototype method by generated id on instance"

call section "host object seam"
counter = .Counter~new
wrapper = engine~registerHost("counter", counter)
call checkRun "counter.increment(); counter.increment(); counter.getCount()", "2"
call check "counter.label", "host-counter"
engine~run("counter.double = function() { return this.getCount() * 2; };")
call check "counter.double()", "4"
call assertEq wrapper~double, 4, "JS method added to host wrapper, called from ooRexx"
call assertEq wrapper~increment, 3, "host method via wrapper unknown"

call section "Christmas demo"
sink = .array~new
engine~setOutput(sink)
demo = readWholeFile("examples/christmas.js")
out = engine~runSafe(demo)
engine~setOutput(.nil)
call assertEq out["status"], "ok", "christmas demo runs"
expected = .array~new
expected~append("The team:")
expected~append("  Rudolph leads the team, nose glowing red, speed 45")
expected~append("  Dasher flies at 42 with a brown nose")
expected~append("  Dancer flies at 38 with a brown nose")
expected~append("  Prancer flies at 40 with a brown nose")
expected~append("  Vixen flies at 39 with a brown nose")
expected~append("  Comet flies at 44 with a brown nose")
expected~append("  Cupid flies at 37 with a brown nose")
expected~append("  Donner flies at 41 with a brown nose")
expected~append("  Blitzen flies at 43 with a brown nose")
expected~append("Fast enough for Christmas Eve: Rudolph, Dasher, Prancer, Comet, Donner, Blitzen")
expected~append("Average speed: 41.0")
expected~append("Santa has delivered 1000000 gifts")
expected~append("Santa has delivered 1250000 gifts")
expected~append("Ho ho ho!")
expected~append("2 sleeps to go")
expected~append("1 sleeps to go")
expected~append("Merry Christmas!")
expected~append('Manifest: {"sleigh":"Rexxmas-1","reindeer":9,"magic":true}')
expected~append("Engine: Rexxmas (ooRexx) version 0.7")
call assertEq sink~items, expected~items, "christmas demo line count"
do i = 1 to expected~items
  call assertEq sink[i], expected[i], "christmas demo line" i
end

say "PASS test_rexxmas:" .TestState~count "asserts"
exit 0

testFailed:
cond = condition('O')
say "FAIL test_rexxmas:" cond["MESSAGE"] cond["ADDITIONAL"]
exit 1

::routine section
  use strict arg name
  say "--" name
  return

::routine check
  use strict arg source, expected
  engine = .TestState~engine
  v = engine~eval(source)
  actual = stringify(v)
  call assertEq actual, expected, source
  return

::routine checkRun
  use strict arg source, expected
  engine = .TestState~engine
  out = engine~runSafe(source)
  if out["status"] \= "ok" then do
    raise syntax 93.900 additional ("checkRun failed for: "source" -> "out["error"]~string)
  end
  call assertEq stringify(out["value"]), expected, source
  return

::routine checkThrows
  use strict arg source, needle
  engine = .TestState~engine
  out = engine~runSafe(source)
  .TestState~bump
  if out["status"] = "ok" then do
    raise syntax 93.900 additional ("expected throw for: "source)
  end
  errText = out["error"]~string
  if out["error"]~isA(.JSValue) then errText = .JSConvert~inspect(out["error"])
  if pos(needle, errText) = 0 then do
    raise syntax 93.900 additional ("throw for "source" missing '"needle"': "errText)
  end
  return

::routine stringify
  use strict arg v
  if v~isA(.JSString) then return v~value
  if v~isA(.JSUndefined) then return "undefined"
  if v~isA(.JSNull) then return "null"
  return .JSConvert~toStringJS(v)

::routine assertEq
  use strict arg actual, expected, label
  .TestState~bump
  if actual~identityHash == .nil~identityHash then do
    if expected~identityHash == .nil~identityHash then return
    raise syntax 93.900 additional ("assertEq ["label"]: expected ["expected"] got [.nil]")
  end
  if actual \== expected then do
    raise syntax 93.900 additional ("assertEq ["label"]: expected ["expected"] got ["actual"]")
  end
  return

::routine assertTrue
  use strict arg cond, label
  .TestState~bump
  if \cond then raise syntax 93.900 additional ("assertTrue failed ["label"]")
  return

::routine assertThrowsRexx
  use strict arg obj, msg, args, label
  .TestState~bump
  signal on syntax name caught
  obj~sendWith(msg, args)
  raise syntax 93.900 additional ("expected ooRexx raise ["label"]")
  caught:
  return

::routine readWholeFile
  use strict arg path
  stream = .stream~new(path)
  if stream~open("READ") \= "READY:" then do
    raise syntax 93.900 additional ("cannot open "path)
  end
  content = stream~charin(, stream~chars)
  stream~close
  return content

::class TestState public
::method setup class
  expose engine count
  use strict arg engineArg
  engine = engineArg
  count = 0
::method engine class
  expose engine
  return engine
::method count class
  expose count
  return count
::method bump class
  expose count
  count = count + 1
  return count

::class Counter public
::method init
  expose count
  count = 0
::method increment
  expose count
  count = count + 1
  return count
::method getCount
  expose count
  return count
::method jsHostGet
  use strict arg key
  if key = "label" then return "host-counter"
  return .nil

::requires "Rexxmas.cls"
