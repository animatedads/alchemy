      * FLFLT.cpy - FLIGHTS VSAM KSDS record, 80 bytes.
      * Key FL-KEY offset 0 length 8. Numeric fields are
      * display, so the record is inspectable in the file and
      * in flights.dat. FL-SEATS is sellable seats remaining
      * (capacity + overlimit at creation, decremented on
      * booking); FL-FSEATS is first-cabin seats remaining.
       01  FL-REC.
           05  FL-KEY                PIC X(8).
           05  FL-FROM               PIC X(3).
           05  FL-TO                 PIC X(3).
           05  FL-DEP                PIC 9(4).
           05  FL-ARR                PIC 9(4).
           05  FL-FARE               PIC 9(9).
           05  FL-CUR                PIC X(3).
           05  FL-SEATS              PIC 9(3).
           05  FL-CAP                PIC 9(3).
           05  FL-OVER               PIC 9(2).
           05  FL-FSEATS             PIC 9(2).
           05  FL-STATUS             PIC X(10).
           05  FL-OPER               PIC X(8).
           05  FILLER                PIC X(18).
