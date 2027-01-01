/* Rexxmas Round 7 suite (RegExp completion): named groups,
   lookbehind, unicode property escapes, u/v/y/d flags,
   matchAll, RegExp.escape. Positions are byte offsets into the
   Rexxmas byte string (see JSRegExp.cls header).
   Run from package root: REXX_PATH=src rexx tests/test_round7_regexp.rex */
signal on syntax name testFailed
engine = .Rexxmas~new
.R7State~setup(engine)

call section "named capture groups"
call checkRun "let m = /(?<y>\d{4})-(?<mo>\d{2})/.exec('x2026-12y'); m[0] + '|' + m.groups.y + '|' + m.groups.mo + '|' + m.index", "2026-12|2026|12|1"
call checkRun "Object.getPrototypeOf(/(?<a>x)/.exec('x').groups) === null", "true"
call checkRun "/x/.exec('x').groups", "undefined"
call checkRun "let m = /(?<a>x)|(?<b>y)/.exec('y'); m.groups.a + '|' + m.groups.b", "undefined|y"
call checkRun "/(?<q>[\x27\x22]).*?\k<q>/.test('\x27hi\x27')", "true"
call checkRun "/(?<q>[\x27\x22]).*?\k<q>/.test('\x27hi\x22')", "false"
call checkRun "'2026-12'.replace(/(?<y>\d+)-(?<mo>\d+)/, '$<mo>/$<y>')", "12/2026"
call checkRun "'2026-12'.replace(/(?<y>\d+)-(?<mo>\d+)/, (a, b, c, off, s, g) => g.mo + '/' + g.y)", "12/2026"
call checkRun "'ab'.replace(/b/, '$<y>')", "a$<y>"
call checkRun "'a1b'.split(/(?<d>\d)/).join('|')", "a|1|b"
call checkThrows "new RegExp('(?<a>x)(?<a>y)')", "SyntaxError"
call checkThrows "new RegExp('(?<a>x)|(?<a>y)')", "SyntaxError"
call checkThrows "new RegExp('(?<>x)')", "SyntaxError"
call checkThrows "new RegExp('(?<1a>x)')", "SyntaxError"
call checkThrows "new RegExp('\\k<nope>')", "SyntaxError"
call checkThrows "'ab'.replace(/(?<x>b)/, '$<y>')", "SyntaxError"

call section "lookbehind"
call checkRun "/(?<=\$)\d+/.exec('a $42 b')[0]", "42"
call checkRun "/(?<!\$)\b\d+/.exec('\$42 99')[0]", "99"
call checkRun "/(?<=\d+)px/.test('100px')", "true"
call checkRun "/(?<=a{2,3})b/.test('aaab')", "true"
call checkRun "/(?<=a{2,3})b/.test('ab')", "false"
call checkRun "/(?<=(a+))b/.exec('aab')[1]", "aa"
call checkRun "/(?<!a)b/.test('cb')", "true"
call checkRun "/(?<!a)b/.test('ab')", "false"
call checkRun "/(?<=ab+)c/.test('abbbc')", "true"
call checkRun "/(?<=(?<=a)b)c/.test('abc')", "true"
call checkRun "'100px 200em'.replace(/(?<=\d+)px/g, 'pt')", "100pt 200em"
call checkThrows "new RegExp('(?<=x')", "SyntaxError"
call checkThrows "new RegExp('(?<!x')", "SyntaxError"

call section "unicode property escapes"
call checkRun "/\p{L}+/u.exec('123abc!')[0]", "abc"
call checkRun "/\p{Letter}+/u.test('αβγ')", "true"
call checkRun "/\p{Script=Greek}+/u.exec('abαβγcd')[0]", "αβγ"
call checkRun "/\p{sc=Cyrillic}+/u.exec('abприветcd')[0]", "привет"
call checkRun "/\p{Script=Latin}+/u.exec('αβabc')[0]", "abc"
call checkRun "/\P{L}+/u.exec('abc123')[0]", "123"
call checkRun "/[\p{L}\p{N}]+/u.exec('!a1!')[0]", "a1"
call checkRun "/[^\p{L}]+/u.exec('abc123')[0]", "123"
call checkRun "/[\P{L}]+/u.exec('abc123')[0]", "123"
call checkRun "/\p{White_Space}/u.test('a b')", "true"
call checkRun "/\p{Nd}+/u.exec('x٤٥y')[0]", "٤٥"
call checkRun "/\p{Number}+/u.exec('x42y')[0]", "42"
call checkRun "/\p{Alphabetic}+/u.exec('9é9')[0]", "é"
call checkRun "/\p{gc=Lu}+/u.exec('abCD')[0]", "CD"
call checkRun "/\p{Lu}/iu.test('a')", "true"
call checkRun "/\p{L}/.test('p{L}')", "true"
call checkThrows "new RegExp('\\p{Foo}', 'u')", "SyntaxError"
call checkThrows "new RegExp('\\p{Script=Foo}', 'u')", "SyntaxError"
call checkThrows "new RegExp('\\pL', 'u')", "SyntaxError"
call checkThrows "new RegExp('[\\p{L}-z]', 'u')", "SyntaxError"

call section "u flag and code points"
call checkRun "/./u.exec('😀x')[0]", "😀"
call checkRun "/😀/u.test('a😀b')", "true"
call checkRun "/\u{1F600}/u.test('😀')", "true"
call checkRun "/\uD83D\uDE00/u.test('😀')", "true"
call checkRun "/[😀-🙏]/u.test('😁')", "true"
call checkRun "/é/iu.test('É')", "true"
call checkRun "/α/iu.test('Α')", "true"
call checkRun "/[α-ω]/iu.test('Ω')", "true"
call checkRun "/привет/iu.test('ПРИВЕТ')", "true"
call checkRun "/./u.test('\u2028')", "false"
call checkRun "/./su.test('\u2028')", "true"
call checkRun "/\s/.test('\u00a0')", "true"
call checkThrows "new RegExp('\\a', 'u')", "SyntaxError"
call checkThrows "new RegExp('\\xZ', 'u')", "SyntaxError"
call checkRun "/\xZ/.test('xZ')", "true"

call section "v flag set notation"
call checkRun "/[\q{ab|cd}]/v.test('xcdy')", "true"
call checkRun "/[\q{ab|cd}]+/v.exec('abcdab')[0]", "abcdab"
call checkRun "/[\q{a|ab}]/v.exec('ab')[0]", "ab"
call checkRun "/[[a-z]&&[^aeiou]]+/v.exec('aeioubcdfg')[0]", "bcdfg"
call checkRun "/[a-z--e]+/v.exec('abcdefg')[0]", "abcd"
call checkRun "/[[a-z]--[aeiou]]+/v.exec('aeioubcd')[0]", "bcd"
call checkRun "/[\p{L}&&\p{Script=Latin}]+/v.exec('αβabc')[0]", "abc"
call checkRun "/a/v.unicodeSets", "true"
call checkThrows "new RegExp('a', 'uv')", "SyntaxError"

call section "y sticky and lastIndex"
call checkRun "let r = /a/y; r.lastIndex = 1; r.test('ba') + '|' + r.lastIndex", "true|2"
call checkRun "let r = /a/y; r.test('ba') + '|' + r.lastIndex", "false|0"
call checkRun "let r = /a/g; r.exec('ba')[0] + '|' + r.lastIndex", "a|2"
call checkRun "let r = /a/; r.lastIndex = 1; r.exec('ba')[0] + '|' + r.lastIndex", "a|1"
call checkRun "let r = /a/g; r.lastIndex = 99; r.exec('a') + '|' + r.lastIndex", "null|0"
call checkRun "'aab'.replace(/a/gy, 'X')", "XXb"
call checkRun "'aab'.match(/a/gy).join(',')", "a,a"
call checkRun "'abc'.search(/b/y)", "-1"
call checkRun "'abc'.search(/a/y)", "0"
call checkRun "let r = /b/y; r.lastIndex = 1; 'abc'.replace(r, 'X') + '|' + r.lastIndex", "aXc|2"
call checkRun "'a,b,c'.split(/,/y).join('|')", "a|b|c"
call checkRun "/a/y.sticky", "true"

call section "d indices"
call checkRun "JSON.stringify(/(?<y>\d+)-(?<mo>\d+)/d.exec('x2026-12').indices)", "[[1,8],[1,5],[6,8]]"
call checkRun "JSON.stringify(/(?<y>\d+)-(?<mo>\d+)/d.exec('x2026-12').indices.groups)", "{""y"":[1,5],""mo"":[6,8]}"
call checkRun "let m = /(a)|(b)/d.exec('b'); m.indices[1] + '|' + m.indices[2][0]", "undefined|0"
call checkRun "/x/.exec('x').indices", "undefined"
call checkRun "/x/d.exec('x').indices.groups", "undefined"
call checkRun "/a/d.hasIndices", "true"

call section "flags"
call checkRun "String(/a/ygimsdv)", "/a/dgimsvy"
call checkRun "new RegExp('a', 'yud').flags", "duy"
call checkRun "/a/u.unicode + '|' + /a/.unicode", "true|false"
call checkRun "new RegExp(/a/dy).flags", "dy"
call checkThrows "new RegExp('a', 'gg')", "SyntaxError"
call checkThrows "new RegExp('a', 'z')", "SyntaxError"

call section "matchAll"
call checkRun "[...'a1 b2'.matchAll(/(?<l>[a-z])(?<n>\d)/gd)].map(x => x.groups.l + x.groups.n + '@' + x.indices[0][0]).join(',')", "a1@0,b2@3"
call checkRun "let r = /a/g; r.lastIndex = 2; [...'banana'.matchAll(r)].map(m => m.index).join(',') + '|' + r.lastIndex", "3,5|2"
call checkRun "[...'a1a2'.matchAll('a\\d')].length", "2"
call checkRun "[...'ab'.matchAll(/x*/g)].map(m => m.index).join(',')", "0,1,2"
call checkRun "[...'aab'.matchAll(/a/gy)].length", "2"
call checkThrows "'x'.matchAll(/x/)", "TypeError"

call section "RegExp.escape"
call checkRun "RegExp.escape('a.b*c')", "\x61\.b\*c"
call checkRun "RegExp.escape('1+1')", "\x31\+1"
call checkRun "RegExp.escape('-')", "\x2d"
call checkRun "RegExp.escape('a b')", "\x61\x20b"
call checkRun "new RegExp(RegExp.escape('a.b')).test('a.b')", "true"
call checkRun "new RegExp(RegExp.escape('a.b')).test('axb')", "false"
call checkThrows "RegExp.escape(42)", "TypeError"

call section "existing behaviour kept"
call checkRun "/a+b/i.test('AAB')", "true"
call checkRun "'aaa'.replace(/a/g, 'b')", "bbb"
call checkRun "'a,b;c'.split(/[,;]/).join('|')", "a|b|c"
call checkRun "'a1b2c'.split(/(\d)/).join('|')", "a|1|b|2|c"
call checkRun "/\bword\b/.test('a word here')", "true"
call checkRun "/^b/m.test('a' + String.fromCharCode(10) + 'b')", "true"
call checkThrows "/(a+)+$/.test('aaaaaaaaaaaaaaaaaaaaaaaaaaaaab')", "RangeError"

engine~dispose
say "PASS test_round7_regexp:" .R7State~count "asserts"
exit 0

testFailed:
cond = condition('O')
say "FAIL test_round7_regexp:" cond["MESSAGE"] cond["ADDITIONAL"]
exit 1

::routine section
  use strict arg name
  say "--" name
  return

::routine checkRun
  use strict arg source, expected
  out = .R7State~engine~runSafe(source)
  if out["status"] \= "ok" then do
    raise syntax 93.900 additional ("checkRun failed for: "source" -> "out["error"]~string)
  end
  call assertEq stringify(out["value"]), expected, source
  return

::routine checkThrows
  use strict arg source, needle
  out = .R7State~engine~runSafe(source)
  .R7State~bump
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
  .R7State~bump
  if actual~identityHash == .nil~identityHash then do
    if expected~identityHash == .nil~identityHash then return
    raise syntax 93.900 additional ("assertEq ["label"]: expected ["expected"] got [.nil]")
  end
  if actual \== expected then do
    raise syntax 93.900 additional ("assertEq ["label"]: expected ["expected"] got ["actual"]")
  end
  return

::class R7State public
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
