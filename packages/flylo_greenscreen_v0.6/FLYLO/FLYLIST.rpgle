**FREE
// FLYLIST - FlyLo RPG IV program, called by CL driver FLYRUN.
// Architecture: Tom Dyer. Session passed as parameters.
DCL-PI *N;
  SESCOMP CHAR(8);
  SESROLE CHAR(10);
  SESRULE CHAR(14);
  USERID CHAR(10);
  ACTION PACKED(2:0);
END-PI;
DCL-F FLLSTDSP WORKSTN;
DCL-F FLIGHTS USAGE(*INPUT:*UPDATE:*OUTPUT:*DELETE) KEYED;
DCL-F BOOKINGS USAGE(*INPUT:*UPDATE:*OUTPUT:*DELETE) KEYED;
DCL-F CARGO USAGE(*INPUT:*UPDATE:*OUTPUT) KEYED;
DCL-F JOURNAL USAGE(*INPUT:*OUTPUT) KEYED;
DCL-S LN CHAR(76) DIM(20);
DCL-S I PACKED(3:0);
DCL-S N PACKED(5:0);
DCL-S TOT PACKED(5:0);
DCL-S PAGE PACKED(5:0);
DCL-S JEV CHAR(20);
DCL-S JDET CHAR(50);

SELECT;
  WHEN ACTION = 1;
    EXSR FLIGHTLIST;
  WHEN ACTION = 6;
    EXSR JLISTSCR;
ENDSL;
*INLR = *ON;
RETURN;

BEGSR FLIGHTLIST;
  DOW 1 = 1;
  PAGE = 0;
  DOW 1 = 1;
    FOR I = 1 TO 20;
      LN(I) = ' ';
    ENDFOR;
    TOT = 0;
    N = 0;
    CLOSE FLIGHTS;
    OPEN FLIGHTS;
    READ FLIGHTS;
    DOW NOT %EOF(FLIGHTS);
      TOT = TOT + 1;
      IF TOT > PAGE AND N < 11;
        N = N + 1;
        LN(N) = FLTNO + ' ' + FROMC + '-' + TOC + ' dep '
                + %CHAR(DEPTM) + ' arr ' + %CHAR(ARRTM) + ' fare '
                + %CHAR(FARE) + ' ' + CUR + ' sell ' + %CHAR(SEATS)
                + ' cap ' + %CHAR(CAPACITY) + ' over '
                + %CHAR(OVERLIM) + ' F ' + %CHAR(FSEATS) + ' '
                + STATUS + ' ' + OPERCO;
      ENDIF;
      READ FLIGHTS;
    ENDDO;
    FLL01 = 'FLT FROM-TO dep arr fare CUR sell cap over F status operator';
    FLL02 = LN(1);
    FLL03 = LN(2);
    FLL04 = LN(3);
    FLL05 = LN(4);
    FLL06 = LN(5);
    FLL07 = LN(6);
    FLL08 = LN(7);
    FLL09 = LN(8);
    FLL10 = LN(9);
    FLL11 = LN(10);
    FLL12 = LN(11);
    FLMSG = %CHAR(TOT) + ' flights loaded, page from '
            + %CHAR(PAGE + 1) + ' Enter=next F12=back';
    EXFMT FLIST;
    IF *IN03 OR *IN12;
      LEAVE;
    ENDIF;
    PAGE = PAGE + 11;
    IF PAGE >= TOT;
      PAGE = 0;
    ENDIF;
  ENDDO;
  LEAVE;
  ENDDO;
ENDSR;

BEGSR JLISTSCR;
  DOW 1 = 1;
  PAGE = 0;
  DOW 1 = 1;
    FOR I = 1 TO 20;
      LN(I) = ' ';
    ENDFOR;
    TOT = 0;
    N = 0;
    CLOSE JOURNAL;
    OPEN JOURNAL;
    READ JOURNAL;
    DOW NOT %EOF(JOURNAL);
      TOT = TOT + 1;
      IF TOT > PAGE AND N < 11;
        N = N + 1;
        LN(N) = %CHAR(JSEQ) + ' ' + JEVENT + ' ' + JDETAIL
                + ' ' + JUSER;
      ENDIF;
      READ JOURNAL;
    ENDDO;
    JLL01 = 'SEQ EVENT DETAIL USER';
    JLL02 = LN(1);
    JLL03 = LN(2);
    JLL04 = LN(3);
    JLL05 = LN(4);
    JLL06 = LN(5);
    JLL07 = LN(6);
    JLL08 = LN(7);
    JLL09 = LN(8);
    JLL10 = LN(9);
    JLL11 = LN(10);
    JLL12 = LN(11);
    JRMSG = %CHAR(TOT) + ' journal records, page from '
            + %CHAR(PAGE + 1) + ' Enter=next F12=back';
    EXFMT JLIST;
    IF *IN03 OR *IN12;
      LEAVE;
    ENDIF;
    PAGE = PAGE + 11;
    IF PAGE >= TOT;
      PAGE = 0;
    ENDIF;
  ENDDO;
  LEAVE;
  ENDDO;
ENDSR;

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
