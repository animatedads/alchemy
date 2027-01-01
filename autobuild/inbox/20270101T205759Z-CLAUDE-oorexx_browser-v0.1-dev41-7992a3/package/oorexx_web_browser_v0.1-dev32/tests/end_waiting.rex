/* end_waiting.rex - for test_end.sh; "stay" leaves the browser open, and then this program does not end */
parse arg how .
b = .RexxmasBrowser~new(80)
b~loadHTML("<body><p id=n>a</p><script>async function f() { document.getElementById('n').textContent = 'waits'; await new Promise(function() {}); } f(); function* g() { yield 1; yield 2; } window.it = g(); window.it.next();</script>", 1, "https://a.test/")
if b~render(0)~pos("waits") = 0 then exit 1
if how \== "stay" then b~close
exit 0
::requires "Browser.cls"
