; hello.a51 - Intel 8051: a counter in IRAM, a buffer in XDATA, text in CODE
        DSEG AT 30h
COUNT:  DS 1
        XSEG
LINE:   DS 40
        CSEG AT 0
        LJMP MAIN
        ORG 40h
MAIN:   MOV  SP,#5Fh            ; the stack goes behind the variables
        MOV  SCON,#50h          ; serial port, receiver on
        MOV  COUNT,#0
        MOV  DPTR,#TEXT
NEXT:   MOV  A,COUNT            ; copy the text from CODE to XDATA
        MOVC A,@A+DPTR
        PUSH DPL
        PUSH DPH
        PUSH ACC
        MOV  DPTR,#LINE
        MOV  A,COUNT
        ADD  A,DPL
        MOV  DPL,A
        POP  ACC
        MOVX @DPTR,A
        POP  DPH
        POP  DPL
        INC  COUNT
        JNZ  NEXT
        MOV  DPTR,#LINE         ; and send it from there
SEND:   MOVX A,@DPTR
        JZ   DONE
        ACALL PUT
        INC  DPTR
        SJMP SEND
PUT:    MOV  SBUF,A
        JNB  TI,$
        CLR  TI
        RET
DONE:   SJMP $
TEXT:   DB   'Merry Rexxmas from four memories',10,0
        END
