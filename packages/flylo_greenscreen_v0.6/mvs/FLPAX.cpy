      * FLPAX.cpy - PASSENGERS VSAM KSDS record, 382 bytes.
      * One record per passenger (FL-404 LTN-AGP manifest:
      * 180 rows, seats 1A-30F, loaded by FLLOAD from the
      * CSV sequential file passengers-fl404.csv).
      * Key PS-KEY offset 0 length 11: flight + seat row
      * (display numeric) + seat letter, derived by the
      * loader from the seat field so browse order is true
      * seat order (1A..30F, not 10A before 1A) and a seat
      * can be held once per flight. Every CSV field is
      * then stored verbatim, left-justified and blank
      * padded, in a field wider than the longest value in
      * the source (group_name 18, group_type 24, name 20,
      * dietary 34, medical 64, notes 73); the loader
      * rejects a field that would truncate rather than
      * silently shorten it. PS-AGE is text, not numeric,
      * so '9' stays '9' and is not reformatted to 009.
      * PS-STATUS / PS-COMP / PS-SEQ are FlyLo's, not CSV:
      * ACTIVE or BUMPED, bump compensation accumulated in
      * minor units (GBP 350 UK261 = 35000 minor per bump,
      * voucher for a volunteer), and the CSV input
      * sequence. Medical (80) and notes (96) are shown
      * in full on PAXDTL over two 62-char lines each
      * (62+62 >= 96), second line included - no
      * truncation in file or on screen.
       01  PS-REC.
           05  PS-KEY.
               10  PS-FLIGHT         PIC X(8).
               10  PS-SEAT-ROW       PIC 9(2).
               10  PS-SEAT-LETTER    PIC X.
           05  PS-ROUTE              PIC X(8).
           05  PS-SEAT               PIC X(4).
           05  PS-PNR                PIC X(8).
           05  PS-GROUP-NAME         PIC X(32).
           05  PS-GROUP-TYPE         PIC X(32).
           05  PS-NAME               PIC X(32).
           05  PS-AGE                PIC X(3).
           05  PS-DIETARY            PIC X(48).
           05  PS-MEDICAL            PIC X(80).
           05  PS-NOTES              PIC X(96).
           05  PS-STATUS             PIC X(10).
           05  PS-COMP               PIC 9(9).
           05  PS-SEQ                PIC 9(9).
