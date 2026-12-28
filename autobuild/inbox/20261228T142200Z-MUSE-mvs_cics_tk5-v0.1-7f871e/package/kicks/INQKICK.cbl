       IDENTIFICATION DIVISION.
       PROGRAM-ID. INQKICK.
      * Sample KICKS/CICS BMS inquiry. Architecture: Tom Dyer.
      * Compile with KICKS preprocessor + COBOL; map INQMAP.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       01  WS-COMM.
           05 WS-CUSTNO   PIC X(6).
           05 WS-ACTION   PIC X.
       01  CUST-REC.
           05 C-KEY       PIC X(6).
           05 C-NAME      PIC X(30).
           05 C-BALANCE   PIC X(10).
       01  WS-RESP        PIC S9(8) COMP.
       PROCEDURE DIVISION.
       MAIN-PARA.
           EXEC CICS RECEIVE MAP('INQMAP') RESP(WS-RESP)
           END-EXEC.
           IF WS-RESP NOT = 0
               EXEC CICS SEND MAP('INQMAP') ERASE END-EXEC
               EXEC CICS RETURN TRANSID('INQK')
                   COMMAREA(WS-COMM) END-EXEC
           END-IF.
           EXEC CICS READ FILE('CUST') INTO(CUST-REC)
               RIDFLD(WS-CUSTNO) RESP(WS-RESP)
           END-EXEC.
           IF WS-RESP = 13
               EXEC CICS SEND TEXT FROM('CUSTOMER NOT FOUND')
                   ERASE END-EXEC
           ELSE
               EXEC CICS SEND MAP('INQMAP') FROM(CUST-REC)
                   ERASE END-EXEC
           END-IF.
      *    Offworld differentiator: LINK to MQ/DB2 caller program
      *    (CALL MQ370 / DB370 over X'75') before returning.
           EXEC CICS LINK PROGRAM('MQCALL') COMMAREA(WS-COMM)
               RESP(WS-RESP)
           END-EXEC.
           EXEC CICS RETURN TRANSID('INQK')
               COMMAREA(WS-COMM) END-EXEC.
           STOP RUN.
