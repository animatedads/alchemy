/* test_dom.rex - the document as a page's script sees it: events, lists, selectors,
   texts, observers. dom_cases.js is run here, and its answers are compared with those
   that jsdom gives for the same file. Architecture: Tom Dyer. Code: Claude (Opus 5.6),
   1 Jan 2027. */
parse source . . here
dir = here~left(here~lastPos("/"))
js = .stream~new(dir || "dom_cases.js")
code = js~charin(1, js~chars)
js~close
b = .RexxmasBrowser~new(100, .nil)
b~loadHTML("<!DOCTYPE html><html><head></head><body><script>" || code || "</script></body>", 1, "http://a.test/")
bad = 0
do n over b~notices
  say "FAIL a notice:" n
  bad = bad + 1
end
got = answers(b~documentNode~bodyNode~getAttributeValue("data-out")~makeArray("0a"x))
b~close
want = answers(.stream~new(dir || "dom_expected.txt")~arrayIn)
/* what is known to differ still; one that comes right must be taken off */
open = .resources["OPEN"]
good = 0
do name over want~allIndexes
  mine = "(nothing)"
  if got~hasIndex(name) then mine = got[name]
  known = open~hasItem(name)
  if mine == want[name] then do
    good = good + 1
    if \known then iterate
    say "FAIL" name "is right now: take it off the list"
  end
  else do
    if known then iterate
    say "FAIL" name "<" || mine || "> wanted <" || want[name] || ">"
  end
  bad = bad + 1
end
if bad > 0 then do
  say "FAIL test_dom" bad "of" want~items
  exit 1
end
say "PASS test_dom (" || good "of" want~items "as in jsdom," open~items "known to differ)"
exit 0
answers: procedure
  use arg lines
  t = .stringTable~new
  do l over lines
    if l~pos(" => ") = 0 then iterate
    parse var l name " => " value
    t[name] = value
  end
  return t
::requires "Browser.cls"
::resource OPEN
toString
id reflects
numbers reflect
input type
anchor
style
style remove
table
table delete
form elements
form of
labels
select add
selectedOptions
option text
selection range
valueAsNumber
document bits
title
range text
range extract
range insert
range delete
createElementNS
svg case
entities
parse table
parse p
parse misnest
script by append
window names
history
::END
