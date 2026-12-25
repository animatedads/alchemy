/* perfect.rex -- a player with a perfect memory in 12 buildings: finds the folder, never goes a way that can tell nothing new.
 * Architecture: Tom Dyer. Code: Claude (Opus 5.6), 25 Dec 2026. */
bad = 0
do seed = 1 to 12
  l = .Lab~new(seed); parse value l~go("") with . "wings" w "."; todo = .array~new; do x over w~changeStr(",", "")~makeArray(" "); if x \== "" then todo~append(x); end; wait = .array~new; n = 0
  do while todo~items > 0
    p = todo[1]; todo~delete(1); r = l~go(p); n = n + 1
    select
      when r~pos("The folder is here") > 0 then leave
      when r~pos("stopped at") > 0 then do; parse var r "needs the " t ","; parse var r "stopped at" at ":"; wait~append(t at~strip); do i = todo~items to 1 by -1; if todo[i]~startsWith(at~strip) then todo~delete(i); end; end
      when r~pos("You find the") > 0 then do; parse var r "find the " t "."; do i = wait~items to 1 by -1; if wait[i]~word(1) == t then do; todo~insert(wait[i]~word(2), .nil); wait~delete(i); end; end; end
      when r~pos("In it:") > 0 then do; parse var r "In it:" c "."; do y over c~changeStr(",", "")~makeArray(" "); if y \== "" then todo~insert(p"/"y, .nil); end; end
      otherwise nop
    end
  end
  if \l~solved | l~repeats > 0 then bad = bad + 1
  say "seed" seed "perfect" n "again" l~repeats "solved" l~solved l~code r~left(60)
end
if bad > 0 then do; say "FAIL" bad; exit 1; end
say "PASS 12 buildings"
::requires "Lab.cls"
