/* Match.cls - something is wrong in a Steel Cage: who finds it, mends it, and breaks nothing else?
 * Architecture: Tom Dyer.  Code: Claude (Opus 5.6).  A match file: cage FILE, call TEXT, good STEP, fault STEP, must NAME = STEP => TEXT, same STEP,
 *  then NAME = STEP => TEXT (dev8: must hold at the end; need not hold before the faults). */
::requires "SteelCage.cls"
::class Match public
::attribute call get
::attribute lines get
::attribute cage get
::method init
  expose cage call musts sames start kept lines
  use strict arg file, root
  here = file~left(file~lastPos("/")); s = .stream~new(file); all = s~arrayIn; s~close; call = ""; musts = .array~new; sames = .array~new; kept = .array~new; faults = .array~new; ends = .array~new; cage = .nil; lines = .array~new
  do l over all
    if l~strip == "" | l~left(1) == "#" then iterate; parse var l w rest; rest = rest~strip
    select case w~lower
      when "cage" then do; f = here || rest; cage = .SteelCage~fromFile(f, root); end
      when "call" then call = call rest
      when "good" then x = self~sure(rest)
      when "fault" then faults~append(rest)
      when "must" then do; parse var rest name "=" step "=>" text; musts~append(.array~of(name~strip, step~strip, text~strip)); end
      when "same" then sames~append(rest)
      when "then" then do; parse var rest name "=" step "=>" text; ends~append(.array~of(name~strip, step~strip, text~strip)); end
      otherwise raise syntax 93.900 array("a match file does not have" w)
    end
  end
  call = call~strip; do s over sames; kept~append(self~plain(cage~do(s))); end
  r = self~judge; if r~word(1) \== r~word(3) then raise syntax 93.900 array("the cage is not well before the fault:" lines~toString)
  do f over faults; x = self~sure(f); end; start = cage~steps~items; do e over ends; musts~append(e); end
::method sure private
  expose cage; use strict arg s; o = cage~do(s); do l over o~makeArray("0A"x); if l~abbrev("%") | l~pos("Invalid input") > 0 then raise syntax 93.900 array(s":" l); end; return o
::method plain private; use strict arg t; r = ""; do l over t~makeArray("0A"x); if l~strip \== "" & \l~strip~abbrev("vtp revision") then r = r || l~strip"|"; end; return r
::method do                               /* what a person there would see. The cage knows more: why a frame was dropped, and where */
  expose cage; use strict arg step
  out = .array~new
  do l over cage~do(step)~makeArray("0A"x)
    select
      when l~abbrev("NO CONNECTION") then l = "Connection failed: the host does not answer."
      when l~abbrev("THE LINE IS GONE") then l = "Connection lost."
      when l~abbrev("PING FAIL") | l~abbrev("PING OK") | l~abbrev("TCP CONNECTED") | l~abbrev("% TCP connect") then iterate
      otherwise nop
    end
    out~append(l)
  end
  return out~toString("L", "0A"x)
::method rematch; expose cage start; return cage~rematch(max(0, cage~steps~items - start))
::method judge                            /* -> "7 of 8" */
  expose cage musts sames kept lines
  lines = .array~new; good = 0
  do m over musts; o = cage~do(m[2]); ok = o~pos(m[3]) > 0; good += ok; lines~append(word("FAILED passed", ok + 1)":" m[1] || copies("; came:" self~plain(o)~left(160), \ok)); end
  do i = 1 to sames~items; if kept~items < i then iterate; o = self~plain(cage~do(sames[i])); ok = o == kept[i]; good += ok; lines~append(word("FAILED passed", ok + 1)": unchanged:" sames[i]); end
  return good "of" lines~items
