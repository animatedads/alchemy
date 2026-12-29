      ******************************************************************
      * FLLOAD68 - FlyLo passenger loader, ANS COBOL 1968 style.
      * Architecture: Tom Dyer. For IBM OS ANS COBOL (IKFCBL00)
      * on MVS 3.8 TK5. Written in the 1968 subset only:
      * sentences end with periods, loops are
      * PERFORM paragraph UNTIL, characters are reached by
      * OCCURS tables and subscripts.
      *
      * Input  CSVIN  : 80-char cards, 3 cards per CSV record.
      *          Column 1 is the chunk number 1, 2 or 3,
      *          columns 2-80 carry 79 characters of the CSV
      *          line (passengers-fl404.csv, pound sign
      *          transliterated GBP, n-acute to n, as in the
      *          OS4 PF load). 237 characters assembled.
      * Output PAXOUT : sequential FB 240, 3-digit sequence,
      *          blank, then the CSV text verbatim.
      * Output REPORT : sequential FB 80 report lines.
      * Every data record is counted written or rejected
      * with a reason. Header counted separately. A seat
      * may be held once per flight: a duplicate seat in
      * the input is rejected, never written over.
      ******************************************************************
       IDENTIFICATION DIVISION.
       PROGRAM-ID. FLLOAD68.
       ENVIRONMENT DIVISION.
       CONFIGURATION SECTION.
       SOURCE-COMPUTER. IBM-370.
       OBJECT-COMPUTER. IBM-370.
       INPUT-OUTPUT SECTION.
       FILE-CONTROL.
           SELECT CSV-IN ASSIGN TO UT-S-CSVIN.
           SELECT PAX-OUT ASSIGN TO UT-S-PAXOUT.
           SELECT RPT-OUT ASSIGN TO UT-S-REPORT.
       DATA DIVISION.
       FILE SECTION.
       FD  CSV-IN
           RECORD CONTAINS 80 CHARACTERS
           BLOCK CONTAINS 1 RECORDS
           LABEL RECORDS ARE OMITTED
           DATA RECORD IS CARD-REC.
       01  CARD-REC.
           05  CARD-CHUNK          PIC X.
           05  CARD-TEXT           OCCURS 79 PIC X.
       FD  PAX-OUT
           RECORD CONTAINS 240 CHARACTERS
           BLOCK CONTAINS 10 RECORDS
           LABEL RECORDS ARE OMITTED
           DATA RECORD IS PAX-REC.
       01  PAX-REC.
           05  PAX-SEQ             PIC 999.
           05  PAX-BLANK           PIC X.
           05  PAX-TEXT            OCCURS 236 PIC X.
       FD  RPT-OUT
           RECORD CONTAINS 80 CHARACTERS
           BLOCK CONTAINS 10 RECORDS
           LABEL RECORDS ARE OMITTED
           DATA RECORD IS RPT-REC.
       01  RPT-REC                 PIC X(80).
       WORKING-STORAGE SECTION.
       01  WS-FLAGS.
           05  WS-EOF              PIC X VALUE 'N'.
           05  WS-VALID            PIC X VALUE 'Y'.
           05  WS-WHY              PIC X(30) VALUE SPACES.
           05  WS-EXPECT           PIC X VALUE '1'.
           05  WS-EXPECT-N         PIC 9 VALUE 1.
           05  WS-NAME-FOUND       PIC X VALUE 'N'.
       01  WS-COUNTS.
           05  WS-READ             PIC 9(4) VALUE ZERO.
           05  WS-HEADER           PIC 9(4) VALUE ZERO.
           05  WS-DATA             PIC 9(4) VALUE ZERO.
           05  WS-WRITTEN          PIC 9(4) VALUE ZERO.
           05  WS-REJECTED         PIC 9(4) VALUE ZERO.
           05  WS-CARD-ERR         PIC 9(4) VALUE ZERO.
           05  WS-SEQ              PIC 9(4) VALUE ZERO.
       01  WS-WORK.
           05  WS-I                PIC 9(4) COMP VALUE ZERO.
           05  WS-J                PIC 9(4) COMP VALUE ZERO.
           05  WS-BASE             PIC 9(4) COMP VALUE ZERO.
           05  WS-FROM             PIC 9(4) COMP VALUE ZERO.
           05  WS-TO               PIC 9(4) COMP VALUE ZERO.
           05  WS-COMMAS           PIC 9(4) COMP VALUE ZERO.
           05  WS-CPOS-TBL.
               10  WS-CPOS         OCCURS 10 PIC 9(4) COMP.
           05  WS-AGE              PIC 9(4) VALUE ZERO.
           05  WS-AGE-DIGITS       PIC 9(4) VALUE ZERO.
           05  WS-DIGIT-X          PIC X VALUE '0'.
           05  WS-DIGIT REDEFINES WS-DIGIT-X PIC 9.
           05  WS-SEAT-ROW         PIC 9(4) VALUE ZERO.
           05  WS-SEAT-LET         PIC X VALUE SPACE.
           05  WS-SEEN-COUNT       PIC 9(4) COMP VALUE ZERO.
           05  WS-DUP              PIC X VALUE 'N'.
           05  WS-FLT-LEN          PIC 9(4) VALUE ZERO.
           05  WS-PNR-LEN          PIC 9(4) VALUE ZERO.
           05  WS-SEAT-LEN         PIC 9(4) VALUE ZERO.
           05  WS-SEAT-DIGS        PIC 9(4) VALUE ZERO.
           05  WS-SEAT-LETS        PIC 9(4) VALUE ZERO.
           05  WS-SEAT-BAD         PIC X VALUE 'N'.
       01  WS-BUF.
           05  WS-BUF-CH           OCCURS 237 PIC X.
       01  WS-FLT.
           05  WS-FLT-CH           OCCURS 6 PIC X.
       01  WS-ROUTE.
           05  WS-ROUTE-CH         OCCURS 7 PIC X.
       01  WS-PNR.
           05  WS-PNR-CH           OCCURS 6 PIC X.
       01  WS-SEEN-TBL.
           05  WS-SEEN             OCCURS 200.
               10  WS-SEEN-ROW     PIC 99.
               10  WS-SEEN-LET     PIC X.
       01  WS-EDITED.
           05  WS-E1               PIC ZZ9.
           05  WS-E2               PIC ZZ9.
           05  WS-E3               PIC ZZ9.
           05  WS-E4               PIC ZZ9.
       01  WS-RPT-LINE.
           05  WS-RPT-TEXT         PIC X(32) VALUE SPACES.
           05  WS-RPT-N1           PIC ZZ9.
           05  WS-RPT-MID          PIC X(2) VALUE SPACES.
           05  WS-RPT-TAIL         PIC X(30) VALUE SPACES.
       PROCEDURE DIVISION.
       MAIN-PARA.
           OPEN INPUT CSV-IN OUTPUT PAX-OUT RPT-OUT.
           MOVE 'FLLOAD68 FLYLO PASSENGER LOADER FL-404'
               TO RPT-REC.
           WRITE RPT-REC.
           PERFORM READ-RECORD.
           PERFORM PROCESS-RECORD UNTIL WS-EOF = 'Y'.
           PERFORM WRITE-SUMMARY.
           CLOSE CSV-IN PAX-OUT RPT-OUT.
           MOVE WS-DATA TO WS-E1.
           MOVE WS-WRITTEN TO WS-E2.
           MOVE WS-REJECTED TO WS-E3.
           MOVE WS-HEADER TO WS-E4.
           DISPLAY 'FLLOAD68 DATA' WS-E1 ' WRITTEN' WS-E2
               ' REJECTED' WS-E3 ' HEADER' WS-E4.
           STOP RUN.
       READ-RECORD.
           MOVE SPACES TO WS-BUF.
           MOVE '1' TO WS-EXPECT.
           MOVE 1 TO WS-EXPECT-N.
           PERFORM READ-CARD.
           IF WS-EOF NOT = 'Y'
               MOVE '2' TO WS-EXPECT
               MOVE 2 TO WS-EXPECT-N
               PERFORM READ-CARD.
           IF WS-EOF NOT = 'Y'
               MOVE '3' TO WS-EXPECT
               MOVE 3 TO WS-EXPECT-N
               PERFORM READ-CARD.
       READ-CARD.
           READ CSV-IN AT END MOVE 'Y' TO WS-EOF.
           IF WS-EOF NOT = 'Y' PERFORM COPY-CARD.
       COPY-CARD.
           IF CARD-CHUNK NOT = WS-EXPECT
               ADD 1 TO WS-CARD-ERR.
           COMPUTE WS-BASE = (WS-EXPECT-N - 1) * 79.
           MOVE 1 TO WS-I.
           PERFORM COPY-CARD-ONE UNTIL WS-I > 79.
       COPY-CARD-ONE.
           COMPUTE WS-J = WS-BASE + WS-I.
           MOVE CARD-TEXT (WS-I) TO WS-BUF-CH (WS-J).
           ADD 1 TO WS-I.
       PROCESS-RECORD.
           ADD 1 TO WS-READ.
           PERFORM PARSE-FIELDS.
           IF WS-FLT = 'flight'
               PERFORM HEADER-ROW
           ELSE
               PERFORM DATA-ROW.
           PERFORM READ-RECORD.
       HEADER-ROW.
           ADD 1 TO WS-HEADER.
       DATA-ROW.
           ADD 1 TO WS-DATA.
           MOVE 'Y' TO WS-VALID.
           MOVE SPACES TO WS-WHY.
           PERFORM VALIDATE-ROW.
           IF WS-VALID = 'Y'
               PERFORM WRITE-ROW
           ELSE
               PERFORM REJECT-ROW.
       PARSE-FIELDS.
           MOVE ZERO TO WS-COMMAS.
           MOVE SPACES TO WS-FLT WS-ROUTE WS-PNR.
           MOVE 1 TO WS-I.
           PERFORM INIT-CPOS UNTIL WS-I > 10.
           MOVE 1 TO WS-I.
           PERFORM SCAN-ONE UNTIL WS-I > 237.
           IF WS-COMMAS > 0 PERFORM EXTRACT-FLT.
           IF WS-COMMAS > 1 PERFORM EXTRACT-ROUTE.
           IF WS-COMMAS > 3 PERFORM EXTRACT-PNR.
       INIT-CPOS.
           MOVE ZERO TO WS-CPOS (WS-I).
           ADD 1 TO WS-I.
       SCAN-ONE.
           IF WS-BUF-CH (WS-I) = ','
               ADD 1 TO WS-COMMAS
               IF WS-COMMAS < 11
                   MOVE WS-I TO WS-CPOS (WS-COMMAS).
           ADD 1 TO WS-I.
       EXTRACT-FLT.
           MOVE 1 TO WS-FROM.
           COMPUTE WS-TO = WS-CPOS (1) - 1.
           MOVE 1 TO WS-I.
           MOVE 1 TO WS-J.
           PERFORM COPY-FLT-ONE UNTIL WS-I > WS-TO.
       COPY-FLT-ONE.
           COMPUTE WS-BASE = WS-FROM + WS-I - 1.
           IF WS-J < 7
               MOVE WS-BUF-CH (WS-BASE) TO WS-FLT-CH (WS-J).
           ADD 1 TO WS-I.
           ADD 1 TO WS-J.
       EXTRACT-ROUTE.
           COMPUTE WS-FROM = WS-CPOS (1) + 1.
           COMPUTE WS-TO = WS-CPOS (2) - WS-CPOS (1) - 1.
           MOVE 1 TO WS-I.
           MOVE 1 TO WS-J.
           PERFORM COPY-ROUTE-ONE UNTIL WS-I > WS-TO.
       COPY-ROUTE-ONE.
           COMPUTE WS-BASE = WS-FROM + WS-I - 1.
           IF WS-J < 8
               MOVE WS-BUF-CH (WS-BASE) TO WS-ROUTE-CH (WS-J).
           ADD 1 TO WS-I.
           ADD 1 TO WS-J.
       EXTRACT-PNR.
           COMPUTE WS-FROM = WS-CPOS (3) + 1.
           COMPUTE WS-TO = WS-CPOS (4) - WS-CPOS (3) - 1.
           MOVE 1 TO WS-I.
           MOVE 1 TO WS-J.
           PERFORM COPY-PNR-ONE UNTIL WS-I > WS-TO.
       COPY-PNR-ONE.
           COMPUTE WS-BASE = WS-FROM + WS-I - 1.
           IF WS-J < 7
               MOVE WS-BUF-CH (WS-BASE) TO WS-PNR-CH (WS-J).
           ADD 1 TO WS-I.
           ADD 1 TO WS-J.
       VALIDATE-ROW.
           IF WS-COMMAS NOT = 10
               MOVE 'N' TO WS-VALID
               MOVE 'NOT 11 CSV FIELDS' TO WS-WHY.
           IF WS-COMMAS > 0
               COMPUTE WS-FLT-LEN = WS-CPOS (1) - 1.
           IF WS-COMMAS > 3
               COMPUTE WS-PNR-LEN = WS-CPOS (4)
                   - WS-CPOS (3) - 1.
           IF WS-VALID = 'Y' AND WS-FLT-LEN NOT = 6
               MOVE 'N' TO WS-VALID
               MOVE 'FLIGHT LENGTH NOT 6' TO WS-WHY.
           IF WS-VALID = 'Y' AND WS-PNR-LEN > 6
               MOVE 'N' TO WS-VALID
               MOVE 'PNR TOO LONG MAX 6' TO WS-WHY.
           IF WS-VALID = 'Y' AND WS-PNR-LEN = 0
               MOVE 'N' TO WS-VALID
               MOVE 'PNR BLANK' TO WS-WHY.
           IF WS-VALID = 'Y' AND WS-FLT NOT = 'FL-404'
               MOVE 'N' TO WS-VALID
               MOVE 'FLIGHT NOT FL-404' TO WS-WHY.
           IF WS-VALID = 'Y' AND WS-ROUTE NOT = 'LTN-AGP'
               MOVE 'N' TO WS-VALID
               MOVE 'ROUTE NOT LTN-AGP' TO WS-WHY.
           IF WS-VALID = 'Y' AND WS-PNR = SPACES
               MOVE 'N' TO WS-VALID
               MOVE 'PNR BLANK' TO WS-WHY.
           IF WS-VALID = 'Y' PERFORM CHECK-NAME.
           IF WS-VALID = 'Y' PERFORM CHECK-AGE.
           IF WS-VALID = 'Y' PERFORM CHECK-SEAT.
       CHECK-NAME.
           MOVE 'N' TO WS-NAME-FOUND.
           COMPUTE WS-I = WS-CPOS (6) + 1.
           COMPUTE WS-TO = WS-CPOS (7) - 1.
           PERFORM NAME-ONE UNTIL WS-I > WS-TO.
           IF WS-NAME-FOUND = 'N'
               MOVE 'N' TO WS-VALID
               MOVE 'PASSENGER NAME BLANK' TO WS-WHY.
       NAME-ONE.
           IF WS-BUF-CH (WS-I) NOT = SPACE
               MOVE 'Y' TO WS-NAME-FOUND.
           ADD 1 TO WS-I.
       CHECK-AGE.
           MOVE ZERO TO WS-AGE WS-AGE-DIGITS.
           COMPUTE WS-I = WS-CPOS (7) + 1.
           COMPUTE WS-TO = WS-CPOS (8) - 1.
           PERFORM AGE-ONE UNTIL WS-I > WS-TO.
           IF WS-AGE-DIGITS = 0 OR WS-AGE > 150
               MOVE 'N' TO WS-VALID
               MOVE 'AGE NOT NUMERIC OR RANGE' TO WS-WHY.
       AGE-ONE.
           IF WS-BUF-CH (WS-I) IS NUMERIC
               ADD 1 TO WS-AGE-DIGITS
               MOVE WS-BUF-CH (WS-I) TO WS-DIGIT-X
               COMPUTE WS-AGE = WS-AGE * 10 + WS-DIGIT
           ELSE
               MOVE 'N' TO WS-VALID
               MOVE 'AGE NOT NUMERIC NO SPACES' TO WS-WHY.
           ADD 1 TO WS-I.
       CHECK-SEAT.
           MOVE ZERO TO WS-SEAT-ROW WS-SEAT-DIGS WS-SEAT-LETS.
           MOVE SPACE TO WS-SEAT-LET.
           MOVE 'N' TO WS-SEAT-BAD.
           COMPUTE WS-SEAT-LEN = WS-CPOS (3) - WS-CPOS (2) - 1.
           COMPUTE WS-I = WS-CPOS (2) + 1.
           COMPUTE WS-TO = WS-CPOS (3) - 1.
           PERFORM SEAT-ONE UNTIL WS-I > WS-TO.
           IF WS-SEAT-BAD = 'Y' OR WS-SEAT-LEN < 2
               OR WS-SEAT-LEN > 3 OR WS-SEAT-DIGS = 0
               OR WS-SEAT-LETS NOT = 1
               MOVE 'N' TO WS-VALID
               MOVE 'SEAT FORMAT ROW THEN LETTER' TO WS-WHY.
           IF WS-VALID = 'Y'
               AND (WS-SEAT-ROW < 1 OR WS-SEAT-ROW > 30)
               MOVE 'N' TO WS-VALID
               MOVE 'SEAT ROW NOT 1 TO 30' TO WS-WHY.
           IF WS-VALID = 'Y'
               AND (WS-SEAT-LET < 'A' OR WS-SEAT-LET > 'F')
               MOVE 'N' TO WS-VALID
               MOVE 'SEAT LETTER NOT A TO F' TO WS-WHY.
           IF WS-VALID = 'Y' PERFORM CHECK-DUP.
       SEAT-ONE.
           IF WS-BUF-CH (WS-I) IS NUMERIC
               PERFORM SEAT-DIG
           ELSE
               PERFORM SEAT-LET.
           ADD 1 TO WS-I.
       SEAT-DIG.
           ADD 1 TO WS-SEAT-DIGS.
           IF WS-SEAT-LETS > 0 MOVE 'Y' TO WS-SEAT-BAD.
           MOVE WS-BUF-CH (WS-I) TO WS-DIGIT-X.
           COMPUTE WS-SEAT-ROW = WS-SEAT-ROW * 10 + WS-DIGIT.
       SEAT-LET.
           ADD 1 TO WS-SEAT-LETS.
           MOVE WS-BUF-CH (WS-I) TO WS-SEAT-LET.
       CHECK-DUP.
           MOVE 'N' TO WS-DUP.
           MOVE 1 TO WS-I.
           PERFORM DUP-ONE UNTIL WS-I > WS-SEEN-COUNT.
           IF WS-DUP = 'Y'
               MOVE 'N' TO WS-VALID
               MOVE 'SEAT DUPLICATE ON FLIGHT' TO WS-WHY.
           IF WS-VALID = 'Y' AND WS-SEEN-COUNT < 200
               ADD 1 TO WS-SEEN-COUNT
               MOVE WS-SEAT-ROW TO WS-SEEN-ROW (WS-SEEN-COUNT)
               MOVE WS-SEAT-LET TO WS-SEEN-LET (WS-SEEN-COUNT).
       DUP-ONE.
           IF WS-SEEN-ROW (WS-I) = WS-SEAT-ROW
               AND WS-SEEN-LET (WS-I) = WS-SEAT-LET
               MOVE 'Y' TO WS-DUP.
           ADD 1 TO WS-I.
       WRITE-ROW.
           ADD 1 TO WS-WRITTEN.
           ADD 1 TO WS-SEQ.
           MOVE WS-SEQ TO PAX-SEQ.
           MOVE SPACE TO PAX-BLANK.
           MOVE 1 TO WS-I.
           PERFORM COPY-OUT-ONE UNTIL WS-I > 236.
           WRITE PAX-REC.
       COPY-OUT-ONE.
           MOVE WS-BUF-CH (WS-I) TO PAX-TEXT (WS-I).
           ADD 1 TO WS-I.
       REJECT-ROW.
           ADD 1 TO WS-REJECTED.
           MOVE SPACES TO WS-RPT-LINE.
           MOVE 'FLLOAD68 REJECT DATA ROW' TO WS-RPT-TEXT.
           MOVE WS-DATA TO WS-RPT-N1.
           MOVE WS-WHY TO WS-RPT-TAIL.
           MOVE WS-RPT-LINE TO RPT-REC.
           WRITE RPT-REC.
           DISPLAY 'FLLOAD68 REJECT ' WS-WHY.
       WRITE-SUMMARY.
           MOVE SPACES TO WS-RPT-LINE.
           MOVE 'FLLOAD68 HEADER ROWS' TO WS-RPT-TEXT.
           MOVE WS-HEADER TO WS-RPT-N1.
           MOVE WS-RPT-LINE TO RPT-REC.
           WRITE RPT-REC.
           MOVE SPACES TO WS-RPT-LINE.
           MOVE 'FLLOAD68 DATA ROWS READ' TO WS-RPT-TEXT.
           MOVE WS-DATA TO WS-RPT-N1.
           MOVE WS-RPT-LINE TO RPT-REC.
           WRITE RPT-REC.
           MOVE SPACES TO WS-RPT-LINE.
           MOVE 'FLLOAD68 PASSENGERS WRITTEN' TO WS-RPT-TEXT.
           MOVE WS-WRITTEN TO WS-RPT-N1.
           MOVE WS-RPT-LINE TO RPT-REC.
           WRITE RPT-REC.
           MOVE SPACES TO WS-RPT-LINE.
           MOVE 'FLLOAD68 ROWS REJECTED' TO WS-RPT-TEXT.
           MOVE WS-REJECTED TO WS-RPT-N1.
           MOVE WS-RPT-LINE TO RPT-REC.
           WRITE RPT-REC.
           MOVE SPACES TO WS-RPT-LINE.
           MOVE 'FLLOAD68 CARD CHUNK ERRORS' TO WS-RPT-TEXT.
           MOVE WS-CARD-ERR TO WS-RPT-N1.
           MOVE WS-RPT-LINE TO RPT-REC.
           WRITE RPT-REC.
