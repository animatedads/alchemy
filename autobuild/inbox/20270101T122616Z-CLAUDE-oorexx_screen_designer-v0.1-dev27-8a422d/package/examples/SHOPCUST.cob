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
