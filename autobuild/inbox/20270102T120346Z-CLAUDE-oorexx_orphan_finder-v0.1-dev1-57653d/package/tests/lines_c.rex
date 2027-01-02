/* lines_c.rex FILE - for the gcov witness: the run without and with a listener, then each line with a statement and whether it ran.
 * Architecture: Tom Dyer.  Code: Claude (Opus 5.6), 2 January 2027. */
  use arg file
  s=.stream~new(file); s~open("READ"); text=s~charIn(1,s~chars); s~close
  e=.CEngine~new; plain=ask(e,text)
  signal on syntax name unread
  v=.OrphanCSurvey~new(text); v~stepLimit=4000000
  o=v~run
  signal off syntax
  parse var plain word " " .
  say "PLAIN" word; say "WATCHED" o~code
  say "SAME" (e~output==o~output & (word=="RETURNED")=(o~code=="RETURNED"))
  hit=.table~new
  do x over v~map~statements~allItems
    if x~line=0 then iterate
    if hit[x~line]==.nil then hit[x~line]=.false
    if x~hits>0 then hit[x~line]=.true
  end
  do l over hit~allIndexes; say "L" l hit[l]; end
  fs=v~findings; do f over fs; if f~code=="BEHIND_JUMP" | f~code=="ORPHAN" | f~code=="ISLAND" | f~code=="SHUT" then say "F" f~code f~from; end
  exit 0
unread:
  say "PLAIN" plain~word(1); say "UNREAD" condition("O")~message; exit 0
::requires "OrphanC.cls"
::routine ask
  use arg e,text
  signal on syntax name no
  v=e~run(text); return "RETURNED"
  no: return condition("O")~message~word(1)
