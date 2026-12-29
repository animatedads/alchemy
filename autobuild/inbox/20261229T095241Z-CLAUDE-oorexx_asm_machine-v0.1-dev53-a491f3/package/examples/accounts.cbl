/* CRTPF: ACCT */
     A                                      UNIQUE
     A          R ACCTR
     A            ID             5A
     A            NAME          10A
     A            BAL            7P 2
     A          K ID
/* CRTPF: LOG */
     A          R LOGR
     A            LINE          20A
/* CRTCBLPGM: MAIN */
       IDENTIFICATION DIVISION.
       PROGRAM-ID. T3.
       ENVIRONMENT DIVISION.
       INPUT-OUTPUT SECTION.
       FILE-CONTROL.
           SELECT ACCT-FILE ASSIGN TO DATABASE-ACCT
               ORGANIZATION IS INDEXED ACCESS MODE IS DYNAMIC
               RECORD KEY IS EXTERNALLY-DESCRIBED-KEY
               FILE STATUS IS FS.
           SELECT LOG-FILE ASSIGN TO DATABASE-LOG.
       DATA DIVISION.
       FILE SECTION.
       FD  ACCT-FILE.
       01  ACCT-REC.
           COPY DDS-ALL-FORMATS OF ACCT.
       FD  LOG-FILE LABEL RECORDS ARE STANDARD.
       01  LOG-REC         PIC X(20).
       WORKING-STORAGE SECTION.
       01  FS              PIC XX.
       01  TOTAL           PIC S9(7)V99 COMP-3 VALUE 0.
       01  EOF-SW          PIC X VALUE "N".
           88  AT-EOF      VALUE "Y".
       01  TODAY           PIC 9(6).
       01  TODAY8          PIC X(8).
       01  TAB.
           05  T OCCURS 3 INDEXED BY TX PIC X(2) VALUE "ab".
       PROCEDURE DIVISION.
       BEGIN.
           OPEN OUTPUT ACCT-FILE. DISPLAY "open " FS.
           MOVE "00002" TO ID. MOVE "Jones" TO NAME. MOVE 7 TO BAL.
           WRITE ACCT-REC.
           MOVE "00001" TO ID. MOVE "Smith" TO NAME. MOVE 12.5 TO BAL.
           WRITE ACCT-REC INVALID KEY DISPLAY "dup?".
           WRITE ACCT-REC INVALID KEY DISPLAY "dup " FS.
           MOVE "00003" TO ID. MOVE "Brown" TO NAME. MOVE -1 TO BAL.
           WRITE ACCT-REC.
           CLOSE ACCT-FILE.
           OPEN I-O ACCT-FILE.
           MOVE "00002" TO ID.
           READ ACCT-FILE INVALID KEY DISPLAY "missing"
               NOT INVALID KEY DISPLAY "found " NAME END-READ.
           ADD 100 TO BAL. REWRITE ACCT-REC.
           MOVE "00009" TO ID.
           READ ACCT-FILE INVALID KEY DISPLAY "missing " FS.
           MOVE "00003" TO ID. DELETE ACCT-FILE.
           DELETE ACCT-FILE INVALID KEY DISPLAY "gone " FS.
           MOVE "00002" TO ID.
           START ACCT-FILE KEY IS NOT LESS THAN ID
               INVALID KEY DISPLAY "no start".
           READ ACCT-FILE NEXT AT END SET AT-EOF TO TRUE.
           DISPLAY "after start " ID.
           MOVE LOW-VALUES TO ID. START ACCT-FILE KEY >= ID.
           PERFORM UNTIL AT-EOF
               READ ACCT-FILE NEXT RECORD
                   AT END SET AT-EOF TO TRUE
                   NOT AT END ADD BAL TO TOTAL DISPLAY ID " " NAME
               END-READ
           END-PERFORM.
           DISPLAY "total " TOTAL " " FS.
           CLOSE ACCT-FILE.
           OPEN EXTEND LOG-FILE.
           WRITE LOG-REC FROM "first line".
           MOVE "second" TO LOG-REC. WRITE LOG-REC.
           CLOSE LOG-FILE. OPEN INPUT LOG-FILE.
           READ LOG-FILE AT END DISPLAY "empty".
           DISPLAY LOG-REC.
           READ LOG-FILE. READ LOG-FILE AT END DISPLAY "end of log".
           ACCEPT TODAY FROM DATE. ACCEPT TODAY8 FROM DATE YYYYMMDD.
           DISPLAY TODAY " " TODAY8.
           SET TX TO 2. MOVE "XY" TO T(TX). SET TX UP BY 1.
           MOVE "ZZ" TO T(TX). DISPLAY TAB.
           IF TOTAL > 100
               IF TOTAL > 1000 DISPLAY "huge" ELSE DISPLAY "big"
           ELSE
               DISPLAY "little".
           STOP RUN.
