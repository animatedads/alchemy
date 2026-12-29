/* orders.clp - Control Language on the Machine Interface: PRICE is a CL program that refuses a bad quantity with an escape
   message, LENGTH is written in Machine Interface.  Architecture: Tom Dyer.  Code: Claude (Opus 5.6). */
PGM
             DCL        VAR(&I) TYPE(*INT)
             DCL        VAR(&QTY) TYPE(*DEC) LEN(5 0)
             DCL        VAR(&SUM) TYPE(*DEC) LEN(9 2)
             DCL        VAR(&TOTAL) TYPE(*DEC) LEN(9 2) VALUE(0)
             DCL        VAR(&TEXT) TYPE(*CHAR) LEN(10)
             DCL        VAR(&ITEMS) TYPE(*CHAR) LEN(15) VALUE('3    -2   12   ')
             DCL        VAR(&POS) TYPE(*DEC) LEN(3 0) VALUE(1)
             DCL        VAR(&LEN) TYPE(*INT) LEN(2)
             DOFOR      VAR(&I) FROM(1) TO(3)
                CHGVAR     VAR(&QTY) VALUE(%SST(&ITEMS &POS 5))
                CHGVAR     VAR(&POS) VALUE(&POS + 5)
                CALL       PGM(PRICE) PARM(&QTY &SUM)
                MONMSG     MSGID(CPF9898) EXEC(DO)
                   SNDPGMMSG  MSG('Order' *BCAT %SST(&ITEMS 6 2) *BCAT +
                                'was left out')
                   ITERATE
                ENDDO
                CHGVAR     VAR(&TOTAL) VALUE(&TOTAL + &SUM)
             ENDDO
             CHGVAR     VAR(&TEXT) VALUE(&TOTAL)
             CALL       PGM(LENGTH) PARM('Total' &LEN)
             IF         COND(&LEN *EQ 5 *AND &TOTAL *GT 100) THEN(SNDPGMMSG +
                          MSG('Total' *BCAT &TEXT))
             ENDPGM
/* CRTCLPGM: PRICE */
PGM          PARM(&QTY &SUM)
             DCL        VAR(&QTY) TYPE(*DEC) LEN(5 0)
             DCL        VAR(&SUM) TYPE(*DEC) LEN(9 2)
             IF         COND(&QTY *LE 0) THEN(SNDPGMMSG MSGID(CPF9898) +
                          MSGF(QCPFMSG) MSGDTA('Quantity below 1') +
                          MSGTYPE(*ESCAPE))
             CHGVAR     VAR(&SUM) VALUE(&QTY * 7.95)
             IF         COND(&QTY *GE 10) THEN(CHGVAR VAR(&SUM) +
                          VALUE(&SUM * 0.9))
             ENDPGM
/* QPRCRTPG: LENGTH */
DCL DD TEXT CHAR(32) PARM;  DCL DD N BIN(2) PARM;
DCL OL PARMS (TEXT, N) PARM EXT;
ENTRY * (PARMS) EXT;
        TRIML    N, TEXT, " ";
        RTX      *;
PEND;
