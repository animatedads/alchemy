      * FLSTB.cpy - STANDBY VSAM KSDS record, 128 bytes.
      * One record per passenger/booking on standby: a
      * volunteer enrolled before oversell resolution
      * (Manage/Passenger action V, or VOLUNTEER in the
      * PASSENGERS booking notes) and every bumped
      * passenger, volunteer or involuntary, lands here.
      * Key SB-KEY offset 0 length 20: flight + PNR +
      * seat, so browse order is flight, then PNR, then
      * seat, and a seat is on standby once per flight.
      * SB-REASON is VOLUNTEER or INVOLUNTARY; SB-STATUS
      * is STANDBY (CLEARED is reserved, not yet used).
      * SB-PROT/SB-WHY record protection at enrolment or
      * bump time: a protected group (medical, child<12,
      * Priority Boarding) is never bumped involuntarily,
      * but may volunteer. SB-COMP is compensation in
      * minor units (PASSENGERS bump: GBP 350 UK261 =
      * 35000 minor, a voucher for a volunteer; BOOKINGS
      * bump: full fare, AUD minor), SB-SEQ the standby
      * order sequence. SB-NAME/SB-REASON are the bump
      * output names/reasons redisplayed, without any
      * rebump, on an idempotent DEPARTED Enter.
       01  SB-REC.
           05  SB-KEY.
               10  SB-FLIGHT         PIC X(8).
               10  SB-PNR            PIC X(8).
               10  SB-SEAT           PIC X(4).
           05  SB-NAME               PIC X(32).
           05  SB-REASON             PIC X(12).
           05  SB-STATUS             PIC X(10).
           05  SB-COMP               PIC 9(9).
           05  SB-SEQ                PIC 9(9).
           05  SB-PROT               PIC X.
           05  SB-WHY                PIC X(28).
           05  FILLER                PIC X(7).
