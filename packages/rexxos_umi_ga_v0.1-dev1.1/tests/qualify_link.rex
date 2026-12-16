/* qualify_link.rex BUILDDIR [NASMLOG] -- rexxos_umi_ga: independent qualification of every relocation in the guest.
   Architecture: Tom Dyer.  Tool: Claude (Opus 5.5), 15 Dec 2026.

   NASM >= 2.16.02 can announce each relocation it leaves for the linker ("section-crossing relocation", off by
   default, enabled by -Wall): "usually normal, but may not be handled by all possible target environments".  This
   tool qualifies the target environment (GNU ld, static ELF at a fixed address) for every relocation of every
   object linked into the guest, NASM's and the C++ compiler's alike:
     - the target the linked image actually encodes: field - addend (+ P for PC-relative), read from ga_umi.bin;
     - the target it should encode, resolved independently: the object's own symbol table and section index, the
       ld map's placement of that input section, or the final symbol table for external symbols;
     - equal, or for a merged string section (SHF_MERGE|SHF_STRINGS, which the linker deduplicates and moves) the
       string at the encoded target equals the original string at the addend;
     - field range for the type; relocations in sections the link discards (.eh_frame) are counted, not applied.
   Any relocation type not handled here fails the qualification; nothing unknown passes.
   With NASMLOG (NASM's announcements, captured by build.sh), the count of announced relocations per object and type
   must equal the count verified.  A deliberately corrupted image must fail (self-test). */
parse arg build nasmLog .
if build == "" then do
  say "usage: rexx qualify_link.rex BUILDDIR [NASMLOG]"
  exit 2
end
q = .GaLinkQualification~new(build)
exit q~run(nasmLog)

::class GaLinkQualification
::method module_version class
  return "0.1-dev1.1"
::method module_lastChanged class
  return "2026-12-15"

::method init
  expose build
  use strict arg build
  if right(build, 1) \== "/" then build = build"/"

::method run
  expose build log placement globals image base
  use strict arg nasmLog = ""
  numeric digits 30
  log = .GaProgress~for(self, "run", "rexxos_umi_ga-link")
  base = x2d("400000")
  objects = .array~of("boot", "ga_guest", "ga_core", "ga_envelope", "envelope")
  log~log(.Log~INFO, "link qualification:" objects~makeString("L", ", ") "-> ga_umi.elf64 at 0x400000")
  placement = self~readMap(build"ga_umi.map")
  globals = self~readGlobals(build"ga_umi.elf64")
  image = self~slurp(build"ga_umi.bin")
  /* the linked executable: static, no dynamic relocations left */
  address system "readelf -hW '"build"ga_umi.elf64'" with output stem h.
  address system "readelf -SW '"build"ga_umi.elf64'" with output stem s.
  exec = .false; dyn = .false
  do i = 1 to h.0
    if pos("EXEC (Executable file)", h.i) > 0 then exec = .true
  end
  do i = 1 to s.0
    parse var s.i "]" name type .
    if wordpos(type, "RELA REL DYNAMIC") > 0 then do
      parse var s.i "]" . . . . size .
      if x2d(size) > 0 then dyn = .true
    end
  end
  failures = 0
  if \exec | dyn then do
    log~log(.Log~INFO, "FAIL the guest is not a static executable without relocation sections")
    failures += 1
  end
  verified = .table~new
  total = 0; skipped = 0
  do obj over objects
    r = self~verifyObject(obj, image)
    failures += r~failures
    total += r~verified
    skipped += r~skipped
    verified[obj] = r~byType
    log~log(.Log~INFO, obj".o:" r~listed "relocations listed," r~verified "verified" self~typeText(r~byType)"," r~skipped "in discarded sections," r~failures "failed")
  end
  /* NASM's announcements against what was verified */
  if nasmLog \== "" then do
    if \SysFileExists(nasmLog) then do
      log~log(.Log~INFO, "NASM did not announce relocations (NASM older than 2.16.02): reconciliation not possible, all relocations verified above")
    end
    else do
      ann = self~readAnnouncements(nasmLog)
      do obj over ann~allIndexes
        a = ann[obj]; v = verified[obj]
        abs = a["abs-qword"]; rel = a["rel-dword"]
        vAbs = 0; vRel = 0
        if v~hasIndex("R_X86_64_64") then vAbs = v["R_X86_64_64"]
        if v~hasIndex("R_X86_64_PC32") then vRel = v["R_X86_64_PC32"]
        if abs = vAbs & rel = vRel then
          log~log(.Log~INFO, "PASS NASM announced" abs "absolute and" rel "relative section-crossing relocations in" obj".asm; all" abs + rel "verified in the linked image")
        else do
          log~log(.Log~INFO, "FAIL NASM announced" abs "absolute and" rel "relative in" obj".asm; verified" vAbs "and" vRel)
          failures += 1
        end
      end
    end
  end
  /* self-test: corrupt one relocated field in a copy of the image; the qualification must catch it */
  r = self~verifyObject("ga_guest", overlay(d2c(c2d(substr(image, 1 + self~firstRelocOffset("ga_guest"), 1)) + 1, 1), image, 1 + self~firstRelocOffset("ga_guest")))
  if r~failures > 0 then log~log(.Log~INFO, "PASS self-test: a one-byte corruption of a relocated field is detected")
  else do
    log~log(.Log~INFO, "FAIL self-test: corrupted image passed")
    failures += 1
  end
  log~log(.Log~INFO, "RESULT relocations verified="total "discarded="skipped "failures="failures)
  return failures > 0

/* every relocation of one object against an image (string of the loaded bytes from 0x400000) */
::method verifyObject
  expose build placement globals base log
  use strict arg obj, img
  numeric digits 30
  file = build || obj".o"
  sections = self~readSections(file)
  symbols = self~readSymbols(file)
  rr = .directory~new
  rr~verified = 0; rr~skipped = 0; rr~failures = 0; rr~byType = .table~new
  address system "readelf -rW '"file"'" with output stem r.
  seen = 0
  do i = 1 to r.0
    if pos("R_X86_64_", r.i) > 0 then seen = seen + 1
  end
  target = ""
  do i = 1 to r.0
    line = r.i
    if left(line, 20) == "Relocation section '" then do
      parse var line "Relocation section '" relsec "'" .
      target = substr(relsec, 6)                        -- .rela.text -> .text
      iterate
    end
    if pos("R_X86_64_", line) = 0 then iterate
    parse var line offHex infoHex type symValHex rest
    key = obj".o|"target
    if \placement~hasIndex(key) then do                 -- a section the link discards
      rr~skipped = rr~skipped + 1
      iterate
    end
    off = x2d(offHex)
    symIndex = x2d(left(right(infoHex, 16, "0"), 8))
    parse var rest . sign addHex .                      -- "name + 1f" / "name - 4"
    if sign == "" then addend = 0
    else do
      addend = x2d(addHex)
      if sign == "-" then addend = -addend
    end
    p = placement[key] + off
    width = 4
    if type == "R_X86_64_64" then width = 8
    if wordpos(type, "R_X86_64_64 R_X86_64_32 R_X86_64_32S R_X86_64_PC32 R_X86_64_PLT32") = 0 then do
      log~log(.Log~INFO, "FAIL" obj".o: relocation type" type "is not handled by this qualification")
      rr~failures = rr~failures + 1
      iterate
    end
    field = c2d(reverse(substr(img, p - base + 1, width)))
    if type == "R_X86_64_32S" | type == "R_X86_64_PC32" | type == "R_X86_64_PLT32" then
      if field >= 2**31 then field = field - 2**32
    if type == "R_X86_64_PC32" | type == "R_X86_64_PLT32" then encoded = field + p - addend
    else encoded = field - addend
    /* the expected target: S */
    sym = symbols[symIndex]
    ok = .true; why = ""
    if sym~ndx == "UND" then do
      if \globals~hasIndex(sym~name) then do
        ok = .false; why = "undefined" sym~name
      end
      else expected = globals[sym~name]
    end
    else do
      sec = sections[sym~ndx]
      skey = obj".o|"sec~name
      if \placement~hasIndex(skey) then do
        ok = .false; why = "target section" sec~name "not placed"
      end
      else if sec~merge then do                         -- merged strings: compare the bytes at the target
        original = self~stringAt(file, sec~name, sym~value + addend)
        here = encoded + addend
        found = substr(img, here - base + 1, length(original))
        if found \== original then do
          ok = .false; why = "merged string differs at" d2x(here)
        end
        expected = encoded                              -- content-checked
      end
      else expected = placement[skey] + sym~value
    end
    if ok & encoded \= expected then do
      ok = .false; why = "encodes 0x"d2x(encoded)", expected 0x"d2x(expected) "("sym~name")"
    end
    if ok then do
      rr~verified = rr~verified + 1
      n = rr~byType[type]
      if n == .nil then n = 0
      rr~byType[type] = n + 1
    end
    else do
      rr~failures = rr~failures + 1
      if img == self~imageString then log~log(.Log~INFO, "FAIL" obj".o" target "+0x"offHex type":" why)
    end
  end
  if rr~verified + rr~skipped + rr~failures \= seen then do
    log~log(.Log~INFO, "FAIL" obj".o: accounting:" seen "relocations listed," rr~verified + rr~skipped + rr~failures "accounted for")
    rr~failures = rr~failures + 1
  end
  rr~listed = seen
  return rr

::method imageString
  expose image
  return image

::method firstRelocOffset                               -- image offset of ga_guest.o's first relocated field
  expose build placement base
  use strict arg obj
  file = build || obj".o"
  address system "readelf -rW '"file"'" with output stem r.
  target = ""
  do i = 1 to r.0
    if left(r.i, 20) == "Relocation section '" then do
      parse var r.i "Relocation section '" relsec "'" .
      target = substr(relsec, 6)
    end
    else if pos("R_X86_64_", r.i) > 0 then do
      parse var r.i offHex .
      return placement[obj".o|"target] + x2d(offHex) - base
    end
  end
  return 0

::method typeText
  use strict arg byType
  t = ""
  do k over byType~allIndexes~sort
    t = t || " " || byType[k] k~substr(10)
  end
  if t == "" then return ""
  return "("t~strip")"

/* ld -Map: input section placement, "file|section" -> address, after "Linker script and memory map" */
::method readMap
  use strict arg file
  numeric digits 30
  map = .table~new
  lines = self~slurp(file)~makeArray("0a"x)
  started = .false; pending = ""
  do line over lines
    if \started then do
      if pos("Linker script and memory map", line) = 1 then started = .true
      iterate
    end
    if pending \== "" then do
      parse var line addr size path .
      if left(addr, 2) == "0x" & path \== "" then map[filespec("name", path)"|"pending] = x2d(substr(addr, 3))
      pending = ""
      iterate
    end
    if left(line, 1) == " " & substr(line, 2, 1) == "." then do
      parse var line name addr size path .
      if addr == "" then pending = name
      else if left(addr, 2) == "0x" & path \== "" then map[filespec("name", path)"|"name] = x2d(substr(addr, 3))
    end
  end
  return map

::method readGlobals
  use strict arg file
  numeric digits 30
  g = .table~new
  address system "nm '"file"'" with output stem n.
  do i = 1 to n.0
    parse var n.i addr kind name .
    if name \== "" then g[name] = x2d(addr)
  end
  return g

::method readSections                                   -- index -> directory(name, merge)
  use strict arg file
  t = .table~new
  address system "readelf -SW '"file"'" with output stem s.
  do i = 1 to s.0
    if pos("[", s.i) = 0 | pos("]", s.i) = 0 then iterate
    parse var s.i "[" idx "]" name type addr off size es flags .
    if \datatype(idx~strip, "W") then iterate
    d = .directory~new
    d~name = name
    d~merge = pos("M", flags) > 0 & pos("S", flags) > 0
    t[idx~strip + 0] = d
  end
  return t

::method readSymbols                                    -- index -> directory(name, ndx, value)
  use strict arg file
  numeric digits 30
  t = .table~new
  address system "readelf -sW '"file"'" with output stem y.
  do i = 1 to y.0
    parse var y.i num ":" value size type bind vis ndx name .
    if \datatype(num~strip, "W") then iterate
    d = .directory~new
    d~name = name; d~value = x2d(value)
    if datatype(ndx, "W") then d~ndx = ndx + 0
    else d~ndx = ndx
    t[num~strip + 0] = d
  end
  return t

::method stringAt                                       -- NUL-terminated string at an offset of a section
  use strict arg file, section, offset
  address system "readelf -x '"section"' '"file"'" with output stem x.
  hex = ""
  do i = 1 to x.0
    if substr(x.i, 3, 2) \== "0x" then iterate
    hex = hex || substr(x.i, 14, 35)~space(0)
  end
  bytes = x2c(hex)
  s = substr(bytes, offset + 1)
  z = pos("00"x, s)
  if z > 0 then s = left(s, z)
  return s

::method readAnnouncements                              -- NASM log -> object -> table of counts
  use strict arg file
  a = .table~new
  do line over self~slurp(file)~makeArray("0a"x)
    if pos("section-crossing relocation", line) = 0 then iterate
    parse var line "src/" obj ".asm" .
    if \a~hasIndex(obj) then do
      c = .table~new; c["abs-qword"] = 0; c["rel-dword"] = 0
      a[obj] = c
    end
    c = a[obj]
    if pos("[-w+reloc-abs-qword]", line) > 0 then c["abs-qword"] = c["abs-qword"] + 1
    if pos("[-w+reloc-rel-dword]", line) > 0 then c["rel-dword"] = c["rel-dword"] + 1
  end
  return a

::method slurp
  use strict arg f
  s = .stream~new(f); ignore = s~open("read"); d = s~charin(1, s~chars); ignore = s~close
  return d

::requires "ga_console_target.cls"
