/* clockrun.rex MODEL FOLDER < LINES -- a console of a Steel Cage with a clock: the driver that lane steel-cage's core will have of its own
 * (REQ-00019269, REQ-00019279). Beside the lines of the cage:
 *   wait 10 minutes | wait 90 seconds | wait 2 hours | wait 3 days | wait until 03:00 | wait until 2027-02-01 03:00
 * The clock starts at 2027-01-04 08:00:00 UTC. A wait goes from one moment that a machine asked for to the next, and ends at its end.
 * Architecture: Tom Dyer. Code: Claude (Opus 5.6), 2027-01-02.
 */
parse arg file root; c = .SteelCage~fromFile(file, root); now = .DateTime~new(2027, 1, 4, 8, 0, 0); off = .set~new
names = .array~new; s = .stream~new(file); do while s~lines > 0; l = s~lineIn; if wordpos(l~word(1), "linux windows mac aix") > 0 then names~append(l~word(2)); end; s~close
do n over names; c~thing(n)~clock(now); end
do while lines() > 0
  parse pull l; if l~word(1) == "quit" then leave; if l~strip == "" then iterate; say "cage>" l
  now = one(c, names, off, now, l)
end
exit 0
::routine one
  use strict arg c, names, off, now, l
  signal on syntax name wrong
  select
    when l~word(1) == "wait" then now = wait(c, names, off, now, l~subword(2))
    when l~subword(1, 2) == "power off" then do; off~put(l~word(3)); say c~do(l); end
    when l~subword(1, 2) == "power on" then do; off~remove(l~word(3)); c~thing(l~word(3))~clock(now); say c~do(l); end
    otherwise say c~do(l)
  end
  return now
wrong: o = condition("O"); say "steel cage:" o~message; return now
::routine wait
  use strict arg c, names, off, now, text
  if text~word(1) == "until" then do
    day = now~date; t = text~subword(2); if t~words = 2 then do; parse var t y "-" m "-" d " " h ":" mi; end2 = .DateTime~new(y, m, d, h, mi, 0); end
    else do; parse var t h ":" mi; end2 = day~addHours(h)~addMinutes(mi); if end2 <= now then end2 = end2~addDays(1); end
  end
  else do; n = text~word(1); u = text~word(2)~strip("T", "s"); end2 = now~addSeconds(n * word("1 60 3600 86400", wordpos(u, "second minute hour day"))); end
  calls = 0
  do forever
    best = .nil; do n over names; if off~hasIndex(n) then iterate; d = c~thing(n)~nextDue; if d == .nil then iterate; if d <= now then raise syntax 93.900 array(n "asks for a moment that is over"); if best == .nil then best = d; else if d < best then best = d; end
    if best == .nil then leave; if best > end2 then leave
    now = best; calls = calls + 1; if calls > 10000 then raise syntax 93.900 array("a wait with more than 10000 moments")
    do n over names~sort; if off~hasIndex(n) then iterate; d = c~thing(n)~nextDue; if d \== .nil then if d <= now then c~thing(n)~clock(now); end
  end
  now = end2; do n over names; if \off~hasIndex(n) then c~thing(n)~clock(now); end; say "It is" now~isoDate~left(19)~translate(" ", "T") "UTC."; return now
::requires "SteelCage.cls"
