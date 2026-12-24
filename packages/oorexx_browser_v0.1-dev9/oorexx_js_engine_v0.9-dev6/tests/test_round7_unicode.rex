/* Rexxmas Round 7 Unicode audit: code points over UTF-8 byte
   strings, normalize, Segmenter, Turkish locale case.
   Indices/length are BYTE offsets (documented deviation). */
signal on syntax name testFailed
engine = .Rexxmas~new
.R7UState~setup(engine)

call section "codePointAt / fromCodePoint"
call checkRun "'αβγ'.codePointAt(0).toString(16)", "3b1"
call checkRun "'αβγ'.codePointAt(2).toString(16)", "3b2"
call checkRun "'😀'.codePointAt(0).toString(16)", "1f600"
call checkRun "'abc'.codePointAt(1)", "98"
call checkRun "'α'.codePointAt(5) === undefined", "true"
call checkRun "String.fromCodePoint(0x3b1, 0x1F600, 0x130)", "α😀İ"
call checkThrows "String.fromCodePoint(0x110000)", "RangeError"
call checkThrows "String.fromCodePoint(-1)", "RangeError"

call section "code-point iteration"
call checkRun "[...'aα😀b'].join('|')", "a|α|😀|b"
call checkRun "[...'αβγ'].length", "3"
call checkRun "let out=''; for (const c of 'привет') out += c + '-'; out", "п-р-и-в-е-т-"
call checkRun "Array.from('İstanbul').length", "8"

call section "byte-model indices, boundary-safe slice/at"
call checkRun "'αβγ'.length", "6"
call checkRun "'αβγ'.slice(1)", "βγ"
call checkRun "'αβγ'.slice(0, 3)", "αβ"
call checkRun "'αβγ'.at(-1)", "γ"
call checkRun "'αβγ'.at(0)", "α"
call checkRun "'αβ'.padStart(6, '*').length", "6"
call checkRun "'α'.repeat(3)", "ααα"
call checkRun "'αβγ'.indexOf('β')", "2"

call section "case mapping"
call checkRun "'İstanbul'.toLocaleUpperCase('tr')", "İSTANBUL"
call checkRun "'istanbul'.toLocaleUpperCase('tr')", "İSTANBUL"
call checkRun "'Iİıi'.toLocaleLowerCase('tr')", "ıiıi"
call checkRun "'I'.toLocaleLowerCase('tr')", "ı"
call checkRun "'i'.toLocaleUpperCase('tr')", "İ"
call checkRun "'ΟΔΟΣ'.toLowerCase()", "οδος"
call checkRun "'ΣΣ'.toLowerCase()", "σς"
call checkRun "'привет'.toUpperCase()", "ПРИВЕТ"
call checkRun "'ПРИВЕТ'.toLowerCase()", "привет"
call checkRun "'straße'.toUpperCase()", "STRASSE"
call checkRun "'İ'.toLowerCase().length", "3"

call section "normalize"
call checkRun "'é'.normalize('NFD').length", "3"
call checkRun "'é'.normalize('NFC')", "é"
call checkRun "'é'.normalize('NFC').length", "2"
call checkRun "'ά'.normalize('NFD').length", "4"
call checkRun "'ά'.normalize('NFC')", "ά"
call checkRun "'ñ'.normalize('NFD').length", "3"
call checkRun "'Å'.normalize('NFD').length", "3"
call checkThrows "'x'.normalize('XYZ')", "RangeError"

call section "Intl.Segmenter"
call checkRun "let seg = new Intl.Segmenter('el', {granularity:'word'}); [...seg.segment('γεια σου κόσμε')].filter(x => x.isWordLike).map(x => x.segment).join('|')", "γεια|σου|κόσμε"
call checkRun "let seg = new Intl.Segmenter('tr', {granularity:'word'}); [...seg.segment('İstanbul güzel')].filter(x => x.isWordLike).length", "2"
call checkRun "let g = new Intl.Segmenter('en', {granularity:'grapheme'}); [...g.segment('é😀a')].length", "3"
call checkRun "let g = new Intl.Segmenter('en'); [...g.segment('🇬🇷x')].length", "2"
call checkRun "let g = new Intl.Segmenter('en'); g.segment('αβ').containing(2).segment", "β"
call checkRun "let s = new Intl.Segmenter('en', {granularity:'sentence'}); [...s.segment('One. Two! Three?')].length", "3"
call checkRun "new Intl.Segmenter('en-GB').resolvedOptions().granularity", "grapheme"

say "PASS test_round7_unicode:" .R7UState~count "asserts"
exit 0

testFailed:
cond = condition('O')
say "FAIL test_round7_unicode:" cond["MESSAGE"] cond["PROGRAM"]
do line over cond["TRACEBACK"]
  say line
end
exit 1

::routine section
  use strict arg name
  say "--" name
  return

::routine checkRun
  use strict arg source, expected
  out = .R7UState~engine~runSafe(source)
  if out["status"] \= "ok" then do
    raise syntax 93.900 additional ("checkRun failed for: "source" -> "out["error"]~string)
  end
  call assertEq stringify(out["value"]), expected, source
  return

::routine checkThrows
  use strict arg source, needle
  out = .R7UState~engine~runSafe(source)
  .R7UState~bump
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
  .R7UState~bump
  if actual \== expected then do
    raise syntax 93.900 additional ("assertEq ["label"]: expected ["expected"] got ["actual"]")
  end
  return

::class R7UState public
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
