      ******************************************************************
      * FLLOAD - FlyLo batch loader, MVS COBOL. Architecture: Tom Dyer.
      *
      * Loads EVERY record of three sequential files into VSAM:
      *   FLTIN  (DD) flights.dat    FB 80  -> FLIGHTS  (KSDS, key 8)
      *   PAXIN  (DD) passengers.dat FB 128 -> BOOKINGS (KSDS, key 8)
      *   CSVIN  (DD) passengers-fl404.csv FB 256, CSV with
      *          header -> PASSENGERS (KSDS, key 11, FLPAX.cpy).
      *          180 FL-404 LTN-AGP rows, seats 1A-30F; all 11
      *          CSV fields stored verbatim (see FLPAX.cpy).
      * Input record image is the VSAM record image (see FLFLT.cpy
      * and FLBKG.cpy for offsets). A record whose key is already
      * present is rewritten (last one wins), so re-running the
      * loader is safe and no input record is silently dropped:
      * each is counted written, updated or rejected, with the
      * reason displayed. Return code 0 clean, 4 rejects, 8 open
      * failure.
      * Seats in flights.dat are sellable seats remaining as
      * loaded; this program does not decrement them for the
      * passenger records it loads. It does validate that
      * sellable seats do not exceed capacity+overlimit,
      * that an active seat is held once per flight in the
      * booking and CSV input (duplicates are rejected),
      * and it flags child<12 adjacency violations in the
      * manifest (adult 18+ same PNR/row beside the child;
      * C|D across the aisle is not adjacent) without
      * rejecting the rows. STANDBY, CARGO and JOURNAL
      * start empty; FLYLO creates their records.
      ******************************************************************
       IDENTIFICATION DIVISION.
       PROGRAM-ID. FLLOAD.
       ENVIRONMENT DIVISION.
       INPUT-OUTPUT SECTION.
       FILE-CONTROL.
           SELECT FLT-IN ASSIGN TO FLTIN
               ORGANIZATION IS SEQUENTIAL
               ACCESS MODE IS SEQUENTIAL
               FILE STATUS IS WS-FLTIN-STATUS.
           SELECT PAX-IN ASSIGN TO PAXIN
               ORGANIZATION IS SEQUENTIAL
               ACCESS MODE IS SEQUENTIAL
               FILE STATUS IS WS-PAXIN-STATUS.
           SELECT FLIGHTS-FILE ASSIGN TO FLIGHTS
               ORGANIZATION IS INDEXED
               ACCESS MODE IS DYNAMIC
               RECORD KEY IS FL-KEY
               FILE STATUS IS WS-FLT-STATUS.
           SELECT BOOKINGS-FILE ASSIGN TO BOOKINGS
               ORGANIZATION IS INDEXED
               ACCESS MODE IS DYNAMIC
               RECORD KEY IS BK-KEY
               FILE STATUS IS WS-BKG-STATUS.
           SELECT CSV-IN ASSIGN TO CSVIN
               ORGANIZATION IS SEQUENTIAL
               ACCESS MODE IS SEQUENTIAL
               FILE STATUS IS WS-CSVIN-STATUS.
           SELECT PASSENGERS-FILE ASSIGN TO PAXVSAM
               ORGANIZATION IS INDEXED
               ACCESS MODE IS DYNAMIC
               RECORD KEY IS PS-KEY
               FILE STATUS IS WS-PS-STATUS.
       DATA DIVISION.
       FILE SECTION.
       FD  FLT-IN
           RECORDING MODE IS F
           BLOCK CONTAINS 0 RECORDS.
       01  FLT-IN-REC              PIC X(80).
       FD  PAX-IN
           RECORDING MODE IS F
           BLOCK CONTAINS 0 RECORDS.
       01  PAX-IN-REC              PIC X(128).
       FD  FLIGHTS-FILE.
       COPY FLFLT.
       FD  BOOKINGS-FILE.
       COPY FLBKG.
       FD  CSV-IN
           RECORDING MODE IS F
           BLOCK CONTAINS 0 RECORDS.
       01  CSV-IN-REC              PIC X(256).
       FD  PASSENGERS-FILE.
       COPY FLPAX.
       WORKING-STORAGE SECTION.
       01  WS-STATUSES.
           05  WS-FLTIN-STATUS     PIC XX VALUE SPACES.
           05  WS-PAXIN-STATUS     PIC XX VALUE SPACES.
           05  WS-FLT-STATUS       PIC XX VALUE SPACES.
           05  WS-BKG-STATUS       PIC XX VALUE SPACES.
           05  WS-CSVIN-STATUS     PIC XX VALUE SPACES.
           05  WS-PS-STATUS        PIC XX VALUE SPACES.
       01  WS-FLAGS.
           05  WS-FLT-EOF          PIC X VALUE 'N'.
           05  WS-PAX-EOF          PIC X VALUE 'N'.
           05  WS-CSV-EOF          PIC X VALUE 'N'.
           05  WS-VALID            PIC X VALUE 'Y'.
           05  WS-WHY              PIC X(40) VALUE SPACES.
       01  WS-BUFFERS.
           05  WS-FLT-BUF          PIC X(80) VALUE SPACES.
           05  WS-PAX-BUF          PIC X(128) VALUE SPACES.
           05  WS-CSV-BUF          PIC X(256) VALUE SPACES.
           05  WS-PS-BUF           PIC X(382) VALUE SPACES.
      *    CSV fields staged wide so overflow is detected,
      *    never truncated into the PASSENGERS record.
           05  WS-F01              PIC X(120) VALUE SPACES.
           05  WS-F02              PIC X(120) VALUE SPACES.
           05  WS-F03              PIC X(120) VALUE SPACES.
           05  WS-F04              PIC X(120) VALUE SPACES.
           05  WS-F05              PIC X(120) VALUE SPACES.
           05  WS-F06              PIC X(120) VALUE SPACES.
           05  WS-F07              PIC X(120) VALUE SPACES.
           05  WS-F08              PIC X(120) VALUE SPACES.
           05  WS-F09              PIC X(120) VALUE SPACES.
           05  WS-F10              PIC X(120) VALUE SPACES.
           05  WS-F11              PIC X(120) VALUE SPACES.
       01  WS-COUNTS.
           05  WS-F-READ           PIC 9(7) VALUE 0.
           05  WS-F-WRITTEN        PIC 9(7) VALUE 0.
           05  WS-F-UPDATED        PIC 9(7) VALUE 0.
           05  WS-F-REJECTED       PIC 9(7) VALUE 0.
           05  WS-P-READ           PIC 9(7) VALUE 0.
           05  WS-P-WRITTEN        PIC 9(7) VALUE 0.
           05  WS-P-UPDATED        PIC 9(7) VALUE 0.
           05  WS-P-REJECTED       PIC 9(7) VALUE 0.
           05  WS-C-HEADER         PIC 9(7) VALUE 0.
           05  WS-C-READ           PIC 9(7) VALUE 0.
           05  WS-C-WRITTEN        PIC 9(7) VALUE 0.
           05  WS-C-UPDATED        PIC 9(7) VALUE 0.
           05  WS-C-REJECTED       PIC 9(7) VALUE 0.
           05  WS-C-SEQ            PIC 9(9) VALUE 0.
       01  WS-EDITED.
           05  WS-N1-ED            PIC ZZ,ZZZ,ZZ9.
           05  WS-N2-ED            PIC ZZ,ZZZ,ZZ9.
           05  WS-N3-ED            PIC ZZ,ZZZ,ZZ9.
           05  WS-N4-ED            PIC ZZ,ZZZ,ZZ9.
       01  WS-WORK.
           05  WS-MINUTES          PIC 9(4) VALUE 0.
           05  WS-I                PIC 9(4) COMP VALUE 0.
           05  WS-COMMAS           PIC 9(4) COMP VALUE 0.
           05  WS-AGE-NUM          PIC 9(4) VALUE 0.
           05  WS-AGE-DIGITS       PIC 9(4) COMP VALUE 0.
           05  WS-DIGIT1           PIC 9 VALUE 0.
           05  WS-SEAT-ROW-N       PIC 9(4) VALUE 0.
           05  WS-SEAT-LETTER      PIC X VALUE SPACE.
           05  WS-SEAT-CANON       PIC X(4) VALUE SPACES.
           05  WS-SEAT-ED          PIC ZZ9.
           05  WS-IDX              PIC 9(4) COMP VALUE 0.
           05  WS-JDX              PIC 9(4) COMP VALUE 0.
           05  WS-ADJ-L1           PIC X VALUE SPACE.
           05  WS-ADJ-L2           PIC X VALUE SPACE.
           05  WS-ADJ-VIOL         PIC 9(7) VALUE 0.
           05  WS-SEEN-BKG-COUNT   PIC 9(4) COMP VALUE 0.
           05  WS-SEEN-BKG-TBL.
               10  WS-SEEN-BKG     OCCURS 200.
                   15  WS-SB-FLT   PIC X(8).
                   15  WS-SB-SEAT  PIC X(4).
                   15  WS-SB-PNR   PIC X(8).
           05  WS-SEEN-CSV-COUNT   PIC 9(4) COMP VALUE 0.
           05  WS-SEEN-CSV-TBL.
               10  WS-SEEN-CSV     OCCURS 200.
                   15  WS-SC-FLT   PIC X(8).
                   15  WS-SC-ROW   PIC 9(4) COMP.
                   15  WS-SC-LET   PIC X.
           05  WS-MEM-COUNT        PIC 9(4) COMP VALUE 0.
           05  WS-MEM-TBL.
               10  WS-MEM          OCCURS 200.
                   15  WS-M-PNR    PIC X(8).
                   15  WS-M-SEAT   PIC X(4).
                   15  WS-M-ROW    PIC 9(4) COMP.
                   15  WS-M-LETTER PIC X.
                   15  WS-M-AGE    PIC 9(4) COMP.
                   15  WS-M-ADJ    PIC X.
       PROCEDURE DIVISION.
       MAIN-PARA.
           OPEN INPUT FLT-IN PAX-IN CSV-IN
           OPEN I-O FLIGHTS-FILE BOOKINGS-FILE
               PASSENGERS-FILE
           IF WS-FLTIN-STATUS NOT = '00'
              OR WS-PAXIN-STATUS NOT = '00'
              OR WS-CSVIN-STATUS NOT = '00'
              OR WS-FLT-STATUS NOT = '00'
              OR WS-BKG-STATUS NOT = '00'
              OR WS-PS-STATUS NOT = '00'
               DISPLAY 'FLLOAD OPEN FAILED FLTIN=' WS-FLTIN-STATUS
                   ' PAXIN=' WS-PAXIN-STATUS
                   ' CSVIN=' WS-CSVIN-STATUS
                   ' FLIGHTS=' WS-FLT-STATUS
                   ' BOOKINGS=' WS-BKG-STATUS
                   ' PASSENGERS=' WS-PS-STATUS
               MOVE 8 TO RETURN-CODE
               STOP RUN
           END-IF
           PERFORM LOAD-FLIGHTS
           PERFORM LOAD-PASSENGERS
           PERFORM LOAD-CSV-PASSENGERS
           PERFORM FLAG-ADJACENCY
           CLOSE FLT-IN PAX-IN CSV-IN FLIGHTS-FILE
               BOOKINGS-FILE PASSENGERS-FILE
           MOVE WS-F-READ TO WS-N1-ED
           MOVE WS-F-WRITTEN TO WS-N2-ED
           MOVE WS-F-UPDATED TO WS-N3-ED
           MOVE WS-F-REJECTED TO WS-N4-ED
           DISPLAY 'FLLOAD FLIGHTS  READ' WS-N1-ED
               ' WRITTEN' WS-N2-ED ' UPDATED' WS-N3-ED
               ' REJECTED' WS-N4-ED
           MOVE WS-P-READ TO WS-N1-ED
           MOVE WS-P-WRITTEN TO WS-N2-ED
           MOVE WS-P-UPDATED TO WS-N3-ED
           MOVE WS-P-REJECTED TO WS-N4-ED
           DISPLAY 'FLLOAD BOOKINGS READ' WS-N1-ED
               ' WRITTEN' WS-N2-ED ' UPDATED' WS-N3-ED
               ' REJECTED' WS-N4-ED
           MOVE WS-C-READ TO WS-N1-ED
           MOVE WS-C-WRITTEN TO WS-N2-ED
           MOVE WS-C-UPDATED TO WS-N3-ED
           MOVE WS-C-REJECTED TO WS-N4-ED
           DISPLAY 'FLLOAD PASSENGERS READ' WS-N1-ED
               ' WRITTEN' WS-N2-ED ' UPDATED' WS-N3-ED
               ' REJECTED' WS-N4-ED
           MOVE WS-C-HEADER TO WS-N1-ED
           DISPLAY 'FLLOAD PASSENGERS HEADER ROWS' WS-N1-ED
           IF WS-F-REJECTED > 0 OR WS-P-REJECTED > 0
              OR WS-C-REJECTED > 0
               MOVE 4 TO RETURN-CODE
           ELSE
               MOVE 0 TO RETURN-CODE
           END-IF
           STOP RUN.
       LOAD-FLIGHTS.
           PERFORM UNTIL WS-FLT-EOF = 'Y'
               READ FLT-IN INTO WS-FLT-BUF
                   AT END MOVE 'Y' TO WS-FLT-EOF
                   NOT AT END
                       ADD 1 TO WS-F-READ
                       PERFORM PROCESS-FLIGHT
               END-READ
           END-PERFORM.
       PROCESS-FLIGHT.
           MOVE 'Y' TO WS-VALID
           MOVE SPACES TO WS-WHY
      *    Offsets per FLFLT.cpy. Validate before trusting numerics.
           IF WS-FLT-BUF = SPACES
               MOVE 'N' TO WS-VALID
               MOVE 'BLANK RECORD' TO WS-WHY
           END-IF
           IF WS-FLT-BUF(1:8) = SPACES
              OR WS-FLT-BUF(9:3) = SPACES
              OR WS-FLT-BUF(12:3) = SPACES
              OR WS-FLT-BUF(55:8) = SPACES
               MOVE 'N' TO WS-VALID
               MOVE 'KEY/ROUTE/OPERATOR BLANK' TO WS-WHY
           END-IF
           IF WS-FLT-BUF(15:4) IS NOT NUMERIC
              OR WS-FLT-BUF(19:4) IS NOT NUMERIC
              OR WS-FLT-BUF(23:9) IS NOT NUMERIC
              OR WS-FLT-BUF(35:3) IS NOT NUMERIC
              OR WS-FLT-BUF(38:3) IS NOT NUMERIC
              OR WS-FLT-BUF(41:2) IS NOT NUMERIC
              OR WS-FLT-BUF(43:2) IS NOT NUMERIC
               MOVE 'N' TO WS-VALID
               MOVE 'NON-NUMERIC NUMERIC FIELD' TO WS-WHY
           END-IF
           IF WS-FLT-BUF(45:10) NOT = 'ON_TIME   '
              AND WS-FLT-BUF(45:10) NOT = 'DELAYED   '
              AND WS-FLT-BUF(45:10) NOT = 'CANCELLED '
              AND WS-FLT-BUF(45:10) NOT = 'DIVERTED  '
              AND WS-FLT-BUF(45:10) NOT = 'DEPARTED  '
              AND WS-FLT-BUF(45:10) NOT = 'ARRIVED   '
               MOVE 'N' TO WS-VALID
               MOVE 'BAD STATUS' TO WS-WHY
           END-IF
           IF WS-VALID = 'Y'
               MOVE WS-FLT-BUF TO FL-REC
               COMPUTE WS-MINUTES = FL-DEP - (FL-DEP / 100 * 100)
               IF FL-CAP = 0 OR FL-DEP > 2359 OR FL-ARR > 2359
                  OR WS-MINUTES > 59
                   MOVE 'N' TO WS-VALID
                   MOVE 'CAPACITY/TIME OUT OF RANGE' TO WS-WHY
               END-IF
               IF FL-SEATS > FL-CAP + FL-OVER
                   MOVE 'N' TO WS-VALID
                   MOVE 'SEATS OVER CAPACITY+OVERLIMIT'
                       TO WS-WHY
               END-IF
               IF FL-FSEATS > FL-CAP
                   MOVE 'N' TO WS-VALID
                   MOVE 'FIRST SEATS OVER CAPACITY' TO WS-WHY
               END-IF
           END-IF
           IF WS-VALID NOT = 'Y'
               ADD 1 TO WS-F-REJECTED
               DISPLAY 'FLLOAD REJECT FLIGHT ' WS-FLT-BUF(1:8)
                   ' ' WS-WHY
           ELSE
               PERFORM UPSERT-FLIGHT
           END-IF.
       UPSERT-FLIGHT.
           MOVE WS-FLT-BUF TO FL-REC
           READ FLIGHTS-FILE KEY IS FL-KEY
               INVALID KEY CONTINUE
               NOT INVALID KEY CONTINUE
           END-READ
           EVALUATE WS-FLT-STATUS
               WHEN '00'
                   MOVE WS-FLT-BUF TO FL-REC
                   REWRITE FL-REC
                       INVALID KEY
                           ADD 1 TO WS-F-REJECTED
                           DISPLAY 'FLLOAD REWRITE FAILED '
                               FL-KEY ' STATUS ' WS-FLT-STATUS
                       NOT INVALID KEY
                           ADD 1 TO WS-F-UPDATED
                   END-REWRITE
               WHEN '23'
                   MOVE WS-FLT-BUF TO FL-REC
                   WRITE FL-REC
                       INVALID KEY
                           ADD 1 TO WS-F-REJECTED
                           DISPLAY 'FLLOAD WRITE FAILED '
                               FL-KEY ' STATUS ' WS-FLT-STATUS
                       NOT INVALID KEY
                           ADD 1 TO WS-F-WRITTEN
                   END-WRITE
               WHEN OTHER
                   ADD 1 TO WS-F-REJECTED
                   DISPLAY 'FLLOAD READ FAILED ' FL-KEY
                       ' STATUS ' WS-FLT-STATUS
           END-EVALUATE.
       LOAD-PASSENGERS.
           PERFORM UNTIL WS-PAX-EOF = 'Y'
               READ PAX-IN INTO WS-PAX-BUF
                   AT END MOVE 'Y' TO WS-PAX-EOF
                   NOT AT END
                       ADD 1 TO WS-P-READ
                       PERFORM PROCESS-PASSENGER
               END-READ
           END-PERFORM.
       PROCESS-PASSENGER.
           MOVE 'Y' TO WS-VALID
           MOVE SPACES TO WS-WHY
      *    Offsets per FLBKG.cpy.
           IF WS-PAX-BUF = SPACES
               MOVE 'N' TO WS-VALID
               MOVE 'BLANK RECORD' TO WS-WHY
           END-IF
           IF WS-PAX-BUF(1:8) = SPACES
              OR WS-PAX-BUF(9:8) = SPACES
              OR WS-PAX-BUF(25:28) = SPACES
              OR WS-PAX-BUF(55:8) = SPACES
              OR WS-PAX-BUF(89:10) = SPACES
               MOVE 'N' TO WS-VALID
               MOVE 'PNR/FLIGHT/NAME/COMPANY/STATUS BLANK'
                   TO WS-WHY
           END-IF
           IF WS-PAX-BUF(53:2) IS NOT NUMERIC
              OR WS-PAX-BUF(77:9) IS NOT NUMERIC
              OR WS-PAX-BUF(99:5) IS NOT NUMERIC
              OR WS-PAX-BUF(111:9) IS NOT NUMERIC
              OR WS-PAX-BUF(120:9) IS NOT NUMERIC
               MOVE 'N' TO WS-VALID
               MOVE 'NON-NUMERIC NUMERIC FIELD' TO WS-WHY
           END-IF
           IF WS-PAX-BUF(104:1) NOT = 'Y'
              AND WS-PAX-BUF(104:1) NOT = 'N'
               MOVE 'N' TO WS-VALID
               MOVE 'CHECKED NOT Y/N' TO WS-WHY
           END-IF
           IF WS-PAX-BUF(105:1) NOT = 'Y'
              AND WS-PAX-BUF(105:1) NOT = 'N'
               MOVE 'N' TO WS-VALID
               MOVE 'BOARDED NOT Y/N' TO WS-WHY
           END-IF
           IF WS-PAX-BUF(106:1) NOT = 'F'
              AND WS-PAX-BUF(106:1) NOT = 'Y'
              AND WS-PAX-BUF(106:1) NOT = ' '
               MOVE 'N' TO WS-VALID
               MOVE 'CABIN NOT F/Y' TO WS-WHY
           END-IF
           IF WS-VALID = 'Y'
               PERFORM CHECK-BKG-SEAT-UNIQUE
           END-IF
           IF WS-VALID NOT = 'Y'
               ADD 1 TO WS-P-REJECTED
               DISPLAY 'FLLOAD REJECT BOOKING ' WS-PAX-BUF(1:8)
                   ' ' WS-WHY
           ELSE
               PERFORM UPSERT-PASSENGER
           END-IF.
       UPSERT-PASSENGER.
           MOVE WS-PAX-BUF TO BK-REC
           READ BOOKINGS-FILE KEY IS BK-KEY
               INVALID KEY CONTINUE
               NOT INVALID KEY CONTINUE
           END-READ
           EVALUATE WS-BKG-STATUS
               WHEN '00'
                   MOVE WS-PAX-BUF TO BK-REC
                   REWRITE BK-REC
                       INVALID KEY
                           ADD 1 TO WS-P-REJECTED
                           DISPLAY 'FLLOAD REWRITE FAILED '
                               BK-KEY ' STATUS ' WS-BKG-STATUS
                       NOT INVALID KEY
                           ADD 1 TO WS-P-UPDATED
                   END-REWRITE
               WHEN '23'
                   MOVE WS-PAX-BUF TO BK-REC
                   WRITE BK-REC
                       INVALID KEY
                           ADD 1 TO WS-P-REJECTED
                           DISPLAY 'FLLOAD WRITE FAILED '
                               BK-KEY ' STATUS ' WS-BKG-STATUS
                       NOT INVALID KEY
                           ADD 1 TO WS-P-WRITTEN
                   END-WRITE
               WHEN OTHER
                   ADD 1 TO WS-P-REJECTED
                   DISPLAY 'FLLOAD READ FAILED ' BK-KEY
                       ' STATUS ' WS-BKG-STATUS
           END-EVALUATE.
       LOAD-CSV-PASSENGERS.
      *    CSV sequential manifest (passengers-fl404.csv:
      *    header + 180 FL-404 rows) into PASSENGERS.
      *    Every data record is counted written, updated
      *    or rejected with a reason; the header is counted
      *    separately and is not a reject.
           PERFORM UNTIL WS-CSV-EOF = 'Y'
               READ CSV-IN INTO WS-CSV-BUF
                   AT END MOVE 'Y' TO WS-CSV-EOF
                   NOT AT END
                       IF WS-CSV-BUF(1:13) = 'flight,route,'
                           ADD 1 TO WS-C-HEADER
                       ELSE
                           ADD 1 TO WS-C-READ
                           ADD 1 TO WS-C-SEQ
                           PERFORM PROCESS-CSV-ROW
                       END-IF
               END-READ
           END-PERFORM.
       PROCESS-CSV-ROW.
           MOVE 'Y' TO WS-VALID
           MOVE SPACES TO WS-WHY
           MOVE SPACES TO WS-F01 WS-F02 WS-F03 WS-F04 WS-F05
               WS-F06 WS-F07 WS-F08 WS-F09 WS-F10 WS-F11
           MOVE 0 TO WS-COMMAS
           INSPECT WS-CSV-BUF TALLYING WS-COMMAS
               FOR ALL ','
           IF WS-COMMAS NOT = 10
               MOVE 'N' TO WS-VALID
               MOVE 'NOT 11 CSV FIELDS' TO WS-WHY
           ELSE
               UNSTRING WS-CSV-BUF DELIMITED BY ','
                   INTO WS-F01 WS-F02 WS-F03 WS-F04 WS-F05
                       WS-F06 WS-F07 WS-F08 WS-F09 WS-F10
                       WS-F11
               END-UNSTRING
           END-IF
      *    Reject rather than truncate: a field longer than
      *    its PASSENGERS field is never silently shortened.
           IF WS-F01(9:) NOT = SPACES
              OR WS-F02(9:) NOT = SPACES
              OR WS-F03(5:) NOT = SPACES
              OR WS-F04(9:) NOT = SPACES
              OR WS-F05(33:) NOT = SPACES
              OR WS-F06(33:) NOT = SPACES
              OR WS-F07(33:) NOT = SPACES
              OR WS-F08(4:) NOT = SPACES
              OR WS-F09(49:) NOT = SPACES
              OR WS-F10(81:) NOT = SPACES
              OR WS-F11(97:) NOT = SPACES
               MOVE 'N' TO WS-VALID
               MOVE 'FIELD TOO LONG FOR PASSENGERS' TO WS-WHY
           END-IF
           IF WS-F01 = SPACES OR WS-F02 = SPACES
              OR WS-F03 = SPACES OR WS-F04 = SPACES
              OR WS-F07 = SPACES
               MOVE 'N' TO WS-VALID
               MOVE 'FLIGHT/ROUTE/SEAT/PNR/NAME BLANK'
                   TO WS-WHY
           END-IF
      *    Age stays text in the record; validate digits here.
           MOVE 0 TO WS-AGE-NUM WS-AGE-DIGITS
           PERFORM VARYING WS-I FROM 1 BY 1 UNTIL WS-I > 3
               IF WS-F08(WS-I:1) IS NUMERIC
                   ADD 1 TO WS-AGE-DIGITS
                   MOVE WS-F08(WS-I:1) TO WS-DIGIT1
                   COMPUTE WS-AGE-NUM =
                       WS-AGE-NUM * 10 + WS-DIGIT1
               ELSE
                   IF WS-F08(WS-I:1) NOT = SPACE
                       MOVE 'N' TO WS-VALID
                       MOVE 'AGE NOT NUMERIC' TO WS-WHY
                   END-IF
               END-IF
           END-PERFORM
           IF WS-AGE-DIGITS = 0 OR WS-AGE-NUM > 150
               MOVE 'N' TO WS-VALID
               MOVE 'AGE OUT OF RANGE' TO WS-WHY
           END-IF
      *    Seat 1A..30F: derive key row + letter, keep the
      *    seat text itself verbatim in PS-SEAT.
           MOVE 0 TO WS-SEAT-ROW-N
           MOVE SPACE TO WS-SEAT-LETTER
           PERFORM VARYING WS-I FROM 1 BY 1 UNTIL WS-I > 4
               IF WS-F03(WS-I:1) IS NUMERIC
                   MOVE WS-F03(WS-I:1) TO WS-DIGIT1
                   COMPUTE WS-SEAT-ROW-N =
                       WS-SEAT-ROW-N * 10 + WS-DIGIT1
               ELSE
                   IF WS-F03(WS-I:1) NOT = SPACE
                       MOVE WS-F03(WS-I:1)
                           TO WS-SEAT-LETTER
                   END-IF
               END-IF
           END-PERFORM
           IF WS-SEAT-ROW-N < 1 OR WS-SEAT-ROW-N > 99
              OR WS-SEAT-LETTER < 'A'
              OR WS-SEAT-LETTER > 'Z'
               MOVE 'N' TO WS-VALID
               MOVE 'SEAT NOT ROW+LETTER' TO WS-WHY
           END-IF
           IF WS-VALID = 'Y'
               PERFORM CHECK-CSV-SEAT-UNIQUE
           END-IF
           IF WS-VALID NOT = 'Y'
               ADD 1 TO WS-C-REJECTED
               DISPLAY 'FLLOAD REJECT CSV ROW ' WS-C-SEQ
                   ' SEAT ' WS-F03 ' ' WS-WHY
           ELSE
               PERFORM MEM-ADD-CSV
               PERFORM UPSERT-CSV-PASSENGER
           END-IF.
       UPSERT-CSV-PASSENGER.
      *    Fields move verbatim (blank padded only). A rerun
      *    rewrites the seat record ACTIVE with comp zero:
      *    reloading the manifest resets bump state.
           MOVE SPACES TO PS-REC
           MOVE WS-F01 TO PS-FLIGHT
           MOVE WS-SEAT-ROW-N TO PS-SEAT-ROW
           MOVE WS-SEAT-LETTER TO PS-SEAT-LETTER
           MOVE WS-F02 TO PS-ROUTE
           MOVE WS-F03 TO PS-SEAT
           MOVE WS-F04 TO PS-PNR
           MOVE WS-F05 TO PS-GROUP-NAME
           MOVE WS-F06 TO PS-GROUP-TYPE
           MOVE WS-F07 TO PS-NAME
           MOVE WS-F08 TO PS-AGE
           MOVE WS-F09 TO PS-DIETARY
           MOVE WS-F10 TO PS-MEDICAL
           MOVE WS-F11 TO PS-NOTES
           MOVE 'ACTIVE' TO PS-STATUS
           MOVE 0 TO PS-COMP
           MOVE WS-C-SEQ TO PS-SEQ
           MOVE PS-REC TO WS-PS-BUF
           READ PASSENGERS-FILE KEY IS PS-KEY
               INVALID KEY CONTINUE
               NOT INVALID KEY CONTINUE
           END-READ
           EVALUATE WS-PS-STATUS
               WHEN '00'
                   MOVE WS-PS-BUF TO PS-REC
                   REWRITE PS-REC
                       INVALID KEY
                           ADD 1 TO WS-C-REJECTED
                           DISPLAY 'FLLOAD REWRITE FAILED '
                               PS-FLIGHT ' ' PS-SEAT
                               ' STATUS ' WS-PS-STATUS
                       NOT INVALID KEY
                           ADD 1 TO WS-C-UPDATED
                   END-REWRITE
               WHEN '23'
                   MOVE WS-PS-BUF TO PS-REC
                   WRITE PS-REC
                       INVALID KEY
                           ADD 1 TO WS-C-REJECTED
                           DISPLAY 'FLLOAD WRITE FAILED '
                               PS-FLIGHT ' ' PS-SEAT
                               ' STATUS ' WS-PS-STATUS
                       NOT INVALID KEY
                           ADD 1 TO WS-C-WRITTEN
                   END-WRITE
               WHEN OTHER
                   ADD 1 TO WS-C-REJECTED
                   DISPLAY 'FLLOAD READ FAILED ' PS-FLIGHT
                       ' ' PS-SEAT ' STATUS ' WS-PS-STATUS
           END-EVALUATE.
       CHECK-BKG-SEAT-UNIQUE.
      *    An active seat is held once per flight in the
      *    booking input: same flight and canonical seat
      *    under a different PNR is rejected. Cancelled
      *    and bumped bookings hold no seat.
           IF WS-PAX-BUF(107:4) NOT = SPACES
              AND WS-PAX-BUF(89:10) NOT = 'CANCELLED '
              AND WS-PAX-BUF(89:10) NOT = 'BUMPED    '
               MOVE 0 TO WS-SEAT-ROW-N
               MOVE SPACE TO WS-SEAT-LETTER
               PERFORM VARYING WS-I FROM 107 BY 1
                   UNTIL WS-I > 110
                   IF WS-PAX-BUF(WS-I:1) IS NUMERIC
                       MOVE WS-PAX-BUF(WS-I:1)
                           TO WS-DIGIT1
                       COMPUTE WS-SEAT-ROW-N =
                           WS-SEAT-ROW-N * 10 + WS-DIGIT1
                   ELSE
                       IF WS-PAX-BUF(WS-I:1) NOT = SPACE
                           MOVE WS-PAX-BUF(WS-I:1)
                               TO WS-SEAT-LETTER
                       END-IF
                   END-IF
               END-PERFORM
               MOVE WS-SEAT-ROW-N TO WS-SEAT-ED
               MOVE SPACES TO WS-SEAT-CANON
               IF WS-SEAT-ROW-N < 10
                   STRING WS-SEAT-ED(3:1) WS-SEAT-LETTER
                       DELIMITED BY SIZE
                       INTO WS-SEAT-CANON
                   END-STRING
               ELSE
                   STRING WS-SEAT-ED(2:2) WS-SEAT-LETTER
                       DELIMITED BY SIZE
                       INTO WS-SEAT-CANON
                   END-STRING
               END-IF
               PERFORM VARYING WS-IDX FROM 1 BY 1
                   UNTIL WS-IDX > WS-SEEN-BKG-COUNT
                   IF WS-SB-FLT(WS-IDX)
                          = WS-PAX-BUF(9:8)
                      AND WS-SB-SEAT(WS-IDX)
                          = WS-SEAT-CANON
                      AND WS-SB-PNR(WS-IDX)
                          NOT = WS-PAX-BUF(1:8)
                       MOVE 'N' TO WS-VALID
                       MOVE 'SEAT DUPLICATE ON FLIGHT'
                           TO WS-WHY
                   END-IF
               END-PERFORM
               IF WS-VALID = 'Y'
                  AND WS-SEEN-BKG-COUNT < 200
                   ADD 1 TO WS-SEEN-BKG-COUNT
                   MOVE WS-PAX-BUF(9:8)
                       TO WS-SB-FLT(WS-SEEN-BKG-COUNT)
                   MOVE WS-SEAT-CANON
                       TO WS-SB-SEAT(WS-SEEN-BKG-COUNT)
                   MOVE WS-PAX-BUF(1:8)
                       TO WS-SB-PNR(WS-SEEN-BKG-COUNT)
               END-IF
           END-IF.
       CHECK-CSV-SEAT-UNIQUE.
      *    Same seat twice on one flight in the CSV input
      *    is rejected, not silently rewritten over the
      *    first passenger. (Re-running the loader still
      *    updates the VSAM record: the seen table is
      *    per run.)
           PERFORM VARYING WS-IDX FROM 1 BY 1
               UNTIL WS-IDX > WS-SEEN-CSV-COUNT
               IF WS-SC-FLT(WS-IDX) = WS-F01
                  AND WS-SC-ROW(WS-IDX) = WS-SEAT-ROW-N
                  AND WS-SC-LET(WS-IDX) = WS-SEAT-LETTER
                   MOVE 'N' TO WS-VALID
                   MOVE 'SEAT DUPLICATE ON FLIGHT'
                       TO WS-WHY
               END-IF
           END-PERFORM
           IF WS-VALID = 'Y' AND WS-SEEN-CSV-COUNT < 200
               ADD 1 TO WS-SEEN-CSV-COUNT
               MOVE WS-F01
                   TO WS-SC-FLT(WS-SEEN-CSV-COUNT)
               MOVE WS-SEAT-ROW-N
                   TO WS-SC-ROW(WS-SEEN-CSV-COUNT)
               MOVE WS-SEAT-LETTER
                   TO WS-SC-LET(WS-SEEN-CSV-COUNT)
           END-IF.
       MEM-ADD-CSV.
           IF WS-MEM-COUNT < 200
               ADD 1 TO WS-MEM-COUNT
               MOVE WS-F04 TO WS-M-PNR(WS-MEM-COUNT)
               MOVE WS-F03 TO WS-M-SEAT(WS-MEM-COUNT)
               MOVE WS-SEAT-ROW-N
                   TO WS-M-ROW(WS-MEM-COUNT)
               MOVE WS-SEAT-LETTER
                   TO WS-M-LETTER(WS-MEM-COUNT)
               MOVE WS-AGE-NUM TO WS-M-AGE(WS-MEM-COUNT)
               MOVE '-' TO WS-M-ADJ(WS-MEM-COUNT)
           END-IF.
       FLAG-ADJACENCY.
      *    Flag, do not reject: child<12 with no adult
      *    18+ of the same PNR beside them in the same
      *    row. C|D across the aisle is not beside.
           MOVE 0 TO WS-ADJ-VIOL
           PERFORM VARYING WS-IDX FROM 1 BY 1
               UNTIL WS-IDX > WS-MEM-COUNT
               MOVE '-' TO WS-M-ADJ(WS-IDX)
               IF WS-M-AGE(WS-IDX) < 12
                   MOVE 'N' TO WS-M-ADJ(WS-IDX)
                   PERFORM ADJ-NEIGHBOURS
                   PERFORM VARYING WS-JDX FROM 1 BY 1
                       UNTIL WS-JDX > WS-MEM-COUNT
                       IF WS-JDX NOT = WS-IDX
                          AND WS-M-PNR(WS-JDX)
                              = WS-M-PNR(WS-IDX)
                          AND WS-M-ROW(WS-JDX)
                              = WS-M-ROW(WS-IDX)
                          AND (WS-M-LETTER(WS-JDX)
                                   = WS-ADJ-L1
                               OR WS-M-LETTER(WS-JDX)
                                   = WS-ADJ-L2)
                          AND WS-M-AGE(WS-JDX) >= 18
                           MOVE 'Y' TO WS-M-ADJ(WS-IDX)
                       END-IF
                   END-PERFORM
                   IF WS-M-ADJ(WS-IDX) = 'N'
                       ADD 1 TO WS-ADJ-VIOL
                       DISPLAY 'FLLOAD ADJ-VIOLATION SEAT '
                           WS-M-SEAT(WS-IDX) ' PNR '
                           WS-M-PNR(WS-IDX) ' AGE '
                           WS-M-AGE(WS-IDX)
                   END-IF
               END-IF
           END-PERFORM
           DISPLAY 'FLLOAD ADJ-VIOLATION COUNT '
               WS-ADJ-VIOL.
       ADJ-NEIGHBOURS.
           MOVE SPACES TO WS-ADJ-L1 WS-ADJ-L2
           EVALUATE WS-M-LETTER(WS-IDX)
               WHEN 'A'
                   MOVE 'B' TO WS-ADJ-L1
               WHEN 'B'
                   MOVE 'A' TO WS-ADJ-L1
                   MOVE 'C' TO WS-ADJ-L2
               WHEN 'C'
                   MOVE 'B' TO WS-ADJ-L1
               WHEN 'D'
                   MOVE 'E' TO WS-ADJ-L1
               WHEN 'E'
                   MOVE 'D' TO WS-ADJ-L1
                   MOVE 'F' TO WS-ADJ-L2
               WHEN 'F'
                   MOVE 'E' TO WS-ADJ-L1
           END-EVALUATE.
