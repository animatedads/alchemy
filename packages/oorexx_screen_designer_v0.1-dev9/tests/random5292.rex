/* random5292.rex -- random pictures for tests/witness/g5292.py: every block and every line of pels.
   Architecture: Tom Dyer.  Code: Claude (Opus 5.6).   usage: rexx random5292.rex COUNT SEED | python3 witness/g5292.py COUNT */
parse arg count seed .
call random 1, 2, seed
do n = 1 to count
  p = .Pen5292~new~~on
  if random(0, 1) then p~background(random(0, 7))
  do random(3, 14)
    select case random(1, 13)
      when 1 then if random(0, 3) = 0 then p~background(random(0, 7)); else p~color(random(0, 7))
      when 2 then p~style(random(0, 9), random(0, 9), random(0, 9), random(0, 9))
      when 3 then p~~style(random(1, 9), random(1, 9), random(1, 9), random(1, 9))~styleOffset(random(1, 4), random(0, 15))
      when 4 then p~mix(word("OR XOR REPLACE", random(1, 3)))
      when 5 then p~~marker(random(0, 8))~marks(pts(random(1, 90)))
      when 6 then p~weight(random(1, 2))
      when 7, 8 then p~fill(word("BOTH BOUNDARY INSIDE STYLED", random(1, 4)), word("VERTICAL EDGE RIGHT LEFT", random(1, 4)), random(0, 63))
      when 9 then p~scan(random(0, 479), random(0, 287), x2b(d2x(random(1, 99999)))~copies(random(1, 90)))
      when 10 then p~shield(pts(random(3, 5)))
      when 11 then p~lines(pts(random(2, 80)))
      otherwise p~polygon(pts(random(3, 12)))
    end
  end
  d = .Display5292~new
  do b over p~blocks
    say "B" b~c2x
    r = d~consume(b); if \r["OK"] then do; say "refused" r["CODE"]; exit 1; end
  end
  do y = 0 to 287; say "P" d~row(y); end
end
exit
pts: procedure                             -- (a ::routine would have a random series of its own, and no picture would come twice)
  use arg n
  a = .array~new; do n; a~append(random(0, 479)); a~append(random(0, 287)); end
  return a
::requires "Graphics5292.cls"
