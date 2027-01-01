       IDENTIFICATION DIVISION.
       PROGRAM-ID. WTAX4.
      * A fifth of what is above 100.
       ENVIRONMENT DIVISION.
       DATA DIVISION.
       LINKAGE SECTION.
       01  GROSS           PIC S9(7)V99 COMP-3.
       01  TAX             PIC S9(7)V99 COMP-3.
       PROCEDURE DIVISION USING GROSS TAX.
       BEGIN.
           MOVE ZERO TO TAX.
           IF GROSS > 100
               COMPUTE TAX ROUNDED = (GROSS - 100) * .2
           END-IF.
           GOBACK.
