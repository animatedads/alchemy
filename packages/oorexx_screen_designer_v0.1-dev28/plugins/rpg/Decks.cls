/* Decks.cls -- a program and what it calls as cards, for the two hosts of the estate.
     os3Deck(unit, go)   JCL for AlchemyOS3xx: IBM's ANS COBOL compiler, linkage editor, and the run when go is .true
     os4Deck(unit, go, library)   a job stream of OS/400 (//BCHJOB, //DATA, //ENDBCHJOB) for AlchemyOS4: files, then programs, then CALL
   In a COBOL source for OS3xx a comment can carry a card of the run.  With * in column 7:  // behind it is a card of JCL (GO. may
   stand before the DD name), < behind it is a card of data.  See examples/WAGES.cob.
   So a program and the files it wants stay in one member.
   A PL/I member goes to IBM's PL/I (F) compiler, procedures PL1LFC and PL1LFCLG.  A comment on a line of its own that begins
   with < behind its opening is a card of SYSIN, for the interpreter too.  See examples/ORDERS.pli.
   A REXX exec goes into a temporary library SYSEXEC with the execs it calls, and is started at TSO in batch (IKJEFT01), so its
   commands work and its exit code is the step's.  The same comment is a line for PULL; with % in place of < it is what the
   exec gets as its argument.  See examples/BILL.exec.  The lines for PULL are put on the stack by an exec of our own, $$START,
   which calls the exec: were they in SYSTSIN, TSO would take those that are not read for commands.
   Architecture: Tom Dyer.  Code: Claude (Opus 5.6).                          */

::requires "PliLanguage.cls"
::requires "ExecEngine.cls"
::requires "CobolTrace.cls"

::routine os3Deck public                   -- .Array of cards, without the JOB statement
  use strict arg unit, go = .true, traced = .false                          -- traced: for Step, each statement says where it is
  if unit~dialect == "pli" then return pl1Deck(unit, go)
  if unit~dialect == "exec" then return execDeck(unit, go, traced)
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
    if traced then lines = cobolTraced(lines, i)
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
  if traced then out~append("//GO       EXEC PGM=*.LKED.SYSLMOD,COND=(5,LT),TIME=(0,"execSeconds()")")
  else out~append("//GO       EXEC PGM=*.LKED.SYSLMOD,COND=(5,LT)")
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

::routine execDeck public                  -- an exec and those it calls; to check, each is read and left at once: BREXX reads the whole before it begins
  use strict arg unit, go, traced = .false
  out = .array~of("//PUT      EXEC PGM=IEBUPDTE,PARM=NEW", "//SYSPRINT DD DUMMY", "//SYSUT2   DD DSN=&&EXECS,DISP=(NEW,PASS),UNIT=SYSDA,", -
    "//            SPACE=(TRK,(15,15,20)),", "//            DCB=(RECFM=FB,LRECL=80,BLKSIZE=3120)", "//SYSIN    DD DATA,DLM=@@")
  do m over unit~members
    if m[1]~length > 8 then do; t = m[1]": a member of SYSEXEC has a name of 8 characters or less."; raise syntax 93.900 array(t); end
    if m[1]~verify("ABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789#@$") > 0 then do; t = m[1]": a member of SYSEXEC has letters, digits and # @ $ in its name."; raise syntax 93.900 array(t); end
    lines = execPlain(m[3]); numbered = .true; k = 0
    do l over lines; if l~strip == "" then iterate; if l~length \= 80 | \l~substr(73, 8)~datatype("W") | l~substr(73, 8)~pos(" ") > 0 then numbered = .false; end
    out~append("./ ADD NAME="m[1]); if \go then out~append("exit 0")
    do l over lines
      k += 1; if numbered then l = l~left(72)~strip("T")                                 -- (sequence numbers in every line: z/OS passes over them, BREXX would read them)
      if l~length > 80 then do; t = m[1] "line" k "is longer than a card of 80."; raise syntax 93.900 array(t); end
      if l~left(2) == "./" | l~left(2) == "@@" then do; t = m[1] "line" k "begins with" l~left(2)": the job would take it for its own."; raise syntax 93.900 array(t); end
      if l~verify(xrange("20"x, "7e"x) || "09"x) > 0 then do; t = m[1] "line" k "has a character that no card has:" l~substr(l~verify(xrange("20"x, "7e"x) || "09"x), 2)~c2x; raise syntax 93.900 array(t); end
      out~append(l)
    end
  end
  if go then do; out~append("./ ADD NAME=$$START"); out~appendAll(execStart(unit, traced)); end
  out~append("./ ENDUP"); out~append("@@")
  out~append("//GO       EXEC PGM=IKJEFT01,DYNAMNBR=20,REGION=8192K,TIME=(0,"execSeconds()"),"); out~append("//             COND=(0,NE)")
  out~append("//SYSEXEC  DD DSN=&&EXECS,DISP=(OLD,PASS)"); out~append("//SYSTSPRT DD SYSOUT=*"); out~append("//SYSTSIN  DD *")
  if go then out~append("RX $$START")
  else do m over unit~members; out~append("RX" m[1]); end
  out~append("/*")
  return out
::routine execStart public                 -- the exec that starts the member: its lines for PULL, its argument, its code; traced: with TRACE I, for Step
  use strict arg unit, traced = .false
  name = unit~members[1][1]; out = .array~of("/* REXX: starts" name", with the lines it reads on the stack */"); words = ""
  do a over pl1Cards(unit~members[1][3], "%"); words = (words a~strip)~strip; end
  do c over pl1Cards(unit~members[1][3]); out~append("QUEUE ,"); out~appendAll(quoted(c)); end
  if traced then out~append("TRACE I")
  if words == "" then out~append("CALL" name)
  else do; out~append("CALL" name ","); out~appendAll(quoted(words)); end
  out~append("IF SYMBOL('RESULT') = 'VAR' THEN IF DATATYPE(RESULT, 'W') THEN EXIT RESULT"); out~append("EXIT 0")
  return out
::routine quoted                           -- a text as a literal, on as many cards as it wants
  use strict arg text
  out = .array~new
  do at = 1 by 30 until at + 30 > text~length; out~append("  '"text~substr(at, min(30, max(0, text~length - at + 1)))~changeStr("'", "''")"'||,"); end
  out[out~items] = out~lastItem~left(out~lastItem~length - 3)
  return out
::routine execSeconds public; return 20    -- of the processor of this System/370: an exec without an end is stopped by then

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
  use strict arg text, sign = "<"
  out = .array~new
  do l over text~changeStr("0d"x, "")~makeArray("0a"x)
    l = l~left(72)~strip
    if l~left(3) == "/*"sign & l~right(2) == "*/" & l~length >= 5 then out~append(l~substr(4, l~length - 5)~strip("T"))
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
