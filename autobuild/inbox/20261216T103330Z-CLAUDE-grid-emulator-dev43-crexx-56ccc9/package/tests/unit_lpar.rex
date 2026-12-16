/* unit_lpar.rex -- a gated inner grid and its takeover, without the outer grid (rexxos_grid_emulator v0.1-dev14).
   Architecture: Tom Dyer.  Claude (Opus 5.5), grid chat.  A GridLpar service is driven through some STEPs; a second
   instance (the backup taking over) is given the first one's state and must answer the next STEP exactly as the
   first one does: the same turn, the same inner log digest, the same answer.  Then both run to the end.  The
   takeover comes right after a STEP with no command (the first version lost that turn: it journalled commands only). */
fails=0
steps=.array~of("STEP 400 STATUS", "STEP 900", "STEP 0 CUT MU-A MU-B", "STEP 1500 STATUS", "STEP 600 HEAL MU-A MU-B", "STEP 2500 STATUS", "STEP 300")   /* the last has no command: its turn is state too */
a=.GridLpar~new
do s over steps; r=a~handle(s, .nil); say "A" s "->" r~left(110); end
st=a~state
say "state after" steps~items "requests:" st~changestr("0a"x, "; ")
b=.GridLpar~new; b~state=st         /* the backup, holding only the journalled state */
/* negative control: a backup whose journal lacks the last line (the turn the grid is held at) answers otherwise */
lines=st~makeArray("0a"x); short=""; do i=1 to lines~items-1; short=short||lines[i]"0a"x; end
c=.GridLpar~new; c~state=short
rc=c~handle("STEP 700 STATUS", .nil)
nxt=.array~of("STEP 700 STATUS", "STEP 0 KILL MI3", "STEP 100000 STATUS")
do s over nxt
  ra=a~handle(s, .nil); rb=b~handle(s, .nil)
  say "A" s "->" ra~left(110)
  if s=="STEP 700 STATUS" then do
    if rc\==ra then say "PASS negative control: without its last HOLD the backup answers" rc~left(40)
    else do; say "FAIL negative control: a short journal answered the same"; fails+=1; end
  end
  if ra==rb then say "PASS takeover answers" s "the same"
  else do; say "FAIL B" s "->" rb~left(110); fails+=1; end
end
if a~state\==b~state then do; say "FAIL the journals differ"; fails+=1; end
if pos("GRID SCENARIO PASS", ra)=0 then do; say "FAIL the inner run did not end in PASS:" ra; fails+=1; end
if fails>0 then do; say "FAIL unit_lpar" fails; exit 1; end
say "PASS unit_lpar"
exit 0
::requires "GridLpar.cls"
