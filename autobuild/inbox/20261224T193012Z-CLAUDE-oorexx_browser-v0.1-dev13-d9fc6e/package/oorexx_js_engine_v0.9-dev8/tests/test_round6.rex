/* Rexxmas Round 6 suite: BigInt, modules, async generators,
   URL/fetch/Event/FormData platform classes, encoding, Intl.
   Run from package root: REXX_PATH=src rexx tests/test_round6.rex */
signal on syntax name testFailed
engine = .Rexxmas~new
.R6State~setup(engine)

call section "BigInt literals and arithmetic"
call checkRun "typeof 123n", "bigint"
call checkRun "123n + 1n", "124"
call checkRun "9007199254740993n + 1n", "9007199254740994"
call checkRun "0x10n + 0b101n + 0o17n", "36"
call checkRun "1_000_000n + 1n", "1000001"
call checkRun "10n - 25n", "-15"
call checkRun "6n * 7n", "42"
call checkRun "10n / 3n", "3"
call checkRun "-10n / 3n", "-3"
call checkRun "10n % 3n", "1"
call checkRun "-10n % 3n", "-1"
call checkRun "2n ** 64n", "18446744073709551616"
call checkRun "-5n", "-5"
call checkRun "let x = 5n; x += 2n; x *= 3n; x", "21"
call checkRun "let x = 5n; x++; ++x; x", "7"
call checkThrows "1n / 0n", "RangeError"
call checkThrows "1n % 0n", "RangeError"
call checkThrows "2n ** -1n", "RangeError"
call checkThrows "1n + 1", "TypeError"
call checkThrows "1 + 1n", "TypeError"
call checkThrows "1n * '2'", "TypeError"
call checkThrows "+1n", "TypeError"
call checkRun "'x' + 1n", "x1"
call checkRun "1n + 'x'", "1x"
call checkRun "`v=${42n}`", "v=42"

call section "BigInt comparison and equality"
call checkRun "1n < 2n", "true"
call checkRun "2n <= 2n", "true"
call checkRun "1n < 2", "true"
call checkRun "2n > 1.5", "true"
call checkRun "1n == 1", "true"
call checkRun "1n === 1", "false"
call checkRun "1n == '1'", "true"
call checkRun "1n == 'x'", "false"
call checkRun "0n == false", "true"
call checkRun "Object.is(1n, 1n)", "true"
call checkRun "!0n", "true"
call checkRun "0n ? 'y' : 'n'", "n"
call checkRun "5n ? 'y' : 'n'", "y"

call section "BigInt bitwise"
call checkRun "5n & 3n", "1"
call checkRun "5n | 3n", "7"
call checkRun "5n ^ 3n", "6"
call checkRun "~5n", "-6"
call checkRun "1n << 10n", "1024"
call checkRun "1024n >> 3n", "128"
call checkRun "-8n >> 2n", "-2"
call checkRun "-1n >> 1n", "-1"
call checkRun "let x = 1n; x <<= 4n; x |= 3n; x", "19"
call checkThrows "1n >>> 1n", "TypeError"
call checkThrows "1n & 1", "TypeError"

call section "BigInt conversion"
call checkRun "BigInt(42)", "42"
call checkRun "BigInt('42')", "42"
call checkRun "BigInt('0x1f')", "31"
call checkRun "BigInt(true)", "1"
call checkRun "BigInt('')", "0"
call checkThrows "BigInt(1.5)", "RangeError"
call checkThrows "BigInt('x')", "SyntaxError"
call checkThrows "new BigInt(1)", "TypeError"
call checkRun "(255n).toString(16)", "ff"
call checkRun "(255n).toString()", "255"
call checkRun "BigInt.asIntN(8, 255n)", "-1"
call checkRun "BigInt.asUintN(8, -1n)", "255"
call checkRun "BigInt.asIntN(0, 5n)", "0"
call checkRun "Object.prototype.toString.call(1n)", "[object BigInt]"
call checkRun "typeof Object(1n)", "object"
call checkThrows "JSON.stringify(1n)", "TypeError"
call checkThrows "JSON.stringify({a: 1n})", "TypeError"
call checkRun "String(42n)", "42"
call checkRun "Number(42n)", "42"

engine~dispose
say "PASS test_round6:" .R6State~count "asserts"
exit 0

testFailed:
cond = condition('O')
say "FAIL test_round6:" cond["MESSAGE"] cond["ADDITIONAL"]
exit 1

::routine section
  use strict arg name
  say "--" name
  return

::routine check
  use strict arg source, expected
  v = .R6State~engine~eval(source)
  call assertEq stringify(v), expected, source
  return

::routine checkRun
  use strict arg source, expected
  out = .R6State~engine~runSafe(source)
  if out["status"] \= "ok" then do
    raise syntax 93.900 additional ("checkRun failed for: "source" -> "out["error"]~string)
  end
  call assertEq stringify(out["value"]), expected, source
  return

::routine checkThrows
  use strict arg source, needle
  out = .R6State~engine~runSafe(source)
  .R6State~bump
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
  .R6State~bump
  if actual~identityHash == .nil~identityHash then do
    if expected~identityHash == .nil~identityHash then return
    raise syntax 93.900 additional ("assertEq ["label"]: expected ["expected"] got [.nil]")
  end
  if actual \== expected then do
    raise syntax 93.900 additional ("assertEq ["label"]: expected ["expected"] got ["actual"]")
  end
  return

::class R6State public
::method setup class unguarded
  expose engine count
  use strict arg engineArg
  engine = engineArg
  count = 0
::method engine class unguarded
  expose engine
  return engine
::method count class unguarded
  expose count
  return count
::method bump class unguarded
  expose count
  count = count + 1
  return count

::requires "Rexxmas.cls"
