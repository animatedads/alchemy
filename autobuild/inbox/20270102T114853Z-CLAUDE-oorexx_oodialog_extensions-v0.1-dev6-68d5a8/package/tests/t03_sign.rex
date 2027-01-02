/* t03_sign.rex: the signature box without a dialog: strokes, what counts as signed, keeping it, a box of another size.
   Copyright (c) 2027 Tom Dyer, Rasen Falcon, Alchemy project.  CPL v1.0.
   Architecture: Tom Dyer.  Coding: Claude (Opus 5.6), 1 January 2027. */
.local~bad = 0; .local~n = 0
s = .OodSignBox~new("Signature of A & B"); link = .Paper~new(200, 60); s~attach(link); ear = .Ear~new; s~listener = ear
call is "empty", s~isEmpty s~strokeCount "["s~problem"]" "["s~text"]" "["s~svg"]", "1 0 [] [] []"
s~needed = .true
call is "needed", s~problem, "Signature of A & B has to be signed."
s~undo; s~clear
call is "nothing to undo, nobody told", ear~told, 0
call stroke s, "10,10"
call is "a dot", s~problem "|" s~text, "Signature of A & B is only a dot. Please sign again. | SIGN1 200 60;10,10"
call stroke s, "20,40 30,20 30,20 40,45 250,70"                     -- a point told twice, and one outside the box
call is "two strokes", s~strokeCount "["s~problem"]" s~text ear~told, "2 [] SIGN1 200 60;10,10;20,40 30,20 40,45 200,60 2"
call is "held and let go", link~held, 0
s~mouseMove(50, 50, "", .true); s~mouseUp(50, 50, "")               -- a move that no press began
call is "a stray move", s~strokeCount ear~told, "2 2"
kept = s~text
call is "svg", s~svg, '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 200 60" width="200" height="60" role="img"><title>Signature of A &amp; B</title><path fill="none" stroke="#141E5A" stroke-width="2" stroke-linecap="round" stroke-linejoin="round" d="M10 10h0M20 40L30 20L40 45L200 60"/></svg>'
link~resize(400, 200)                                               -- twice as large, and too high: 40 are left above and below
call stroke s, "20,60 40,80"
call is "signed on in a larger box", s~text, kept";10,10 20,20"
s~undo; call is "undo", s~text == kept, 1
link~resize(100, 30); call stroke s, "50,15 60,15"
call is "and in a smaller one", s~text, kept";100,30 120,30"
t = .OodSignBox~new; t~attach(.Paper~new(200, 60))
call is "put back", t~fromText(kept) (t~text == kept), "1 1"
do wrong over .array~of("SIGN1 200 60", "SIGN1 200 60;", "SIGN2 200 60;1,1", "SIGN1 200;1,1", "SIGN1 0 60;0,0", "SIGN1 200 60;1,1;;2,2", "SIGN1 200 60;1,x", "SIGN1 200 60;1", "SIGN1 200 60;201,1", "SIGN1 200 60;-1,1", "SIGN1 200 60;1,1 2,2,2", "rubbish")
  call is "refused:" wrong, t~fromText(wrong) (t~text == kept), "0 1"
end
call is "an empty one", t~fromText("") t~isEmpty, "1 1"
t~readOnly = .true; call stroke t, "1,1 50,50"
call is "read only", t~isEmpty, 1
t~readOnly = .false; t~mouseDown(0, 0, "")
do i = 1 to 20100; t~mouseMove(i // 200, i // 60, "", .true); end
t~mouseUp(0, 0, "")
call is "a pen that never rests", t~text~subStr(t~text~pos(";") + 1)~words, 20000
s~clear; call is "clear", s~isEmpty s~text~length, "1 0"
say .n "checks," .bad "wrong"
if .bad > 0 then exit 1
exit 0
::routine stroke
  use arg box, points
  parse var points px "," py rest
  box~mouseDown(px, py, "")
  do word over rest~makeArray(" "); parse var word px "," py; box~mouseMove(px, py, "", .true); end
  box~mouseUp(px, py, "")
::routine is
  use arg what, got, want
  .local~n = .n + 1
  if got == want then return
  .local~bad = .bad + 1
  say "WRONG" what": got" got"; wanted" want
::class Ear
::attribute told
::method init; expose told; told = 0
::method signChanged; expose told; told += 1
::class Paper                             -- stands for the control on a dialog: a size, and a surface that cannot be drawn on
::attribute held
::method init; expose w h held; use arg w, h; held = 0
::method resize; expose w h; use arg w, h
::method size; expose w h; return .array~of(w, h)
::method capture; expose held; held += 1
::method release; expose held; held -= 1
::method redraw
::method redrawNow
::method cache; return .nil
::method surface; return self
::method getDC; return 0
::requires "OodSign.cls"
