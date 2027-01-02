/* lines_pl1.rex FILE - the run without and with a listener, and the engine's own line counts against those of the finder.
 * Architecture: Tom Dyer.  Code: Claude (Opus 5.6), 2 January 2027. */
  use arg file
  s=.stream~new(file); s~open("READ"); text=s~charIn(1,s~chars); s~close
  e=.PlEngine~new; e~maxSteps=1000000; r=e~run(text,"")
  signal on syntax name unread
  v=.OrphanPl1Survey~new(text); v~stepLimit=1000000; o=v~run("")
  signal off syntax
  out=r["output"]; if out~isA(.array) then out=out~makeString("L","0a"x)
  say "PLAIN" r["outcome"] r["code"]; say "WATCHED" o~code
  say "SAME" (out==o~output)
  bad=0; n=0
  line=.table~new
  do x over v~map~statements~allItems; if line[x~line]==.nil then line[x~line]=0; line[x~line]=line[x~line]+x~hits; end
  do l over line~allIndexes
    n=n+1; c=r["coverage"][l]; if c==.nil then c=0
    if (c>0)\=(line[l]>0) then do; bad=bad+1; say "DIFF" l "engine" c "finder" line[l] text~makeArray("0a"x)[l]; end
  end
  say "LINES" n bad
  do f over v~findings; if wordpos(f~code,"BEHIND_JUMP ORPHAN ISLAND")>0 then say "F" f~code f~from; end
  exit 0
unread:
  say "PLAIN" r["outcome"] r["code"]; say "UNREAD" condition("O")~message; exit 0
::requires "OrphanPl1.cls"
