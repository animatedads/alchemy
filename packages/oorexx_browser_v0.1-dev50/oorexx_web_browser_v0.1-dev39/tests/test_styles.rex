/* test_styles.rex - with scripts on a page is styled for drawing; what a script asks of
   one element has all properties. Architecture: Tom Dyer. Code: Claude (Opus 5.6),
   25 Dec 2026, lane cornerman-browser. */
bad = 0
count = 0
b = .RexxmasBrowser~new(80)
b~loadHTML(.resources["PAGE"]~makeString, 1, "https://a.test/x")
e = b~engineObject
/* the drawing knows nothing of transition; a script that asks is told */
b~restyle
p = b~documentNode~querySelectorAllNodes("p")[1]
call check "ST01", p~computed~hasIndex("transition"), 0
call check "ST02", ask("getComputedStyle(document.querySelector('p')).transition"), "color 1s"
/* inherited from above, a variable set above, camel case */
call check "ST03", ask("getComputedStyle(document.querySelector('b')).color"), "rgb(255, 0, 0)"
call check "ST04", ask("getComputedStyle(document.querySelector('b')).getPropertyValue('--gap')"), "7px"
call check "ST05", ask("getComputedStyle(document.querySelector('p')).zIndex"), "4"
/* a change is seen, also through a style object that was kept over a drawing */
x = ask("(window.kept = getComputedStyle(document.querySelector('p'))).zIndex")
x = ask("(document.querySelector('p').className = 'high').length")
b~restyle
call check "ST06", ask("window.kept.zIndex"), "9"
call check "ST07", ask("window.kept.transition"), "color 1s"
/* two pages with the same sheets: the first one's rules were not cut */
c = .RexxmasBrowser~new(80)
c~loadHTML(.resources["PAGE"]~makeString, 1, "https://a.test/y")
call check "ST08", c~computedStyleFor("p")["transition"], "color 1s"
/* more than 400 elements asked for */
call check "ST09", ask("Array.from(document.querySelectorAll('i')).filter(function(i) { return getComputedStyle(i).zIndex == '2' }).length"), "500"
if bad > 0 then do
  say "FAIL test_styles" bad "of" count
  exit 1
end
say "PASS test_styles (" || count "checks)"
exit 0
ask: procedure expose e
  return e~eval(arg(1))~string
check: procedure expose bad count
  use arg name, got, want
  count = count + 1
  if got == want then return
  bad = bad + 1
  say "FAIL" name "got <" || got || "> wanted <" || want || ">"
  return

::requires "Browser.cls"

::resource PAGE
<html><head><title>S</title><style>
body { --gap: 7px; color: red }
p { transition: color 1s; z-index: 4 }
p.high { z-index: 9 }
i { z-index: 2 }
</style></head><body><p>One <b>two</b></p><div id="many"></div>
<script>var h = ''; for (var k = 0; k < 500; k++) h += '<i>x</i>'; document.getElementById('many').innerHTML = h;</script>
</body></html>
::END
