/* t05_tabs.rex: the tabs without a dialog: selecting, closing and its question, order, moving by mouse and keys, room.
   Copyright (c) 2027 Tom Dyer, Rasen Falcon, Alchemy project.  CPL v1.0.
   Architecture: Tom Dyer.  Coding: Claude (Opus 5.6), 2 January 2027. */
.local~bad = 0; .local~n = 0; .local~told = ""
s = .OodTabs~new; paper = .Paper~new(600, 24); s~attach(paper); ear = .Ear~new; s~listener = ear
one = .Box~new("one"); two = .Box~new("two"); three = .Box~new("three")
call is "nothing", (s~selected == .nil) "["s~order"]" s~close("a"), "1 [] 0"
a = s~add("a", "Alpha", .array~of(one)); b2 = s~add("b", "Beta", .array~of(two)); c = s~add("c", "Gamma long title", .array~of(three))
call is "three", s~order s~selected~key one~on two~on three~on "["told()"]", "a b c a 1 0 0 []"
call is "select", s~select("b") one~on two~on three~on told(), "1 0 1 0 selected b"
call is "the same again", s~select("b") "["told()"]", "1 []"
call is "no such", s~select("x") s~move("x", 1) (s~tab("x") == .nil), "0 0 1"
signal on syntax name twice; s~add("a", "again"); call is "a key twice", "taken", "refused"; signal more
twice: call is "a key twice", "refused", "refused"
more:
signal on syntax name blank; s~add("a b", "blank"); call is "a key with a blank", "taken", "refused"; signal on1
blank: call is "a key with a blank", "refused", "refused"
on1: signal off syntax
call is "move", s~move("c", 1) s~order s~move("c", 1) s~move("c", 99) s~order, "1 c a b 0 1 a b c"
s~order = "c x a c"; call is "order put back", s~order, "c a b"
s~order = ""; call is "no order", s~order, "c a b"
s~order = "a b c"
ear~answer = .false; call is "kept", s~close("b") s~order told(), "0 a b c closing b"
ear~answer = .true; call is "closed", s~close("b") s~order s~selected~key two~on three~on told(), "1 a c c 0 1 closing b selected c closed b"
s~tab("a")~closable = .false; call is "not closable", s~close("a") "["told()"]", "0 []"
s~close("c"); x = told(); call is "the last one in front", s~selected~key one~on, "a 1"
s~remove("a"); call is "none left", (s~selected == .nil) s~order one~on told(), "1  0 selected -"
/* the mouse: widths are 7 a character, 22 round it and 18 for the cross */
s = .OodTabs~new; s~attach(paper); s~listener = ear
s~add("a", "Alpha"); s~add("b", "Beta"); s~add("c", "Gamma")          -- 75, 68, 75
s~paint(.Gfx~new, 600, 24); x = told()
call is "side by side", places(s), "0+75 75+68 143+75"
s~mouseDown(80, 10, ""); s~mouseMove(83, 10, "", .true); s~mouseUp(83, 10, "")
call is "click", s~selected~key s~order told() paper~held, "b a b c selected b 0"
s~mouseDown(80, 10, ""); s~mouseMove(100, 10, "", .true); x = s~order; s~mouseMove(151, 10, "", .true)
call is "dragged right", x"," s~order, "a b c, a c b"
s~mouseMove(152, 10, "", .true); call is "and it stays", s~order, "a c b"
s~mouseMove(140, 10, "", .true); call is "back", s~order, "a b c"
s~mouseMove(3, 10, "", .true); s~mouseUp(3, 10, ""); call is "to the front", s~order told(), "b a c moved"
s~mouseDown(135, 10, ""); s~mouseUp(300, 10, ""); call is "off the cross", s~order "["told()"]", "b a c []"
s~mouseDown(135, 10, ""); s~mouseUp(133, 10, ""); call is "the cross", s~order told(), "b c closing a closed a"
s~doubleClick(60, 10, ""); s~mouseUp(60, 10, ""); call is "a second quick press", s~order told(), "c closing b selected c closed b"
s~add("b", "Beta"); s~order = "b c"; s~select("b"); x = told()
/* the keys */
do code over .array~of(39, 39); s~key(code, 0, 0, 0); end; call is "right", s~selected~key told(), "c selected c"
s~key(37, 0, 1, 0); call is "control and left", s~order told(), "c b moved"
s~key(35, 0, 0, 0); call is "end", s~selected~key told(), "b selected b"
s~key(36, 0, 0, 0); call is "home", s~selected~key told(), "c selected c"
call is "not its keys", s~key(65, 0, 0, 0) s~key(37, 1, 0, 0) s~key(46, 0, 1, 0), "0 0 0"
s~key(46, 0, 0, 0); call is "delete", s~order told(), "b closing c selected b closed c"
/* unsaved, the + and too little room */
s~tab("b")~unsaved = .true; s~newButton = .true; s~paint(.Gfx~new, 600, 24); call is "a dot is room", places(s), "0+78"
s~mouseDown(85, 10, ""); s~mouseUp(85, 10, ""); call is "the +", told(), "new"
s~mouseDown(100, 10, ""); s~mouseUp(100, 10, ""); call is "beside it", "["told()"]", "[]"
s = .OodTabs~new; s~attach(paper); s~add("a", "A very long title indeed"); s~add("b", "Beta"); s~add("c", "Another long title here")
s~paint(.Gfx~new, 300, 24); call is "the long ones give way", places(s), "0+116 116+68 184+116"
s~paint(.Gfx~new, 205, 24); call is "all of them", places(s), "0+68 68+68 136+68"
s~paint(.Gfx~new, 150, 24); call is "then scrolled", places(s), "18+64 82+64 146+64"
s~select("c"); call is "the chosen one is seen", places(s), "-60+64 4+64 68+64"
s~mouseDown(5, 10, ""); s~mouseUp(5, 10, ""); call is "the arrow", places(s), "18+64 82+64 146+64"
s~paint(.Gfx~new, 600, 24); call is "room again", places(s), "0+200 200+68 268+200"
say .n "checks," .bad "wrong"
exit .bad > 0
::routine places
  use arg s
  line = ""
  do t over s~tabs; line = line t~left"+"t~width; end
  return line~strip
::routine told
  x = .told~strip; .local~told = ""; return x
::routine is
  use arg what, got, want
  .local~n = .n + 1
  if got == want then return
  .local~bad = .bad + 1
  say "WRONG" what": got" got"; wanted" want
::class Ear
::attribute answer
::method init; self~answer = .true
::method tabSelected; use arg s, t; if t == .nil then k = "-"; else k = t~key; .local~told = .told "selected" k
::method tabClosing; use arg s, t; .local~told = .told "closing" t~key; return self~answer
::method tabClosed; use arg s, t; .local~told = .told "closed" t~key
::method tabsMoved; .local~told = .told "moved"
::method tabNew; .local~told = .told "new"
::class Box
::attribute on
::method init; self~on = 1
::method show; self~on = 1
::method hide; self~on = 0
::class Paper
::attribute held
::method init; expose w h held; use arg w, h; held = 0
::method size; expose w h; return .array~of(w, h)
::method capture; expose held; held += 1
::method release; expose held; held -= 1
::method redraw
::method focus
::class Gfx                                -- 7 pixels a character, and nothing drawn
::method textSize; use arg t; return .array~of(7 * t~length, 14)
::method unknown
::requires "OodTabs.cls"
