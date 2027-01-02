/* t06_sections.rex: the folding sections without a dialog: places, what is shown, keys, one at a time, the window's height.
   Copyright (c) 2027 Tom Dyer, Rasen Falcon, Alchemy project.  CPL v1.0.
   Architecture: Tom Dyer.  Coding: Claude (Opus 5.6), 2 January 2027. */
.local~bad = 0; .local~n = 0; .local~told = ""
d = .Window~new; a1 = .Thing~new(d, 10, 30, 20); a2 = .Thing~new(d, 10, 60, 20); b1 = .Thing~new(d, 10, 120, 40); ok = .Thing~new(d, 50, 170, 15)
d~heads[1] = .Thing~new(d, 0, 5, 20); d~heads[2] = .Thing~new(d, 0, 90, 20); d~edits[9] = .Thing~new(d, 1, 91, 1)
p = .OodSections~new(d); p~shrink = .true; p~listener = .Ear~new
one = p~add("one", "One", 1, 0, .array~of(a1, a2)); two = p~add("two", "Two", 2, 9, .array~of(b1)); p~below = .array~of(ok)
call is "measured", one~bodyHeight two~bodyHeight "["p~folded"]", "55 50 []"
call is "fold", p~fold("one") p~fold("one") p~folded told(), "1 0 one one+"
call is "what is shown", a1~on a2~on b1~on d~heads[1]~on, "0 0 1 1"
call is "moved up", d~heads[1]~y d~heads[2]~y d~edits[9]~y b1~y ok~y d~high, "5 35 36 65 115 145"
call is "the second", p~toggle("two") b1~on ok~y d~high told(), "1 0 65 95 two+"
call is "open again", p~unfold("one") a1~on a1~y a2~y d~heads[2]~y ok~y d~high told(), "1 1 30 60 90 120 150 one-"
p~folded = "two gone"; call is "put back", p~folded b1~on ok~y "["told()"]", "two 0 120 []"
p~folded = ""; call is "all open, all as before", d~heads[2]~y b1~y ok~y d~high b1~on, "90 120 170 200 1"
call is "no such", p~fold("x") (p~section("x") == .nil), "0 1"
call is "keys", two~key(32, 0, 0, 0) two~key(39, 0, 0, 0) two~key(37, 0, 0, 0) two~key(13, 0, 0, 0) two~key(65, 0, 0, 0) two~key(32, 1, 0, 0) "["p~folded"]", "1 1 1 1 0 0 []"
x = told(); one~mouseDown(5, 5, ""); one~doubleClick(5, 5, ""); call is "clicked twice", "["p~folded"]" told(), "[] one+ one-"
p~single = .true; p~folded = "one"; p~unfold("one"); call is "one at a time", p~folded told(), "two one- two+"
p~unfold("two"); call is "the other", p~folded a1~on b1~on ok~y told(), "one 0 1 115 two- one+"
signal on syntax name twice; p~add("one", "again", 1, 0, .array~new); call is "a key twice", "taken", "refused"; signal more
twice: call is "a key twice", "refused", "refused"
more:
signal off syntax
p~single = .false; p~folded = ""; do t over d~things; t~shift(10); end; p~measure; p~fold("one"); call is "measured anew", d~heads[1]~y b1~y ok~y, "15 75 125"
say .n "checks," .bad "wrong"
exit .bad > 0
::routine told
  x = .told~strip; .local~told = ""; return x
::routine is
  use arg what, got, want
  .local~n = .n + 1
  if got == want then return
  .local~bad = .bad + 1
  say "WRONG" what": got" got"; wanted" want
::class Ear
::method sectionFolded; use arg p, s; .local~told = .told s~name || word("- +", s~isFolded + 1)
::class Window                             -- its client area begins at 100, 200 of the screen
::attribute heads
::attribute edits
::attribute things
::attribute high
::method init; self~heads = .array~new; self~edits = .array~new; self~things = .array~new; self~high = 200
::method attachSurface; use arg id, s, keys; s~attach(.Link~new(self~heads[id]))
::method newEdit; use arg id; return self~edits[id]
::method screenToClient; use arg x, y; return x - 100 y - 200
::method windowRect; return .Rectangle~new(0, 0, 300, self~high)
::method resizeTo; use arg w, h; self~high = h
::class Thing
::attribute x
::attribute y
::attribute h
::attribute on
::method init; use arg d, x, y, h; self~x = x; self~y = y; self~h = h; self~on = 1; d~things~append(self)
::method windowRect; return .Rectangle~new(self~x + 100, self~y + 200, self~x + 150, self~y + 200 + self~h)
::method moveTo; use arg x, y; self~x = x; self~y = y
::method shift; use arg n; self~y = self~y + n
::method show; self~on = 1
::method hide; self~on = 0
::class Rectangle
::attribute left
::attribute top
::attribute right
::attribute bottom
::method init; use arg l, t, r, b2; self~left = l; self~top = t; self~right = r; self~bottom = b2
::class Link
::attribute surface
::method init; use arg s; self~surface = s
::method redraw
::method focus
::requires "OodSections.cls"
