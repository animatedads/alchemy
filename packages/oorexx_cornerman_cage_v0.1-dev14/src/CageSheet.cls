/* CageSheet.cls - the test sheet of a network: a call, setup, checks, and the faults of a match.  Architecture: Tom Dyer.  Code: Claude (Opus 5.6), 1 January 2027.
 * It follows Match.cls of Steel Cage.  In the text of a design each of its lines begins with "#!", so the core reads over them:
 *   #! call TEXT    #! setup STEP    #! fault STEP    #! seen 1
 *   #! check NAME = MACHINE: line => text      #! check NAME = MACHINE: line !> text      #! late ..  the same, in a match only      #! same NAME = MACHINE: line
 * A step is  NAME: what is typed there,  cut CABLE,  mend CABLE,  spoil CABLE fault,  power on NAME,  power off NAME. */
::requires "CageCore.cls"
::class CageCheck public
::attribute name; ::attribute machine; ::attribute line; ::attribute expect; ::attribute kind; ::attribute late
::method init; expose name machine line expect kind late; use strict arg name, machine, line, expect, kind, late
::method step; expose machine line; return machine":" line
::method text
  expose name kind late expect; if kind == "same" then return "same" name "=" self~step; return word("check late", 1 + late) name "=" self~step word("=> !>", 1 + (kind == "not")) expect
::method about
  expose name machine line expect kind late; d = .directory~new; d["name"] = name; d["machine"] = machine; d["line"] = line; d["expect"] = expect; d["kind"] = kind; d["late"] = .CageYes~new(late); return d
::class CageSheet public
::constant MOSTCHECKS 50
::constant MOSTSETUP 200
::constant MOSTFAULTS 20
::attribute call get; ::attribute setup get; ::attribute checks get; ::attribute faults get; ::attribute seen
::method init; expose call setup checks faults seen; call = .array~new; setup = .array~new; checks = .array~new; faults = .array~new; seen = .false
::method fromText class                    /* only the lines of the sheet; the rest is the network */
  use strict arg text; s = self~new; n = 0; do l over text~changeStr("0D"x, "")~makeArray("0A"x); n += 1; if l~left(2) == "#!" then s~take(l~substr(3)~strip, "line" n":"); end; return s
::method isEmpty; expose call setup checks faults; return call~items + setup~items + checks~items + faults~items = 0
::method take                              /* one line, without its #! */
  expose call setup checks faults seen; use strict arg l, w = ""; parse var l k rest; rest = rest~strip; w = w~strip; if w \== "" then w = w" "
  if k~lower == "seen" then do; seen = .true; return; end; if rest == "" then call cageRefuse "INVALID_ARGUMENT", w"a line of the test sheet is empty:" k~left(40)
  select case k~lower
    when "call" then self~part("call", call~copy~~append(rest), w); when "setup" then self~part("setup", setup~copy~~append(rest), w); when "fault" then self~part("faults", faults~copy~~append(rest), w)
    when "check", "late", "same" then do
      parse var rest name " = " m ":" line; kind = "has"; expect = ""
      if k~lower == "same" then kind = "same"; else do; p = line~lastPos(" => "); q = line~lastPos(" !> "); if p + q = 0 then call cageRefuse "INVALID_ARGUMENT", w"a check is NAME = MACHINE: line => text"; if q > p then do; kind = "not"; p = q; end; expect = line~substr(p + 4)~strip; line = line~left(p - 1); end
      self~check(name, m, line, expect, kind, k~lower == "late", w)
    end
    otherwise call cageRefuse "INVALID_ARGUMENT", w"the test sheet has no" k~left(40)
  end
::method part                              /* call, setup or faults as a whole */
  expose call setup faults; use strict arg which, lines, w = ""; good = .array~new
  do l over lines; l = l~translate(" ", "09"x)~strip; if l == "" then iterate; if which \== "call" then l = self~step(l, w); else l = self~plain(l, 500, w"a line of the call"); good~append(l); end
  select case which
    when "call" then do; if good~items > 12 then call cageRefuse "RATE_LIMITED", "a call has at most 12 lines"; call = good; end
    when "setup" then do; if good~items > self~MOSTSETUP then call cageRefuse "RATE_LIMITED", "a setup has at most" self~MOSTSETUP "steps"; setup = good; end
    when "faults" then do; if good~items > self~MOSTFAULTS then call cageRefuse "RATE_LIMITED", "a match has at most" self~MOSTFAULTS "faults"; faults = good; end
    otherwise call cageRefuse "INVALID_ARGUMENT", "the part is call, setup or faults"
  end
::method plain private; use strict arg t, most, what; if t~length > most then call cageRefuse "INVALID_ARGUMENT", what "has at most" most "characters"; if t~verify(xrange("00"x, "1F"x) || "7F"x, "M") > 0 then call cageRefuse "INVALID_ARGUMENT", what "is one line of plain text"; return t
::method machineName private; use strict arg m, w; m = m~strip~upper; if m == "" | m~length > 12 | m~verify("ABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789-") > 0 then call cageRefuse "INVALID_ARGUMENT", w"that is no name of a machine:" m~left(20); return m
::method step                              /* -> the step as it is kept, or a refusal: nothing else ever reaches the network from a sheet */
  use strict arg s, w = ""; s = self~plain(s, 4000, w"a step"); if s~abbrev("(hidden)") then return s; parse var s one two three; one = one~lower
  if wordPos(one, "cut mend") > 0 & two \== "" & three == "" then return one self~cableName(two, w)
  if one == "spoil" & two \== "" & three \== "" then return one self~cableName(two, w) three~space
  if one == "power" & wordPos(two~lower, "on off") > 0 & three~words = 1 then return "power" two~lower self~machineName(three, w)
  p = s~pos(":"); if p < 2 | s~substr(p + 1)~strip == "" then call cageRefuse "INVALID_ARGUMENT", w"a step is NAME: what is typed there, or cut, mend or spoil with a cable, or power on or off with a machine; not" s~left(60)~strip; return self~machineName(s~left(p - 1), w)":" s~substr(p + 1)~strip
::method cableName private; use strict arg c, w; c = c~upper; if c~length > 40 | c~verify("ABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789-:") > 0 then call cageRefuse "INVALID_ARGUMENT", w"that is no name of a cable:" c~left(40); return c
::method check                             /* a new one, or the one of that name in another form */
  expose checks; use strict arg name, machine, line, expect = "", kind = "has", late = .false, w = ""
  name = self~plain(name~space, 80, w"the name of a check"); line = self~plain(line~strip, 2000, w"the line of a check"); expect = self~plain(expect~strip, 200, w"what a check expects"); kind = kind~lower~strip; if kind == "" then kind = "has"
  if name == "" | name~pos("=") > 0 then call cageRefuse "INVALID_ARGUMENT", w"a check has a name, without the sign ="; if line == "" then call cageRefuse "INVALID_ARGUMENT", w"what is typed for the check" name"?"
  if wordPos(kind, "has not same") = 0 then call cageRefuse "INVALID_ARGUMENT", w"the kind of a check is has, not or same"; if kind \== "same" & expect == "" then call cageRefuse "INVALID_ARGUMENT", w"what should the answer hold? The check" name "has no text to look for"
  if kind == "same" then do; expect = ""; late = .false; end; if (" "expect" ")~pos(" => ") + (" "expect" ")~pos(" !> ") > 0 then call cageRefuse "INVALID_ARGUMENT", w"the text that is looked for cannot hold => or !>"
  c = .CageCheck~new(name, self~machineName(machine, w), line, expect, kind, late = .true)
  do i = 1 to checks~items; if checks[i]~name~caselessEquals(name) then do; checks[i] = c; return c; end; end; if checks~items >= self~MOSTCHECKS then call cageRefuse "RATE_LIMITED", "a test sheet has at most" self~MOSTCHECKS "checks"; checks~append(c); return c
::method noCheck; expose checks; use strict arg name; do i = 1 to checks~items; if checks[i]~name~caselessEquals(name~space) then do; checks~delete(i); return; end; end; call cageRefuse "NOT_FOUND", "there is no check of that name"
::method rename                            /* a machine has another name */
  expose setup checks faults; use strict arg old, new; do c over checks; if c~machine == old then c~machine = new; end
  do list over .array~of(setup, faults); do i = 1 to list~items
    s = list[i]; if s~abbrev(old":") then list[i] = new || s~substr(old~length + 1); else do; parse var s one two three; if one == "power" & three == old then list[i] = one two new; else if wordPos(one, "cut mend spoil") > 0 then do; if two == old then two = new; else if two~abbrev(old":") then two = new || two~substr(old~length + 1); list[i] = (one two three)~strip; end; end
  end; end
::method hints                             /* what it speaks of and is not there: .array of texts */
  expose setup checks faults; use strict arg machines, cables; o = .array~new; do c over checks; if \machines~hasIndex(c~machine) then o~append("The check" c~name":" c~machine "is not there."); end
  do p over .array~of(.array~of("setup", setup), .array~of("match", faults)); do s over p[2]
    parse var s one two three; if s~abbrev("(hidden)") then iterate; w = ""; if one == "power" then do; if \machines~hasIndex(three) then w = three; end; else if wordPos(one, "cut mend spoil") > 0 & s~word(1)~right(1) \== ":" then do; if \cables~hasItem(two) then w = "the cable" two; end; else do; m = s~left(s~pos(":") - 1); if \machines~hasIndex(m) then w = m; end
    if w \== "" then o~append("The" p[1] "speaks of" w", which is not there.")
  end; end; return o
::method unhide                            /* "(hidden) 2" is the second fault of the old sheet */
  expose faults seen; use strict arg old = .nil; do i = 1 to faults~items; if \faults[i]~abbrev("(hidden)") then iterate; n = faults[i]~word(2); if old == .nil then f = .nil; else if \n~datatype("W") then f = .nil; else f = old~faults[n]; if f == .nil then call cageRefuse "INVALID_ARGUMENT", "the text has a hidden fault that is not known here:" faults[i]~left(40)"; write the fault itself"; faults[i] = f; end
  if old \== .nil then if old~seen & faults~items > 0 then seen = .true
::method lines                             /* for the text of the design */
  expose call setup checks faults seen; use strict arg hide = .false; o = .array~new; do x over call; o~append("#! call" x); end; do x over setup; o~append("#! setup" x); end; do c over checks; o~append("#!" c~text); end
  do i = 1 to faults~items; if hide then o~append("#! fault (hidden)" i); else o~append("#! fault" faults[i]); end; if seen & faults~items > 0 then o~append("#! seen 1"); return o
::method about
  expose call setup checks faults seen; d = .directory~new; d["call"] = call~toString("L", "0A"x); d["setup"] = setup~copy; d["faults"] = .CageNumber~new(faults~items); d["faultsWereRead"] = .CageYes~new(seen); o = .array~new; do c over checks; o~append(c~about); end; d["checks"] = o; return d
