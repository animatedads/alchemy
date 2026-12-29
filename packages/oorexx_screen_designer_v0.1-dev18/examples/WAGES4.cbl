       IDENTIFICATION DIVISION.
       PROGRAM-ID. WAGES4.
      * The wages of WAGES.cob as COBOL/400 has it, for AlchemyOS4.
      * Design: Tom Dyer.  Code: Claude (Opus 5.6).
       ENVIRONMENT DIVISION.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       01  CARDS.
           05  FILLER      PIC X(20) VALUE "SMITH     0400001050".
           05  FILLER      PIC X(20) VALUE "JONES     0455001200".
           05  FILLER      PIC X(20) VALUE "BROWN     0100000800".
       01  CARD.
           05  C-NAME      PIC X(10).
           05  C-HOURS     PIC 9(3)V9.
           05  C-RATE      PIC 9(4)V99.
       01  GROSS           PIC S9(7)V99 COMP-3.
       01  TAX             PIC S9(7)V99 COMP-3.
       01  TOTAL           PIC S9(7)V99 COMP-3 VALUE 0.
       01  AT-CARD         PIC S9(4) BINARY.
       01  LINE-OUT.
           05  L-NAME      PIC X(12).
           05  L-GROSS     PIC Z,ZZ9.99.
           05  FILLER      PIC X(3) VALUE SPACES.
           05  L-TAX       PIC Z,ZZ9.99.
       PROCEDURE DIVISION.
       BEGIN.
           PERFORM VARYING AT-CARD FROM 1 BY 20 UNTIL AT-CARD > 60
               MOVE CARDS(AT-CARD:20) TO CARD
               MULTIPLY C-HOURS BY C-RATE GIVING GROSS ROUNDED
               CALL "WTAX4" USING GROSS TAX
               ADD GROSS TO TOTAL
               MOVE C-NAME TO L-NAME
               MOVE GROSS TO L-GROSS
               MOVE TAX TO L-TAX
               DISPLAY LINE-OUT
           END-PERFORM.
           MOVE TOTAL TO L-GROSS.
           DISPLAY "TOTAL       " L-GROSS.
           STOP RUN.
