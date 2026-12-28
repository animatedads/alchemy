//FLLOAD68 JOB (ACCT),'FLYLO68',CLASS=A,MSGCLASS=A,USER=HERC01,
// PASSWORD=********,MSGLEVEL=(1,1)
//DELSTEP EXEC PGM=IDCAMS
//SYSPRINT DD SYSOUT=*
//SYSIN DD *
  DELETE HERC01.FLYLO.PAXOUT PURGE
/*
//COB EXEC PGM=IKFCBL00,
// PARM='LOAD,NODECK,SUPMAP,SIZE=2048K,BUF=1024K,XREF'
//SYSPRINT DD SYSOUT=*
//SYSPUNCH DD DUMMY
//SYSLIB DD DSN=SYS1.COBLIB,DISP=SHR
//SYSUT1 DD UNIT=SYSDA,SPACE=(460,(700,100))
//SYSUT2 DD UNIT=SYSDA,SPACE=(460,(700,100))
//SYSUT3 DD UNIT=SYSDA,SPACE=(460,(700,100))
//SYSUT4 DD UNIT=SYSDA,SPACE=(460,(700,100))
//SYSLIN DD DSN=&&LOADSET,DISP=(NEW,PASS),UNIT=SYSDA,
// SPACE=(80,(500,100))
//SYSIN DD *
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
               IF WS-BUF-CH (WS-I) NOT = SPACE
                   MOVE 'N' TO WS-VALID
                   MOVE 'AGE NOT NUMERIC' TO WS-WHY.
           ADD 1 TO WS-I.
       CHECK-SEAT.
           MOVE ZERO TO WS-SEAT-ROW.
           MOVE SPACE TO WS-SEAT-LET.
           COMPUTE WS-I = WS-CPOS (2) + 1.
           COMPUTE WS-TO = WS-CPOS (3) - 1.
           PERFORM SEAT-ONE UNTIL WS-I > WS-TO.
           IF WS-SEAT-ROW < 1 OR WS-SEAT-ROW > 30
               MOVE 'N' TO WS-VALID
               MOVE 'SEAT ROW NOT 1 TO 30' TO WS-WHY.
           IF WS-SEAT-LET < 'A' OR WS-SEAT-LET > 'F'
               MOVE 'N' TO WS-VALID
               MOVE 'SEAT LETTER NOT A TO F' TO WS-WHY.
           IF WS-VALID = 'Y' PERFORM CHECK-DUP.
       SEAT-ONE.
           IF WS-BUF-CH (WS-I) IS NUMERIC
               MOVE WS-BUF-CH (WS-I) TO WS-DIGIT-X
               COMPUTE WS-SEAT-ROW = WS-SEAT-ROW * 10
                   + WS-DIGIT
           ELSE
               IF WS-BUF-CH (WS-I) NOT = SPACE
                   MOVE WS-BUF-CH (WS-I) TO WS-SEAT-LET.
           ADD 1 TO WS-I.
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
/*
//LKED EXEC PGM=IEWL,PARM='LIST,XREF,LET',COND=(5,LT,COB)
//SYSLIN DD DSN=&&LOADSET,DISP=(OLD,DELETE)
// DD DDNAME=SYSIN
//SYSLMOD DD DSN=&&GODATA(FLLOAD68),DISP=(NEW,PASS),UNIT=SYSDA,
// SPACE=(1024,(50,20,1))
//SYSLIB DD DSN=SYS1.COBLIB,DISP=SHR
//SYSUT1 DD UNIT=SYSDA,SPACE=(1024,(50,20))
//SYSPRINT DD SYSOUT=*
//SYSIN DD *
 ENTRY FLLOAD68
 NAME FLLOAD68(R)
/*
//GO EXEC PGM=FLLOAD68,COND=((5,LT,COB),(5,LT,LKED))
//STEPLIB DD DSN=&&GODATA,DISP=SHR
//CSVIN DD *
1flight,route,seat,pnr,group_name,group_type,passenger_name,age,dietary_restrict
2ion,medical_assistance,booking_notes                                           
3                                                                               
1FL-404,LTN-AGP,1A,FL89X2,The Hendersons,Family of 4,Gary Henderson,42,None,None
2,Paid GBP12 each for Priority Boarding                                         
3                                                                               
1FL-404,LTN-AGP,1B,FL89X2,The Hendersons,Family of 4,Sharon Henderson,39,Coeliac
2 (strict gluten-free),None,Paid GBP12 each for Priority Boarding               
3                                                                               
1FL-404,LTN-AGP,1C,FL89X2,The Hendersons,Family of 4,Chloe Henderson,14,None,Non
2e,Paid GBP12 each for Priority Boarding                                        
3                                                                               
1FL-404,LTN-AGP,1D,FL89X2,The Hendersons,Family of 4,Alfie Henderson,9,Severe pe
2anut allergy,Carries EpiPen; requests peanut-free cabin announcement,Paid GBP12
3 each for Priority Boarding                                                    
1FL-404,LTN-AGP,1E,FL31K9,The Patels,Multi-gen family of 6,Rajesh Patel,68,Veget
2arian,Type 2 diabetic (carries insulin + sharps box); needs aisle seat,Children
3 under 12 must be seated adjacent to an adult                                  
1FL-404,LTN-AGP,1F,FL31K9,The Patels,Multi-gen family of 6,Meera Patel,65,Vegeta
2rian (no onion/garlic),None,Children under 12 must be seated adjacent to an adu
3lt                                                                             
1FL-404,LTN-AGP,2A,FL31K9,The Patels,Multi-gen family of 6,Vikram Patel,38,Veget
2arian,None,Children under 12 must be seated adjacent to an adult               
3                                                                               
1FL-404,LTN-AGP,2B,FL31K9,The Patels,Multi-gen family of 6,Priya Patel,35,Vegeta
2rian,None,Children under 12 must be seated adjacent to an adult                
3                                                                               
1FL-404,LTN-AGP,2C,FL31K9,The Patels,Multi-gen family of 6,Aarav Patel,6,Vegetar
2ian,None,Children under 12 must be seated adjacent to an adult                 
3                                                                               
1FL-404,LTN-AGP,2D,FL31K9,The Patels,Multi-gen family of 6,Maya Patel,2,Infant m
2eal,Lap infant with bassinet request,Children under 12 must be seated adjacent 
3to an adult                                                                    
1FL-404,LTN-AGP,2E,FL77M4,The O'Connors,Family of 3,Brendan O'Connor,46,None,Sev
2ere sleep apnoea (travel CPAP machine in carry-on),None                        
3                                                                               
1FL-404,LTN-AGP,2F,FL77M4,The O'Connors,Family of 3,Sinead O'Connor,44,Lactose i
2ntolerant,None,None                                                            
3                                                                               
1FL-404,LTN-AGP,3A,FL77M4,The O'Connors,Family of 3,Liam O'Connor,17,None,None,N
2one                                                                            
3                                                                               
1FL-404,LTN-AGP,3B,FL52P1,The Kowalskis,Family of 5,Marek Kowalski,37,None,None,
2Children under 12 must be seated adjacent to an adult                          
3                                                                               
1FL-404,LTN-AGP,3C,FL52P1,The Kowalskis,Family of 5,Aneta Kowalski,35,None,26 we
2eks pregnant (fit-to-fly letter carried),Children under 12 must be seated adjac
3ent to an adult                                                                
1FL-404,LTN-AGP,3D,FL52P1,The Kowalskis,Family of 5,Zuzanna Kowalski,11,None,Non
2e,Children under 12 must be seated adjacent to an adult                        
3                                                                               
1FL-404,LTN-AGP,3E,FL52P1,The Kowalskis,Family of 5,Kacper Kowalski,8,Shellfish 
2allergy,None,Children under 12 must be seated adjacent to an adult             
3                                                                               
1FL-404,LTN-AGP,3F,FL52P1,The Kowalskis,Family of 5,Filip Kowalski,4,None,Histor
2y of febrile seizures (emergency meds in hand luggage),Children under 12 must b
3e seated adjacent to an adult                                                  
1FL-404,LTN-AGP,4A,FL90Z6,The MacLeods,Extended family of 4,Duncan MacLeod,71,No
2ne,Mild COPD (approved portable oxygen concentrator); WCHR to gate,None        
3                                                                               
1FL-404,LTN-AGP,4B,FL90Z6,The MacLeods,Extended family of 4,Morag MacLeod,69,Low
2-sodium / cardiac diet,None,None                                               
3                                                                               
1FL-404,LTN-AGP,4C,FL90Z6,The MacLeods,Extended family of 4,Ewan MacLeod,45,None
2,None,None                                                                     
3                                                                               
1FL-404,LTN-AGP,4D,FL90Z6,The MacLeods,Extended family of 4,Kirsty MacLeod,41,No
2ne,None,None                                                                   
3                                                                               
1FL-404,LTN-AGP,4E,FL14V8,The Briggs-Turners,Blended family of 5,Dave Briggs-Tur
2ner,50,None,None,None                                                          
3                                                                               
1FL-404,LTN-AGP,4F,FL14V8,The Briggs-Turners,Blended family of 5,Carla Briggs-Tu
2rner,43,Vegan,None,None                                                        
3                                                                               
1FL-404,LTN-AGP,5A,FL14V8,The Briggs-Turners,Blended family of 5,Tyler Briggs-Tu
2rner,19,Halal only,None,None                                                   
3                                                                               
1FL-404,LTN-AGP,5B,FL14V8,The Briggs-Turners,Blended family of 5,Jade Briggs-Tur
2ner,16,None,None,None                                                          
3                                                                               
1FL-404,LTN-AGP,5C,FL14V8,The Briggs-Turners,Blended family of 5,Leo Briggs-Turn
2er,7,None,Moderate asthma (blue inhaler + spacer),None                         
3                                                                               
1FL-404,LTN-AGP,5D,FL66Q3,The Chen-Wilsons,Couple + Toddler,Mei Chen-Wilson,33,P
2escatarian,None,None                                                           
3                                                                               
1FL-404,LTN-AGP,5E,FL66Q3,The Chen-Wilsons,Couple + Toddler,Gareth Chen-Wilson,3
24,None,None,None                                                               
3                                                                               
1FL-404,LTN-AGP,5F,FL66Q3,The Chen-Wilsons,Couple + Toddler,Toby Chen-Wilson,3,D
2airy-free & egg-free,Non-verbal autistic (pre-boarding & sunflower lanyard),Non
3e                                                                              
1FL-404,LTN-AGP,6A,FL28R5,The Al-Mansoors,Family of 4,Tariq Al-Mansoor,40,Strict
2 Halal (no gelatine/alcohol),None,None                                         
3                                                                               
1FL-404,LTN-AGP,6B,FL28R5,The Al-Mansoors,Family of 4,Nadia Al-Mansoor,38,Strict
2 Halal (no gelatine/alcohol),Severe migraine history (window seat away from gal
3ley),None                                                                      
1FL-404,LTN-AGP,6C,FL28R5,The Al-Mansoors,Family of 4,Layla Al-Mansoor,13,Strict
2 Halal (no gelatine/alcohol),None,None                                         
3                                                                               
1FL-404,LTN-AGP,6D,FL28R5,The Al-Mansoors,Family of 4,Omar Al-Mansoor,10,Strict 
2Halal (no gelatine/alcohol),None,None                                          
3                                                                               
1FL-404,LTN-AGP,6E,FL45B7,The Jenkins,Retired Couple,Arthur Jenkins,76,Pureed/so
2ft foods (dysphagia),Pacemaker (hand-wand security screening only),Opted out of
3 GBP60 life-jacket rental                                                      
1FL-404,LTN-AGP,6F,FL45B7,The Jenkins,Retired Couple,Brenda Jenkins,74,None,Hard
2 of hearing (visual safety briefing requested),Opted out of GBP60 life-jacket r
3ental                                                                          
1FL-404,LTN-AGP,7A,FL09W1,The McAllisters,Stag / Lads Group,Craig McAllister,28,
2None,None,Zero hold bags booked; attempting 5 oversized rucksacks as personal i
3tems                                                                           
1FL-404,LTN-AGP,7B,FL09W1,The McAllisters,Stag / Lads Group,Callum McAllister,27
2,None,Severe aerophobia (prescribed diazepam),Zero hold bags booked; attempting
3 5 oversized rucksacks as personal items                                       
1FL-404,LTN-AGP,7C,FL09W1,The McAllisters,Stag / Lads Group,Dean McAllister,29,T
2ree nut allergy,None,Zero hold bags booked; attempting 5 oversized rucksacks as
3 personal items                                                                
1FL-404,LTN-AGP,7D,FL09W1,The McAllisters,Stag / Lads Group,Jamie McAllister,26,
2None,Recent ACL surgery (extra legroom for leg brace),Zero hold bags booked; at
3tempting 5 oversized rucksacks as personal items                               
1FL-404,LTN-AGP,7E,FL09W1,The McAllisters,Stag / Lads Group,Ross McAllister,30,G
2luten-intolerant,None,Zero hold bags booked; attempting 5 oversized rucksacks a
3s personal items                                                               
1FL-404,LTN-AGP,7F,FLA3YL,The Nguyens,Family of 4,Andrew Nguyen,35,None,None,Non
2e                                                                              
3                                                                               
1FL-404,LTN-AGP,8A,FLA3YL,The Nguyens,Family of 4,Bethany Nguyen,41,None,None,No
2ne                                                                             
3                                                                               
1FL-404,LTN-AGP,8B,FLA3YL,The Nguyens,Family of 4,Lily Nguyen,1,Infant meal,None
2,None                                                                          
3                                                                               
1FL-404,LTN-AGP,8C,FLA3YL,The Nguyens,Family of 4,Paul Nguyen,15,None,Wheelchair
2 assistance (WCHR) to gate,None                                                
3                                                                               
1FL-404,LTN-AGP,8D,FLMGJ7,Johnson Group,Hen / Stag Group (6),Katarzyna Johnson,2
23,None,None,None                                                               
3                                                                               
1FL-404,LTN-AGP,8E,FLMGJ7,Johnson Group,Hen / Stag Group (6),Jack Johnson,33,Non
2e,None,None                                                                    
3                                                                               
1FL-404,LTN-AGP,8F,FLMGJ7,Johnson Group,Hen / Stag Group (6),Thomas Johnson,30,N
2one,None,None                                                                  
3                                                                               
1FL-404,LTN-AGP,9A,FLMGJ7,Johnson Group,Hen / Stag Group (6),Owen Johnson,25,Veg
2etarian,None,None                                                              
3                                                                               
1FL-404,LTN-AGP,9B,FLMGJ7,Johnson Group,Hen / Stag Group (6),Louise Johnson,23,L
2actose intolerant,Type 1 diabetic (insulin pump),None                          
3                                                                               
1FL-404,LTN-AGP,9C,FLMGJ7,Johnson Group,Hen / Stag Group (6),Kevin Johnson,29,No
2ne,None,None                                                                   
3                                                                               
1FL-404,LTN-AGP,9D,FLQJHT,The Reids,Family of 4,Charlotte Reid,42,None,Hypertens
2ion (carries meds in hand luggage),None                                        
3                                                                               
1FL-404,LTN-AGP,9E,FLQJHT,The Reids,Family of 4,Aisha Reid,52,Halal,None,None   
2                                                                               
3                                                                               
1FL-404,LTN-AGP,9F,FLQJHT,The Reids,Family of 4,Zainab Reid,13,None,None,None   
2                                                                               
3                                                                               
1FL-404,LTN-AGP,10A,FLQJHT,The Reids,Family of 4,Mark Reid,16,None,Flight anxiet
2y (requests reassurance),None                                                  
3                                                                               
1FL-404,LTN-AGP,10B,FLJT8X,Begum Group,Friends (3),Poppy Begum,51,None,Mild asth
2ma (carries inhaler),None                                                      
3                                                                               
1FL-404,LTN-AGP,10C,FLJT8X,Begum Group,Friends (3),Charlotte Begum,59,None,None,
2None                                                                           
3                                                                               
1FL-404,LTN-AGP,10D,FLJT8X,Begum Group,Friends (3),Magdalena Begum,43,None,None,
2None                                                                           
3                                                                               
1FL-404,LTN-AGP,10E,FL4KB6,The Papadopouloss,Family of 5,Ali Papadopoulos,31,Non
2e,None,No hold bag; oversized cabin bag flagged                                
3                                                                               
1FL-404,LTN-AGP,10F,FL4KB6,The Papadopouloss,Family of 5,Rebecca Papadopoulos,44
2,Vegan,None,No hold bag; oversized cabin bag flagged                           
3                                                                               
1FL-404,LTN-AGP,11A,FL4KB6,The Papadopouloss,Family of 5,Fatima Papadopoulos,17,
2None,None,No hold bag; oversized cabin bag flagged                             
3                                                                               
1FL-404,LTN-AGP,11B,FL4KB6,The Papadopouloss,Family of 5,Katie Papadopoulos,17,P
2eanut allergy,None,No hold bag; oversized cabin bag flagged                    
3                                                                               
1FL-404,LTN-AGP,11C,FL4KB6,The Papadopouloss,Family of 5,Oliver Papadopoulos,4,P
2eanut allergy,Type 1 diabetic (insulin pump),No hold bag; oversized cabin bag f
3lagged                                                                         
1FL-404,LTN-AGP,11D,FL8FSV,Lucy Stewart,Solo Traveller,Lucy Stewart,68,None,None
2,No hold bag; oversized cabin bag flagged                                      
3                                                                               
1FL-404,LTN-AGP,11E,FLPDXM,The Tans,Extended Family of 6,Yusuf Tan,49,None,None,
2None                                                                           
3                                                                               
1FL-404,LTN-AGP,11F,FLPDXM,The Tans,Extended Family of 6,Daniel Tan,35,None,None
2,None                                                                          
3                                                                               
1FL-404,LTN-AGP,12A,FLPDXM,The Tans,Extended Family of 6,Bethany Tan,8,None,None
2,None                                                                          
3                                                                               
1FL-404,LTN-AGP,12B,FLPDXM,The Tans,Extended Family of 6,Laura Tan,3,Nut allergy
2 (tree nuts),Hard of hearing,None                                              
3                                                                               
1FL-404,LTN-AGP,12C,FLPDXM,The Tans,Extended Family of 6,Jessica Tan,8,None,None
2,None                                                                          
3                                                                               
1FL-404,LTN-AGP,12D,FLPDXM,The Tans,Extended Family of 6,Helen Tan,16,None,None,
2None                                                                           
3                                                                               
1FL-404,LTN-AGP,12E,FLGNBN,The Browns,Family of 5,Ava Brown,40,Vegetarian,Wheelc
2hair assistance (WCHR) to gate,Requested extra legroom at check-in             
3                                                                               
1FL-404,LTN-AGP,12F,FLGNBN,The Browns,Family of 5,Rebecca Brown,34,None,None,Req
2uested extra legroom at check-in                                               
3                                                                               
1FL-404,LTN-AGP,13A,FLGNBN,The Browns,Family of 5,David Brown,9,None,Type 1 diab
2etic (insulin pump),Requested extra legroom at check-in                        
3                                                                               
1FL-404,LTN-AGP,13B,FLGNBN,The Browns,Family of 5,Evie Brown,4,None,Hypertension
2 (carries meds in hand luggage),Requested extra legroom at check-in            
3                                                                               
1FL-404,LTN-AGP,13C,FLGNBN,The Browns,Family of 5,Grace Brown,8,None,None,Reques
2ted extra legroom at check-in                                                  
3                                                                               
1FL-404,LTN-AGP,13D,FLUS5F,The Jacksons,Parent & Child,Mason Jackson,43,None,Non
2e,No hold bag; oversized cabin bag flagged                                     
3                                                                               
1FL-404,LTN-AGP,13E,FLUS5F,The Jacksons,Parent & Child,Bethany Jackson,2,Infant 
2meal,None,No hold bag; oversized cabin bag flagged                             
3                                                                               
1FL-404,LTN-AGP,13F,FLD6HV,Natalie Evans,Solo Traveller,Natalie Evans,23,Vegetar
2ian,None,None                                                                  
3                                                                               
1FL-404,LTN-AGP,14A,FLAVUD,Hall Group,Friends (2),Fatima Hall,34,None,None,None 
2                                                                               
3                                                                               
1FL-404,LTN-AGP,14B,FLAVUD,Hall Group,Friends (2),Lucas Hall,39,Peanut allergy,S
2unflower lanyard (hidden disability),None                                      
3                                                                               
1FL-404,LTN-AGP,14C,FLZEKG,The Khans,Family of 3,Hannah Khan,39,None,None,None  
2                                                                               
3                                                                               
1FL-404,LTN-AGP,14D,FLZEKG,The Khans,Family of 3,Dylan Khan,48,None,None,None   
2                                                                               
3                                                                               
1FL-404,LTN-AGP,14E,FLZEKG,The Khans,Family of 3,Thomas Khan,5,None,Type 2 diabe
2tic (oral meds),None                                                           
3                                                                               
1FL-404,LTN-AGP,14F,FLEBMT,Anderson Group,Golf / Holiday Group (4),Simon Anderso
2n,22,None,None,None                                                            
3                                                                               
1FL-404,LTN-AGP,15A,FLEBMT,Anderson Group,Golf / Holiday Group (4),Jack Anderson
2,19,None,None,None                                                             
3                                                                               
1FL-404,LTN-AGP,15B,FLEBMT,Anderson Group,Golf / Holiday Group (4),David Anderso
2n,66,None,None,None                                                            
3                                                                               
1FL-404,LTN-AGP,15C,FLEBMT,Anderson Group,Golf / Holiday Group (4),Mia Anderson,
223,Pescatarian,None,None                                                       
3                                                                               
1FL-404,LTN-AGP,15D,FLMT59,Zainab Begum,Solo Traveller,Zainab Begum,32,Vegetaria
2n,None,Refused GBP40 carry-on bag fee at gate                                  
3                                                                               
1FL-404,LTN-AGP,15E,FL9T8D,The Thompsons,Extended Family of 6,Magdalena Thompson
2,28,None,Flight anxiety (requests reassurance),No hold bag; oversized cabin bag
3 flagged                                                                       
1FL-404,LTN-AGP,15F,FL9T8D,The Thompsons,Extended Family of 6,Andrew Thompson,36
2,None,None,No hold bag; oversized cabin bag flagged                            
3                                                                               
1FL-404,LTN-AGP,16A,FL9T8D,The Thompsons,Extended Family of 6,Jack Thompson,16,N
2one,Motion sickness (takes dimenhydrinate),No hold bag; oversized cabin bag fla
3gged                                                                           
1FL-404,LTN-AGP,16B,FL9T8D,The Thompsons,Extended Family of 6,Ibrahim Thompson,1
20,Gluten-free,Type 1 diabetic (insulin pump),No hold bag; oversized cabin bag f
3lagged                                                                         
1FL-404,LTN-AGP,16C,FL9T8D,The Thompsons,Extended Family of 6,Amelia Thompson,7,
2None,None,No hold bag; oversized cabin bag flagged                             
3                                                                               
1FL-404,LTN-AGP,16D,FL9T8D,The Thompsons,Extended Family of 6,Louise Thompson,12
2,None,None,No hold bag; oversized cabin bag flagged                            
3                                                                               
1FL-404,LTN-AGP,16E,FLGBPS,Taylor Group,Friends (2),Natalie Taylor,46,None,Wheel
2chair assistance (WCHR) to gate,Booked Priority Boarding (GBP12)               
3                                                                               
1FL-404,LTN-AGP,16F,FLGBPS,Taylor Group,Friends (2),Owen Taylor,51,None,Type 2 d
2iabetic (oral meds),Booked Priority Boarding (GBP12)                           
3                                                                               
1FL-404,LTN-AGP,17A,FLKG3V,The Begums,Family of 4,George Begum,49,Peanut allergy
2,None,None                                                                     
3                                                                               
1FL-404,LTN-AGP,17B,FLKG3V,The Begums,Family of 4,Karen Begum,44,None,None,None 
2                                                                               
3                                                                               
1FL-404,LTN-AGP,17C,FLKG3V,The Begums,Family of 4,Kevin Begum,5,None,None,None  
2                                                                               
3                                                                               
1FL-404,LTN-AGP,17D,FLKG3V,The Begums,Family of 4,Richard Begum,10,None,Motion s
2ickness (takes dimenhydrinate),None                                            
3                                                                               
1FL-404,LTN-AGP,17E,FLGAHR,The Andersons,Retired Couple,Samuel Anderson,67,None,
2None,Booked Priority Boarding (GBP12)                                          
3                                                                               
1FL-404,LTN-AGP,17F,FLGAHR,The Andersons,Retired Couple,Charlie Anderson,72,Vege
2tarian,None,Booked Priority Boarding (GBP12)                                   
3                                                                               
1FL-404,LTN-AGP,18A,FLY656,Katarzyna Kaminski,Solo Traveller,Katarzyna Kaminski,
250,None,None,Refused GBP40 carry-on bag fee at gate                            
3                                                                               
1FL-404,LTN-AGP,18B,FLQF5Q,The Browns,Parent & Child,Mia Brown,42,None,None,Refu
2sed GBP40 carry-on bag fee at gate                                             
3                                                                               
1FL-404,LTN-AGP,18C,FLQF5Q,The Browns,Parent & Child,Mateusz Brown,17,None,Fligh
2t anxiety (requests reassurance),Refused GBP40 carry-on bag fee at gate        
3                                                                               
1FL-404,LTN-AGP,18D,FL28A6,The Woods,Family of 5,Andrew Wood,36,None,None,None  
2                                                                               
3                                                                               
1FL-404,LTN-AGP,18E,FL28A6,The Woods,Family of 5,Rachel Wood,38,None,None,None  
2                                                                               
3                                                                               
1FL-404,LTN-AGP,18F,FL28A6,The Woods,Family of 5,Ella Wood,8,None,None,None     
2                                                                               
3                                                                               
1FL-404,LTN-AGP,19A,FL28A6,The Woods,Family of 5,Emily Wood,14,None,None,None   
2                                                                               
3                                                                               
1FL-404,LTN-AGP,19B,FL28A6,The Woods,Family of 5,Harry Wood,7,Gluten-free,None,N
2one                                                                            
3                                                                               
1FL-404,LTN-AGP,19C,FLFQEV,Clarke Group,Friends (3),Piotr Clarke,53,Vegan,None,N
2one                                                                            
3                                                                               
1FL-404,LTN-AGP,19D,FLFQEV,Clarke Group,Friends (3),Ruby Clarke,33,None,None,Non
2e                                                                              
3                                                                               
1FL-404,LTN-AGP,19E,FLFQEV,Clarke Group,Friends (3),Ali Clarke,61,Vegetarian,Non
2e,None                                                                         
3                                                                               
1FL-404,LTN-AGP,19F,FLN24J,The Wilsons,Couple,Matthew Wilson,48,None,None,None  
2                                                                               
3                                                                               
1FL-404,LTN-AGP,20A,FLN24J,The Wilsons,Couple,Paul Wilson,48,None,Severe peanut 
2allergy (carries EpiPen),None                                                  
3                                                                               
1FL-404,LTN-AGP,20B,FLW28G,Zainab Reid,Solo Traveller,Zainab Reid,33,Vegetarian,
2Wheelchair assistance (WCHR) to gate,None                                      
3                                                                               
1FL-404,LTN-AGP,20C,FLKU7U,The Campbells,Retired Couple,Katie Campbell,71,None,N
2one,Checked 1x 20kg hold bag                                                   
3                                                                               
1FL-404,LTN-AGP,20D,FLKU7U,The Campbells,Retired Couple,Samuel Campbell,68,Halal
2,None,Checked 1x 20kg hold bag                                                 
3                                                                               
1FL-404,LTN-AGP,20E,FLMSL5,The Williamss,Retired Couple,Grace Williams,74,Lactos
2e intolerant,None,Booked Priority Boarding (GBP12)                             
3                                                                               
1FL-404,LTN-AGP,20F,FLMSL5,The Williamss,Retired Couple,Bethany Williams,66,None
2,None,Booked Priority Boarding (GBP12)                                         
3                                                                               
1FL-404,LTN-AGP,21A,FLWV72,Joseph Begum,Solo Traveller,Joseph Begum,46,None,None
2,None                                                                          
3                                                                               
1FL-404,LTN-AGP,21B,FLHPTH,The Kellys,Family of 5,Mohammed Kelly,35,Gluten-free,
2None,None                                                                      
3                                                                               
1FL-404,LTN-AGP,21C,FLHPTH,The Kellys,Family of 5,Andrew Kelly,52,None,None,None
2                                                                               
3                                                                               
1FL-404,LTN-AGP,21D,FLHPTH,The Kellys,Family of 5,Hassan Kelly,1,Infant meal,Non
2e,None                                                                         
3                                                                               
1FL-404,LTN-AGP,21E,FLHPTH,The Kellys,Family of 5,Mark Kelly,12,Halal,None,None 
2                                                                               
3                                                                               
1FL-404,LTN-AGP,21F,FLHPTH,The Kellys,Family of 5,Dylan Kelly,1,Infant meal,None
2,None                                                                          
3                                                                               
1FL-404,LTN-AGP,22A,FLT2FG,Jones Group,Golf / Holiday Group (4),Louise Jones,33,
2None,None,None                                                                 
3                                                                               
1FL-404,LTN-AGP,22B,FLT2FG,Jones Group,Golf / Holiday Group (4),Noah Jones,54,No
2ne,None,None                                                                   
3                                                                               
1FL-404,LTN-AGP,22C,FLT2FG,Jones Group,Golf / Holiday Group (4),Omar Jones,63,No
2ne,None,None                                                                   
3                                                                               
1FL-404,LTN-AGP,22D,FLT2FG,Jones Group,Golf / Holiday Group (4),Mia Jones,65,Non
2e,None,None                                                                    
3                                                                               
1FL-404,LTN-AGP,22E,FLJ5DC,Johnson Group,Golf / Holiday Group (4),Louise Johnson
2,33,None,None,None                                                             
3                                                                               
1FL-404,LTN-AGP,22F,FLJ5DC,Johnson Group,Golf / Holiday Group (4),Rachel Johnson
2,21,Dairy-free,None,None                                                       
3                                                                               
1FL-404,LTN-AGP,23A,FLJ5DC,Johnson Group,Golf / Holiday Group (4),Jessica Johnso
2n,25,Lactose intolerant,None,None                                              
3                                                                               
1FL-404,LTN-AGP,23B,FLJ5DC,Johnson Group,Golf / Holiday Group (4),Noah Johnson,4
27,None,Recent knee injury (needs aisle seat),None                              
3                                                                               
1FL-404,LTN-AGP,23C,FLPUB8,The Wrights,Family of 3,Katie Wright,37,None,None,Non
2e                                                                              
3                                                                               
1FL-404,LTN-AGP,23D,FLPUB8,The Wrights,Family of 3,Owen Wright,47,Halal,None,Non
2e                                                                              
3                                                                               
1FL-404,LTN-AGP,23E,FLPUB8,The Wrights,Family of 3,Mateusz Wright,15,None,None,N
2one                                                                            
3                                                                               
1FL-404,LTN-AGP,23F,FLWX7P,The Halls,Family of 4,Charlotte Hall,35,None,None,Non
2e                                                                              
3                                                                               
1FL-404,LTN-AGP,24A,FLWX7P,The Halls,Family of 4,Sofia Hall,42,Vegetarian,None,N
2one                                                                            
3                                                                               
1FL-404,LTN-AGP,24B,FLWX7P,The Halls,Family of 4,Hannah Hall,10,Vegetarian,None,
2None                                                                           
3                                                                               
1FL-404,LTN-AGP,24C,FLWX7P,The Halls,Family of 4,George Hall,8,Peanut allergy,Wh
2eelchair assistance (WCHR) to gate,None                                        
3                                                                               
1FL-404,LTN-AGP,24D,FLC84U,Wright Group,Golf / Holiday Group (4),Ava Wright,29,H
2alal,None,No hold bag; oversized cabin bag flagged                             
3                                                                               
1FL-404,LTN-AGP,24E,FLC84U,Wright Group,Golf / Holiday Group (4),Mateusz Wright,
226,None,None,No hold bag; oversized cabin bag flagged                          
3                                                                               
1FL-404,LTN-AGP,24F,FLC84U,Wright Group,Golf / Holiday Group (4),Peter Wright,51
2,None,None,No hold bag; oversized cabin bag flagged                            
3                                                                               
1FL-404,LTN-AGP,25A,FLC84U,Wright Group,Golf / Holiday Group (4),Chloe Wright,66
2,None,None,No hold bag; oversized cabin bag flagged                            
3                                                                               
1FL-404,LTN-AGP,25B,FL9XTP,Murphy Group,Hen / Stag Group (6),Sarah Murphy,29,Non
2e,None,None                                                                    
3                                                                               
1FL-404,LTN-AGP,25C,FL9XTP,Murphy Group,Hen / Stag Group (6),David Murphy,31,Non
2e,Motion sickness (takes dimenhydrinate),None                                  
3                                                                               
1FL-404,LTN-AGP,25D,FL9XTP,Murphy Group,Hen / Stag Group (6),Ruby Murphy,27,None
2,None,None                                                                     
3                                                                               
1FL-404,LTN-AGP,25E,FL9XTP,Murphy Group,Hen / Stag Group (6),Charlotte Murphy,27
2,None,None,None                                                                
3                                                                               
1FL-404,LTN-AGP,25F,FL9XTP,Murphy Group,Hen / Stag Group (6),Logan Murphy,22,Non
2e,None,None                                                                    
3                                                                               
1FL-404,LTN-AGP,26A,FL9XTP,Murphy Group,Hen / Stag Group (6),Daniel Murphy,34,No
2ne,None,None                                                                   
3                                                                               
1FL-404,LTN-AGP,26B,FLVHFT,The Bhatts,Parent & Child,Harry Bhatt,34,None,None,No
2ne                                                                             
3                                                                               
1FL-404,LTN-AGP,26C,FLVHFT,The Bhatts,Parent & Child,Lucas Bhatt,16,None,Severe 
2migraine history,None                                                          
3                                                                               
1FL-404,LTN-AGP,26D,FLYSJ4,Daniel Davies,Solo Traveller,Daniel Davies,60,Gluten-
2free,None,Requested extra legroom at check-in                                  
3                                                                               
1FL-404,LTN-AGP,26E,FLJAZ4,The Nowaks,Retired Couple,Natalie Nowak,81,Vegan,None
2,None                                                                          
3                                                                               
1FL-404,LTN-AGP,26F,FLJAZ4,The Nowaks,Retired Couple,Rachel Nowak,78,None,Wheelc
2hair assistance (WCHR) to gate,None                                            
3                                                                               
1FL-404,LTN-AGP,27A,FLSU55,The Silvas,Family of 4,Omar Silva,38,None,None,None  
2                                                                               
3                                                                               
1FL-404,LTN-AGP,27B,FLSU55,The Silvas,Family of 4,Mohammed Silva,34,Diabetic mea
2l (low sugar),None,None                                                        
3                                                                               
1FL-404,LTN-AGP,27C,FLSU55,The Silvas,Family of 4,Paul Silva,14,None,Mild asthma
2 (carries inhaler),None                                                        
3                                                                               
1FL-404,LTN-AGP,27D,FLSU55,The Silvas,Family of 4,Tomasz Silva,5,None,None,None 
2                                                                               
3                                                                               
1FL-404,LTN-AGP,27E,FL6RTV,Smith Group,Friends (3),Magdalena Smith,60,Dairy-free
2,None,None                                                                     
3                                                                               
1FL-404,LTN-AGP,27F,FL6RTV,Smith Group,Friends (3),Ali Smith,58,Vegetarian,None,
2None                                                                           
3                                                                               
1FL-404,LTN-AGP,28A,FL6RTV,Smith Group,Friends (3),Mason Smith,43,Pescatarian,No
2ne,None                                                                        
3                                                                               
1FL-404,LTN-AGP,28B,FLFFVN,Roberts Group,Golf / Holiday Group (4),Sofia Roberts,
225,Vegan,None,Paid GBP15 for window seat selection                             
3                                                                               
1FL-404,LTN-AGP,28C,FLFFVN,Roberts Group,Golf / Holiday Group (4),Freya Roberts,
229,Vegetarian,Flight anxiety (requests reassurance),Paid GBP15 for window seat 
3selection                                                                      
1FL-404,LTN-AGP,28D,FLFFVN,Roberts Group,Golf / Holiday Group (4),Fatima Roberts
2,22,None,None,Paid GBP15 for window seat selection                             
3                                                                               
1FL-404,LTN-AGP,28E,FLFFVN,Roberts Group,Golf / Holiday Group (4),Hannah Roberts
2,52,None,None,Paid GBP15 for window seat selection                             
3                                                                               
1FL-404,LTN-AGP,28F,FLJ5GN,The Robertss,Family of 3,Simon Roberts,42,None,None,N
2one                                                                            
3                                                                               
1FL-404,LTN-AGP,29A,FLJ5GN,The Robertss,Family of 3,Kevin Roberts,49,None,None,N
2one                                                                            
3                                                                               
1FL-404,LTN-AGP,29B,FLJ5GN,The Robertss,Family of 3,Dylan Roberts,10,None,None,N
2one                                                                            
3                                                                               
1FL-404,LTN-AGP,29C,FL97Z4,Murphy Group,Friends (2),Stephen Murphy,20,Dairy-free
2,None,Checked 1x 20kg hold bag                                                 
3                                                                               
1FL-404,LTN-AGP,29D,FL97Z4,Murphy Group,Friends (2),James Murphy,55,Lactose into
2lerant,Severe peanut allergy (carries EpiPen),Checked 1x 20kg hold bag         
3                                                                               
1FL-404,LTN-AGP,29E,FLT9S7,The Sullivans,Family of 4,Paul Sullivan,48,None,None,
2Booked Priority Boarding (GBP12)                                               
3                                                                               
1FL-404,LTN-AGP,29F,FLT9S7,The Sullivans,Family of 4,Grace Sullivan,48,None,None
2,Booked Priority Boarding (GBP12)                                              
3                                                                               
1FL-404,LTN-AGP,30A,FLT9S7,The Sullivans,Family of 4,Jack Sullivan,12,Vegan,None
2,Booked Priority Boarding (GBP12)                                              
3                                                                               
1FL-404,LTN-AGP,30B,FLT9S7,The Sullivans,Family of 4,Omar Sullivan,14,None,None,
2Booked Priority Boarding (GBP12)                                               
3                                                                               
1FL-404,LTN-AGP,30C,FLJDMZ,The Jacksons,Parent & Child,Daniel Jackson,42,Dairy-f
2ree,None,None                                                                  
3                                                                               
1FL-404,LTN-AGP,30D,FLJDMZ,The Jacksons,Parent & Child,Agnieszka Jackson,12,None
2,None,None                                                                     
3                                                                               
1FL-404,LTN-AGP,30E,FL7KPE,Bhatt Group,Friends (2),Thomas Bhatt,62,None,None,No 
2hold bag; oversized cabin bag flagged                                          
3                                                                               
1FL-404,LTN-AGP,30F,FL7KPE,Bhatt Group,Friends (2),Andrew Bhatt,60,None,Motion s
2ickness (takes dimenhydrinate),No hold bag; oversized cabin bag flagged        
3                                                                               
/*
//PAXOUT DD DSN=HERC01.FLYLO.PAXOUT,DISP=(NEW,CATLG,DELETE),
// UNIT=SYSDA,SPACE=(TRK,(5,1)),
// DCB=(RECFM=FB,LRECL=240,BLKSIZE=2400)
//REPORT DD SYSOUT=*
//SYSOUT DD SYSOUT=*
//SYSUDUMP DD SYSOUT=*
//VERIFY EXEC PGM=IDCAMS,COND=((5,LT,COB),(5,LT,LKED))
//SYSPRINT DD SYSOUT=*
//SYSIN DD *
  LISTCAT ENTRIES(HERC01.FLYLO.PAXOUT) ALL
  PRINT IDS(HERC01.FLYLO.PAXOUT) CHARACTER COUNT(5)
/*
//
