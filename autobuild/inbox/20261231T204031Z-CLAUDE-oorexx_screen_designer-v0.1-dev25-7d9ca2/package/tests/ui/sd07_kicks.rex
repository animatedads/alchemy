/* sd07_kicks.rex -- a COBOL program with EXEC CICS in the running studio: Run, two Sends, the end.  Qt6 only: the page has no MVS.
   It needs AOS_HOME, AOS_VOLUMES and KICKS_WORK, and AOS_WORK.   Architecture: Tom Dyer.  Code: Claude (Opus 5.6). */
.OodUi~use("en")
here = directory(); dir = here"/sd07_shop"; call SysMkDir dir
p = .OodProject~new("Shop"); d = .OodDesign~new("Shopfront"); p~addForm(d)
p~addDoc("SHOPCUST", "SHOPCUST.cob", .resources["COB"]~makeString || "0a"x)
p~addDoc("SHOPSET", "SHOPSET.bms", .resources["BMS"]~makeString || "0a"x)
p~addDoc("SHOP", "SHOP.kicks", .resources["KICKS"]~makeString || "0a"x)
p~addDoc("CUSTFILE", "CUSTFILE.jcl", .resources["JCL"]~makeString || "0a"x)
why = p~save(dir"/shop.oodproj"); if why \== "" then say "not saved:" why
.local["SD.PICKS"] = .queue~of("Programs (RPG, COBOL, CL, PL/I)")
studio = .TestStudio~new(dir"/shop.oodproj")
studio~execute("SHOWTOP")
say "sd07 ended"
return 0
::requires "OodStudio.cls"
::class TestStudio subclass OodStudio
::method pickOne
  use strict arg title, names
  want = .local["SD.PICKS"]~pull; i = names~index(want); if i == .nil then i = 0
  say "chosen:" want (i > 0)
  return i
::resource COB
       IDENTIFICATION DIVISION.
       PROGRAM-ID. SHOPCUST.
      * CUSTOMER MAINTENANCE UNDER KICKS, TRANSACTION SHOP.
      * ARCHITECTURE: TOM DYER.  CODE: CLAUDE (OPUS 5.6)
      * THE SCREEN IS SHOPSET.BMS, THE FILE THE ONE OF CUSTFILE.JCL.
      * BETWEEN TWO SCREENS NOTHING OF IT RUNS: WHAT WAS SHOWN IS KEPT
      * IN THE COMMAREA AND COMPARED BEFORE A CHANGE.
       ENVIRONMENT DIVISION.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       77  WS-RESP          PIC S9(8) COMP.
       77  FILE-KEY        PIC X(6).
       77  AT-T            PIC S9(4) COMP.
       77  AT-W            PIC S9(4) COMP.
       77  ERASE-IT        PIC X VALUE 'N'.
       01  REC.
           05  R-NO        PIC X(6).
           05  R-NAME      PIC X(30).
           05  R-BAL       PIC S9(7)V99.
           05  R-LIMIT     PIC 9(7).
           05  R-DAY       PIC X(6).
           05  FILLER      PIC X(22).
       01  KEPT            PIC X(80).
       01  WORK-NO         PIC X(7).
       01  WORK-NUM REDEFINES WORK-NO PIC 9(7).
       01  WORK-KEY REDEFINES WORK-NO.
           05  FILLER      PIC X.
           05  KEY-6       PIC X(6).
       01  WORK-CHARS REDEFINES WORK-NO.
           05  W-CH        PIC X OCCURS 7 TIMES.
       01  TYPED           PIC X(7).
       01  TYPED-CHARS REDEFINES TYPED.
           05  T-CH        PIC X OCCURS 7 TIMES.
       01  FILE-SAID.
           05  FILLER      PIC X(25) VALUE 'The file did not do it:  '.
           05  SAID-NO     PIC ZZZ9.
       01  GOODBYE         PIC X(18) VALUE 'SHOP has ended    '.
       01  EDIT-BAL        PIC ZZ,ZZZ,ZZ9.99-.
       01  EDIT-LIMIT      PIC Z(6)9.
       COPY SHOPSET.
       COPY DFHAID.
       LINKAGE SECTION.
       01  DFHCOMMAREA     PIC X(80).
       PROCEDURE DIVISION.
       0000-MAIN SECTION.
           IF EIBCALEN = 0 GO TO 0100-FIRST.
           MOVE DFHCOMMAREA TO KEPT.
           IF EIBAID = DFHPF3 GO TO 0900-LEAVE.
           IF EIBAID = DFHCLEAR GO TO 0100-FIRST.
           IF EIBAID = DFHENTER OR EIBAID = DFHPF6
               GO TO 0200-WORK.
           MOVE LOW-VALUES TO SHOPMAPO.
           MOVE 'That key does nothing here' TO MSGO.
           GO TO 0800-DATA.
       0100-FIRST.
           MOVE SPACES TO KEPT.
           MOVE LOW-VALUES TO SHOPMAPO.
           MOVE 'Type a number and press Enter' TO MSGO.
           MOVE 'Y' TO ERASE-IT.
           GO TO 0800-DATA.
       0200-WORK.
           MOVE LOW-VALUES TO SHOPMAPI.
           EXEC CICS RECEIVE MAP('SHOPMAP') MAPSET('SHOPSET')
               INTO(SHOPMAPI) ASIS RESP(WS-RESP) END-EXEC.
           IF CUSTNOL = 0 MOVE SPACES TO TYPED
               ELSE MOVE CUSTNOI TO TYPED.
           PERFORM 0700-NUMBER.
           IF WORK-NO NOT NUMERIC OR WORK-NUM = 0
               MOVE LOW-VALUES TO SHOPMAPO
               MOVE 'A customer number is one to six digits' TO MSGO
               GO TO 0800-DATA.
           MOVE KEY-6 TO R-NO.
           IF EIBAID = DFHPF6 GO TO 0400-ADD.
           MOVE KEPT TO REC.
           IF R-NO = KEY-6 GO TO 0300-KEEP.
           MOVE KEY-6 TO R-NO.
           EXEC CICS READ DATASET('CUSTFILE') INTO(REC)
               RIDFLD(KEY-6) RESP(WS-RESP) END-EXEC.
           IF WS-RESP = DFHRESP(NOTFND)
               MOVE LOW-VALUES TO SHOPMAPO
               MOVE SPACES TO KEPT CNAMEO BALANCEO CLIMITO NEWLIMO
               MOVE 'There is no customer with this number' TO MSGO
               GO TO 0800-DATA.
           IF WS-RESP NOT = DFHRESP(NORMAL) GO TO 0950-FILE.
           MOVE LOW-VALUES TO SHOPMAPO.
           MOVE SPACES TO MSGO.
           PERFORM 0600-SHOW.
           GO TO 0800-DATA.
      * THE KEY STAYS AS IT IS UNTIL THE REWRITE: KICKS LOOKS AT IT
       0300-KEEP.
           MOVE KEY-6 TO FILE-KEY.
           EXEC CICS READ DATASET('CUSTFILE') INTO(REC)
               RIDFLD(FILE-KEY) UPDATE RESP(WS-RESP) END-EXEC.
           IF WS-RESP NOT = DFHRESP(NORMAL) GO TO 0950-FILE.
           IF REC NOT = KEPT
               MOVE LOW-VALUES TO SHOPMAPO
               MOVE 'Somebody has changed it: look again' TO MSGO
               PERFORM 0600-SHOW
               GO TO 0800-DATA.
           PERFORM 0500-FIELDS THRU 0500-EXIT.
           IF MSGO NOT = SPACES GO TO 0800-DATA.
           EXEC CICS REWRITE DATASET('CUSTFILE') FROM(REC)
               RESP(WS-RESP) END-EXEC.
           IF WS-RESP NOT = DFHRESP(NORMAL) GO TO 0950-FILE.
           MOVE LOW-VALUES TO SHOPMAPO.
           MOVE 'Kept' TO MSGO.
           PERFORM 0600-SHOW.
           GO TO 0800-DATA.
       0400-ADD.
           MOVE SPACES TO REC.
           MOVE KEY-6 TO R-NO.
           MOVE 0 TO R-BAL R-LIMIT.
           PERFORM 0500-FIELDS THRU 0500-EXIT.
           IF MSGO NOT = SPACES GO TO 0800-DATA.
           EXEC CICS WRITE DATASET('CUSTFILE') FROM(REC)
               RIDFLD(R-NO) RESP(WS-RESP) END-EXEC.
           IF WS-RESP = DFHRESP(DUPREC)
               MOVE LOW-VALUES TO SHOPMAPO
               MOVE 'This number is taken' TO MSGO
               GO TO 0800-DATA.
           IF WS-RESP NOT = DFHRESP(NORMAL) GO TO 0950-FILE.
           MOVE LOW-VALUES TO SHOPMAPO.
           MOVE 'A new customer' TO MSGO.
           PERFORM 0600-SHOW.
           GO TO 0800-DATA.
      * NAME AND LIMIT AS TYPED; MSGO SAYS WHAT IS WRONG.  THE NEW
      * LIMIT HAS A FIELD OF ITS OWN, EMPTY EACH TIME: 2000 TYPED OVER
      * 1000 IN SEVEN PLACES IS 2000000.  LEFT EMPTY: AS IT WAS.
       0500-FIELDS.
           IF CNAMEL NOT = 0 MOVE CNAMEI TO R-NAME.
           IF NEWLIML = 0 MOVE SPACES TO TYPED
               ELSE MOVE NEWLIMI TO TYPED.
           MOVE LOW-VALUES TO SHOPMAPO.
           IF TYPED = SPACES OR TYPED = LOW-VALUES GO TO 0510-NAME.
           PERFORM 0700-NUMBER.
           IF WORK-NO NOT NUMERIC
               MOVE 'A credit limit is whole pounds' TO MSGO
               GO TO 0500-EXIT.
           MOVE WORK-NUM TO R-LIMIT.
       0510-NAME.
           MOVE SPACES TO MSGO.
           IF R-NAME = SPACES
               MOVE 'A customer has a name' TO MSGO.
       0500-EXIT.
           EXIT.
       0600-SHOW.
           MOVE REC TO KEPT.
           MOVE R-NO TO CUSTNOO.
           MOVE R-NAME TO CNAMEO.
           MOVE R-BAL TO EDIT-BAL.
           MOVE EDIT-BAL TO BALANCEO.
           MOVE R-LIMIT TO EDIT-LIMIT.
           MOVE EDIT-LIMIT TO CLIMITO.
           MOVE SPACES TO NEWLIMO.
      * WHAT IS IN TYPED, TO THE RIGHT, WITH ZEROS BEFORE IT
       0700-NUMBER.
           MOVE '0000000' TO WORK-NO.
           MOVE 7 TO AT-W.
           PERFORM 0710-DIGIT VARYING AT-T FROM 7 BY -1
               UNTIL AT-T = 0.
       0710-DIGIT.
           IF T-CH (AT-T) NOT = SPACE AND T-CH (AT-T) NOT = LOW-VALUE
               MOVE T-CH (AT-T) TO W-CH (AT-W)
               SUBTRACT 1 FROM AT-W.
       0800-DATA.
           IF ERASE-IT = 'Y' GO TO 0810-WHOLE.
           EXEC CICS SEND MAP('SHOPMAP') MAPSET('SHOPSET')
               FROM(SHOPMAPO) DATAONLY FREEKB END-EXEC.
           GO TO 0820-WAIT.
       0810-WHOLE.
           EXEC CICS SEND MAP('SHOPMAP') MAPSET('SHOPSET')
               FROM(SHOPMAPO) ERASE FREEKB END-EXEC.
       0820-WAIT.
           EXEC CICS RETURN TRANSID('SHOP') COMMAREA(KEPT)
               LENGTH(80) END-EXEC.
       0900-LEAVE.
           EXEC CICS SEND TEXT FROM(GOODBYE) LENGTH(18)
               ERASE FREEKB END-EXEC.
           EXEC CICS RETURN END-EXEC.
       0950-FILE.
           MOVE WS-RESP TO SAID-NO.
           MOVE LOW-VALUES TO SHOPMAPO.
           MOVE FILE-SAID TO MSGO.
           GO TO 0800-DATA.
::END
::resource BMS
* THE CUSTOMER SCREEN FOR KICKS: TRANSACTION SHOP, PROGRAM SHOPCUST.
* ARCHITECTURE: TOM DYER.  CODE: CLAUDE (OPUS 5.6)
SHOPSET  DFHMSD TYPE=&SYSPARM,MODE=INOUT,LANG=COBOL,CTRL=FREEKB,       X
               TIOAPFX=YES,STORAGE=AUTO
SHOPMAP  DFHMDI SIZE=(24,80),LINE=1,COLUMN=1
         DFHMDF POS=(1,29),LENGTH=20,ATTRB=(ASKIP,BRT),                X
               INITIAL='Customer Maintenance'
         DFHMDF POS=(4,4),LENGTH=16,ATTRB=(ASKIP),                     X
               INITIAL='Customer number:'
CUSTNO   DFHMDF POS=(4,23),LENGTH=6,ATTRB=(UNPROT,NUM,IC,FSET)
         DFHMDF POS=(4,30),LENGTH=1,ATTRB=(ASKIP)
         DFHMDF POS=(5,4),LENGTH=5,ATTRB=(ASKIP),INITIAL='Name:'
CNAME    DFHMDF POS=(5,23),LENGTH=30,ATTRB=(UNPROT,FSET)
         DFHMDF POS=(5,54),LENGTH=1,ATTRB=(ASKIP)
         DFHMDF POS=(6,4),LENGTH=8,ATTRB=(ASKIP),INITIAL='Balance:'
BALANCE  DFHMDF POS=(6,23),LENGTH=14,ATTRB=(ASKIP)
         DFHMDF POS=(7,4),LENGTH=13,ATTRB=(ASKIP),                     X
               INITIAL='Credit limit:'
CLIMIT   DFHMDF POS=(7,23),LENGTH=7,ATTRB=(ASKIP)
         DFHMDF POS=(7,31),LENGTH=12,ATTRB=(ASKIP),                    X
               INITIAL='whole pounds'
         DFHMDF POS=(8,4),LENGTH=10,ATTRB=(ASKIP),INITIAL='New limit:'
NEWLIM   DFHMDF POS=(8,23),LENGTH=7,ATTRB=(UNPROT,NUM,FSET)
         DFHMDF POS=(8,31),LENGTH=1,ATTRB=(ASKIP)
MSG      DFHMDF POS=(22,4),LENGTH=60,ATTRB=(ASKIP,BRT)
         DFHMDF POS=(24,4),LENGTH=41,ATTRB=(ASKIP),                    X
               INITIAL='Enter=Show or keep  PF6=Add  PF3=Exit    '
         DFHMSD TYPE=FINAL
         END
::END
::resource KICKS
# The customer screen under KICKS: a map, a COBOL program with EXEC CICS, a VSAM file.
# Architecture: Tom Dyer.  Code: Claude (Opus 5.6).
job CUSTFILE.jcl
map SHOPSET.bms
program SHOPCUST.cob
file CUSTFILE HERC01.CUSTOMER
transaction SHOP SHOPCUST
screen SHOPMAP
enter SHOP
shows Type a number and press Enter
send CUSTNO=42
shows There is no customer with this number
send CUSTNO=1042
shows Smith
shows 1,250.50
send CNAME=Jones; NEWLIM=2000
shows Kept
# somebody new, and a number that is taken
send CUSTNO=777; CNAME=Brown; NEWLIM=15; PF6
shows A new customer
send CUSTNO=1050; PF6
shows This number is taken
# from the file again: the change is there, a debt has its minus
send CUSTNO=1050
shows Falcon Hire
shows 99.99-
send CUSTNO=1042
shows Jones
shows 2000 whole pounds
# only the name: the limit stays; and a limit of nothing is a limit
send CNAME=Jones and Son
shows Kept
shows 2000 whole pounds
send NEWLIM=0
shows 0 whole pounds
send NEWLIM=12A
shows A credit limit is whole pounds
send NEWLIM=123456789
refused NEWLIM has 7 places
send PF9
shows That key does nothing here
# and the form is still there: only the message was sent
shows Jones
shows Credit limit:
send PF3
shows SHOP has ended
::END
::resource JCL
//CUSTFILE JOB (1),'CUSTOMERS',CLASS=A,MSGCLASS=A,MSGLEVEL=(1,1)
//* THE CUSTOMERS OF CUSTMNT: A VSAM FILE WITH KEYS, AND FOUR TO BEGIN
//* NUMBER 1-6, NAME 7-36, BALANCE 37-45 (PENCE; R IS 9 AND A MINUS),
//* LIMIT 46-52 (POUNDS), DAY CHANGED 53-58
//* ARCHITECTURE: TOM DYER.  CODE: CLAUDE (OPUS 5.6)
//DEFINE   EXEC PGM=IDCAMS
//SYSPRINT DD SYSOUT=*
//FIRST    DD *
001042Smith                         000125050000100026.361
001043Dyer & Daughter               000000000000500026.361
001050Falcon Hire                   00000999R000075026.350
002001O'Neill Stores                012345678025000026.360
/*
//SYSIN    DD *
  DELETE HERC01.CUSTOMER CLUSTER PURGE
  SET MAXCC = 0
  DEFINE CLUSTER ( NAME(HERC01.CUSTOMER) INDEXED -
         KEYS(6 0) RECORDSIZE(80 80) RECORDS(200 50) -
         FREESPACE(20 10) SHAREOPTIONS(2 3) VOLUMES(TSO001) UNIQUE )
  IF LASTCC = 0 THEN -
    REPRO INFILE(FIRST) OUTDATASET(HERC01.CUSTOMER)
  PRINT INDATASET(HERC01.CUSTOMER) CHARACTER
/*
//
::END
