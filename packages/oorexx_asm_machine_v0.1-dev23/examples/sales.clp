/* sales.clp - a physical file with a key, an RPG program that fills it, and one that reads it with the cycle and prints totals for each region.
   Architecture: Tom Dyer.  Code: Claude (Fable 5.2). */
PGM
CALL LOAD
CALL REPORT
ENDPGM
/* CRTPF: SALES */
     A          R SALESR
     A            REGION         4A
     A            REP            6A
     A            AMOUNT         7P 2
     A          K REGION
     A          K REP
/* CRTRPGPGM: LOAD */
     FSALES   O   E                    DISK
     C                     MOVEL'WEST'    REGION
     C                     MOVEL'SMITH'   REP       P
     C                     Z-ADD1200.50   AMOUNT
     C                     WRITESALESR
     C                     MOVEL'EAST'    REGION
     C                     MOVEL'JONES'   REP       P
     C                     Z-ADD300       AMOUNT
     C                     WRITESALESR
     C                     MOVEL'WEST'    REGION
     C                     MOVEL'ADAMS'   REP       P
     C                     Z-SUB45.25     AMOUNT
     C                     WRITESALESR
     C                     MOVEL'EAST'    REGION
     C                     MOVEL'BROWN'   REP       P
     C                     Z-ADD999.99    AMOUNT
     C                     WRITESALESR
     C                     SETON                     LR
/* CRTRPGPGM: REPORT */
      * the primary file is read by its key; L1 comes on when the region changes
     FSALES   IP  E           K        DISK
     FQPRINT  O   F     132     OF     PRINTER
     ISALESR      01
     I                                              REGIONL1
     C   01                ADD  AMOUNT    TOTAL   92
     C   01                ADD  AMOUNT    GRAND   92
     C   01                ADD  1         COUNT   30
     OQPRINT  H  201   1P
     O                                   20 'SALES BY REGION'
     O        D  1     01
     O                         REGION     4
     O                         REP       12
     O                         AMOUNTJ   28
     O        T 12     L1
     O                                   12 'TOTAL'
     O                         TOTAL JB  28
     O        T  1     LR
     O                         COUNT Z    4
     O                                   12 'RECORDS'
     O                         GRAND 1   28
