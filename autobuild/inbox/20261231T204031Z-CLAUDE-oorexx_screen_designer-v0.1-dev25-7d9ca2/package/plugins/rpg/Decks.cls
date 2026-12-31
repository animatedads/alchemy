/* Decks.cls -- a program and what it calls as cards, for the two hosts of the estate.
     os3Deck(unit, go)   JCL for AlchemyOS3xx: IBM's ANS COBOL compiler, linkage editor, and the run when go is .true
     os4Deck(unit, go, library)   a job stream of OS/400 (//BCHJOB, //DATA, //ENDBCHJOB) for AlchemyOS4: files, then programs, then CALL
   In a COBOL source for OS3xx a comment can carry a card of the run.  With * in column 7:  // behind it is a card of JCL (GO. may
   stand before the DD name), < behind it is a card of data.  See examples/WAGES.cob.
   So a program and the files it wants stay in one member.
   A PL/I member goes to IBM's PL/I (F) compiler, procedures PL1LFC and PL1LFCLG.  A comment on a line of its own that begins
   with < behind its opening is a card of SYSIN, for the interpreter too.  See examples/ORDERS.pli.
   Architecture: Tom Dyer.  Code: Claude (Opus 5.6).                          */

::requires "PliLanguage.cls"

::routine os3Deck public                   -- .Array of cards, without the JOB statement
  use strict arg unit, go = .true
  if unit~dialect == "pli" then return pl1Deck(unit, go)
  out = .array~new; ms = unit~members; more = .array~new
  do i = ms~items to 1 by -1                                          -- what is called first; the main program last, so its name is the entry
    m = ms[i]; lines = m[3]~changeStr("0d"x, "")~makeArray("0a"x)
    k = 0
    do l over lines
      k += 1
      if l~length > 80 then do; t = m[1] "line" k "is longer than a card of 80."; raise syntax 93.900 array(t); end
      if l~left(2) == "//" | l~left(2) == "/*" then do; t = m[1] "line" k "begins with" l~left(2)": the reader of MVS would take it for JCL."; raise syntax 93.900 array(t); end
      if l~substr(7, 1) \== "*" & (l~upper~pos("EXEC CICS") > 0 | l~upper~pos("EXEC KICKS") > 0) then do; t = m[1] "line" k "is for KICKS (EXEC CICS): plugins/rpg/Kicks.rex takes it there, not a deck."; raise syntax 93.900 array(t); end
      if l~substr(7, 3) == "*//" then more~append(l~substr(8)~strip("T"))
      if l~substr(7, 2) == "*<" then more~append(l~substr(9)~strip("T"))
    end
    out~append("//C"i~left(7) "EXEC PGM=IKFCBL00,REGION=2048K,")
    out~append("//             PARM='LOAD,SUPMAP,SIZE=1024K,BUF=512K'")
    out~append("//SYSPRINT DD SYSOUT=*")
    do u = 1 to 4; out~append("//SYSUT"u "  DD UNIT=SYSDA,SPACE=(460,(700,100))"); end
    out~append("//SYSLIN   DD DSN=&&OBJ,DISP=(MOD,PASS),UNIT=SYSDA,SPACE=(80,(500,100))")
    out~append("//SYSIN    DD *")
    out~appendAll(lines)
    out~append("/*")
  end
  if \go then return out
  out~append("//LKED     EXEC PGM=IEWL,PARM='LIST,LET',COND=(5,LT)")
  out~append("//SYSLIN   DD DSN=&&OBJ,DISP=(OLD,DELETE)")
  out~append("//         DD *")
  out~append("  ENTRY" ms[1][1]~left(8)~strip)
  out~append("/*")
  out~append("//SYSLMOD  DD DSN=&&GODATA(RUN),DISP=(NEW,PASS),UNIT=SYSDA,")
  out~append("//            SPACE=(1024,(50,20,1))")
  out~append("//SYSLIB   DD DSN=SYS1.COBLIB,DISP=SHR")
  out~append("//SYSUT1   DD UNIT=SYSDA,SPACE=(1024,(50,20))")
  out~append("//SYSPRINT DD SYSOUT=*")
  out~append("//GO       EXEC PGM=*.LKED.SYSLMOD,COND=(5,LT)")
  out~append("//SYSOUT   DD SYSOUT=*")
  do l over more
    l = l~changeStr("//GO.", "//"); out~append(l)
    if l~left(2) == "//" & l~length > 71 then do; t = "a card of JCL goes past column 71:" l; raise syntax 93.900 array(t); end
  end
  return out

::routine pl1Deck                          -- one PL/I member; a step runs only when those before it ended with 4 or less, as for COBOL
  use strict arg unit, go
  m = unit~members[1]; lines = m[3]~changeStr("0d"x, "")~makeArray("0a"x); k = 0
  do l over lines
    k += 1
    if l~left(2) == "//" | l~left(2) == "/*" then do; t = m[1] "line" k "begins with" l~left(2)": the reader of MVS would take it for JCL.  PL/I begins in column 2."; raise syntax 93.900 array(t); end
    if l~length > 80 then do; t = m[1] "line" k "is longer than a card of 80."; raise syntax 93.900 array(t); end
    if l~substr(73)~strip \== "" & \l~substr(73)~strip~datatype("W") then do; t = m[1] "line" k "goes past column 72, and the compiler reads columns 2 to 72."; raise syntax 93.900 array(t); end
  end
  options = "PARM.PL1L='LOAD,NODECK,SOURCE,STMT'"                      -- (SOURCE and STMT: so a message leads back to its line)
  lines = capitals(lines)
  if go then out = .array~of("//P        EXEC PL1LFCLG,"options",", "//             COND.LKED=(5,LT),COND.GO=(5,LT)")
  else out = .array~of("//P        EXEC PL1LFC,"options)
  out~append("//PL1L.SYSIN DD *"); out~appendAll(lines); out~append("/*")
  if \go then return out
  out~append("//GO.SYSIN DD *")                                        -- always there: a program that reads nothing left finds its end
  do c over pl1Cards(m[3])
    if c~left(2) == "//" | c~left(2) == "/*" then do; t = m[1]": a card of SYSIN begins with" c~left(2)": the reader of MVS would take it for JCL."; raise syntax 93.900 array(t); end
    out~append(c)
  end
  out~append("/*")
  return out

::routine capitals                         -- the (F) compiler takes no small letter outside a string or a comment, and PL/I means the same by both
  use strict arg lines
  out = .array~new; state = ""
  do l over lines
    p = pliScan(l, state); state = p[2]
    do t over p[1]; if t[1] == "W" then l = l~overlay(l~substr(t[2], t[3])~upper, t[2]); end
    out~append(l)
  end
  return out

::routine pl1Cards public                  -- the cards of SYSIN that a PL/I member carries
  use strict arg text
  out = .array~new
  do l over text~changeStr("0d"x, "")~makeArray("0a"x)
    l = l~left(72)~strip
    if l~left(3) == "/*<" & l~right(2) == "*/" & l~length >= 5 then out~append(l~substr(4, l~length - 5)~strip("T"))
  end
  return out

::routine os4Deck public
  use strict arg unit, go = .true, library = ""                       -- without a library a job of a stream works in that of its user, QGPL
  ms = unit~members; head = "//BCHJOB JOB("ms[1][1]~left(10)~strip")"; library = library~strip~upper
  if library \== "" then do
    if library~length > 10 | library~verify("ABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789$#@_.") > 0 | pos(library~left(1), "0123456789_.") > 0 then do
      t = "No name of a library:" library; raise syntax 93.900 array(t); end
    head = head "CURLIB("library")"
  end
  out = .array~of(head)
  kinds = "dds dspf rpg rpgle clp cbl"; verbs = "CRTPF CRTDSPF CRTRPGPGM CRTBNDRPG CRTCLPGM CRTCBLPGM"
  do pass = 1 to 2; do i = ms~items to 1 by -1
    m = ms[i]; k = wordpos(m[2], kinds)
    if k = 0 then do; t = m[1]": AlchemyOS4 has no compiler for" m[2]"."; raise syntax 93.900 array(t); end
    if (k <= 2) \= (pass = 1) then iterate
    lines = m[3]~changeStr("0d"x, "")~makeArray("0a"x); stop = "//"; n = 0; again = .true
    do while again                                                      -- // in places 1 and 2 of a source would end it: another end, that no line of it begins with
      again = .false; do l over lines; if l~abbrev(stop) then again = .true; end
      if again then do; n += 1; stop = "ENDDATA"n; end
    end
    card = "//DATA FILETYPE(*SRC)"; if n > 0 then card = card "ENDCHAR('"stop"')"
    out~append(card); out~appendAll(lines); out~append(stop)
    what = "PGM"; if k <= 2 then what = "FILE"
    out~append(verbs~word(k) what"("m[1]") SRCFILE(QINLINE)")
  end; end
  if go then out~append("CALL PGM("ms[1][1]")")
  out~append("//ENDBCHJOB")
  return out
