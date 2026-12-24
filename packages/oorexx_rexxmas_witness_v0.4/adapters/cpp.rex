/* cpp.rex FILE -- Muse's C++ interpreter, through its class CppEngine.
 *  Architecture: Tom Dyer. Adapter: Claude (Opus 5.6), 2026-12-24. */
parse arg file
if file == "--which" then do; say .CppEngine~package~name; exit 0; end
e = .CppEngine~new; t = "09"x
signal on syntax name refused
v = e~run(charin(file, 1, chars(file)), "")
n = 0; if v~hasMethod("value") then n = v~value
say "RETURN" || t || n || t || e~output~c2x
exit 0
refused:
o = condition("O"); m = o~message; if \m~isA(.string) then m = o~errorText
if \m~isA(.string) then m = "no message"
say "REFUSE" || t || "-" || t || 0 || t || "" || t || m~c2x
exit 1
::requires "CppInterpreter.cls"
