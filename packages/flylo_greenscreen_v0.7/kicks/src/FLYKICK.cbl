      ******************************************************************
      * FLYKICK - FlyLo menu and passenger detail in KICKS.
      * Architecture: Tom Dyer. Transaction FLYL, mapset FLYKMAP.
      * ANS COBOL 1968 subset: no EVALUATE, no END-IF, periods
      * end sentences, PERFORM paragraph loops only.
      * Six manifest records are held in the table below, taken
      * verbatim from data/passengers.csv (GBP for pound sign).
      * The full 180 load is FLLOAD68; this screen program is
      * the KICKS front end proof, not a file update program.
      ******************************************************************
       IDENTIFICATION DIVISION.
       PROGRAM-ID. FLYKICK.
       ENVIRONMENT DIVISION.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       01  WS-CA.
           05  CA-SCREEN             PIC X VALUE 'M'.
       01  WS-WORK.
           05  WS-I                  PIC 9(4) VALUE 0.
           05  WS-FOUND              PIC X VALUE 'N'.
           05  WS-SEAT               PIC X(4) VALUE SPACES.
           05  WS-HIT                PIC 9(4) VALUE 0.
       01  PAX-TABLE.
           05  PAX-ROW OCCURS 6.
               10  T-SEAT            PIC X(4).
               10  T-NAME            PIC X(32).
               10  T-PNRGRP          PIC X(40).
               10  T-AGE             PIC X(3).
               10  T-DIET            PIC X(50).
               10  T-MED1            PIC X(25).
               10  T-MED2            PIC X(25).
               10  T-MED3            PIC X(25).
               10  T-MED4            PIC X(25).
               10  T-NOT1            PIC X(25).
               10  T-NOT2            PIC X(25).
               10  T-NOT3            PIC X(25).
               10  T-NOT4            PIC X(25).
       01  PAX-DATA.
           05  FILLER PIC X(4) VALUE '1D'.
           05  FILLER PIC X(32) VALUE 'Alfie Henderson'.
           05  FILLER PIC X(40) VALUE 'FL89X2  The Hendersons'.
           05  FILLER PIC X(3) VALUE '9'.
           05  FILLER PIC X(50) VALUE 'Severe peanut allergy'.
           05  FILLER PIC X(25) VALUE 'Carries EpiPen; requests '.
           05  FILLER PIC X(25) VALUE 'peanut-free cabin announc'.
           05  FILLER PIC X(25) VALUE 'ement'.
           05  FILLER PIC X(25) VALUE ' '.
           05  FILLER PIC X(25) VALUE 'Paid GBP12 each for Prior'.
           05  FILLER PIC X(25) VALUE 'ity Boarding'.
           05  FILLER PIC X(25) VALUE ' '.
           05  FILLER PIC X(25) VALUE ' '.
           05  FILLER PIC X(4) VALUE '1E'.
           05  FILLER PIC X(32) VALUE 'Rajesh Patel'.
           05  FILLER PIC X(40) VALUE 'FL31K9  The Patels'.
           05  FILLER PIC X(3) VALUE '68'.
           05  FILLER PIC X(50) VALUE 'Vegetarian'.
           05  FILLER PIC X(25) VALUE 'Type 2 diabetic (carries '.
           05  FILLER PIC X(25) VALUE 'insulin + sharps box); ne'.
           05  FILLER PIC X(25) VALUE 'eds aisle seat'.
           05  FILLER PIC X(25) VALUE ' '.
           05  FILLER PIC X(25) VALUE 'Children under 12 must be'.
           05  FILLER PIC X(25) VALUE ' seated adjacent to an ad'.
           05  FILLER PIC X(25) VALUE 'ult'.
           05  FILLER PIC X(25) VALUE ' '.
           05  FILLER PIC X(4) VALUE '2D'.
           05  FILLER PIC X(32) VALUE 'Maya Patel'.
           05  FILLER PIC X(40) VALUE 'FL31K9  The Patels'.
           05  FILLER PIC X(3) VALUE '2'.
           05  FILLER PIC X(50) VALUE 'Infant meal'.
           05  FILLER PIC X(25) VALUE 'Lap infant with bassinet '.
           05  FILLER PIC X(25) VALUE 'request'.
           05  FILLER PIC X(25) VALUE ' '.
           05  FILLER PIC X(25) VALUE ' '.
           05  FILLER PIC X(25) VALUE 'Children under 12 must be'.
           05  FILLER PIC X(25) VALUE ' seated adjacent to an ad'.
           05  FILLER PIC X(25) VALUE 'ult'.
           05  FILLER PIC X(25) VALUE ' '.
           05  FILLER PIC X(4) VALUE '4A'.
           05  FILLER PIC X(32) VALUE 'Duncan MacLeod'.
           05  FILLER PIC X(40) VALUE 'FL90Z6  The MacLeods'.
           05  FILLER PIC X(3) VALUE '71'.
           05  FILLER PIC X(50) VALUE 'None'.
           05  FILLER PIC X(25) VALUE 'Mild COPD (approved porta'.
           05  FILLER PIC X(25) VALUE 'ble oxygen concentrator);'.
           05  FILLER PIC X(25) VALUE ' WCHR to gate'.
           05  FILLER PIC X(25) VALUE ' '.
           05  FILLER PIC X(25) VALUE 'None'.
           05  FILLER PIC X(25) VALUE ' '.
           05  FILLER PIC X(25) VALUE ' '.
           05  FILLER PIC X(25) VALUE ' '.
           05  FILLER PIC X(4) VALUE '7A'.
           05  FILLER PIC X(32) VALUE 'Craig McAllister'.
           05  FILLER PIC X(40) VALUE 'FL09W1  The McAllisters'.
           05  FILLER PIC X(3) VALUE '28'.
           05  FILLER PIC X(50) VALUE 'None'.
           05  FILLER PIC X(25) VALUE 'None'.
           05  FILLER PIC X(25) VALUE ' '.
           05  FILLER PIC X(25) VALUE ' '.
           05  FILLER PIC X(25) VALUE ' '.
           05  FILLER PIC X(25) VALUE 'Zero hold bags booked; at'.
           05  FILLER PIC X(25) VALUE 'tempting 5 oversized ruck'.
           05  FILLER PIC X(25) VALUE 'sacks as personal items'.
           05  FILLER PIC X(25) VALUE ' '.
           05  FILLER PIC X(4) VALUE '28B'.
           05  FILLER PIC X(32) VALUE 'Sofia Roberts'.
           05  FILLER PIC X(40) VALUE 'FLFFVN  Roberts Group'.
           05  FILLER PIC X(3) VALUE '25'.
           05  FILLER PIC X(50) VALUE 'Vegan'.
           05  FILLER PIC X(25) VALUE 'None'.
           05  FILLER PIC X(25) VALUE ' '.
           05  FILLER PIC X(25) VALUE ' '.
           05  FILLER PIC X(25) VALUE ' '.
           05  FILLER PIC X(25) VALUE 'Paid GBP15 for window sea'.
           05  FILLER PIC X(25) VALUE 't selection'.
           05  FILLER PIC X(25) VALUE ' '.
           05  FILLER PIC X(25) VALUE ' '.
       01  WS-LINE.
           05  WS-L1                 PIC X(25).
           05  WS-L2                 PIC X(25).
       01  END-MSG                   PIC X(24)
                                     VALUE 'FlyLo session ended'.
           COPY FLYKMAP.
           COPY KIKAID.
       LINKAGE SECTION.
       01  KIKCOMMAREA               PIC X.
       PROCEDURE DIVISION.
       MAIN-PARA.
           MOVE PAX-DATA TO PAX-TABLE.
           IF EIBCALEN = ZERO
               MOVE 'M' TO CA-SCREEN
               PERFORM SEND-MENU.
           IF EIBCALEN NOT = ZERO
               MOVE KIKCOMMAREA TO CA-SCREEN
               PERFORM HANDLE-KEY.
           EXEC KICKS
               RETURN TRANSID('FLYL')
                      COMMAREA(WS-CA)
           END-EXEC.
       HANDLE-KEY.
           IF EIBAID = KIKPF3
               EXEC KICKS
                   SEND TEXT FROM(END-MSG)
                             ERASE
                             FREEKB
               END-EXEC
               EXEC KICKS
                   RETURN
               END-EXEC.
           IF CA-SCREEN = 'D'
               MOVE 'M' TO CA-SCREEN
               PERFORM SEND-MENU.
           IF CA-SCREEN = 'M'
               PERFORM RECEIVE-MENU
               PERFORM PROCESS-MENU.
       RECEIVE-MENU.
           EXEC KICKS
               RECEIVE MAP('MENMAP')
                       MAPSET('FLYKMAP')
                       INTO(MENMAPI)
           END-EXEC.
       PROCESS-MENU.
           MOVE MNSEATI TO WS-SEAT.
           IF MNOPTI NOT = '11'
               MOVE 'Enter 11 for passenger detail' TO MNMSGO
               PERFORM SEND-MENU
               GO TO PROCESS-END.
           MOVE 'N' TO WS-FOUND.
           PERFORM FIND-SEAT VARYING WS-I FROM 1 BY 1
               UNTIL WS-I > 6.
           IF WS-FOUND = 'Y'
               MOVE 'D' TO CA-SCREEN
               PERFORM SEND-DETAIL.
           IF WS-FOUND = 'N'
               MOVE 'Seat not held in this table' TO MNMSGO
               PERFORM SEND-MENU.
       PROCESS-END.
           EXIT.
       FIND-SEAT.
           IF T-SEAT (WS-I) = WS-SEAT
               MOVE 'Y' TO WS-FOUND
               MOVE WS-I TO WS-HIT.
       SEND-MENU.
           EXEC KICKS
               SEND MAP('MENMAP')
                    MAPSET('FLYKMAP')
                    FROM(MENMAPO)
                    ERASE
           END-EXEC.
       SEND-DETAIL.
           MOVE LOW-VALUE TO PAXDTLO.
           MOVE T-SEAT (WS-HIT) TO PDSEATO.
           MOVE T-NAME (WS-HIT) TO PDNAMEO.
           MOVE T-PNRGRP (WS-HIT) TO PDPNRO.
           MOVE T-AGE (WS-HIT) TO PDAGEO.
           MOVE T-DIET (WS-HIT) TO PDDIETO.
           MOVE T-MED1 (WS-HIT) TO WS-L1.
           MOVE T-MED2 (WS-HIT) TO WS-L2.
           MOVE WS-LINE TO PDMED1O.
           MOVE T-MED3 (WS-HIT) TO WS-L1.
           MOVE T-MED4 (WS-HIT) TO WS-L2.
           MOVE WS-LINE TO PDMED2O.
           MOVE T-NOT1 (WS-HIT) TO WS-L1.
           MOVE T-NOT2 (WS-HIT) TO WS-L2.
           MOVE WS-LINE TO PDNOT1O.
           MOVE T-NOT3 (WS-HIT) TO WS-L1.
           MOVE T-NOT4 (WS-HIT) TO WS-L2.
           MOVE WS-LINE TO PDNOT2O.
           MOVE 'Passenger displayed' TO PDMSGO.
           EXEC KICKS
               SEND MAP('PAXDTL')
                    MAPSET('FLYKMAP')
                    FROM(PAXDTLO)
                    ERASE
           END-EXEC.
