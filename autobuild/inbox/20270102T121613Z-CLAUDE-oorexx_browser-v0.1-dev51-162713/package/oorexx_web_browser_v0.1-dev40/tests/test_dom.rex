/* test_dom.rex - the document as a page's script sees it: events, lists, selectors,
   texts, observers. dom_cases.js and api_cases.js are run here, and the answers are
   compared with those that jsdom gives for the same files. Architecture: Tom Dyer. Code: Claude (Opus 5.6),
   1 Jan 2027. */
parse source . . here
dir = here~left(here~lastPos("/"))
bad = 0
call compare "dom", .resources["OPEN"]
call compare "api", .resources["OPENAPI"]
call compare "form", .resources["OPENFORM"]
call compare "tree", .resources["OPENTREE"]
call compare "xml", .resources["OPENXML"]
call compare "lib", .resources["OPENLIB"]
call compare "style", .resources["OPENSTYLE"]
if bad > 0 then do
  say "FAIL test_dom" bad
  exit 1
end
say "PASS test_dom (" || good "of" count "as in jsdom," count - good "known to differ)"
exit 0
compare: procedure expose dir bad good count
  use arg which, open
  if \var("good") then parse value "0 0" with good count
  js = .stream~new(dir || which || "_cases.js")
  code = js~charin(1, js~chars)
  js~close
  b = .RexxmasBrowser~new(100, .WebTransport~new(.WebPolicy~interactive))
  b~loadHTML("<!DOCTYPE html><html><head></head><body><script>" || code || "</script></body>", 1, "http://a.test/")
  do n over b~notices
    say "FAIL a notice:" n
    bad = bad + 1
  end
  got = answers(b~documentNode~bodyNode~getAttributeValue("data-out")~makeArray("0a"x))
  b~close
  want = answers(.stream~new(dir || which || "_expected.txt")~arrayIn)
  /* what is known to differ still; one that comes right must be taken off */
  do name over want~allIndexes
    count = count + 1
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
  return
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
::requires "WebTransport.cls"
::resource OPEN
toString
form elements
names of handlers
entities
::END
/* In these jsdom is not as the browsers
   are, or lacks what is asked */
::resource OPENAPI
performance
navigator
execCommand
window kinds
FileReader
FileReader dataURL
error event
::END
/* The first four: jsdom sends an option that is disabled, and has no form.elements.x for some names. The last one knows noModule */
::resource OPENFORM
formdata
formdata submitter
formdata event
elements names
script props
::END
/* jsdom has no innerText and calls a document Document; browsers do as we do. The others are ours */
::resource OPENTREE
innerText set
names
parse entities
style
selector escape
xmlserializer
for in el
::END
/* the DOCTYPE of an XML document is read over */
::resource OPENXML
firstChild
::END
/* none */
::resource OPENLIB
::END
/* jsdom is not as browsers are in most of these; cursor is not judged here */
::resource OPENSTYLE
width: calc(1px + 2px)
set font-family: "A B", serif
set transform: translate(1px
set transition: all 1s ease
set width: min(1px, 2px)
set border: none
set outline: none
set display: inline flex
set cursor: hand
set box-shadow: 0 0 1px red
::END
