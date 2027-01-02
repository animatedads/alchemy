/* test_intl.rex - dates, times and numbers in six languages and any time zone, line for line as Node writes them
   (tests/intl_cases.js, tests/intl_cases.txt). Architecture: Tom Dyer. Code: Claude (Opus 5.6). */
parse source . . me
here = left(me, lastpos("/", me~translate("/", "\")))
script = .stream~new(here"intl_cases.js")~~open("read")
wanted = .stream~new(here"intl_cases.txt")~~open("read")
text = script~charin(1, script~chars)
lines = wanted~charin(1, wanted~chars)~makeArray("0A"x)
script~close
wanted~close
engine = .Rexxmas~new
dummy = engine~run("globalThis.said = []; console.log = (x) => { said.push(x); };")
dummy = engine~run(text)
got = engine~eval("said.join('\n')")~value~makeArray("0A"x)
bad = 0
do i = 1 to max(lines~items, got~items)
  if got[i] == lines[i] then iterate
  bad = bad + 1
  say "FAIL test_intl, wanted:" lines[i]
  say "                  have:" got[i]
end
if lines~items < 300 then bad = bad + 1
if bad > 0 then exit 1
say "PASS test_intl ("lines~items "lines as Node has them)"
exit 0
::requires "Rexxmas.cls"
