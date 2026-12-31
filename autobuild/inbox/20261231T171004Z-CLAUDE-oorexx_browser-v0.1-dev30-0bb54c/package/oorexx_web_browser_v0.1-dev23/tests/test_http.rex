/* HTTP tests: expects a static server on 127.0.0.1:8792 serving
   examples/site (tests/run.sh starts one). */
browser = .RexxmasBrowser~new(60, .WebTransport~new)
browser~loadURL("http://127.0.0.1:8792/index.html")
doc = browser~documentNode
failures = 0
if browser~title \== "Over HTTP" then do
  say "FAIL title" browser~title
  failures = failures + 1
end
out = doc~getElementByIdNode("out")~textContentValue
if pos("external script ran at http://127.0.0.1:8792/index.html", out) = 0 then do
  say "FAIL external script:" out
  failures = failures + 1
end
browser~restyle
h = doc~getElementByIdNode("h")
if h~computed["color"] \== "red" then do
  say "FAIL external stylesheet color:" h~computed["color"]
  failures = failures + 1
end
httpsBrowser = .RexxmasBrowser~new(60, .WebTransport~new)
httpsBrowser~loadURL("https://localhost:8793/index.html")
if httpsBrowser~title \== "Over HTTP" then do
  say "FAIL https title:" httpsBrowser~title
  failures = failures + 1
end
httpsOut = httpsBrowser~documentNode~getElementByIdNode("out")~textContentValue
if pos("external script ran at https://localhost:8793/index.html", httpsOut) = 0 then do
  say "FAIL https external script:" httpsOut
  failures = failures + 1
end
if .WebUrl~resolve("http://a.test/x/y.html", "../z.css") \== "http://a.test/z.css" then do
  say "FAIL resolve"
  failures = failures + 1
end
/* POST form + fetch POST against echo server on 8794 (run.sh starts it) */
postPage = .RexxmasBrowser~new(60, .WebTransport~new)
postPage~loadHTML("<body><form action='http://127.0.0.1:8794/echo' method='post'><input type='text' name='q'></form></body>", 1, "http://127.0.0.1:8794/")
if postPage~submitFirstForm("hello post") == 0 then do
  say "FAIL POST form submits"
  failures = failures + 1
end
if pos("posted: q=hello+post", postPage~render(0)) = 0 then do
  say "FAIL POST body echoed:" postPage~render(0)
  failures = failures + 1
end
formPage = .RexxmasBrowser~new(80, .WebTransport~new)
formPage~loadHTML("<body><form action='http://127.0.0.1:8794/echo' method='post'><input name='q'><input type='hidden' name='src' value='panel'><input type='checkbox' name='agree' value='yes' checked><input type='checkbox' name='spam' value='yes'><select name='lang'><option value='en'>English</option><option value='el' selected>Greek</option></select><textarea name='remark'>hello world</textarea></form></body>", 1, "http://127.0.0.1:8794/")
if formPage~submitFirstForm("santa") == 0 then do
  say "FAIL full form submits"
  failures = failures + 1
end
rendered = formPage~render(0)
do expected over .array~of("q=santa", "src=panel", "agree=yes", "lang=el", "remark=hello+world")
  if pos(expected, rendered) = 0 then do
    say "FAIL form field" expected "in:" rendered
    failures = failures + 1
  end
end
if pos("spam=", rendered) > 0 then do
  say "FAIL unchecked checkbox submitted"
  failures = failures + 1
end
say "http tests," failures "failures"
if failures > 0 then exit 1
say "PASS"
::requires "Browser.cls"
::requires "WebTransport.cls"
