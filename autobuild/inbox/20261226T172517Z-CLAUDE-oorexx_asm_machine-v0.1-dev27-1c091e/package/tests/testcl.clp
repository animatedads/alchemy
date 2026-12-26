PGM        PARM(&INPUT &MODE)

  DCL      VAR(&INPUT)   TYPE(*CHAR) LEN(10)
  DCL      VAR(&MODE)    TYPE(*CHAR) LEN(4)
  DCL      VAR(&MSG)     TYPE(*CHAR) LEN(128)
  DCL      VAR(&RC)      TYPE(*DEC)  LEN(3 0) VALUE(0)
  DCL      VAR(&OUTLIB)  TYPE(*CHAR) LEN(10) VALUE('QTEMP')
  DCL      VAR(&OUTFILE) TYPE(*CHAR) LEN(10) VALUE('CLTESTF')

  /* Global fallback trap so nothing dies ungracefully */
  MONMSG   MSGID(CPF0000) EXEC(GOTO CMDLBL(ERRHANDLE))

  /* 1. Validate / echo inputs */
  IF       COND(&INPUT *EQ ' ') THEN(DO)
    CHGVAR VAR(&INPUT) VALUE('DEFAULT')
  ENDDO

  CHGVAR   VAR(&MSG) VALUE('TESTCL start: INPUT=' *TCAT &INPUT *BCAT 'MODE=' *TCAT &MODE)
  SNDPGMMSG MSGID(CPF9898) MSGF(QCPFMSG) MSGDTA(&MSG) TOPGMQ(*EXT)

  /* 2. Controlled object test in QTEMP (safe scratch space) */
  DLTF     FILE(&OUTLIB/&OUTFILE)
  MONMSG   MSGID(CPF2105) /* Object not found - expected on first run */

  CRTPF    FILE(&OUTLIB/&OUTFILE) RCDLEN(80) TEXT('CL Test Scratch File')
  CHKOBJ   OBJ(&OUTLIB/&OUTFILE) OBJTYPE(*FILE)

  /* 3. Conditional branch test */
  IF       COND(&MODE *EQ 'FAIL') THEN(DO)
    CHGVAR VAR(&RC) VALUE(12)
    SNDPGMMSG MSGID(CPF9898) MSGF(QCPFMSG) +
              MSGDTA('TESTCL forced failure path triggered') +
              MSGTYPE(*ESCAPE)
  ENDDO

  /* 4. Normal cleanup */
  DLTF     FILE(&OUTLIB/&OUTFILE)
  CHGVAR   VAR(&MSG) VALUE('TESTCL PASS: RC=' *TCAT %CHAR(&RC))
  SNDPGMMSG MSGID(CPF9898) MSGF(QCPFMSG) MSGDTA(&MSG) TOPGMQ(*EXT)
  RETURN

ERRHANDLE:
  /* Clear/inspect the escape message if needed and return cleanly */
  CHGVAR   VAR(&RC) VALUE(99)
  SNDPGMMSG MSGID(CPF9898) MSGF(QCPFMSG) +
            MSGDTA('TESTCL ERROR: trapped CPF0000, RC=99') +
            TOPGMQ(*EXT)
  RETURN

ENDPGM
