**FREE
// FLYBUMP - depart flight, bump oversell. Architecture: Tom Dyer.
// Volunteers individually first (group may split, only as many
// as needed, never skipped); volunteering waives protection.
// Involuntary: first whole unprotected group that fits the
// excess (else first such group whole), never split;
// protected = medical, child under 12, Priority (PPROT).
// GBP 350.00 UK261 each; volunteer's is a voucher, by
// volunteering, not by name. Menu 5 sets DEPARTING and chains
// here; already DEPARTED never re-bumps.
DCL-PI *N;
  SESCOMP CHAR(8);
  SESROLE CHAR(10);
  SESRULE CHAR(14);
  USERID CHAR(10);
  ACTION PACKED(2:0);
END-PI;
DCL-F FLOPSDSP WORKSTN;
DCL-F FLIGHTS USAGE(*INPUT:*UPDATE) KEYED;
DCL-F PASSENGERS USAGE(*INPUT:*UPDATE) KEYED;
DCL-F STANDBY USAGE(*INPUT:*OUTPUT) KEYED;
DCL-F JOURNAL USAGE(*INPUT:*OUTPUT) KEYED;
DCL-S N PACKED(5:0);
DCL-S JEV CHAR(20);
DCL-S JDET CHAR(50);
DCL-S ONBOARD PACKED(5:0);
DCL-S PEXCESS PACKED(5:0);
DCL-S PBUMPED PACKED(5:0);
DCL-S BLOCKED PACKED(5:0);
DCL-S CANDPNR CHAR(8);
DCL-S CANDSEAT CHAR(4);
DCL-S SCOUNT PACKED(9:0);
DCL-S REASON CHAR(12);
DCL-S BUMPNAMES CHAR(76);
DCL-S PASSN PACKED(1:0);
IF SESCOMP <> 'DRAX' OR SESROLE <> 'OPERATOR';
  OPMSG = 'DENY_OPERATOR_AUTHORITY bump needs DRAX/OPERATOR';
  EXFMT OPS;
ELSE;
  CLOSE FLIGHTS;
  OPEN FLIGHTS;
  READ FLIGHTS;
  DOW NOT %EOF(FLIGHTS);
    IF STATUS = 'DEPARTING';
      OPFLT = FLTNO;
      OPSTAT = 'DEPARTED';
    ENDIF;
    READ FLIGHTS;
  ENDDO;
  EXFMT OPS;
  IF NOT *IN03 AND NOT *IN12;
    IF OPSTAT <> 'DEPARTED';
      OPMSG = 'Type DEPARTED to depart and bump oversell';
    ELSE;
      CHAIN OPFLT FLIGHTS;
      IF NOT %FOUND(FLIGHTS);
        OPMSG = 'Flight ' + %TRIM(OPFLT) + ' not in FLIGHTS';
      ELSEIF STATUS = 'DEPARTED';
        OPMSG = %TRIM(OPFLT)
                + ' already DEPARTED - Enter does not re-bump';
        OPLINE = 'No re-bump: standby/compensation unchanged';
      ELSE;
        STATUS = 'DEPARTED';
        UPDATE FLIGHTR;
        BUMPNAMES = ' ';
        EXSR BUMPPAX;
        OPMSG = 'DEPARTED ' + %TRIM(OPFLT) + ' bumped '
                + %CHAR(PBUMPED) + ' GBP 350.00 UK261 each blocked '
                + %CHAR(BLOCKED);
        OPLINE = BUMPNAMES;
      ENDIF;
    ENDIF;
    EXFMT OPS;
  ENDIF;
ENDIF;
*INLR = *ON;
RETURN;

BEGSR BUMPPAX;
  PBUMPED = 0;
  BLOCKED = 0;
  ONBOARD = 0;
  CLOSE PASSENGERS;
  OPEN PASSENGERS;
  READ PASSENGERS;
  DOW NOT %EOF(PASSENGERS);
    IF PFLIGHT = OPFLT AND PSTATUS = 'CHECKEDIN';
      ONBOARD = ONBOARD + 1;
    ENDIF;
    READ PASSENGERS;
  ENDDO;
  PEXCESS = ONBOARD - CAPACITY;
  IF PEXCESS < 0;
    PEXCESS = 0;
  ENDIF;
  DOW PEXCESS > 0;
    CANDSEAT = ' ';
    CLOSE PASSENGERS;
    OPEN PASSENGERS;
    READ PASSENGERS;
    DOW NOT %EOF(PASSENGERS) AND CANDSEAT = ' ';
      IF PFLIGHT = OPFLT AND PSTATUS = 'CHECKEDIN'
         AND PVOL = 'Y';
        CANDSEAT = PSEAT;
      ENDIF;
      READ PASSENGERS;
    ENDDO;
    IF CANDSEAT = ' ';
      LEAVE;
    ENDIF;
    REASON = 'VOLUNTEER';
    EXSR BUMPONE;
  ENDDO;
  DOW PEXCESS > 0;
    CANDPNR = ' ';
    PASSN = 1;
    DOW PASSN <= 2 AND CANDPNR = ' ';
      CLOSE PASSENGERS;
      OPEN PASSENGERS;
      READ PASSENGERS;
      DOW NOT %EOF(PASSENGERS) AND CANDPNR = ' ';
        IF PFLIGHT = OPFLT AND PSTATUS = 'CHECKEDIN'
           AND PPROT = 'N' AND PAGE >= 12
           AND (PASSN = 2 OR PGSIZE <= PEXCESS);
          CANDPNR = PPNR;
        ENDIF;
        READ PASSENGERS;
      ENDDO;
      PASSN = PASSN + 1;
    ENDDO;
    IF CANDPNR = ' ';
      BLOCKED = PEXCESS;
      JEV = 'BUMP_BLOCKED';
      JDET = %TRIM(OPFLT) + ' excess ' + %CHAR(PEXCESS)
             + ' only protected groups remain';
      EXSR JOURNALIT;
      PEXCESS = 0;
    ENDIF;
    REASON = 'INVOLUNTARY';
    DOW CANDPNR <> ' ';
      CANDSEAT = ' ';
      CLOSE PASSENGERS;
      OPEN PASSENGERS;
      READ PASSENGERS;
      DOW NOT %EOF(PASSENGERS) AND CANDSEAT = ' ';
        IF PFLIGHT = OPFLT AND PPNR = CANDPNR
           AND PSTATUS = 'CHECKEDIN';
          CANDSEAT = PSEAT;
        ENDIF;
        READ PASSENGERS;
      ENDDO;
      IF CANDSEAT = ' ';
        LEAVE;
      ENDIF;
      EXSR BUMPONE;
    ENDDO;
  ENDDO;
ENDSR;

BEGSR BUMPONE;
  CLOSE PASSENGERS;
  OPEN PASSENGERS;
  READ PASSENGERS;
  DOW NOT %EOF(PASSENGERS);
    IF PFLIGHT = OPFLT AND PSEAT = CANDSEAT
       AND PSTATUS = 'CHECKEDIN';
      PSTATUS = 'BUMPED';
      PCOMP = PCOMP + 35000;
      UPDATE PAXR;
      BUMPNAMES = %TRIM(BUMPNAMES) + ' ' + %TRIM(PSEAT)
                  + ' ' + %TRIM(PNAME) + ':' + %TRIM(REASON);
      SCOUNT = 0;
      CLOSE STANDBY;
      OPEN STANDBY;
      READ STANDBY;
      DOW NOT %EOF(STANDBY);
        SCOUNT = SCOUNT + 1;
        READ STANDBY;
      ENDDO;
      SSEQ = SCOUNT + 1;
      SFLIGHT = PFLIGHT;
      SPNR = PPNR;
      SNAME = PNAME;
      SSEAT = PSEAT;
      SREASON = REASON;
      SCOMP = 35000;
      SGRP = PGRP;
      WRITE STBYR;
      JEV = 'BUMP_PAX';
      IF REASON = 'VOLUNTEER';
        JDET = %TRIM(PSEAT) + ' ' + %TRIM(PPNR)
               + ' VOLUNTEER voucher GBP350 UK261 standby';
      ELSE;
        JDET = %TRIM(PSEAT) + ' ' + %TRIM(PPNR)
               + ' INVOLUNTARY GBP350 UK261 standby';
      ENDIF;
      EXSR JOURNALIT;
      PBUMPED = PBUMPED + 1;
      PEXCESS = PEXCESS - 1;
    ENDIF;
    READ PASSENGERS;
  ENDDO;
ENDSR;

BEGSR JOURNALIT;
  N = 0;
  CLOSE JOURNAL;
  OPEN JOURNAL;
  READ JOURNAL;
  DOW NOT %EOF(JOURNAL);
    N = N + 1;
    READ JOURNAL;
  ENDDO;
  JSEQ = N + 1;
  JEVENT = JEV;
  JDETAIL = JDET;
  JUSER = USERID;
  WRITE JRNLR;
ENDSR;
