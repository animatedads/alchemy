      * FLBKG.cpy - BOOKINGS VSAM KSDS record, 128 bytes.
      * Key BK-KEY (PNR) offset 0 length 8. BK-SEQ is the
      * creation sequence: oversell bumps lowest BK-FARE,
      * latest (highest) BK-SEQ first. BK-COMP accumulates
      * downgrade / bump compensation, minor units.
       01  BK-REC.
           05  BK-KEY                PIC X(8).
           05  BK-FLT                PIC X(8).
           05  BK-FLT2               PIC X(8).
           05  BK-NAME               PIC X(28).
           05  BK-PAX                PIC 9(2).
           05  BK-COMPANY            PIC X(8).
           05  BK-RULE               PIC X(14).
           05  BK-FARE               PIC 9(9).
           05  BK-CUR                PIC X(3).
           05  BK-STATUS             PIC X(10).
           05  BK-BAG                PIC 9(5).
           05  BK-CHECKED            PIC X.
           05  BK-BOARDED            PIC X.
           05  BK-CABIN              PIC X.
           05  BK-SEAT               PIC X(4).
           05  BK-COMP               PIC 9(9).
           05  BK-SEQ                PIC 9(9).
