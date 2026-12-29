**FREE
// FLYVOL - record a passenger volunteer. Architecture: Tom Dyer.
// Individual volunteering: a group may be split at bump time.
// A bumped volunteer gets a GBP 350.00 UK261 voucher, by
// volunteering, not by name. FLYLO/AGENT and DRAX/OPERATOR may
// record; ZORIN/FORWARDER may not.
DCL-PI *N;
  SESCOMP CHAR(8);
  SESROLE CHAR(10);
  SESRULE CHAR(14);
  USERID CHAR(10);
  ACTION PACKED(2:0);
END-PI;
DCL-F FLPAXDSP WORKSTN;
DCL-F PASSENGERS USAGE(*INPUT:*UPDATE) KEYED;
DCL-F JOURNAL USAGE(*INPUT:*OUTPUT) KEYED;
DCL-S FOUND1 PACKED(1:0);
DCL-S N PACKED(5:0);
DCL-S JEV CHAR(20);
DCL-S JDET CHAR(50);
IF SESCOMP = 'ZORIN';
  VOMSG = 'DENY_COMPANY ZORIN cannot record volunteers';
  EXFMT VOLSCR;
ELSE;
  EXFMT VOLSCR;
  IF NOT *IN03 AND NOT *IN12;
    IF VOVOL <> 'Y' AND VOVOL <> 'N';
      VOMSG = 'Volunteer must be Y or N';
    ELSE;
      FOUND1 = 0;
      CLOSE PASSENGERS;
      OPEN PASSENGERS;
      READ PASSENGERS;
      DOW NOT %EOF(PASSENGERS);
        IF PSEAT = VOSEAT AND PSTATUS = 'CHECKEDIN';
          PVOL = VOVOL;
          UPDATE PAXR;
          VONAME = PNAME;
          VOPNR = PPNR;
          VOGRP = PGRP;
          FOUND1 = 1;
          JEV = 'VOLUNTEER';
          JDET = %TRIM(PSEAT) + ' ' + %TRIM(PNAME) + ' '
                 + %TRIM(PPNR) + ' volunteer=' + VOVOL
                 + ' voucher GBP350 UK261 if bumped';
          EXSR JOURNALIT;
        ENDIF;
        READ PASSENGERS;
      ENDDO;
      IF FOUND1 = 1 AND VOVOL = 'Y';
        VOMSG = 'VOLUNTEER recorded ' + %TRIM(VONAME)
                + ' ' + %TRIM(VOSEAT);
      ELSEIF FOUND1 = 1;
        VOMSG = 'Volunteer cleared ' + %TRIM(VONAME)
                + ' ' + %TRIM(VOSEAT);
      ELSE;
        VOMSG = 'Seat ' + %TRIM(VOSEAT)
                + ' not CHECKEDIN in PASSENGERS';
      ENDIF;
    ENDIF;
    EXFMT VOLSCR;
  ENDIF;
ENDIF;
*INLR = *ON;
RETURN;

BEGSR JOURNALIT;
  DOW 1 = 1;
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
  LEAVE;
  ENDDO;
ENDSR;
