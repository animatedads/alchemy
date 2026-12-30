       IDENTIFICATION DIVISION.
       PROGRAM-ID. JCOMP.
       ENVIRONMENT DIVISION.
       INPUT-OUTPUT SECTION.
       FILE-CONTROL.
           SELECT OUT-FILE ASSIGN TO DATABASE-JLOG.
       DATA DIVISION.
       FILE SECTION.
       FD  OUT-FILE LABEL RECORDS ARE STANDARD.
       01  OUT-LINE       PIC X(80).
       WORKING-STORAGE SECTION.
       01  B              PIC 9(3) VALUE 3.
       01  Q              PIC 9(3).
       01  R              PIC 9(3)V99.
       01  L.
           05  L-NAME     PIC X(8).
           05  L-Q        PIC 9(3).
           05  FILLER     PIC X VALUE SPACE.
           05  L-R        PIC 9(3).99.
       PROCEDURE DIVISION.
       MAIN-PART.
           OPEN EXTEND OUT-FILE.
           COMPUTE Q = (B + 2) * 4 - 10 / 4.
           COMPUTE R = (B + 2) * 4 - 10 / 4.
           MOVE "J10A" TO L-NAME. PERFORM PUT-LINE.
           COMPUTE Q = 10 / 3 * 3.
           COMPUTE R = 10 / 3 * 3.
           MOVE "J10B" TO L-NAME. PERFORM PUT-LINE.
           COMPUTE Q ROUNDED = 7 / 2.
           COMPUTE R ROUNDED = 2 / 3.
           MOVE "J10C" TO L-NAME. PERFORM PUT-LINE.
           COMPUTE Q = 1 / 3 + 2 / 3.
           COMPUTE R = 1 / 3 + 2 / 3.
           MOVE "J10D" TO L-NAME. PERFORM PUT-LINE.
           CLOSE OUT-FILE.
           STOP RUN.
       PUT-LINE.
           MOVE Q TO L-Q. MOVE R TO L-R.
           MOVE SPACES TO OUT-LINE. MOVE L TO OUT-LINE.
           WRITE OUT-LINE.
