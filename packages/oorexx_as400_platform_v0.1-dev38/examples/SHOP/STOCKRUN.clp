/* stock.clp - RPG IV with files: a keyed file from DDS, a program that fills it, and a report with the cycle, a control level and totals.
   Architecture: Tom Dyer.  Code: Claude (Fable 5.2). */
PGM
CALL FILL
CALL LISTING
ENDPGM
/* CRTPF: STOCK */
     A          R STOCKR
     A            WAREHOUSE      3A
     A            ITEM           8A
     A            ONHAND         5P 0
     A            PRICE          7P 2
     A          K WAREHOUSE
     A          K ITEM
/* CRTBNDRPG: FILL */
     FSTOCK     O    E             DISK
     D ROWS            S             24A   DIM(4) CTDATA PERRCD(1)
     D I               S              3P 0
     D                 DS
     D  ROW                    1     24A
     D  W                      1      3A
     D  IT                     4     11A
     D  QTY                   12     16S 0
     D  PR                    17     23S 2
     C                   DOW       I < %ELEM(ROWS)
     C                   EVAL      I = I + 1
     C                   EVAL      ROW = ROWS(I)
     C                   EVAL      WAREHOUSE = W
     C                   EVAL      ITEM = IT
     C                   EVAL      ONHAND = QTY
     C                   EVAL      PRICE = PR
     C                   WRITE     STOCKR
     C                   ENDDO
     C                   EVAL      *INLR = *ON
**
GLAWIDGET  000400001250
EDIBOLT    012000000035
GLAGASKET  000250000499
EDIWASHER  090000000002
/* CRTBNDRPG: LISTING */
     FSTOCK     IP   E           K DISK
     FQPRINT    O    F  132        PRINTER OFLIND(*INOF)
     D VALUE           S              9P 2
     D SUBTOTAL        S             11P 2
     D TOTAL           S             11P 2
     ISTOCKR        01
     I                                          WAREHOUSE     L1
     C   01              EVAL      VALUE = ONHAND * PRICE
     C   01              EVAL      SUBTOTAL = SUBTOTAL + VALUE
     C   01              EVAL      TOTAL = TOTAL + VALUE
     OQPRINT    H    1P                     2 01
     O         OR    OF
     O                                           24 'STOCK VALUE ON '
     O                       UDATE         Y     32
     O                       PAGE          Z     40
     O          D    01                     1
     O                       WAREHOUSE            3
     O                       ITEM                12
     O                       ONHAND        Z     18
     O                       VALUE         J     34
     O          T    L1                  1  1
     O                                           12 'WAREHOUSE'
     O                       SUBTOTAL      JB    34
     O          T    LR                     1
     O                                           12 'ALL'
     O                       TOTAL         J     34
