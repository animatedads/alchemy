  PGM
  /* A server: it waits at the data queue ASK and answers at ANSWER.  STOP ends it. */
  DCL VAR(&LEN)  TYPE(*DEC)  LEN(5 0)
  DCL VAR(&TEXT) TYPE(*CHAR) LEN(80)
  DCL VAR(&ALL)  TYPE(*DEC)  LEN(5 0) VALUE(80)
  DCL VAR(&EVER) TYPE(*DEC)  LEN(5 0) VALUE(-1)
  CALL PGM(QRCVDTAQ) PARM('ASK       ' '*LIBL     ' &LEN &TEXT &EVER)
  DOWHILE COND(&TEXT *NE 'STOP')
    CHGVAR VAR(%SST(&TEXT 21 14)) VALUE('- I heard you.')
    CALL PGM(QSNDDTAQ) PARM('ANSWER    ' '*LIBL     ' &ALL &TEXT)
    CHGVAR VAR(&TEXT) VALUE(' ')
    CALL PGM(QRCVDTAQ) PARM('ASK       ' '*LIBL     ' &LEN &TEXT &EVER)
  ENDDO
  ENDPGM
