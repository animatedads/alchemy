/* make.rex -- writes the sources and decks of tests/pub400/kit from ../../examples: the same programs, with names that begin with SD.
   A new name is as long as the old one, so no column moves.   usage: rexx make.rex   (REXX_PATH with plugins/rpg)
   Architecture: Tom Dyer.  Code: Claude (Opus 5.6). */
here = filespec("location", .context~package~name); if here~left(1) \== "/" then here = directory()"/"here
to = here"kit/"; from = here"../../examples/"
names = .array~of("CUSTMNT SDCUSTM", "WRKCUST SDWRKCU", "WAGES4 SDWAG4", "ASKSCR SDQSCR", "WRKSCR SDWRKS", "WTAX4 SDTX4", "MAINT SDMNT", "SHOW SDSH", "ASK SDA", "PAY SDP")
do f over .array~of("ASKSCR.dspf", "CUSTMNT.dspf", "SALES.dspf", "WRKSCR.dspf", "SHOW.rpg", "ASK.rpg", "PAY.rpgle", "MAINT.rpgle", "WRKCUST.rpgle", "WTAX4.cbl", "WAGES4.cbl")
  parse var f n "." kind
  if n == "SALES" then new = "SDSAL"; else new = renamed(n)       -- the record format SALES keeps its name
  call put to || new"."kind, renamed(textOf(from || f))
end
/* the decks: as Punch writes them, plus ENDSEV(50) and a last command, so that the log is kept whatever happens */
do v over .array~of("5 CRTCBLPGM", "6 CRTBNDCBL")
  parse var v d verb
  main = textOf(to"SDWAG4.cbl")~changeStr("SDWAG4", "SDWAG"d)~changeStr("SDTX4", "SDTX"d); sub = textOf(to"SDTX4.cbl")~changeStr("SDTX4", "SDTX"d)
  deck = os4Deck(.RpgUnit~new("SDWAG"d, "cbl", main, .array~of(.array~of("SDTX"d, "cbl", sub))), .true, "SDLIB"); out = .array~new
  do l over deck
    if l~abbrev("//BCHJOB") then l = l "ENDSEV(50)"
    if l~abbrev("CRTCBLPGM") then l = verb l~substr(11)
    if l == "//ENDBCHJOB" then out~append("DSPJOBLOG OUTPUT(*OUTFILE) OUTFILE(SDLIB/SDLOG"d")")
    out~append(l)
  end
  call put to"SDDECK"d".txt", out~makeString("L", "0a"x) || "0a"x
end
say "make: the kit is written"; exit 0
renamed: procedure expose names
  use arg t; do p over names; t = t~changeStr(p~word(1), p~word(2)); end; return t
textOf: procedure
  use arg name; s = .stream~new(name); s~open("read"); t = s~charIn(1, s~chars); s~close; return t
put: procedure
  use arg name, t; s = .stream~new(name); s~open("write replace"); s~charOut(t); s~close; return
::requires "RpgEngine.cls"
::requires "Decks.cls"
