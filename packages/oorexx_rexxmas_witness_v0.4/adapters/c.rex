/* c.rex FILE -- ChatGPT's C interpreter, through its own class CEngine.
 *  Its own witness.rex speaks the same protocol but wants no blanks in paths.
 *  Architecture: Tom Dyer. Adapter: Claude (Opus 5.6), 2026-12-24. */
parse arg file
if file == "--which" then do; say .CEngine~package~name; exit 0; end
e = .CEngine~new; t = "09"x
signal on syntax name refused
v = e~run(charin(file, 1, chars(file)))
say "RETURN" || t || v || t || e~output~c2x
exit 0
refused:
o = condition("O"); m = o~message; if \m~isA(.string) then m = o~errorText
parse var m c ":" .
if c~words \= 1 then c = c~word(1)
say "REFUSE" || t || c || t || e~lastLine || t || e~output~c2x || t || m~c2x
exit 1
::requires "CInterpreter.cls"
