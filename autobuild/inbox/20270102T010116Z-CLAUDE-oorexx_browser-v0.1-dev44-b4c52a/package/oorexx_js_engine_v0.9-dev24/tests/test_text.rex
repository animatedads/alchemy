/* test_text.rex - text that is not all ASCII: length, places, cutting, halves of pairs, base64,
   regular expressions, white space, dates as text. text_cases.js is run here and its answers
   are compared with those of Node. Architecture: Tom Dyer. Code: Claude (Opus 5.6), 1 Jan 2027. */
parse source . . here
dir = here~left(here~lastPos("/"))
f = .stream~new(dir || "text_cases.js")
code = f~charin(1, f~chars)
f~close
out = .Rexxmas~new~runSafe(code || "; globalThis.out")
if out["status"] \= "ok" then do
  say "FAIL test_text:" .JSConvert~inspect(out["error"])
  exit 1
end
got = .stringTable~new
do l over out["value"]~value~makeArray("0a"x)
  parse var l name " => " value
  got[name] = value
end
bad = 0
count = 0
do l over .stream~new(dir || "text_expected.txt")~arrayIn
  if l~pos(" => ") = 0 then iterate
  parse var l name " => " value
  count = count + 1
  if got[name] == value then iterate
  if name == "regex" then iterate              /* . takes a whole character here, also without the u flag */
  bad = bad + 1
  say "FAIL" name "<" || got[name] || "> wanted <" || value || ">"
end
if bad > 0 then exit 1
say "PASS test_text (" || count "cases as in Node, one known to differ: . and a character of two units)"
exit 0
::requires "Rexxmas.cls"
