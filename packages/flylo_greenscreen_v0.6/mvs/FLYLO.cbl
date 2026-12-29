      ******************************************************************
      * FLYLO - FlyLo green-screen airline system, CICS COBOL on MVS.
      * Architecture: Tom Dyer. Transaction FLYL, mapset FLYMAP
      * (24x80 BMS), VSAM KSDS FLIGHTS / BOOKINGS / CARGO / JOURNAL.
      * Pseudo-conversational: session and the pinned offer ride in
      * the COMMAREA; every screen is one task.
      *
      * Authority: FLYLO/AGENT sells and manages bookings,
      * DRAX/OPERATOR runs ops and cargo operation, ZORIN/FORWARDER
      * quotes/books cargo but cannot operate it. Any other
      * company, or another company's ruleset, is DENY_COMPANY.
      * Fares are minor units. SYD-LON FLYLO_VALUE is the pinned
      * through fare 245000 AUD (FL1001+FL1002), never re-priced;
      * SYD-LON FLYLO_LIGHT has ZERO_THROUGH_FARES. Cabin F is
      * 3x fare and takes first seats. Cargo volumetric grams are
      * ceil(L*W*H cm * 1000 / 6000), chargeable is the maximum.
      * Boarding needs check-in first (waiver FULLRACK_FIRST on
      * FLYLO_VALUE excepted). Seats are unique per first leg.
      * Downgrade F->Y compensates 2/3 of the fare paid.
      * Booking is refused past the overbook limit
      * capacity+overlimit (active passengers counted, not
      * just the sellable-seats counter), and a seat is
      * held once per flight across BOOKINGS and
      * PASSENGERS. Child<12 adjacency is validated and
      * flagged: an adult 18+ in the same PNR and row
      * beside the child; C and D are across the aisle
      * and are NOT adjacent. Oversell bumps volunteers
      * first (Manage/Passenger action V enrols them on
      * STANDBY, FLSTB.cpy; VOLUNTEER in PASSENGERS notes
      * also counts), then, on PASSENGERS flights
      * (FL-404), whole unprotected PNR groups, and on
      * BOOKINGS flights lowest fare/latest booking. A
      * protected group (medical other than 'None',
      * child<12, Priority Boarding) is never bumped
      * involuntarily: if only protected non-volunteers
      * remain the answer is BUMP_BLOCKED. Every bumped
      * passenger lands on STANDBY with the reason, and
      * the ops screen names each bumped passenger with
      * the reason. PASSENGERS bump compensation is
      * GBP 350 UK261 (35000 minor units) each, shown
      * with units; a volunteer's is a voucher for that
      * amount. Setting DEPARTED bumps the oversell
      * once; Enter again on DEPARTED (or V after
      * departure) is idempotent - no rebump, no new
      * compensation, standby record or journal row.
      * Every mutation is journalled.
      ******************************************************************
       IDENTIFICATION DIVISION.
       PROGRAM-ID. FLYLO.
       ENVIRONMENT DIVISION.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       COPY FLYMAP.
       COPY FLFLT.
       COPY FLBKG.
       COPY FLCGO.
       COPY FLJRN.
       COPY FLPAX.
       COPY FLSTB.
      * COMMAREA image, 512 bytes. The offer is pinned here at
      * search time so booking never re-prices it.
       01  WS-CA.
           05  CA-SCREEN             PIC X(8) VALUE SPACES.
           05  CA-COMP               PIC X(8) VALUE SPACES.
           05  CA-ROLE               PIC X(10) VALUE SPACES.
           05  CA-RULE               PIC X(14) VALUE SPACES.
           05  CA-USER               PIC X(10) VALUE SPACES.
           05  CA-OFFOK              PIC X VALUE 'N'.
           05  CA-OFF1               PIC X(8) VALUE SPACES.
           05  CA-OFF2               PIC X(8) VALUE SPACES.
           05  CA-OFFFARE            PIC 9(9) VALUE 0.
           05  CA-OFFRULE            PIC X(14) VALUE SPACES.
           05  CA-OFFROM             PIC X(3) VALUE SPACES.
           05  CA-OFFTO              PIC X(3) VALUE SPACES.
           05  CA-PAX                PIC 9(2) VALUE 0.
           05  CA-SRFROM             PIC X(3) VALUE SPACES.
           05  CA-SRTO               PIC X(3) VALUE SPACES.
           05  CA-SRRULE             PIC X(14) VALUE SPACES.
           05  CA-SRPAX              PIC 9(2) VALUE 0.
           05  CA-LISTKEY            PIC X(8) VALUE SPACES.
           05  CA-PAGEKEY            PIC X(8) VALUE SPACES.
           05  CA-JRKEY              PIC 9(9) VALUE 0.
           05  CA-JRPAGE             PIC 9(9) VALUE 0.
           05  CA-MSG                PIC X(70) VALUE SPACES.
           05  CA-OFFER              PIC X(76) VALUE SPACES.
      *    Passenger-maintenance inputs, retained so the
      *    PAXDTL detail screen can return to PAXMAP.
           05  CA-PXACT              PIC X VALUE 'D'.
           05  CA-PXPNR              PIC X(8) VALUE SPACES.
           05  CA-PXFLT              PIC X(8) VALUE SPACES.
           05  CA-PXNAME             PIC X(28) VALUE SPACES.
           05  CA-PXCAB              PIC X VALUE 'Y'.
      *    Last menu selection, shown on the MENMAP
      *    selection line (MNSEL) when the menu returns.
           05  CA-MNOPT              PIC X(2) VALUE SPACES.
           05  CA-MNSEL              PIC X(70) VALUE SPACES.
           05  FILLER                PIC X(94) VALUE SPACES.
       01  WS-CICS.
           05  WS-RESP               PIC S9(8) COMP VALUE 0.
           05  RC-NORMAL             PIC S9(8) COMP VALUE 0.
           05  RC-NOTFND             PIC S9(8) COMP VALUE 13.
           05  RC-DUPREC             PIC S9(8) COMP VALUE 14.
           05  RC-ENDFILE            PIC S9(8) COMP VALUE 20.
           05  WS-ENQ-BKG            PIC X(16)
               VALUE 'FLYLO-BOOKING   '.
           05  WS-ENQ-JRN            PIC X(16)
               VALUE 'FLYLO-JOURNAL   '.
       01  WS-SCREEN-WORK.
           05  WS-MSG                PIC X(70) VALUE SPACES.
           05  WS-BK-LINE            PIC X(76) VALUE SPACES.
           05  WS-FL-LINE            PIC X(76) VALUE SPACES.
           05  WS-ROW-TBL.
               10  WS-ROW            PIC X(76) OCCURS 12.
           05  WS-PAGE-MODE          PIC X VALUE 'F'.
           05  WS-START-KEY          PIC X(8) VALUE SPACES.
           05  WS-SKIP-KEY           PIC X(8) VALUE SPACES.
           05  WS-JR-START           PIC 9(9) VALUE 0.
           05  WS-JR-SKIP            PIC 9(9) VALUE 0.
       01  WS-RETAIN.
           05  WS-RT-BKNAME          PIC X(28) VALUE SPACES.
           05  WS-RT-BKCAB           PIC X VALUE 'Y'.
           05  WS-RT-PNR             PIC X(8) VALUE SPACES.
           05  WS-RT-ACT             PIC X VALUE 'D'.
           05  WS-RT-BAG             PIC X(5) VALUE SPACES.
           05  WS-RT-WAIV            PIC X(14) VALUE SPACES.
           05  WS-RT-SEAT            PIC X(4) VALUE SPACES.
           05  WS-RT-LINE            PIC X(76) VALUE SPACES.
           05  WS-RT-CGACT           PIC X VALUE 'Q'.
           05  WS-RT-CGAWB           PIC X(10) VALUE SPACES.
           05  WS-RT-CGFROM          PIC X(3) VALUE 'SYD'.
           05  WS-RT-CGTO            PIC X(3) VALUE 'SIN'.
           05  WS-RT-CGLEN           PIC X(3) VALUE SPACES.
           05  WS-RT-CGWID           PIC X(3) VALUE SPACES.
           05  WS-RT-CGHGT           PIC X(3) VALUE SPACES.
           05  WS-RT-CGGROS          PIC X(9) VALUE SPACES.
           05  WS-RT-CGLINE          PIC X(76) VALUE SPACES.
           05  WS-RT-OPFLT           PIC X(8) VALUE SPACES.
           05  WS-RT-OPACT           PIC X VALUE 'S'.
           05  WS-RT-OPSTAT          PIC X(10) VALUE SPACES.
           05  WS-RT-OPLINE          PIC X(76) VALUE SPACES.
           05  WS-RT-FMACT           PIC X VALUE 'D'.
           05  WS-RT-FMFLT           PIC X(8) VALUE SPACES.
           05  WS-RT-FMFROM          PIC X(3) VALUE SPACES.
           05  WS-RT-FMTO            PIC X(3) VALUE SPACES.
           05  WS-RT-FMDEP           PIC X(4) VALUE SPACES.
           05  WS-RT-FMARR           PIC X(4) VALUE SPACES.
           05  WS-RT-FMFARE          PIC X(9) VALUE SPACES.
           05  WS-RT-FMCAP           PIC X(3) VALUE SPACES.
           05  WS-RT-FMOVER          PIC X(2) VALUE SPACES.
           05  WS-RT-FMFST           PIC X(2) VALUE SPACES.
           05  WS-RT-FMOPER          PIC X(8) VALUE SPACES.
           05  WS-RT-FMLINE          PIC X(76) VALUE SPACES.
           05  WS-RT-PXACT           PIC X VALUE 'D'.
           05  WS-RT-PXPNR           PIC X(8) VALUE SPACES.
           05  WS-RT-PXFLT           PIC X(8) VALUE SPACES.
           05  WS-RT-PXNAME          PIC X(28) VALUE SPACES.
           05  WS-RT-PXCAB           PIC X VALUE 'Y'.
           05  WS-RT-PXLINE          PIC X(76) VALUE SPACES.
       01  WS-WORK.
           05  WS-I                  PIC 9(4) COMP VALUE 0.
           05  WS-COUNT              PIC 9(7) VALUE 0.
           05  WS-MAXSEQ             PIC 9(9) VALUE 0.
           05  WS-NEXTSEQ            PIC 9(9) VALUE 0.
           05  WS-TRIES              PIC 9(4) COMP VALUE 0.
           05  WS-NUM-X              PIC X(9) VALUE SPACES.
           05  WS-NUM-VAL            PIC 9(9) VALUE 0.
           05  WS-NUM-OK             PIC X VALUE 'N'.
           05  WS-ALPHA-LOW          PIC X(26)
               VALUE 'abcdefghijklmnopqrstuvwxyz'.
           05  WS-ALPHA-HIGH         PIC X(26)
               VALUE 'ABCDEFGHIJKLMNOPQRSTUVWXYZ'.
           05  WS-JEV                PIC X(20) VALUE SPACES.
           05  WS-JDET               PIC X(50) VALUE SPACES.
           05  WS-SV-FLT             PIC X(8) VALUE SPACES.
           05  WS-SV-FLT2            PIC X(8) VALUE SPACES.
           05  WS-SV-PNR             PIC X(8) VALUE SPACES.
           05  WS-SV-CABIN           PIC X VALUE 'Y'.
           05  WS-SV-PAX             PIC 9(2) VALUE 1.
           05  WS-SV-STATUS          PIC X(10) VALUE SPACES.
           05  WS-TOTAL-FARE         PIC 9(9) VALUE 0.
           05  WS-COMP-AMT           PIC 9(9) VALUE 0.
           05  WS-DIM1               PIC 9(4) VALUE 0.
           05  WS-DIM2               PIC 9(4) VALUE 0.
           05  WS-DIM3               PIC 9(4) VALUE 0.
           05  WS-GROSS              PIC 9(9) VALUE 0.
           05  WS-VOL                PIC 9(9) VALUE 0.
           05  WS-CHG                PIC 9(9) VALUE 0.
           05  WS-SEAT-TAKEN         PIC X VALUE 'N'.
           05  WS-DONE               PIC X VALUE 'N'.
           05  WS-OK                 PIC X VALUE 'Y'.
           05  WS-ACTIVE             PIC 9(7) VALUE 0.
           05  WS-OS-FLT             PIC X(8) VALUE SPACES.
           05  WS-OS-CAP             PIC 9(3) VALUE 0.
           05  WS-OS-COUNT           PIC 9(7) VALUE 0.
           05  WS-BUMPED             PIC 9(7) VALUE 0.
           05  WS-VICTIM-PNR         PIC X(8) VALUE SPACES.
           05  WS-VICTIM-FARE        PIC 9(9) VALUE 0.
           05  WS-VICTIM-SEQ         PIC 9(9) VALUE 0.
           05  WS-VICTIM-PAX         PIC 9(2) VALUE 0.
           05  WS-BK-BUF             PIC X(128) VALUE SPACES.
           05  WS-DIGIT              PIC 9 VALUE 0.
           05  WS-CHAR               PIC X VALUE SPACE.
           05  WS-FM-DEP             PIC 9(4) VALUE 0.
           05  WS-FM-ARR             PIC 9(4) VALUE 0.
           05  WS-FM-FARE            PIC 9(9) VALUE 0.
           05  WS-FM-CAP             PIC 9(3) VALUE 0.
           05  WS-FM-OVER            PIC 9(2) VALUE 0.
           05  WS-FM-FST             PIC 9(2) VALUE 0.
       01  WS-PAX-WORK.
           05  WS-PS-ROWS.
               10  WS-PS-ROW         PIC X(76) OCCURS 10.
           05  WS-PS-FOUND           PIC 9(4) COMP VALUE 0.
           05  WS-ROW-IDX            PIC 9(4) COMP VALUE 0.
           05  WS-PS-ACTIVE          PIC 9(7) VALUE 0.
           05  WS-PS-TARGET          PIC 9(7) VALUE 0.
           05  WS-PS-EXCESS          PIC 9(7) VALUE 0.
           05  WS-TARGET-SET         PIC X VALUE 'N'.
           05  WS-BUMP-BLOCKED       PIC X VALUE 'N'.
           05  WS-BUMP-GROUPS        PIC 9(7) VALUE 0.
           05  WS-BUMP-TRIES         PIC 9(4) COMP VALUE 0.
      *    Denied-boarding compensation per bumped
      *    PASSENGERS passenger: GBP 350 UK261, stored
      *    as 35000 minor units. The FL-404 manifest
      *    carries no fare, so this policy constant
      *    replaces full-fare comp. A volunteer gets a
      *    voucher for the same GBP 350 UK261 amount.
           05  WS-BUMP-COMP-EACH     PIC 9(9) VALUE 35000.
           05  WS-GRP-COUNT          PIC 9(4) COMP VALUE 0.
           05  WS-GRP-IDX            PIC 9(4) COMP VALUE 0.
           05  WS-PS-PROT-GROUPS     PIC 9(7) VALUE 0.
           05  WS-PS-PROT-PAX        PIC 9(7) VALUE 0.
           05  WS-GRP-TBL.
               10  WS-GRP            OCCURS 200.
                   15  WS-G-PNR      PIC X(8).
                   15  WS-G-CNT      PIC 9(4) COMP.
                   15  WS-G-PROT     PIC X.
                   15  WS-G-VOL      PIC X.
                   15  WS-G-WHY      PIC X(28).
           05  WS-VICTIM-IDX         PIC 9(4) COMP VALUE 0.
           05  WS-FIT-IDX            PIC 9(4) COMP VALUE 0.
           05  WS-BIG-IDX            PIC 9(4) COMP VALUE 0.
           05  WS-FIT-CNT            PIC 9(4) COMP VALUE 0.
           05  WS-BIG-CNT            PIC 9(4) COMP VALUE 0.
           05  WS-KEY-COUNT          PIC 9(4) COMP VALUE 0.
           05  WS-KEY-DONE           PIC 9(4) COMP VALUE 0.
           05  WS-KEY-TBL.
               10  WS-KEY-ROW        OCCURS 30.
                   15  WS-K-KEY      PIC X(11).
           05  WS-PS-AGE-NUM         PIC 9(4) VALUE 0.
           05  WS-PS-PROT            PIC X VALUE 'N'.
           05  WS-PS-VOL             PIC X VALUE 'N'.
           05  WS-PS-WHY             PIC X(28) VALUE SPACES.
           05  WS-PS-GPROT           PIC X VALUE 'N'.
           05  WS-PS-GWHY            PIC X(28) VALUE SPACES.
           05  WS-SCAN-I             PIC 9(4) COMP VALUE 0.
           05  WS-SCAN-J             PIC 9(4) COMP VALUE 0.
           05  WS-SEAT-ROW-N         PIC 9(4) VALUE 0.
           05  WS-SEAT-LETTER        PIC X VALUE SPACE.
           05  WS-TMP-PNR            PIC X(8) VALUE SPACES.
           05  WS-TMP-FLT            PIC X(8) VALUE SPACES.
           05  WS-TMP-ROUTE          PIC X(8) VALUE SPACES.
           05  WS-TMP-GNAME          PIC X(32) VALUE SPACES.
           05  WS-TMP-GTYPE          PIC X(32) VALUE SPACES.
       01  WS-STANDBY-WORK.
           05  WS-SB-FLT             PIC X(8) VALUE SPACES.
           05  WS-SB-PNR             PIC X(8) VALUE SPACES.
           05  WS-SB-SEAT            PIC X(4) VALUE SPACES.
           05  WS-SB-NAME            PIC X(32) VALUE SPACES.
           05  WS-SB-REASON          PIC X(12) VALUE SPACES.
           05  WS-SB-PROT            PIC X VALUE 'N'.
           05  WS-SB-WHY             PIC X(28) VALUE SPACES.
           05  WS-SB-COMP            PIC 9(9) VALUE 0.
           05  WS-SB-NEXTSEQ         PIC 9(9) VALUE 0.
           05  WS-SB-MAXSEQ          PIC 9(9) VALUE 0.
           05  WS-SB-FOUND           PIC X VALUE 'N'.
           05  WS-VOL-COUNT          PIC 9(4) COMP VALUE 0.
           05  WS-VOL-IDX            PIC 9(4) COMP VALUE 0.
           05  WS-VOL-FLT            PIC X(8) VALUE SPACES.
           05  WS-VOL-PNR            PIC X(8) VALUE SPACES.
           05  WS-VOL-FLAG           PIC X VALUE 'N'.
           05  WS-VOL-TBL.
               10  WS-VOL            OCCURS 200.
                   15  WS-V-FLT      PIC X(8).
                   15  WS-V-PNR      PIC X(8).
       01  WS-ADJ-WORK.
      *    Members collected for child-adjacency checks:
      *    a whole PNR group, or a whole flight (180).
           05  WS-MEM-COUNT          PIC 9(4) COMP VALUE 0.
           05  WS-MEM-IDX            PIC 9(4) COMP VALUE 0.
           05  WS-MEM-JDX            PIC 9(4) COMP VALUE 0.
           05  WS-ADJ-VIOL           PIC 9(7) VALUE 0.
           05  WS-ADJ-L1             PIC X VALUE SPACE.
           05  WS-ADJ-L2             PIC X VALUE SPACE.
           05  WS-MEM-TBL.
               10  WS-MEM            OCCURS 200.
                   15  WS-M-PNR      PIC X(8).
                   15  WS-M-SEAT     PIC X(4).
                   15  WS-M-ROW      PIC 9(4) COMP.
                   15  WS-M-LETTER   PIC X.
                   15  WS-M-AGE      PIC 9(4) COMP.
                   15  WS-M-STATUS   PIC X(10).
                   15  WS-M-NAME     PIC X(24).
                   15  WS-M-DIET     PIC X(27).
                   15  WS-M-ADJ      PIC X.
       01  WS-BOOK-WORK.
           05  WS-CHK-FLT            PIC X(8) VALUE SPACES.
           05  WS-CHK-PAX            PIC 9(4) COMP VALUE 0.
           05  WS-CHK-CABIN          PIC X VALUE 'Y'.
           05  WS-ACTIVE-BKG         PIC 9(7) VALUE 0.
           05  WS-SELL-LIMIT         PIC 9(7) VALUE 0.
           05  WS-SEAT-IN            PIC X(4) VALUE SPACES.
           05  WS-SEAT-CANON         PIC X(4) VALUE SPACES.
           05  WS-SEAT-OK            PIC X VALUE 'N'.
           05  WS-PICK-PHASE         PIC 9(4) COMP VALUE 0.
           05  WS-VICTIM-VOL         PIC X VALUE 'N'.
           05  WS-CAND-VOL           PIC X VALUE 'N'.
           05  WS-BUMP-REASON        PIC X(12) VALUE SPACES.
       01  WS-BUMP-OUTPUT.
      *    Bump output lines for OPSMAP OPB01-OPB11:
      *    seat, name, PNR, full reason and compensation
      *    with units, one line per bumped passenger or
      *    booking. The first 10 are shown; line 11 is
      *    the overflow count when more bumped (every
      *    name/reason is on STANDBY regardless).
           05  WS-OP-ROWS.
               10  WS-OP-ROW         PIC X(76) OCCURS 11.
           05  WS-OP-ROW-COUNT       PIC 9(4) COMP VALUE 0.
           05  WS-BL-SEAT            PIC X(3) VALUE SPACES.
           05  WS-BL-NAME            PIC X(20) VALUE SPACES.
           05  WS-BL-PNR             PIC X(8) VALUE SPACES.
           05  WS-BL-REASON          PIC X(12) VALUE SPACES.
           05  WS-BL-COMP            PIC X(28) VALUE SPACES.
           05  WS-OP-PRIOR           PIC X(10) VALUE SPACES.
           05  WS-OP-DEPARTING       PIC X VALUE 'N'.
           05  WS-JRN-FOUND          PIC X VALUE 'N'.
           05  WS-MSG2               PIC X(70) VALUE SPACES.
       01  WS-DETAIL-WORK.
           05  WS-DETAIL-FLAG        PIC X VALUE 'N'.
           05  WS-PD-FLT             PIC X(8) VALUE SPACES.
           05  WS-PD-ROUTE           PIC X(8) VALUE SPACES.
           05  WS-PD-SEAT            PIC X(4) VALUE SPACES.
           05  WS-PD-STAT            PIC X(10) VALUE SPACES.
           05  WS-PD-PNR             PIC X(8) VALUE SPACES.
           05  WS-PD-GRP             PIC X(32) VALUE SPACES.
           05  WS-PD-NAME            PIC X(32) VALUE SPACES.
           05  WS-PD-AGE             PIC X(3) VALUE SPACES.
           05  WS-PD-PROT            PIC X(10) VALUE SPACES.
           05  WS-PD-GTYP            PIC X(32) VALUE SPACES.
           05  WS-PD-DIET            PIC X(62) VALUE SPACES.
           05  WS-PD-MED1            PIC X(62) VALUE SPACES.
           05  WS-PD-MED2            PIC X(62) VALUE SPACES.
           05  WS-PD-NOTE1           PIC X(62) VALUE SPACES.
           05  WS-PD-NOTE2           PIC X(62) VALUE SPACES.
           05  WS-PD-ADJ             PIC X(62) VALUE SPACES.
           05  WS-PD-STBY            PIC X(62) VALUE SPACES.
           05  WS-PD-CAB             PIC X(62) VALUE SPACES.
           05  WS-PD-BUMP            PIC X(62) VALUE SPACES.
           05  WS-CAB-A              PIC X(3) VALUE '[A]'.
           05  WS-CAB-B              PIC X(3) VALUE '[B]'.
           05  WS-CAB-C              PIC X(3) VALUE '[C]'.
           05  WS-CAB-D              PIC X(3) VALUE '[D]'.
           05  WS-CAB-E              PIC X(3) VALUE '[E]'.
           05  WS-CAB-F              PIC X(3) VALUE '[F]'.
           05  WS-TMP-SEAT           PIC X(4) VALUE SPACES.
           05  WS-TMP-NAME           PIC X(32) VALUE SPACES.
           05  WS-TMP-STATUS         PIC X(10) VALUE SPACES.
           05  WS-TMP-AGE            PIC 9(4) VALUE 0.
           05  WS-TMP-COMP           PIC 9(9) VALUE 0.
           05  WS-TMP-VOL            PIC X VALUE 'N'.
       01  WS-EDITED.
           05  WS-FARE-ED            PIC ZZ,ZZZ,ZZ9.
           05  WS-COMP-ED            PIC ZZ,ZZZ,ZZ9.
           05  WS-SEATS-ED           PIC ZZZ9.
           05  WS-CAP-ED             PIC ZZZ9.
           05  WS-FST-ED             PIC ZZ9.
           05  WS-COUNT-ED           PIC ZZZZZZ9.
           05  WS-CNT-ED             PIC ZZ9.
           05  WS-CNT-ED             PIC ZZ9.
           05  WS-SEQ5-ED            PIC 99999.
           05  WS-SEQ7-ED            PIC 9999999.
       LINKAGE SECTION.
       01  DFHCOMMAREA               PIC X(512).
       PROCEDURE DIVISION.
       MAIN-PARA.
           IF EIBCALEN = 0
               PERFORM INIT-CA
               MOVE 'FlyLo sign-on. Enter company, role, user.'
                   TO WS-MSG
               PERFORM SEND-SIGNON
               PERFORM DO-RETURN
           END-IF
           MOVE DFHCOMMAREA TO WS-CA
      *    PF3 exits from anywhere; PF12 backs up one level.
           IF EIBAID = X'F3'
               PERFORM EXIT-TO-SIGNON
           END-IF
           IF EIBAID = X'7C'
               PERFORM GO-BACK
               PERFORM DO-RETURN
           END-IF
      *    PF7/PF8 page the flight and journal lists.
           IF CA-SCREEN = 'FLSMAP'
              AND (EIBAID = X'F7' OR EIBAID = X'F8')
               IF EIBAID = X'F7'
                   MOVE 'F' TO WS-PAGE-MODE
               ELSE
                   MOVE 'N' TO WS-PAGE-MODE
               END-IF
               PERFORM SHOW-FLIGHTS
               PERFORM DO-RETURN
           END-IF
           IF CA-SCREEN = 'JRNMAP'
              AND (EIBAID = X'F7' OR EIBAID = X'F8')
               IF EIBAID = X'F7'
                   MOVE 'F' TO WS-PAGE-MODE
               ELSE
                   MOVE 'N' TO WS-PAGE-MODE
               END-IF
               PERFORM SHOW-JOURNAL
               PERFORM DO-RETURN
           END-IF
           EVALUATE CA-SCREEN
               WHEN 'SGNMAP'
                   PERFORM PROC-SIGNON
               WHEN 'MENMAP'
                   PERFORM PROC-MENU
               WHEN 'FLSMAP'
                   MOVE 'S' TO WS-PAGE-MODE
                   PERFORM SHOW-FLIGHTS
               WHEN 'SRCMAP'
                   PERFORM PROC-SEARCH
               WHEN 'BOKMAP'
                   PERFORM PROC-BOOK
               WHEN 'MNGMAP'
                   PERFORM PROC-MANAGE
               WHEN 'CGOMAP'
                   PERFORM PROC-CARGO
               WHEN 'OPSMAP'
                   PERFORM PROC-OPS
               WHEN 'FMTMAP'
                   PERFORM PROC-FMT
               WHEN 'PAXMAP'
                   PERFORM PROC-PAX
               WHEN 'PAXDTL'
                   PERFORM PROC-PAXDTL
               WHEN 'JRNMAP'
                   MOVE 'S' TO WS-PAGE-MODE
                   PERFORM SHOW-JOURNAL
               WHEN OTHER
                   PERFORM INIT-CA
                   MOVE 'Session lost. Sign on again.' TO WS-MSG
                   PERFORM SEND-SIGNON
           END-EVALUATE
           PERFORM DO-RETURN.
       DO-RETURN.
           EXEC CICS RETURN
               TRANSID('FLYL')
               COMMAREA(WS-CA)
               LENGTH(512)
           END-EXEC
           STOP RUN.
       EXIT-TO-SIGNON.
           PERFORM INIT-CA
           MOVE 'Signed off. Type FLYL to sign on again.'
               TO WS-MSG
           PERFORM SEND-SIGNON
           EXEC CICS RETURN
           END-EXEC
           STOP RUN.
       GO-BACK.
           EVALUATE CA-SCREEN
               WHEN 'PAXDTL'
                   PERFORM BACK-TO-PAX
               WHEN 'SGNMAP'
                   PERFORM EXIT-TO-SIGNON
               WHEN 'MENMAP'
                   PERFORM INIT-CA
                   MOVE 'Signed off.' TO WS-MSG
                   PERFORM SEND-SIGNON
               WHEN OTHER
                   MOVE 'N' TO CA-OFFOK
                   MOVE SPACES TO WS-MSG
                   PERFORM SEND-MENU
           END-EVALUATE.
       INIT-CA.
           MOVE SPACES TO WS-CA
           MOVE 'N' TO CA-OFFOK
           MOVE 0 TO CA-OFFFARE CA-PAX CA-SRPAX CA-JRKEY CA-JRPAGE.
       PROC-SIGNON.
           EXEC CICS RECEIVE
               MAP('SGNMAP')
               MAPSET('FLYMAP')
               INTO(SGNMAPI)
               RESP(WS-RESP)
           END-EXEC
           IF WS-RESP NOT = RC-NORMAL
               MOVE 'Sign-on map not received. Try again.'
                   TO WS-MSG
               PERFORM SEND-SIGNON
           ELSE
               MOVE SGCOMPI TO CA-COMP
               MOVE SGROLEI TO CA-ROLE
               MOVE SGUSERI TO CA-USER
               INSPECT CA-COMP CONVERTING WS-ALPHA-LOW
                   TO WS-ALPHA-HIGH
               INSPECT CA-ROLE CONVERTING WS-ALPHA-LOW
                   TO WS-ALPHA-HIGH
               INSPECT CA-USER CONVERTING WS-ALPHA-LOW
                   TO WS-ALPHA-HIGH
               IF CA-USER = SPACES
                   MOVE 'AGENT01' TO CA-USER
               END-IF
               EVALUATE TRUE
                   WHEN CA-COMP = 'FLYLO'
                      AND CA-ROLE = 'AGENT'
                       MOVE 'FLYLO_VALUE' TO CA-RULE
                       PERFORM SIGNON-OK
                   WHEN CA-COMP = 'DRAX'
                      AND CA-ROLE = 'OPERATOR'
                       MOVE 'DRAX_FREIGHT' TO CA-RULE
                       PERFORM SIGNON-OK
                   WHEN CA-COMP = 'ZORIN'
                      AND CA-ROLE = 'FORWARDER'
                       MOVE 'ZORIN_FWD' TO CA-RULE
                       PERFORM SIGNON-OK
                   WHEN CA-COMP NOT = 'FLYLO'
                      AND CA-COMP NOT = 'DRAX'
                      AND CA-COMP NOT = 'ZORIN'
                       MOVE SPACES TO WS-MSG
                       STRING 'DENY_COMPANY ' CA-COMP
                           DELIMITED BY SIZE INTO WS-MSG
                       END-STRING
                       PERFORM SEND-SIGNON
                   WHEN OTHER
                       MOVE SPACES TO WS-MSG
                       STRING 'DENY_ROLE ' CA-COMP '/' CA-ROLE
                           DELIMITED BY SIZE INTO WS-MSG
                       END-STRING
                       PERFORM SEND-SIGNON
               END-EVALUATE
           END-IF.
       SIGNON-OK.
           MOVE 'SIGNON' TO WS-JEV
           MOVE SPACES TO WS-JDET
           STRING CA-COMP '/' CA-ROLE '/' CA-RULE
               DELIMITED BY SIZE INTO WS-JDET
           END-STRING
           PERFORM JOURNAL-IT
           MOVE SPACES TO WS-MSG
           STRING 'Signed on ' CA-COMP '/' CA-ROLE
               ' ruleset ' CA-RULE
               DELIMITED BY SIZE INTO WS-MSG
           END-STRING
           PERFORM SEND-MENU.
       PROC-MENU.
           EXEC CICS RECEIVE
               MAP('MENMAP')
               MAPSET('FLYMAP')
               INTO(MENMAPI)
               RESP(WS-RESP)
           END-EXEC
           MOVE SPACES TO WS-NUM-X
           MOVE MNOPTI TO WS-NUM-X(8:2)
           PERFORM CONVERT-NUM
           IF WS-RESP = RC-NORMAL
               MOVE MNOPTI TO CA-MNOPT
           END-IF
           IF WS-RESP NOT = RC-NORMAL OR WS-NUM-OK NOT = 'Y'
               MOVE 'Selection: invalid - type 1 to 8, '
                   TO CA-MNSEL
               MOVE 'then press Enter'
                   TO CA-MNSEL(35:16)
               MOVE 'Option is 1 to 8' TO WS-MSG
               PERFORM SEND-MENU
           ELSE
               PERFORM SET-MENU-SELECTION
               EVALUATE WS-NUM-VAL
                   WHEN 1
                       MOVE 'F' TO WS-PAGE-MODE
                       PERFORM SHOW-FLIGHTS
                   WHEN 2
                       IF CA-COMP NOT = 'FLYLO'
                           MOVE SPACES TO WS-MSG
                           STRING 'DENY_COMPANY booking needs '
                               'FLYLO/AGENT'
                               DELIMITED BY SIZE INTO WS-MSG
                           END-STRING
                           PERFORM SEND-MENU
                       ELSE
                           IF CA-SRFROM = SPACES
                               MOVE 'SYD' TO CA-SRFROM
                               MOVE 'LON' TO CA-SRTO
                               MOVE 'FLYLO_VALUE' TO CA-SRRULE
                               MOVE 1 TO CA-SRPAX
                           END-IF
                           MOVE SPACES TO CA-OFFER WS-MSG
                           PERFORM SEND-SEARCH
                       END-IF
                   WHEN 3
                       IF CA-COMP NOT = 'FLYLO'
                           MOVE SPACES TO WS-MSG
                           STRING 'DENY_COMPANY manage needs '
                               'FLYLO/AGENT'
                               DELIMITED BY SIZE INTO WS-MSG
                           END-STRING
                           PERFORM SEND-MENU
                       ELSE
                           MOVE SPACES TO WS-RT-PNR WS-RT-LINE
                           MOVE 'D' TO WS-RT-ACT
                           MOVE SPACES TO WS-MSG
                           PERFORM SEND-MANAGE
                       END-IF
                   WHEN 4
                       MOVE SPACES TO WS-RT-CGLINE WS-MSG
                       PERFORM SEND-CARGO
                   WHEN 5
                       IF CA-COMP NOT = 'DRAX'
                          OR CA-ROLE NOT = 'OPERATOR'
                           MOVE SPACES TO WS-MSG
                           STRING 'DENY_OPERATOR_AUTHORITY '
                               'ops needs DRAX/OPERATOR'
                               DELIMITED BY SIZE INTO WS-MSG
                           END-STRING
                           PERFORM SEND-MENU
                       ELSE
                           MOVE SPACES TO WS-RT-OPLINE WS-MSG
                               WS-OP-ROWS
                           MOVE 0 TO WS-OP-ROW-COUNT
                           PERFORM SEND-OPS
                       END-IF
                   WHEN 6
                       MOVE 'F' TO WS-PAGE-MODE
                       PERFORM SHOW-JOURNAL
                   WHEN 7
                       IF CA-COMP = 'ZORIN'
                           MOVE SPACES TO WS-MSG
                           STRING 'DENY_COMPANY flight maint '
                               'is FLYLO or DRAX'
                               DELIMITED BY SIZE INTO WS-MSG
                           END-STRING
                           PERFORM SEND-MENU
                       ELSE
                           MOVE SPACES TO WS-RT-FMLINE WS-MSG
                           PERFORM SEND-FMT
                       END-IF
                   WHEN 8
                       IF CA-COMP NOT = 'FLYLO'
                           MOVE SPACES TO WS-MSG
                           STRING 'DENY_COMPANY passengers '
                               'need FLYLO/AGENT'
                               DELIMITED BY SIZE INTO WS-MSG
                           END-STRING
                           PERFORM SEND-MENU
                       ELSE
                           MOVE SPACES TO WS-RT-PXLINE WS-MSG
                           MOVE SPACES TO WS-RT-PXPNR
                               WS-RT-PXFLT WS-RT-PXNAME
                           MOVE 'D' TO WS-RT-PXACT
                           MOVE 'Y' TO WS-RT-PXCAB
                           PERFORM SEND-PAX
                       END-IF
                   WHEN OTHER
                       MOVE 'Option is 1 to 8' TO WS-MSG
                       PERFORM SEND-MENU
               END-EVALUATE
           END-IF.
       SET-MENU-SELECTION.
      *    The MENMAP selection line (MNSEL): what was
      *    selected, retained in the COMMAREA so it is
      *    still shown when the menu comes back (PF12,
      *    a denial, or an invalid option).
           EVALUATE WS-NUM-VAL
               WHEN 1
                   MOVE 'Selection: 1 Flights' TO CA-MNSEL
               WHEN 2
                   MOVE 'Selection: 2 Book (search then book)'
                       TO CA-MNSEL
               WHEN 3
                   MOVE 'Selection: 3 Manage booking'
                       TO CA-MNSEL
               WHEN 4
                   MOVE 'Selection: 4 Cargo' TO CA-MNSEL
               WHEN 5
                   MOVE 'Selection: 5 Ops (DRAX)' TO CA-MNSEL
               WHEN 6
                   MOVE 'Selection: 6 Journal' TO CA-MNSEL
               WHEN 7
                   MOVE 'Selection: 7 Flight maintenance'
                       TO CA-MNSEL
               WHEN 8
                   MOVE 'Selection: 8 Passenger maintenance'
                       TO CA-MNSEL
               WHEN OTHER
                   MOVE 'Selection: invalid - type 1 to 8, '
                       TO CA-MNSEL
                   MOVE 'then press Enter'
                       TO CA-MNSEL(35:16)
           END-EVALUATE.
       SHOW-FLIGHTS.
           EVALUATE WS-PAGE-MODE
               WHEN 'F'
                   MOVE SPACES TO WS-START-KEY WS-SKIP-KEY
               WHEN 'N'
                   MOVE CA-LISTKEY TO WS-START-KEY WS-SKIP-KEY
               WHEN OTHER
                   MOVE CA-PAGEKEY TO WS-START-KEY
                   MOVE SPACES TO WS-SKIP-KEY
           END-EVALUATE
           PERFORM VARYING WS-I FROM 1 BY 1 UNTIL WS-I > 12
               MOVE SPACES TO WS-ROW(WS-I)
           END-PERFORM
           MOVE 'FLIGHT   ROUTE   DEP  ARR  FARE(MINOR) CUR '
               TO WS-ROW(1)
           MOVE SPACES TO WS-ROW(1)
           STRING 'FLIGHT   ROUTE   DEP  ARR  FARE(MINOR) CUR '
               'SELL CAP  F STATUS     OPER'
               DELIMITED BY SIZE INTO WS-ROW(1)
           END-STRING
           MOVE 0 TO WS-COUNT
           MOVE WS-START-KEY TO FL-KEY
           EXEC CICS STARTBR
               FILE('FLIGHTS')
               RIDFLD(FL-KEY)
               GTEQ
               RESP(WS-RESP)
           END-EXEC
           IF WS-RESP NOT = RC-NORMAL
               MOVE 'No flights in FLIGHTS. Run FLLOAD first.'
                   TO WS-MSG
           ELSE
               MOVE 'N' TO WS-DONE
               PERFORM UNTIL WS-DONE = 'Y' OR WS-COUNT >= 11
                   EXEC CICS READNEXT
                       FILE('FLIGHTS')
                       INTO(FL-REC)
                       RIDFLD(FL-KEY)
                       RESP(WS-RESP)
                   END-EXEC
                   IF WS-RESP NOT = RC-NORMAL
                       MOVE 'Y' TO WS-DONE
                   ELSE
                       IF FL-KEY = WS-SKIP-KEY
                          AND WS-SKIP-KEY NOT = SPACES
                           CONTINUE
                       ELSE
                           ADD 1 TO WS-COUNT
                           IF WS-COUNT = 1
                               MOVE FL-KEY TO CA-PAGEKEY
                           END-IF
                           MOVE FL-KEY TO CA-LISTKEY
                           PERFORM BUILD-FL-LINE
                           COMPUTE WS-I = WS-COUNT + 1
                           MOVE WS-FL-LINE TO WS-ROW(WS-I)
                       END-IF
                   END-IF
               END-PERFORM
               EXEC CICS ENDBR
                   FILE('FLIGHTS')
                   RESP(WS-RESP)
               END-EXEC
               MOVE WS-COUNT TO WS-COUNT-ED
               MOVE SPACES TO WS-MSG
               STRING WS-COUNT-ED
                   ' flights shown. PF7 first, PF8 next page.'
                   DELIMITED BY SIZE INTO WS-MSG
               END-STRING
           END-IF
           PERFORM SEND-FLIST.
       SHOW-JOURNAL.
           EVALUATE WS-PAGE-MODE
               WHEN 'F'
                   MOVE 0 TO WS-JR-START WS-JR-SKIP
               WHEN 'N'
                   MOVE CA-JRKEY TO WS-JR-START WS-JR-SKIP
               WHEN OTHER
                   MOVE CA-JRPAGE TO WS-JR-START
                   MOVE 0 TO WS-JR-SKIP
           END-EVALUATE
           PERFORM VARYING WS-I FROM 1 BY 1 UNTIL WS-I > 12
               MOVE SPACES TO WS-ROW(WS-I)
           END-PERFORM
           MOVE SPACES TO WS-ROW(1)
           STRING 'SEQ       EVENT                '
               'DETAIL'
               DELIMITED BY SIZE INTO WS-ROW(1)
           END-STRING
           MOVE 0 TO WS-COUNT
           MOVE WS-JR-START TO JR-KEY
           EXEC CICS STARTBR
               FILE('JOURNAL')
               RIDFLD(JR-KEY)
               GTEQ
               RESP(WS-RESP)
           END-EXEC
           IF WS-RESP NOT = RC-NORMAL
               MOVE 'Journal is empty.' TO WS-MSG
           ELSE
               MOVE 'N' TO WS-DONE
               PERFORM UNTIL WS-DONE = 'Y' OR WS-COUNT >= 11
                   EXEC CICS READNEXT
                       FILE('JOURNAL')
                       INTO(JR-REC)
                       RIDFLD(JR-KEY)
                       RESP(WS-RESP)
                   END-EXEC
                   IF WS-RESP NOT = RC-NORMAL
                       MOVE 'Y' TO WS-DONE
                   ELSE
                       IF JR-KEY = WS-JR-SKIP
                          AND WS-JR-SKIP NOT = 0
                           CONTINUE
                       ELSE
                           ADD 1 TO WS-COUNT
                           IF WS-COUNT = 1
                               MOVE JR-KEY TO CA-JRPAGE
                           END-IF
                           MOVE JR-KEY TO CA-JRKEY
                           COMPUTE WS-I = WS-COUNT + 1
                           MOVE SPACES TO WS-ROW(WS-I)
                           STRING JR-KEY ' ' JR-EVENT ' '
                               JR-DETAIL(1:45)
                               DELIMITED BY SIZE
                               INTO WS-ROW(WS-I)
                           END-STRING
                       END-IF
                   END-IF
               END-PERFORM
               EXEC CICS ENDBR
                   FILE('JOURNAL')
                   RESP(WS-RESP)
               END-EXEC
               MOVE WS-COUNT TO WS-COUNT-ED
               MOVE SPACES TO WS-MSG
               STRING WS-COUNT-ED
                   ' journal rows. PF7 first, PF8 next page.'
                   DELIMITED BY SIZE INTO WS-MSG
               END-STRING
           END-IF
           PERFORM SEND-JLIST.
       PROC-SEARCH.
           EXEC CICS RECEIVE
               MAP('SRCMAP')
               MAPSET('FLYMAP')
               INTO(SRCMAPI)
               RESP(WS-RESP)
           END-EXEC
           MOVE SRFROMI TO CA-SRFROM
           MOVE SRTOI TO CA-SRTO
           MOVE SRRULEI TO CA-SRRULE
           INSPECT CA-SRFROM CONVERTING WS-ALPHA-LOW
               TO WS-ALPHA-HIGH
           INSPECT CA-SRTO CONVERTING WS-ALPHA-LOW
               TO WS-ALPHA-HIGH
           INSPECT CA-SRRULE CONVERTING WS-ALPHA-LOW
               TO WS-ALPHA-HIGH
           MOVE SPACES TO WS-NUM-X
           MOVE SRPAXI TO WS-NUM-X(8:2)
           PERFORM CONVERT-NUM
           IF WS-NUM-OK = 'Y'
               MOVE WS-NUM-VAL TO CA-SRPAX
           ELSE
               MOVE 0 TO CA-SRPAX
           END-IF
           MOVE 'Y' TO WS-OK
           IF CA-COMP NOT = 'FLYLO'
               MOVE 'N' TO WS-OK
               MOVE SPACES TO WS-MSG
               STRING 'DENY_COMPANY booking needs FLYLO/AGENT'
                   DELIMITED BY SIZE INTO WS-MSG
               END-STRING
           END-IF
      *    Enter again with the search unchanged books the
      *    pinned offer; any change re-searches.
           IF WS-OK = 'Y' AND CA-OFFOK = 'Y'
              AND CA-SRFROM = CA-OFFROM
              AND CA-SRTO = CA-OFFTO
              AND CA-SRRULE = CA-OFFRULE
              AND CA-SRPAX = CA-PAX
               MOVE 'Offer pinned, never re-priced. Book it.'
                   TO WS-MSG
               PERFORM SEND-BOOK
               MOVE 'N' TO WS-OK
           END-IF
           IF WS-OK = 'Y'
               MOVE 'N' TO CA-OFFOK
               MOVE SPACES TO CA-OFFER
               IF CA-SRFROM = SPACES OR CA-SRTO = SPACES
                  OR CA-SRPAX < 1 OR CA-SRPAX > 9
                   MOVE 'From, to and 1 to 9 passengers needed'
                       TO WS-MSG
               ELSE
                   IF CA-SRRULE(1:6) NOT = 'FLYLO_'
                       MOVE SPACES TO WS-MSG
                       STRING 'DENY_COMPANY ' CA-COMP
                           ' cannot use ' CA-SRRULE
                           DELIMITED BY SIZE INTO WS-MSG
                       END-STRING
                   ELSE
                       IF CA-SRRULE NOT = 'FLYLO_VALUE'
                          AND CA-SRRULE NOT = 'FLYLO_LIGHT'
                           MOVE SPACES TO WS-MSG
                           STRING 'Ruleset is FLYLO_VALUE or '
                               'FLYLO_LIGHT'
                               DELIMITED BY SIZE INTO WS-MSG
                           END-STRING
                       ELSE
                           PERFORM SEARCH-ROUTE
                       END-IF
                   END-IF
               END-IF
               PERFORM SEND-SEARCH
           END-IF.
       SEARCH-ROUTE.
           MOVE CA-SRFROM TO CA-OFFROM
           MOVE CA-SRTO TO CA-OFFTO
           MOVE CA-SRRULE TO CA-OFFRULE
           MOVE CA-SRPAX TO CA-PAX
           IF CA-SRFROM = 'SYD' AND CA-SRTO = 'LON'
               IF CA-SRRULE = 'FLYLO_LIGHT'
                   MOVE 'SYD-LON FLYLO_LIGHT: ZERO_THROUGH_FARES'
                       TO CA-OFFER
                   MOVE SPACES TO WS-MSG
                   STRING 'No through fare under FLYLO_LIGHT; '
                       'nothing booked'
                       DELIMITED BY SIZE INTO WS-MSG
                   END-STRING
               ELSE
                   MOVE 'FL1001' TO CA-OFF1
                   MOVE 'FL1002' TO CA-OFF2
                   MOVE 245000 TO CA-OFFFARE
                   MOVE 'Y' TO CA-OFFOK
                   MOVE SPACES TO CA-OFFER
                   STRING 'FL1001 SYD-HKG + FL1002 HKG-LON '
                       '245000 AUD FLYLO_VALUE-SYDLON-001 '
                       'bag FLYLO_VALUE_BG1'
                       DELIMITED BY SIZE INTO CA-OFFER
                   END-STRING
                   MOVE SPACES TO WS-MSG
                   STRING 'Offer pinned, never re-priced. '
                       'Enter again to book.'
                       DELIMITED BY SIZE INTO WS-MSG
                   END-STRING
               END-IF
           ELSE
               PERFORM SEARCH-DIRECT
           END-IF.
       SEARCH-DIRECT.
           MOVE SPACES TO CA-OFF1 CA-OFF2
           MOVE SPACES TO FL-KEY
           EXEC CICS STARTBR
               FILE('FLIGHTS')
               RIDFLD(FL-KEY)
               GTEQ
               RESP(WS-RESP)
           END-EXEC
           MOVE 'N' TO WS-DONE
           IF WS-RESP NOT = RC-NORMAL
               MOVE 'Y' TO WS-DONE
           END-IF
           PERFORM UNTIL WS-DONE = 'Y'
               EXEC CICS READNEXT
                   FILE('FLIGHTS')
                   INTO(FL-REC)
                   RIDFLD(FL-KEY)
                   RESP(WS-RESP)
               END-EXEC
               IF WS-RESP NOT = RC-NORMAL
                   MOVE 'Y' TO WS-DONE
               ELSE
                   IF FL-FROM = CA-SRFROM
                      AND FL-TO = CA-SRTO
                      AND FL-OPER = 'FLYLO'
                       MOVE FL-KEY TO CA-OFF1
                       MOVE FL-FARE TO CA-OFFFARE
                       MOVE 'Y' TO CA-OFFOK
                       MOVE 'Y' TO WS-DONE
                   END-IF
               END-IF
           END-PERFORM
           EXEC CICS ENDBR
               FILE('FLIGHTS')
               RESP(WS-RESP)
           END-EXEC
           IF CA-OFFOK = 'Y'
               MOVE CA-OFFFARE TO WS-FARE-ED
               MOVE SPACES TO CA-OFFER
               STRING CA-OFF1 ' ' CA-OFFROM '-' CA-OFFTO ' '
                   WS-FARE-ED ' AUD ' CA-OFFRULE
                   DELIMITED BY SIZE INTO CA-OFFER
               END-STRING
               MOVE SPACES TO WS-MSG
               STRING 'Offer pinned, never re-priced. '
                   'Enter again to book.'
                   DELIMITED BY SIZE INTO WS-MSG
               END-STRING
           ELSE
               MOVE SPACES TO WS-MSG
               STRING 'No FLYLO flight ' CA-SRFROM '-'
                   CA-SRTO ' in FLIGHTS'
                   DELIMITED BY SIZE INTO WS-MSG
               END-STRING
           END-IF.
       PROC-BOOK.
           EXEC CICS RECEIVE
               MAP('BOKMAP')
               MAPSET('FLYMAP')
               INTO(BOKMAPI)
               RESP(WS-RESP)
           END-EXEC
           MOVE BKNAMEI TO WS-RT-BKNAME
           MOVE BKCABI TO WS-RT-BKCAB
           INSPECT WS-RT-BKCAB CONVERTING WS-ALPHA-LOW
               TO WS-ALPHA-HIGH
           INSPECT BKACCI CONVERTING WS-ALPHA-LOW
               TO WS-ALPHA-HIGH
           INSPECT BKCONFI CONVERTING WS-ALPHA-LOW
               TO WS-ALPHA-HIGH
           IF WS-RT-BKCAB = SPACES
               MOVE 'Y' TO WS-RT-BKCAB
           END-IF
           MOVE 'Y' TO WS-OK
           IF CA-OFFOK NOT = 'Y'
               MOVE 'N' TO WS-OK
               MOVE 'No offer: search first' TO WS-MSG
           END-IF
           IF WS-OK = 'Y'
              AND (WS-RT-BKNAME = SPACES OR BKTOKENI = SPACES
              OR BKACCI NOT = 'Y' OR BKCONFI NOT = 'Y')
               MOVE 'N' TO WS-OK
               MOVE SPACES TO WS-MSG
               STRING 'Name, token, accept COC-2027.1 and '
                   'confirm Y are required'
                   DELIMITED BY SIZE INTO WS-MSG
               END-STRING
           END-IF
           IF WS-OK = 'Y'
              AND WS-RT-BKCAB NOT = 'F'
              AND WS-RT-BKCAB NOT = 'Y'
               MOVE 'N' TO WS-OK
               MOVE 'Cabin is F or Y' TO WS-MSG
           END-IF
           IF WS-OK = 'Y'
               PERFORM ENQ-BOOKING
               PERFORM CHECK-LEG-SEATS
           END-IF
           IF WS-OK = 'Y'
               PERFORM NEXT-BK-SEQ
               COMPUTE WS-TOTAL-FARE = CA-OFFFARE * CA-PAX
               IF WS-RT-BKCAB = 'F'
                   COMPUTE WS-TOTAL-FARE = WS-TOTAL-FARE * 3
               END-IF
               PERFORM WRITE-BOOKING
           END-IF
           IF WS-OK = 'Y'
               MOVE CA-OFF1 TO WS-SV-FLT
               MOVE CA-PAX TO WS-SV-PAX
               MOVE WS-RT-BKCAB TO WS-SV-CABIN
               PERFORM DECREMENT-LEG
               IF CA-OFF2 NOT = SPACES
                   MOVE CA-OFF2 TO WS-SV-FLT
                   PERFORM DECREMENT-LEG
               END-IF
               MOVE 'BOOK' TO WS-JEV
               MOVE SPACES TO WS-JDET
               STRING BK-KEY ' ' CA-OFF1 ' ' CA-OFF2 ' '
                   WS-TOTAL-FARE ' AUD ' WS-RT-BKNAME(1:15)
                   DELIMITED BY SIZE INTO WS-JDET
               END-STRING
               PERFORM JOURNAL-IT
               MOVE WS-TOTAL-FARE TO WS-FARE-ED
               MOVE SPACES TO WS-MSG
               STRING 'CONFIRMED ' BK-KEY ' fare' WS-FARE-ED
                   ' AUD capture-only, revenue deferred'
                   DELIMITED BY SIZE INTO WS-MSG
               END-STRING
               MOVE 'N' TO CA-OFFOK
           END-IF
           PERFORM DEQ-BOOKING
           PERFORM SEND-BOOK.
       CHECK-LEG-SEATS.
      *    Each leg must fit inside capacity+overlimit
      *    counting active passengers already booked
      *    (CHECK-ONE-LEG), not merely inside the
      *    sellable-seats counter.
           MOVE WS-RT-BKCAB TO WS-CHK-CABIN
           MOVE CA-PAX TO WS-CHK-PAX
           MOVE CA-OFF1 TO WS-CHK-FLT
           PERFORM CHECK-ONE-LEG
           IF WS-OK = 'Y' AND CA-OFF2 NOT = SPACES
               MOVE CA-OFF2 TO WS-CHK-FLT
               PERFORM CHECK-ONE-LEG
           END-IF.
       WRITE-BOOKING.
           MOVE 0 TO WS-TRIES
           MOVE RC-DUPREC TO WS-RESP
           PERFORM UNTIL WS-RESP NOT = RC-DUPREC
                      OR WS-TRIES >= 100
               ADD 1 TO WS-TRIES
               MOVE SPACES TO BK-REC
               MOVE WS-NEXTSEQ TO WS-SEQ5-ED
               STRING 'PNR' WS-SEQ5-ED
                   DELIMITED BY SIZE INTO BK-KEY
               END-STRING
               MOVE CA-OFF1 TO BK-FLT
               MOVE CA-OFF2 TO BK-FLT2
               MOVE WS-RT-BKNAME TO BK-NAME
               MOVE CA-PAX TO BK-PAX
               MOVE 'FLYLO' TO BK-COMPANY
               MOVE CA-OFFRULE TO BK-RULE
               MOVE WS-TOTAL-FARE TO BK-FARE
               MOVE 'AUD' TO BK-CUR
               MOVE 'CONFIRMED' TO BK-STATUS
               MOVE 0 TO BK-BAG BK-COMP
               MOVE 'N' TO BK-CHECKED BK-BOARDED
               MOVE WS-RT-BKCAB TO BK-CABIN
               MOVE SPACES TO BK-SEAT
               MOVE WS-NEXTSEQ TO BK-SEQ
               EXEC CICS WRITE
                   FILE('BOOKINGS')
                   FROM(BK-REC)
                   RIDFLD(BK-KEY)
                   RESP(WS-RESP)
               END-EXEC
               IF WS-RESP = RC-DUPREC
                   ADD 1 TO WS-NEXTSEQ
               END-IF
           END-PERFORM
           IF WS-RESP NOT = RC-NORMAL
               MOVE 'N' TO WS-OK
               MOVE WS-RESP TO WS-COUNT-ED
               MOVE SPACES TO WS-MSG
               STRING 'Booking write failed, CICS resp'
                   WS-COUNT-ED
                   DELIMITED BY SIZE INTO WS-MSG
               END-STRING
           END-IF.
       NEXT-BK-SEQ.
           MOVE 0 TO WS-MAXSEQ
           MOVE SPACES TO BK-KEY
           EXEC CICS STARTBR
               FILE('BOOKINGS')
               RIDFLD(BK-KEY)
               GTEQ
               RESP(WS-RESP)
           END-EXEC
           MOVE 'N' TO WS-DONE
           IF WS-RESP NOT = RC-NORMAL
               MOVE 'Y' TO WS-DONE
           END-IF
           PERFORM UNTIL WS-DONE = 'Y'
               EXEC CICS READNEXT
                   FILE('BOOKINGS')
                   INTO(BK-REC)
                   RIDFLD(BK-KEY)
                   RESP(WS-RESP)
               END-EXEC
               IF WS-RESP NOT = RC-NORMAL
                   MOVE 'Y' TO WS-DONE
               ELSE
                   IF BK-SEQ > WS-MAXSEQ
                       MOVE BK-SEQ TO WS-MAXSEQ
                   END-IF
               END-IF
           END-PERFORM
           EXEC CICS ENDBR
               FILE('BOOKINGS')
               RESP(WS-RESP)
           END-EXEC
           COMPUTE WS-NEXTSEQ = WS-MAXSEQ + 1.
       DECREMENT-LEG.
           MOVE WS-SV-FLT TO FL-KEY
           EXEC CICS READ
               FILE('FLIGHTS')
               INTO(FL-REC)
               RIDFLD(FL-KEY)
               UPDATE
               RESP(WS-RESP)
           END-EXEC
           IF WS-RESP = RC-NORMAL
               IF FL-SEATS >= WS-SV-PAX
                   SUBTRACT WS-SV-PAX FROM FL-SEATS
               ELSE
                   MOVE 0 TO FL-SEATS
               END-IF
               IF WS-SV-CABIN = 'F'
                   IF FL-FSEATS >= WS-SV-PAX
                       SUBTRACT WS-SV-PAX FROM FL-FSEATS
                   ELSE
                       MOVE 0 TO FL-FSEATS
                   END-IF
               END-IF
               EXEC CICS REWRITE
                   FILE('FLIGHTS')
                   FROM(FL-REC)
                   RESP(WS-RESP)
               END-EXEC
           END-IF.
       FREE-INVENTORY.
           IF WS-SV-FLT NOT = SPACES
               PERFORM FREE-ONE-LEG
           END-IF
           IF WS-SV-FLT2 NOT = SPACES
               MOVE WS-SV-FLT2 TO WS-SV-FLT
               PERFORM FREE-ONE-LEG
           END-IF.
       FREE-ONE-LEG.
           MOVE WS-SV-FLT TO FL-KEY
           EXEC CICS READ
               FILE('FLIGHTS')
               INTO(FL-REC)
               RIDFLD(FL-KEY)
               UPDATE
               RESP(WS-RESP)
           END-EXEC
           IF WS-RESP = RC-NORMAL
               COMPUTE WS-COUNT = FL-SEATS + WS-SV-PAX
               COMPUTE WS-SELL-LIMIT = FL-CAP + FL-OVER
               IF WS-SELL-LIMIT > 999
                   MOVE 999 TO WS-SELL-LIMIT
               END-IF
               IF WS-COUNT > WS-SELL-LIMIT
                   MOVE WS-SELL-LIMIT TO FL-SEATS
               ELSE
                   MOVE WS-COUNT TO FL-SEATS
               END-IF
               IF WS-SV-CABIN = 'F'
                   COMPUTE WS-COUNT = FL-FSEATS + WS-SV-PAX
                   IF WS-COUNT > 99
                       MOVE 99 TO FL-FSEATS
                   ELSE
                       MOVE WS-COUNT TO FL-FSEATS
                   END-IF
               END-IF
               EXEC CICS REWRITE
                   FILE('FLIGHTS')
                   FROM(FL-REC)
                   RESP(WS-RESP)
               END-EXEC
           END-IF.
       PROC-MANAGE.
           EXEC CICS RECEIVE
               MAP('MNGMAP')
               MAPSET('FLYMAP')
               INTO(MNGMAPI)
               RESP(WS-RESP)
           END-EXEC
           MOVE MGPNRI TO WS-RT-PNR
           MOVE MGACTI TO WS-RT-ACT
           MOVE MGBAGGI TO WS-RT-BAG
           MOVE MGWAIVI TO WS-RT-WAIV
           MOVE MGSEATI TO WS-RT-SEAT
           INSPECT WS-RT-PNR CONVERTING WS-ALPHA-LOW
               TO WS-ALPHA-HIGH
           INSPECT WS-RT-ACT CONVERTING WS-ALPHA-LOW
               TO WS-ALPHA-HIGH
           INSPECT WS-RT-WAIV CONVERTING WS-ALPHA-LOW
               TO WS-ALPHA-HIGH
           INSPECT WS-RT-SEAT CONVERTING WS-ALPHA-LOW
               TO WS-ALPHA-HIGH
           PERFORM ENQ-BOOKING
           MOVE 'Y' TO WS-OK
           IF CA-COMP NOT = 'FLYLO'
               MOVE 'N' TO WS-OK
               MOVE SPACES TO WS-MSG
               STRING 'DENY_COMPANY manage needs FLYLO/AGENT'
                   DELIMITED BY SIZE INTO WS-MSG
               END-STRING
           END-IF
           IF WS-OK = 'Y'
               MOVE WS-RT-PNR TO BK-KEY
               EXEC CICS READ
                   FILE('BOOKINGS')
                   INTO(BK-REC)
                   RIDFLD(BK-KEY)
                   RESP(WS-RESP)
               END-EXEC
               IF WS-RESP NOT = RC-NORMAL
                   MOVE 'N' TO WS-OK
                   MOVE SPACES TO WS-RT-LINE
                   MOVE SPACES TO WS-MSG
                   STRING 'PNR ' WS-RT-PNR
                       ' not in BOOKINGS'
                       DELIMITED BY SIZE INTO WS-MSG
                   END-STRING
               END-IF
           END-IF
           IF WS-OK = 'Y'
               EVALUATE WS-RT-ACT
                   WHEN 'D'
                       MOVE 'Displayed from BOOKINGS' TO WS-MSG
                   WHEN 'C'
                       PERFORM MG-CHECKIN
                   WHEN 'B'
                       PERFORM MG-BOARD
                   WHEN 'G'
                       PERFORM MG-BAG
                   WHEN 'X'
                       PERFORM MG-CANCEL
                   WHEN 'W'
                       PERFORM MG-DOWNGRADE
                   WHEN 'S'
                       PERFORM MG-SEAT
                   WHEN 'R'
                       PERFORM MG-REMOVE
                   WHEN 'V'
                       PERFORM MG-VOLUNTEER
                   WHEN OTHER
                       MOVE 'Action is D C B G X W S R or V'
                           TO WS-MSG
               END-EVALUATE
               IF WS-RT-ACT NOT = 'R'
                   PERFORM BUILD-BK-LINE
                   MOVE WS-BK-LINE TO WS-RT-LINE
               END-IF
           END-IF
           PERFORM DEQ-BOOKING
           PERFORM SEND-MANAGE.
       REWRITE-BOOKING.
      *    BK-REC holds the new image; re-read for update,
      *    then put the new image back and rewrite it.
           MOVE BK-REC TO WS-BK-BUF
           MOVE BK-KEY TO WS-SV-PNR
           EXEC CICS READ
               FILE('BOOKINGS')
               INTO(BK-REC)
               RIDFLD(BK-KEY)
               UPDATE
               RESP(WS-RESP)
           END-EXEC
           MOVE WS-BK-BUF TO BK-REC
           IF WS-RESP = RC-NORMAL
               EXEC CICS REWRITE
                   FILE('BOOKINGS')
                   FROM(BK-REC)
                   RESP(WS-RESP)
               END-EXEC
           END-IF.
       MG-CHECKIN.
           IF BK-STATUS = 'CANCELLED'
              OR BK-STATUS = 'BUMPED'
               MOVE SPACES TO WS-MSG
               STRING 'REJECT_' BK-STATUS ' ' BK-KEY
                   DELIMITED BY SIZE INTO WS-MSG
               END-STRING
           ELSE
               IF BK-CHECKED = 'Y'
                   MOVE SPACES TO WS-MSG
                   STRING 'REJECT_SEQUENCE already checked '
                       'in ' BK-KEY
                       DELIMITED BY SIZE INTO WS-MSG
                   END-STRING
               ELSE
                   MOVE 'Y' TO BK-CHECKED
                   MOVE 'CHECKEDIN' TO BK-STATUS
                   PERFORM REWRITE-BOOKING
                   MOVE 'CHECKIN' TO WS-JEV
                   MOVE BK-KEY TO WS-JDET
                   PERFORM JOURNAL-IT
                   MOVE SPACES TO WS-MSG
                   STRING 'CHECKEDIN ' BK-KEY
                       DELIMITED BY SIZE INTO WS-MSG
                   END-STRING
               END-IF
           END-IF.
       MG-BOARD.
           IF BK-STATUS = 'CANCELLED'
              OR BK-STATUS = 'BUMPED'
               MOVE SPACES TO WS-MSG
               STRING 'REJECT_' BK-STATUS ' ' BK-KEY
                   DELIMITED BY SIZE INTO WS-MSG
               END-STRING
           ELSE
               IF BK-BOARDED = 'Y'
                   MOVE SPACES TO WS-MSG
                   STRING 'REJECT_SEQUENCE already boarded '
                       BK-KEY
                       DELIMITED BY SIZE INTO WS-MSG
                   END-STRING
               ELSE
                   IF BK-CHECKED NOT = 'Y'
                      AND WS-RT-WAIV = 'FULLRACK_FIRST'
                      AND BK-RULE = 'FLYLO_VALUE'
                       MOVE 'Y' TO BK-CHECKED BK-BOARDED
                       MOVE 'BOARDED' TO BK-STATUS
                       PERFORM REWRITE-BOOKING
                       MOVE 'BOARD' TO WS-JEV
                       MOVE SPACES TO WS-JDET
                       STRING BK-KEY
                           ' waiver FULLRACK_FIRST'
                           DELIMITED BY SIZE INTO WS-JDET
                       END-STRING
                       PERFORM JOURNAL-IT
                       MOVE SPACES TO WS-MSG
                       STRING 'ALLOW_BOARD waiver '
                           'FULLRACK_FIRST ' BK-KEY
                           DELIMITED BY SIZE INTO WS-MSG
                       END-STRING
                   ELSE
                       IF BK-CHECKED NOT = 'Y'
                           MOVE SPACES TO WS-MSG
                           STRING 'REJECT_SEQUENCE prior '
                               'coupon OPEN ' BK-KEY
                               DELIMITED BY SIZE INTO WS-MSG
                           END-STRING
                       ELSE
                           MOVE 'Y' TO BK-BOARDED
                           MOVE 'BOARDED' TO BK-STATUS
                           PERFORM REWRITE-BOOKING
                           MOVE 'BOARD' TO WS-JEV
                           MOVE BK-KEY TO WS-JDET
                           PERFORM JOURNAL-IT
                           MOVE SPACES TO WS-MSG
                           STRING 'BOARDED ' BK-KEY
                               DELIMITED BY SIZE INTO WS-MSG
                           END-STRING
                       END-IF
                   END-IF
               END-IF
           END-IF.
       MG-BAG.
           MOVE SPACES TO WS-NUM-X
           MOVE WS-RT-BAG TO WS-NUM-X(5:5)
           PERFORM CONVERT-NUM
           IF BK-STATUS = 'CANCELLED'
              OR BK-STATUS = 'BUMPED'
               MOVE SPACES TO WS-MSG
               STRING 'REJECT_' BK-STATUS ' ' BK-KEY
                   DELIMITED BY SIZE INTO WS-MSG
               END-STRING
           ELSE
               IF WS-NUM-OK NOT = 'Y'
                   MOVE 'Bag weight grams is numeric'
                       TO WS-MSG
               ELSE
                   IF BK-RULE = 'FLYLO_VALUE'
                      AND WS-NUM-VAL > 23000
                       MOVE SPACES TO WS-MSG
                       STRING 'REJECT_INCLUDED_PIECE_'
                           'OVERWEIGHT limit 23000g'
                           DELIMITED BY SIZE INTO WS-MSG
                       END-STRING
                   ELSE
                       MOVE WS-NUM-VAL TO BK-BAG
                       PERFORM REWRITE-BOOKING
                       MOVE 'BAG' TO WS-JEV
                       IF BK-RULE = 'FLYLO_LIGHT'
                           MOVE SPACES TO WS-JDET
                           STRING BK-KEY ' ' WS-NUM-VAL
                               'g excess 7000 AUD'
                               DELIMITED BY SIZE INTO WS-JDET
                           END-STRING
                           PERFORM JOURNAL-IT
                           MOVE SPACES TO WS-MSG
                           STRING 'BAG ACCEPT excess charge '
                               '7000 AUD FLYLO_LIGHT_BG0'
                               DELIMITED BY SIZE INTO WS-MSG
                           END-STRING
                       ELSE
                           MOVE SPACES TO WS-JDET
                           STRING BK-KEY ' ' WS-NUM-VAL
                               'g included'
                               DELIMITED BY SIZE INTO WS-JDET
                           END-STRING
                           PERFORM JOURNAL-IT
                           MOVE SPACES TO WS-MSG
                           STRING 'BAG ACCEPT included '
                               'FLYLO_VALUE_BG1'
                               DELIMITED BY SIZE INTO WS-MSG
                           END-STRING
                       END-IF
                   END-IF
               END-IF
           END-IF.
       MG-CANCEL.
           IF BK-STATUS = 'CANCELLED'
               MOVE SPACES TO WS-MSG
               STRING 'REJECT_CANCELLED ' BK-KEY
                   DELIMITED BY SIZE INTO WS-MSG
               END-STRING
           ELSE
               MOVE BK-FLT TO WS-SV-FLT
               MOVE BK-FLT2 TO WS-SV-FLT2
               MOVE BK-CABIN TO WS-SV-CABIN
               MOVE BK-PAX TO WS-SV-PAX
               MOVE BK-STATUS TO WS-SV-STATUS
               MOVE 'CANCELLED' TO BK-STATUS
               MOVE SPACES TO BK-SEAT
               PERFORM REWRITE-BOOKING
               IF WS-SV-STATUS NOT = 'BUMPED'
                   PERFORM FREE-INVENTORY
               END-IF
               MOVE 'CANCEL' TO WS-JEV
               MOVE BK-KEY TO WS-JDET
               PERFORM JOURNAL-IT
               MOVE SPACES TO WS-MSG
               STRING 'CANCELLED ' BK-KEY
                   DELIMITED BY SIZE INTO WS-MSG
               END-STRING
           END-IF.
       MG-DOWNGRADE.
           IF BK-CABIN NOT = 'F'
               MOVE SPACES TO WS-MSG
               STRING 'REJECT_NOT_FIRST ' BK-KEY
                   ' cabin is ' BK-CABIN
                   DELIMITED BY SIZE INTO WS-MSG
               END-STRING
           ELSE
               IF BK-STATUS = 'CANCELLED'
                  OR BK-STATUS = 'BUMPED'
                   MOVE SPACES TO WS-MSG
                   STRING 'REJECT_' BK-STATUS ' ' BK-KEY
                       DELIMITED BY SIZE INTO WS-MSG
                   END-STRING
               ELSE
      *            F fare is 3x Y fare, so compensation for
      *            F->Y is 2/3 of the fare paid.
                   COMPUTE WS-COMP-AMT = BK-FARE * 2 / 3
                   COMPUTE BK-FARE = BK-FARE / 3
                   ADD WS-COMP-AMT TO BK-COMP
                   MOVE 'Y' TO BK-CABIN
                   MOVE BK-FLT TO WS-SV-FLT
                   MOVE BK-FLT2 TO WS-SV-FLT2
                   MOVE BK-PAX TO WS-SV-PAX
                   PERFORM REWRITE-BOOKING
                   PERFORM FREE-FIRST
                   MOVE 'DOWNGRADE' TO WS-JEV
                   MOVE SPACES TO WS-JDET
                   STRING BK-KEY ' comp ' WS-COMP-AMT
                       ' fare now ' BK-FARE
                       DELIMITED BY SIZE INTO WS-JDET
                   END-STRING
                   PERFORM JOURNAL-IT
                   MOVE WS-COMP-AMT TO WS-COMP-ED
                   MOVE SPACES TO WS-MSG
                   STRING 'DOWNGRADED ' BK-KEY
                       ' compensation' WS-COMP-ED ' AUD'
                       DELIMITED BY SIZE INTO WS-MSG
                   END-STRING
               END-IF
           END-IF.
       FREE-FIRST.
           IF WS-SV-FLT NOT = SPACES
               PERFORM FREE-FIRST-LEG
           END-IF
           IF WS-SV-FLT2 NOT = SPACES
               MOVE WS-SV-FLT2 TO WS-SV-FLT
               PERFORM FREE-FIRST-LEG
           END-IF.
       FREE-FIRST-LEG.
           MOVE WS-SV-FLT TO FL-KEY
           EXEC CICS READ
               FILE('FLIGHTS')
               INTO(FL-REC)
               RIDFLD(FL-KEY)
               UPDATE
               RESP(WS-RESP)
           END-EXEC
           IF WS-RESP = RC-NORMAL
               COMPUTE WS-COUNT = FL-FSEATS + WS-SV-PAX
               IF WS-COUNT > 99
                   MOVE 99 TO FL-FSEATS
               ELSE
                   MOVE WS-COUNT TO FL-FSEATS
               END-IF
               EXEC CICS REWRITE
                   FILE('FLIGHTS')
                   FROM(FL-REC)
                   RESP(WS-RESP)
               END-EXEC
           END-IF.
       MG-SEAT.
      *    Seat assignment (first leg) is unique per
      *    flight across active BOOKINGS and active
      *    PASSENGERS. Seats are canonicalised first, so
      *    012A and 12A are the same seat.
           IF BK-STATUS = 'CANCELLED'
              OR BK-STATUS = 'BUMPED'
               MOVE SPACES TO WS-MSG
               STRING 'REJECT_' BK-STATUS ' ' BK-KEY
                   DELIMITED BY SIZE INTO WS-MSG
               END-STRING
           ELSE
               MOVE WS-RT-SEAT TO WS-SEAT-IN
               PERFORM CANON-SEAT
               MOVE WS-SEAT-CANON TO WS-RT-SEAT
               IF WS-SEAT-OK NOT = 'Y'
                   MOVE 'Seat is like 12A (row 1-99, A-Z)'
                       TO WS-MSG
               ELSE
                   MOVE BK-KEY TO WS-SV-PNR
                   MOVE BK-FLT TO WS-SV-FLT
                   MOVE 'N' TO WS-SEAT-TAKEN
                   MOVE SPACES TO BK-KEY
                   EXEC CICS STARTBR
                       FILE('BOOKINGS')
                       RIDFLD(BK-KEY)
                       GTEQ
                       RESP(WS-RESP)
                   END-EXEC
                   MOVE 'N' TO WS-DONE
                   IF WS-RESP NOT = RC-NORMAL
                       MOVE 'Y' TO WS-DONE
                   END-IF
                   PERFORM UNTIL WS-DONE = 'Y'
                       EXEC CICS READNEXT
                           FILE('BOOKINGS')
                           INTO(BK-REC)
                           RIDFLD(BK-KEY)
                           RESP(WS-RESP)
                       END-EXEC
                       IF WS-RESP NOT = RC-NORMAL
                           MOVE 'Y' TO WS-DONE
                       ELSE
                           MOVE BK-SEAT TO WS-SEAT-IN
                           PERFORM CANON-SEAT
                           IF BK-FLT = WS-SV-FLT
                              AND WS-SEAT-OK = 'Y'
                              AND WS-SEAT-CANON
                                  = WS-RT-SEAT
                              AND BK-KEY NOT = WS-SV-PNR
                              AND BK-STATUS NOT = 'CANCELLED'
                              AND BK-STATUS NOT = 'BUMPED'
                               MOVE 'Y' TO WS-SEAT-TAKEN
                               MOVE 'Y' TO WS-DONE
                           END-IF
                       END-IF
                   END-PERFORM
                   EXEC CICS ENDBR
                       FILE('BOOKINGS')
                       RESP(WS-RESP)
                   END-EXEC
                   IF WS-SEAT-TAKEN NOT = 'Y'
                       MOVE LOW-VALUES TO PS-KEY
                       EXEC CICS STARTBR
                           FILE('PAXVSAM')
                           RIDFLD(PS-KEY)
                           GTEQ
                           RESP(WS-RESP)
                       END-EXEC
                       MOVE 'N' TO WS-DONE
                       IF WS-RESP NOT = RC-NORMAL
                           MOVE 'Y' TO WS-DONE
                       END-IF
                       PERFORM UNTIL WS-DONE = 'Y'
                           EXEC CICS READNEXT
                               FILE('PAXVSAM')
                               INTO(PS-REC)
                               RIDFLD(PS-KEY)
                               RESP(WS-RESP)
                           END-EXEC
                           IF WS-RESP NOT = RC-NORMAL
                               MOVE 'Y' TO WS-DONE
                           ELSE
                               MOVE PS-SEAT TO WS-SEAT-IN
                               PERFORM CANON-SEAT
                               IF PS-FLIGHT = WS-SV-FLT
                                  AND PS-STATUS = 'ACTIVE'
                                  AND WS-SEAT-OK = 'Y'
                                  AND WS-SEAT-CANON
                                      = WS-RT-SEAT
                                   MOVE 'Y' TO WS-SEAT-TAKEN
                                   MOVE 'Y' TO WS-DONE
                               END-IF
                           END-IF
                       END-PERFORM
                       EXEC CICS ENDBR
                           FILE('PAXVSAM')
                           RESP(WS-RESP)
                       END-EXEC
                   END-IF
                   MOVE WS-SV-PNR TO BK-KEY
                   EXEC CICS READ
                       FILE('BOOKINGS')
                       INTO(BK-REC)
                       RIDFLD(BK-KEY)
                       RESP(WS-RESP)
                   END-EXEC
                   IF WS-SEAT-TAKEN = 'Y'
                       MOVE SPACES TO WS-MSG
                       STRING 'REJECT_SEAT_TAKEN ' WS-RT-SEAT
                           ' on ' WS-SV-FLT
                           DELIMITED BY SIZE INTO WS-MSG
                       END-STRING
                   ELSE
                       MOVE WS-RT-SEAT TO BK-SEAT
                       PERFORM REWRITE-BOOKING
                       MOVE 'SEAT' TO WS-JEV
                       MOVE SPACES TO WS-JDET
                       STRING BK-KEY ' ' WS-RT-SEAT
                           ' on ' WS-SV-FLT
                           DELIMITED BY SIZE INTO WS-JDET
                       END-STRING
                       PERFORM JOURNAL-IT
                       MOVE SPACES TO WS-MSG
                       STRING 'SEAT ' WS-RT-SEAT ' assigned '
                           BK-KEY
                           DELIMITED BY SIZE INTO WS-MSG
                       END-STRING
                   END-IF
               END-IF
           END-IF.
       MG-REMOVE.
           MOVE BK-FLT TO WS-SV-FLT
           MOVE BK-FLT2 TO WS-SV-FLT2
           MOVE BK-CABIN TO WS-SV-CABIN
           MOVE BK-PAX TO WS-SV-PAX
           MOVE BK-STATUS TO WS-SV-STATUS
           MOVE BK-KEY TO WS-SV-PNR
           EXEC CICS DELETE
               FILE('BOOKINGS')
               RIDFLD(BK-KEY)
               RESP(WS-RESP)
           END-EXEC
           IF WS-RESP = RC-NORMAL
               IF WS-SV-STATUS NOT = 'CANCELLED'
                  AND WS-SV-STATUS NOT = 'BUMPED'
                   PERFORM FREE-INVENTORY
               END-IF
               MOVE 'REMOVE_PAX' TO WS-JEV
               MOVE WS-SV-PNR TO WS-JDET
               PERFORM JOURNAL-IT
               MOVE SPACES TO WS-RT-LINE
               MOVE SPACES TO WS-MSG
               STRING 'REMOVED ' WS-SV-PNR
                   DELIMITED BY SIZE INTO WS-MSG
               END-STRING
           ELSE
               MOVE WS-RESP TO WS-COUNT-ED
               MOVE SPACES TO WS-MSG
               STRING 'Remove failed, CICS resp' WS-COUNT-ED
                   DELIMITED BY SIZE INTO WS-MSG
               END-STRING
           END-IF.
       PROC-CARGO.
           EXEC CICS RECEIVE
               MAP('CGOMAP')
               MAPSET('FLYMAP')
               INTO(CGOMAPI)
               RESP(WS-RESP)
           END-EXEC
           MOVE CGACTI TO WS-RT-CGACT
           MOVE CGAWBI TO WS-RT-CGAWB
           MOVE CGFROMI TO WS-RT-CGFROM
           MOVE CGTOI TO WS-RT-CGTO
           MOVE CGLENI TO WS-RT-CGLEN
           MOVE CGWIDI TO WS-RT-CGWID
           MOVE CGHGTI TO WS-RT-CGHGT
           MOVE CGGROSI TO WS-RT-CGGROS
           INSPECT WS-RT-CGACT CONVERTING WS-ALPHA-LOW
               TO WS-ALPHA-HIGH
           INSPECT WS-RT-CGAWB CONVERTING WS-ALPHA-LOW
               TO WS-ALPHA-HIGH
           INSPECT WS-RT-CGFROM CONVERTING WS-ALPHA-LOW
               TO WS-ALPHA-HIGH
           INSPECT WS-RT-CGTO CONVERTING WS-ALPHA-LOW
               TO WS-ALPHA-HIGH
           PERFORM ENQ-BOOKING
           EVALUATE WS-RT-CGACT
               WHEN 'Q'
                   PERFORM CG-BOOK
               WHEN 'O'
                   PERFORM CG-OPERATE
               WHEN 'D'
                   PERFORM CG-DISPLAY
               WHEN OTHER
                   MOVE 'Action is Q O or D' TO WS-MSG
           END-EVALUATE
           PERFORM DEQ-BOOKING
           PERFORM SEND-CARGO.
       CG-BOOK.
           MOVE 'Y' TO WS-OK
           MOVE SPACES TO WS-NUM-X
           MOVE WS-RT-CGLEN TO WS-NUM-X(7:3)
           PERFORM CONVERT-NUM
           MOVE WS-NUM-VAL TO WS-DIM1
           IF WS-NUM-OK NOT = 'Y'
               MOVE 'N' TO WS-OK
           END-IF
           MOVE SPACES TO WS-NUM-X
           MOVE WS-RT-CGWID TO WS-NUM-X(7:3)
           PERFORM CONVERT-NUM
           MOVE WS-NUM-VAL TO WS-DIM2
           IF WS-NUM-OK NOT = 'Y'
               MOVE 'N' TO WS-OK
           END-IF
           MOVE SPACES TO WS-NUM-X
           MOVE WS-RT-CGHGT TO WS-NUM-X(7:3)
           PERFORM CONVERT-NUM
           MOVE WS-NUM-VAL TO WS-DIM3
           IF WS-NUM-OK NOT = 'Y'
               MOVE 'N' TO WS-OK
           END-IF
           MOVE SPACES TO WS-NUM-X
           MOVE WS-RT-CGGROS TO WS-NUM-X
           PERFORM CONVERT-NUM
           MOVE WS-NUM-VAL TO WS-GROSS
           IF WS-NUM-OK NOT = 'Y'
               MOVE 'N' TO WS-OK
           END-IF
           IF WS-OK NOT = 'Y'
              OR WS-DIM1 = 0 OR WS-DIM2 = 0 OR WS-DIM3 = 0
              OR WS-GROSS = 0
              OR WS-RT-CGFROM = SPACES
              OR WS-RT-CGTO = SPACES
               MOVE 'Dimensions and gross grams are required'
                   TO WS-MSG
           ELSE
      *        Volumetric grams, divisor 6000, rounded up:
      *        ceil(L*W*H cm * 1000 / 6000).
               COMPUTE WS-VOL =
                   (WS-DIM1 * WS-DIM2 * WS-DIM3 * 1000 + 5999)
                   / 6000
               IF WS-GROSS > WS-VOL
                   MOVE WS-GROSS TO WS-CHG
               ELSE
                   MOVE WS-VOL TO WS-CHG
               END-IF
               PERFORM NEXT-AWB-SEQ
               PERFORM WRITE-CARGO
               IF WS-OK = 'Y'
                   MOVE 'CARGO_BOOK' TO WS-JEV
                   MOVE SPACES TO WS-JDET
                   STRING CG-KEY ' ' CA-COMP
                       ' chargeable ' WS-CHG 'g'
                       DELIMITED BY SIZE INTO WS-JDET
                   END-STRING
                   PERFORM JOURNAL-IT
                   PERFORM BUILD-CG-LINE
                   MOVE SPACES TO WS-MSG
                   STRING 'BOOKED ' CG-KEY ' divisor 6000'
                       DELIMITED BY SIZE INTO WS-MSG
                   END-STRING
               END-IF
           END-IF.
       NEXT-AWB-SEQ.
           MOVE 0 TO WS-MAXSEQ
           MOVE SPACES TO CG-KEY
           EXEC CICS STARTBR
               FILE('CARGO')
               RIDFLD(CG-KEY)
               GTEQ
               RESP(WS-RESP)
           END-EXEC
           MOVE 'N' TO WS-DONE
           IF WS-RESP NOT = RC-NORMAL
               MOVE 'Y' TO WS-DONE
           END-IF
           PERFORM UNTIL WS-DONE = 'Y'
               EXEC CICS READNEXT
                   FILE('CARGO')
                   INTO(CG-REC)
                   RIDFLD(CG-KEY)
                   RESP(WS-RESP)
               END-EXEC
               IF WS-RESP NOT = RC-NORMAL
                   MOVE 'Y' TO WS-DONE
               ELSE
                   IF CG-KEY(1:3) = 'AWB'
                      AND CG-KEY(4:7) IS NUMERIC
                       MOVE SPACES TO WS-NUM-X
                       MOVE CG-KEY(4:7) TO WS-NUM-X(3:7)
                       PERFORM CONVERT-NUM
                       IF WS-NUM-VAL > WS-MAXSEQ
                           MOVE WS-NUM-VAL TO WS-MAXSEQ
                       END-IF
                   END-IF
               END-IF
           END-PERFORM
           EXEC CICS ENDBR
               FILE('CARGO')
               RESP(WS-RESP)
           END-EXEC
           COMPUTE WS-NEXTSEQ = WS-MAXSEQ + 1.
       WRITE-CARGO.
           MOVE 0 TO WS-TRIES
           MOVE RC-DUPREC TO WS-RESP
           PERFORM UNTIL WS-RESP NOT = RC-DUPREC
                      OR WS-TRIES >= 100
               ADD 1 TO WS-TRIES
               MOVE SPACES TO CG-REC
               MOVE WS-NEXTSEQ TO WS-SEQ7-ED
               STRING 'AWB' WS-SEQ7-ED
                   DELIMITED BY SIZE INTO CG-KEY
               END-STRING
               MOVE CA-COMP TO CG-COMPANY
               MOVE WS-RT-CGFROM TO CG-FROM
               MOVE WS-RT-CGTO TO CG-TO
               MOVE WS-GROSS TO CG-GROSSG
               MOVE WS-VOL TO CG-VOLG
               MOVE WS-CHG TO CG-CHGG
               MOVE 'BOOKED' TO CG-STATUS
               EXEC CICS WRITE
                   FILE('CARGO')
                   FROM(CG-REC)
                   RIDFLD(CG-KEY)
                   RESP(WS-RESP)
               END-EXEC
               IF WS-RESP = RC-DUPREC
                   ADD 1 TO WS-NEXTSEQ
               END-IF
           END-PERFORM
           IF WS-RESP NOT = RC-NORMAL
               MOVE 'N' TO WS-OK
               MOVE WS-RESP TO WS-COUNT-ED
               MOVE SPACES TO WS-MSG
               STRING 'Cargo write failed, CICS resp'
                   WS-COUNT-ED
                   DELIMITED BY SIZE INTO WS-MSG
               END-STRING
           END-IF.
       CG-OPERATE.
           IF CA-COMP NOT = 'DRAX' OR CA-ROLE NOT = 'OPERATOR'
               MOVE SPACES TO WS-MSG
               STRING 'DENY_OPERATOR_AUTHORITY ' CA-COMP
                   '/' CA-ROLE
                   DELIMITED BY SIZE INTO WS-MSG
               END-STRING
           ELSE
               MOVE WS-RT-CGAWB TO CG-KEY
               EXEC CICS READ
                   FILE('CARGO')
                   INTO(CG-REC)
                   RIDFLD(CG-KEY)
                   UPDATE
                   RESP(WS-RESP)
               END-EXEC
               IF WS-RESP NOT = RC-NORMAL
                   MOVE SPACES TO WS-MSG
                   STRING 'AWB ' WS-RT-CGAWB
                       ' not in CARGO'
                       DELIMITED BY SIZE INTO WS-MSG
                   END-STRING
               ELSE
                   IF CG-STATUS = 'ACCEPTED'
                       EXEC CICS UNLOCK
                           FILE('CARGO')
                           RESP(WS-RESP)
                       END-EXEC
                       MOVE SPACES TO WS-MSG
                       STRING 'Already ACCEPTED ' CG-KEY
                           DELIMITED BY SIZE INTO WS-MSG
                       END-STRING
                   ELSE
                       MOVE 'ACCEPTED' TO CG-STATUS
                       EXEC CICS REWRITE
                           FILE('CARGO')
                           FROM(CG-REC)
                           RESP(WS-RESP)
                       END-EXEC
                       MOVE 'CARGO_ACCEPT' TO WS-JEV
                       MOVE SPACES TO WS-JDET
                       STRING CG-KEY ' by DRAX/OPERATOR'
                           DELIMITED BY SIZE INTO WS-JDET
                       END-STRING
                       PERFORM JOURNAL-IT
                       MOVE SPACES TO WS-MSG
                       STRING 'ACCEPTED ' CG-KEY
                           DELIMITED BY SIZE INTO WS-MSG
                       END-STRING
                   END-IF
                   PERFORM BUILD-CG-LINE
               END-IF
           END-IF.
       CG-DISPLAY.
           MOVE WS-RT-CGAWB TO CG-KEY
           EXEC CICS READ
               FILE('CARGO')
               INTO(CG-REC)
               RIDFLD(CG-KEY)
               RESP(WS-RESP)
           END-EXEC
           IF WS-RESP NOT = RC-NORMAL
               MOVE SPACES TO WS-MSG
               STRING 'AWB ' WS-RT-CGAWB ' not in CARGO'
                   DELIMITED BY SIZE INTO WS-MSG
               END-STRING
           ELSE
               PERFORM BUILD-CG-LINE
               MOVE 'Displayed from CARGO' TO WS-MSG
           END-IF.
       BUILD-CG-LINE.
           MOVE CG-VOLG TO WS-FARE-ED
           MOVE CG-CHGG TO WS-COMP-ED
           MOVE SPACES TO WS-RT-CGLINE
           STRING CG-KEY ' ' CG-COMPANY ' ' CG-FROM '-'
               CG-TO ' volumetric' WS-FARE-ED
               'g chargeable' WS-COMP-ED 'g ' CG-STATUS
               DELIMITED BY SIZE INTO WS-RT-CGLINE
           END-STRING.
       PROC-OPS.
           EXEC CICS RECEIVE
               MAP('OPSMAP')
               MAPSET('FLYMAP')
               INTO(OPSMAPI)
               RESP(WS-RESP)
           END-EXEC
           MOVE OPFLTI TO WS-RT-OPFLT
           MOVE OPACTI TO WS-RT-OPACT
           MOVE OPSTATI TO WS-RT-OPSTAT
           INSPECT WS-RT-OPFLT CONVERTING WS-ALPHA-LOW
               TO WS-ALPHA-HIGH
           INSPECT WS-RT-OPACT CONVERTING WS-ALPHA-LOW
               TO WS-ALPHA-HIGH
           INSPECT WS-RT-OPSTAT CONVERTING WS-ALPHA-LOW
               TO WS-ALPHA-HIGH
           MOVE SPACES TO WS-OP-ROWS
           MOVE 0 TO WS-OP-ROW-COUNT
           MOVE 'N' TO WS-OP-DEPARTING
           PERFORM ENQ-BOOKING
           IF CA-COMP NOT = 'DRAX' OR CA-ROLE NOT = 'OPERATOR'
               MOVE SPACES TO WS-MSG
               STRING 'DENY_OPERATOR_AUTHORITY ops needs '
                   'DRAX/OPERATOR'
                   DELIMITED BY SIZE INTO WS-MSG
               END-STRING
           ELSE
               EVALUATE WS-RT-OPACT
                   WHEN 'S'
                       PERFORM OP-STATUS
                   WHEN 'V'
                       PERFORM OP-OVERSELL
                   WHEN 'D'
                       PERFORM OP-DISPLAY
                   WHEN OTHER
                       MOVE 'Action is S V or D' TO WS-MSG
               END-EVALUATE
           END-IF
           PERFORM DEQ-BOOKING
           PERFORM SEND-OPS.
       OP-STATUS.
           IF WS-RT-OPSTAT NOT = 'ON_TIME'
              AND WS-RT-OPSTAT NOT = 'DELAYED'
              AND WS-RT-OPSTAT NOT = 'CANCELLED'
              AND WS-RT-OPSTAT NOT = 'DIVERTED'
              AND WS-RT-OPSTAT NOT = 'DEPARTED'
              AND WS-RT-OPSTAT NOT = 'ARRIVED'
               MOVE SPACES TO WS-MSG
               STRING 'Status is ON_TIME DELAYED CANCELLED '
                   'DIVERTED DEPARTED ARRIVED'
                   DELIMITED BY SIZE INTO WS-MSG
               END-STRING
           ELSE
               MOVE WS-RT-OPFLT TO FL-KEY
               EXEC CICS READ
                   FILE('FLIGHTS')
                   INTO(FL-REC)
                   RIDFLD(FL-KEY)
                   UPDATE
                   RESP(WS-RESP)
               END-EXEC
               IF WS-RESP NOT = RC-NORMAL
                   MOVE SPACES TO WS-MSG
                   STRING 'Flight ' WS-RT-OPFLT
                       ' not in FLIGHTS (FL-404: V+target)'
                       DELIMITED BY SIZE INTO WS-MSG
                   END-STRING
                   IF WS-RT-OPSTAT = 'DEPARTED'
      *                No flight record to depart: show the
      *                standby names/reasons from the V
      *                bump, and bump nobody again.
                       PERFORM LOAD-BUMP-LINES
                   END-IF
               ELSE
                   MOVE FL-STATUS TO WS-OP-PRIOR
                   IF WS-RT-OPSTAT = WS-OP-PRIOR
      *                Enter again unchanged is idempotent,
      *                DEPARTED above all: no rewrite, no
      *                rebump, no new compensation, standby
      *                record or journal row. The bumped
      *                names/reasons are redisplayed from
      *                STANDBY so the output is not lost.
                       EXEC CICS UNLOCK
                           FILE('FLIGHTS')
                           RESP(WS-RESP)
                       END-EXEC
                       PERFORM BUILD-FL-LINE
                       MOVE WS-FL-LINE TO WS-RT-OPLINE
                       IF WS-RT-OPSTAT = 'DEPARTED'
                           PERFORM LOAD-BUMP-LINES
                           MOVE SPACES TO WS-MSG
                           STRING 'Already DEPARTED '
                               WS-RT-OPFLT
                               ': idempotent, no rebump'
                               DELIMITED BY SIZE INTO WS-MSG
                           END-STRING
                       ELSE
                           MOVE SPACES TO WS-MSG
                           STRING 'Already ' WS-RT-OPSTAT
                               ' ' WS-RT-OPFLT
                               ': no change, no journal'
                               DELIMITED BY SIZE INTO WS-MSG
                           END-STRING
                       END-IF
                   ELSE
                       MOVE WS-RT-OPSTAT TO FL-STATUS
                       EXEC CICS REWRITE
                           FILE('FLIGHTS')
                           FROM(FL-REC)
                           RESP(WS-RESP)
                       END-EXEC
                       MOVE 'OPS' TO WS-JEV
                       MOVE SPACES TO WS-JDET
                       STRING WS-RT-OPFLT ' ' WS-RT-OPSTAT
                           DELIMITED BY SIZE INTO WS-JDET
                       END-STRING
                       PERFORM JOURNAL-IT
                       IF WS-RT-OPSTAT = 'DEPARTED'
      *                    Departure bumps the oversell once,
      *                    to capacity, volunteers first;
      *                    names/reasons land on OPB01-11.
                           MOVE 'Y' TO WS-OP-DEPARTING
                           PERFORM OP-OVERSELL
                           MOVE 'N' TO WS-OP-DEPARTING
                           MOVE WS-MSG TO WS-MSG2
                           MOVE SPACES TO WS-MSG
                           STRING 'DEPARTED: '
                               WS-MSG2(1:60)
                               DELIMITED BY SIZE INTO WS-MSG
                           END-STRING
                       ELSE
                           PERFORM BUILD-FL-LINE
                           MOVE WS-FL-LINE TO WS-RT-OPLINE
                           MOVE SPACES TO WS-MSG
                           STRING 'Updated ' WS-RT-OPFLT
                               ' to ' WS-RT-OPSTAT
                               DELIMITED BY SIZE INTO WS-MSG
                           END-STRING
                       END-IF
                   END-IF
               END-IF
           END-IF.
       OP-DISPLAY.
           MOVE WS-RT-OPFLT TO FL-KEY
           EXEC CICS READ
               FILE('FLIGHTS')
               INTO(FL-REC)
               RIDFLD(FL-KEY)
               RESP(WS-RESP)
           END-EXEC
           IF WS-RESP NOT = RC-NORMAL
      *        A PASSENGERS-only flight (FL-404) displays its
      *        manifest summary instead of an error.
               MOVE WS-RT-OPFLT TO WS-OS-FLT
               PERFORM SCAN-PS-GROUPS
               IF WS-GRP-COUNT > 0
                   MOVE WS-PS-ACTIVE TO WS-COUNT-ED
                   MOVE WS-PS-PROT-PAX TO WS-SEATS-ED
                   MOVE WS-GRP-COUNT TO WS-CAP-ED
                   MOVE WS-ADJ-VIOL TO WS-FST-ED
                   MOVE SPACES TO WS-RT-OPLINE
                   STRING WS-OS-FLT ' PASSENGERS act'
                       WS-COUNT-ED ' prot' WS-SEATS-ED
                       ' groups' WS-CAP-ED
                       ' ADJ-VIOLATION' WS-FST-ED
                       DELIMITED BY SIZE INTO WS-RT-OPLINE
                   END-STRING
                   MOVE SPACES TO WS-MSG
                   STRING 'Active pax' WS-COUNT-ED
                       ' protected' WS-SEATS-ED
                       ' groups' WS-CAP-ED
                       ' adj-viol' WS-FST-ED
                       DELIMITED BY SIZE INTO WS-MSG
                   END-STRING
               ELSE
                   MOVE SPACES TO WS-MSG
                   STRING 'Flight ' WS-RT-OPFLT
                       ' not in FLIGHTS'
                       DELIMITED BY SIZE INTO WS-MSG
                   END-STRING
               END-IF
           ELSE
               MOVE FL-KEY TO WS-OS-FLT
               MOVE FL-CAP TO WS-OS-CAP
               PERFORM BUILD-FL-LINE
               MOVE WS-FL-LINE TO WS-RT-OPLINE
               IF FL-STATUS = 'DEPARTED'
                   PERFORM LOAD-BUMP-LINES
               END-IF
               PERFORM SCAN-OVERSALE
               MOVE WS-OS-COUNT TO WS-COUNT-ED
               MOVE WS-OS-CAP TO WS-CAP-ED
               MOVE SPACES TO WS-MSG
               STRING 'Active pax' WS-COUNT-ED
                   ' capacity' WS-CAP-ED
                   DELIMITED BY SIZE INTO WS-MSG
               END-STRING
           END-IF.
       OP-OVERSELL.
      *    PASSENGERS flights (FL-404) bump by whole PNR
      *    group under the protection rules; other flights
      *    keep the BOOKINGS lowest-fare/latest rule.
      *    A flight already DEPARTED is never rebumped:
      *    V after departure redisplays the standby
      *    names/reasons and changes nothing. The one
      *    exception is the departure itself
      *    (WS-OP-DEPARTING, set by OP-STATUS).
           MOVE WS-RT-OPFLT TO WS-OS-FLT
           MOVE SPACES TO WS-OP-ROWS
           MOVE 0 TO WS-OP-ROW-COUNT
           MOVE WS-OS-FLT TO FL-KEY
           EXEC CICS READ
               FILE('FLIGHTS')
               INTO(FL-REC)
               RIDFLD(FL-KEY)
               RESP(WS-RESP)
           END-EXEC
           IF WS-RESP = RC-NORMAL
              AND FL-STATUS = 'DEPARTED'
              AND WS-OP-DEPARTING NOT = 'Y'
               PERFORM BUILD-FL-LINE
               MOVE WS-FL-LINE TO WS-RT-OPLINE
               PERFORM LOAD-BUMP-LINES
               MOVE SPACES TO WS-MSG
               STRING 'Already DEPARTED ' WS-OS-FLT
                   ': no rebump, standby names below'
                   DELIMITED BY SIZE INTO WS-MSG
               END-STRING
           ELSE
               PERFORM SCAN-PS-GROUPS
               IF WS-GRP-COUNT > 0
                   PERFORM OP-BUMP-PASSENGERS
               ELSE
                   PERFORM OP-OVERSELL-BKG
               END-IF
           END-IF.
       OP-BUMP-PASSENGERS.
      *    Volunteers bump first, even a protected group
      *    that volunteered: protection bars involuntary
      *    bumping only. Then only whole unprotected PNR
      *    groups bump, smallest group that covers the
      *    excess first (largest if none covers it),
      *    first-seen on ties. A group is protected if
      *    any passenger has medical assistance other
      *    than 'None', is aged under 12, or has
      *    'Priority Boarding' in the booking notes.
      *    Compensation is GBP 350 UK261 (35000 minor
      *    units, WS-BUMP-COMP-EACH) per passenger - the
      *    manifest carries no fare - added to PS-COMP,
      *    journalled per group as BUMP, and shown with
      *    units on each named bump output line; a
      *    volunteer's GBP 350 UK261 is a voucher.
      *    If only protected groups remain above target the
      *    result is BUMP_BLOCKED, journalled as such; a
      *    protected group is never bumped to finish the job.
      *    Target capacity: numeric status field on V, else
      *    FL-CAP from FLIGHTS. FL-404 is not in FLIGHTS, so
      *    its target must be entered (e.g. 170, or 140 to
      *    see BUMP_BLOCKED: 149 protected passengers).
           MOVE 0 TO WS-BUMPED WS-BUMP-GROUPS WS-BUMP-TRIES
           MOVE 'N' TO WS-BUMP-BLOCKED WS-TARGET-SET
           MOVE 0 TO WS-PS-TARGET
           IF WS-RT-OPSTAT NOT = SPACES
               MOVE SPACES TO WS-NUM-X
               MOVE WS-RT-OPSTAT(1:9) TO WS-NUM-X
               PERFORM CONVERT-NUM
               IF WS-NUM-OK = 'Y'
                   MOVE WS-NUM-VAL TO WS-PS-TARGET
                   MOVE 'Y' TO WS-TARGET-SET
               END-IF
           END-IF
           IF WS-TARGET-SET = 'N'
               MOVE WS-OS-FLT TO FL-KEY
               EXEC CICS READ
                   FILE('FLIGHTS')
                   INTO(FL-REC)
                   RIDFLD(FL-KEY)
                   RESP(WS-RESP)
               END-EXEC
               IF WS-RESP = RC-NORMAL
                   MOVE FL-CAP TO WS-PS-TARGET
                   MOVE 'Y' TO WS-TARGET-SET
               END-IF
           END-IF
           IF WS-TARGET-SET = 'N'
               MOVE 'Y' TO WS-BUMP-BLOCKED
               MOVE 'BUMP_BLOCKED' TO WS-JEV
               MOVE SPACES TO WS-JDET
               STRING WS-OS-FLT(1:6) ' no target capacity'
                   DELIMITED BY SIZE INTO WS-JDET
               END-STRING
               PERFORM JOURNAL-BLOCKED-ONCE
               MOVE 'BUMP_BLOCKED enter target capacity '
                   TO WS-MSG
               MOVE WS-PS-ACTIVE TO WS-COUNT-ED
               MOVE WS-PS-PROT-PAX TO WS-SEATS-ED
               MOVE SPACES TO WS-RT-OPLINE
               STRING WS-OS-FLT ' PASSENGERS active'
                   WS-COUNT-ED ' protected pax'
                   WS-SEATS-ED
                   DELIMITED BY SIZE INTO WS-RT-OPLINE
               END-STRING
           ELSE
               PERFORM UNTIL WS-BUMP-TRIES >= 999
                   OR WS-BUMP-BLOCKED = 'Y'
                   OR WS-PS-ACTIVE <= WS-PS-TARGET
                   ADD 1 TO WS-BUMP-TRIES
                   COMPUTE WS-PS-EXCESS =
                       WS-PS-ACTIVE - WS-PS-TARGET
                   PERFORM PICK-BUMP-GROUP
                   IF WS-VICTIM-IDX = 0
                       MOVE 'Y' TO WS-BUMP-BLOCKED
                       MOVE 'BUMP_BLOCKED' TO WS-JEV
                       MOVE WS-PS-ACTIVE TO WS-COUNT-ED
                       MOVE WS-PS-TARGET TO WS-SEQ7-ED
                       MOVE SPACES TO WS-JDET
                       STRING WS-OS-FLT(1:6) ' active'
                           WS-COUNT-ED ' target'
                           WS-SEQ7-ED ' protected only'
                           DELIMITED BY SIZE INTO WS-JDET
                       END-STRING
                       PERFORM JOURNAL-BLOCKED-ONCE
                   ELSE
                       PERFORM BUMP-PS-GROUP
                       PERFORM SCAN-PS-GROUPS
                   END-IF
               END-PERFORM
               MOVE WS-PS-ACTIVE TO WS-COUNT-ED
               MOVE WS-PS-TARGET TO WS-SEQ7-ED
               MOVE WS-PS-PROT-PAX TO WS-SEATS-ED
               MOVE WS-BUMPED TO WS-CAP-ED
               MOVE SPACES TO WS-RT-OPLINE
               STRING WS-OS-FLT ' PASSENGERS act'
                   WS-COUNT-ED ' tgt' WS-SEQ7-ED
                   ' prot' WS-SEATS-ED
                   ' bumped' WS-CAP-ED
                   DELIMITED BY SIZE INTO WS-RT-OPLINE
               END-STRING
               PERFORM FINALIZE-BUMP-LINES
               IF WS-BUMP-BLOCKED = 'Y'
                   MOVE SPACES TO WS-MSG
                   STRING 'BUMP_BLOCKED active'
                       WS-COUNT-ED ' target'
                       WS-SEQ7-ED ' bumped' WS-CAP-ED
                       DELIMITED BY SIZE INTO WS-MSG
                   END-STRING
               ELSE
                   IF WS-BUMPED = 0
                       MOVE SPACES TO WS-MSG
                       STRING 'No oversell: active pax'
                           WS-COUNT-ED ' capacity'
                           WS-SEQ7-ED
                           DELIMITED BY SIZE INTO WS-MSG
                       END-STRING
                   ELSE
                       MOVE WS-BUMPED TO WS-CNT-ED
                       MOVE SPACES TO WS-MSG
                       STRING 'Bumped' WS-CNT-ED
                           ' GBP 350 UK261 (35000 minor)'
                           ' ea; names/reasons below'
                           DELIMITED BY SIZE INTO WS-MSG
                       END-STRING
                   END-IF
               END-IF
           END-IF.
       ADD-BUMP-LINE.
      *    One named bump output line from WS-BL-*:
      *    seat(3) name(20) PNR(8) reason(12) comp(28),
      *    e.g. '7A  Craig McAllister     FL09W1
      *    VOLUNTEER    voucher GBP 350 UK261 35000m'.
      *    Manifest names fit 20; the full name is on
      *    STANDBY (32) regardless.
           ADD 1 TO WS-OP-ROW-COUNT
           IF WS-OP-ROW-COUNT <= 11
               MOVE SPACES TO WS-OP-ROW(WS-OP-ROW-COUNT)
               STRING WS-BL-SEAT ' ' WS-BL-NAME ' '
                   WS-BL-PNR ' ' WS-BL-REASON ' '
                   WS-BL-COMP
                   DELIMITED BY SIZE
                   INTO WS-OP-ROW(WS-OP-ROW-COUNT)
               END-STRING
           END-IF.
       FINALIZE-BUMP-LINES.
      *    More than 11 bumped: line 11 becomes the
      *    overflow count; every name/reason/comp is
      *    on STANDBY, in standby sequence order.
           IF WS-OP-ROW-COUNT > 11
               COMPUTE WS-TRIES = WS-OP-ROW-COUNT - 10
               MOVE WS-TRIES TO WS-CNT-ED
               MOVE SPACES TO WS-OP-ROW(11)
               STRING '+' WS-CNT-ED
                   ' more bumped - see STANDBY '
                   'names/reasons/comp'
                   DELIMITED BY SIZE INTO WS-OP-ROW(11)
               END-STRING
           END-IF.
       LOAD-BUMP-LINES.
      *    Redisplay bumped names/reasons from STANDBY
      *    (compensation paid, so SB-COMP > 0; a mere
      *    volunteer enrolment at comp 0 is not a bump)
      *    without bumping anyone: the idempotent
      *    DEPARTED Enter / V-after-departure output.
      *    Browse order is flight+PNR+seat.
           MOVE WS-RT-OPFLT TO WS-OS-FLT
           MOVE SPACES TO WS-OP-ROWS
           MOVE 0 TO WS-OP-ROW-COUNT
           MOVE LOW-VALUES TO SB-KEY
           EXEC CICS STARTBR
               FILE('STANDBY')
               RIDFLD(SB-KEY)
               GTEQ
               RESP(WS-RESP)
           END-EXEC
           MOVE 'N' TO WS-DONE
           IF WS-RESP NOT = RC-NORMAL
               MOVE 'Y' TO WS-DONE
           END-IF
           PERFORM UNTIL WS-DONE = 'Y'
               EXEC CICS READNEXT
                   FILE('STANDBY')
                   INTO(SB-REC)
                   RIDFLD(SB-KEY)
                   RESP(WS-RESP)
               END-EXEC
               IF WS-RESP NOT = RC-NORMAL
                   MOVE 'Y' TO WS-DONE
               ELSE
                   IF SB-FLIGHT = WS-OS-FLT
                      AND SB-COMP > 0
                       MOVE SB-SEAT(1:3) TO WS-BL-SEAT
                       MOVE SB-NAME(1:20) TO WS-BL-NAME
                       MOVE SB-PNR TO WS-BL-PNR
                       MOVE SB-REASON TO WS-BL-REASON
                       IF SB-COMP = WS-BUMP-COMP-EACH
                          AND SB-REASON = 'VOLUNTEER'
                           MOVE 'voucher GBP 350 UK261 35000m'
                               TO WS-BL-COMP
                       ELSE
                           IF SB-COMP = WS-BUMP-COMP-EACH
                               MOVE 'GBP 350 UK261 (35000 minor)'
                                   TO WS-BL-COMP
                           ELSE
                               MOVE SB-COMP TO WS-COMP-ED
                               MOVE SPACES TO WS-BL-COMP
                               STRING 'comp' WS-COMP-ED
                                   ' minor'
                                   DELIMITED BY SIZE
                                   INTO WS-BL-COMP
                               END-STRING
                           END-IF
                       END-IF
                       PERFORM ADD-BUMP-LINE
                   END-IF
               END-IF
           END-PERFORM
           EXEC CICS ENDBR
               FILE('STANDBY')
               RESP(WS-RESP)
           END-EXEC
           PERFORM FINALIZE-BUMP-LINES.
       JOURNAL-BLOCKED-ONCE.
      *    BUMP_BLOCKED is journalled once per identical
      *    flight/active/target detail: Enter again on
      *    the same blocked oversell adds no journal
      *    row (and bumps nobody - protected groups
      *    are never bumped to finish the job).
           MOVE 'N' TO WS-JRN-FOUND
           MOVE 0 TO JR-KEY
           EXEC CICS STARTBR
               FILE('JOURNAL')
               RIDFLD(JR-KEY)
               GTEQ
               RESP(WS-RESP)
           END-EXEC
           MOVE 'N' TO WS-DONE
           IF WS-RESP NOT = RC-NORMAL
               MOVE 'Y' TO WS-DONE
           END-IF
           PERFORM UNTIL WS-DONE = 'Y'
               EXEC CICS READNEXT
                   FILE('JOURNAL')
                   INTO(JR-REC)
                   RIDFLD(JR-KEY)
                   RESP(WS-RESP)
               END-EXEC
               IF WS-RESP NOT = RC-NORMAL
                   MOVE 'Y' TO WS-DONE
               ELSE
                   IF JR-EVENT = 'BUMP_BLOCKED'
                      AND JR-DETAIL = WS-JDET
                       MOVE 'Y' TO WS-JRN-FOUND
                   END-IF
               END-IF
           END-PERFORM
           EXEC CICS ENDBR
               FILE('JOURNAL')
               RESP(WS-RESP)
           END-EXEC
           IF WS-JRN-FOUND NOT = 'Y'
               PERFORM JOURNAL-IT
           END-IF.
       SCAN-PS-GROUPS.
      *    Active PASSENGERS on WS-OS-FLT grouped by PNR, in
      *    first-seen (seat) order, protection and
      *    volunteer flag per group. Members are also
      *    collected so child-adjacency violations on the
      *    flight are counted in WS-ADJ-VIOL.
           PERFORM LOAD-VOLUNTEERS
           MOVE 0 TO WS-PS-ACTIVE WS-GRP-COUNT
               WS-PS-PROT-GROUPS WS-PS-PROT-PAX
               WS-MEM-COUNT
           MOVE SPACES TO WS-GRP-TBL
           MOVE LOW-VALUES TO PS-KEY
           EXEC CICS STARTBR
               FILE('PAXVSAM')
               RIDFLD(PS-KEY)
               GTEQ
               RESP(WS-RESP)
           END-EXEC
           MOVE 'N' TO WS-DONE
           IF WS-RESP NOT = RC-NORMAL
               MOVE 'Y' TO WS-DONE
           END-IF
           PERFORM UNTIL WS-DONE = 'Y'
               EXEC CICS READNEXT
                   FILE('PAXVSAM')
                   INTO(PS-REC)
                   RIDFLD(PS-KEY)
                   RESP(WS-RESP)
               END-EXEC
               IF WS-RESP NOT = RC-NORMAL
                   MOVE 'Y' TO WS-DONE
               ELSE
                   IF PS-FLIGHT = WS-OS-FLT
                      AND PS-STATUS = 'ACTIVE'
                       ADD 1 TO WS-PS-ACTIVE
                       PERFORM PS-GROUP-ADD
                       PERFORM MEM-ADD-PS
                   END-IF
               END-IF
           END-PERFORM
           EXEC CICS ENDBR
               FILE('PAXVSAM')
               RESP(WS-RESP)
           END-EXEC
           PERFORM VARYING WS-GRP-IDX FROM 1 BY 1
               UNTIL WS-GRP-IDX > WS-GRP-COUNT
               IF WS-G-PROT(WS-GRP-IDX) = 'Y'
                   ADD 1 TO WS-PS-PROT-GROUPS
                   ADD WS-G-CNT(WS-GRP-IDX)
                       TO WS-PS-PROT-PAX
               END-IF
           END-PERFORM
           PERFORM ADJ-EVAL-ALL.
       PS-GROUP-ADD.
           MOVE 0 TO WS-GRP-IDX
           PERFORM VARYING WS-SCAN-I FROM 1 BY 1
               UNTIL WS-SCAN-I > WS-GRP-COUNT
               IF WS-G-PNR(WS-SCAN-I) = PS-PNR
                   MOVE WS-SCAN-I TO WS-GRP-IDX
               END-IF
           END-PERFORM
           IF WS-GRP-IDX = 0 AND WS-GRP-COUNT < 200
               ADD 1 TO WS-GRP-COUNT
               MOVE WS-GRP-COUNT TO WS-GRP-IDX
               MOVE PS-PNR TO WS-G-PNR(WS-GRP-IDX)
               MOVE 0 TO WS-G-CNT(WS-GRP-IDX)
               MOVE 'N' TO WS-G-PROT(WS-GRP-IDX)
               MOVE 'N' TO WS-G-VOL(WS-GRP-IDX)
               MOVE SPACES TO WS-G-WHY(WS-GRP-IDX)
           END-IF
           IF WS-GRP-IDX > 0
               ADD 1 TO WS-G-CNT(WS-GRP-IDX)
               PERFORM EVAL-PS-PROTECTION
               IF WS-PS-PROT = 'Y'
                   MOVE 'Y' TO WS-G-PROT(WS-GRP-IDX)
               END-IF
               MOVE PS-FLIGHT TO WS-VOL-FLT
               MOVE PS-PNR TO WS-VOL-PNR
               PERFORM CHECK-VOLUNTEER
               IF WS-PS-VOL = 'Y' OR WS-VOL-FLAG = 'Y'
                   MOVE 'Y' TO WS-G-VOL(WS-GRP-IDX)
               END-IF
               IF WS-PS-WHY(1:7) NOT = SPACES
                   MOVE 'MEDICAL'
                       TO WS-G-WHY(WS-GRP-IDX)(1:7)
               END-IF
               IF WS-PS-WHY(9:8) NOT = SPACES
                   MOVE 'CHILD<12'
                       TO WS-G-WHY(WS-GRP-IDX)(9:8)
               END-IF
               IF WS-PS-WHY(18:8) NOT = SPACES
                   MOVE 'PRIORITY'
                       TO WS-G-WHY(WS-GRP-IDX)(18:8)
               END-IF
           END-IF.
       EVAL-PS-PROTECTION.
      *    Protection for the passenger in PS-REC. Reasons
      *    land in fixed slots of WS-PS-WHY: MEDICAL,
      *    CHILD<12, PRIORITY.
           MOVE 'N' TO WS-PS-PROT
           MOVE 'N' TO WS-PS-VOL
           MOVE SPACES TO WS-PS-WHY
           IF PS-MEDICAL NOT = SPACES
              AND PS-MEDICAL NOT = 'None'
               MOVE 'Y' TO WS-PS-PROT
               MOVE 'MEDICAL' TO WS-PS-WHY(1:7)
           END-IF
           MOVE 0 TO WS-PS-AGE-NUM
           PERFORM VARYING WS-SCAN-J FROM 1 BY 1
               UNTIL WS-SCAN-J > 3
               IF PS-AGE(WS-SCAN-J:1) IS NUMERIC
                   MOVE PS-AGE(WS-SCAN-J:1) TO WS-DIGIT
                   COMPUTE WS-PS-AGE-NUM =
                       WS-PS-AGE-NUM * 10 + WS-DIGIT
               END-IF
           END-PERFORM
           IF PS-AGE NOT = SPACES AND WS-PS-AGE-NUM < 12
               MOVE 'Y' TO WS-PS-PROT
               MOVE 'CHILD<12' TO WS-PS-WHY(9:8)
           END-IF
           PERFORM VARYING WS-SCAN-J FROM 1 BY 1
               UNTIL WS-SCAN-J > 80
               IF PS-NOTES(WS-SCAN-J:17)
                  = 'Priority Boarding'
                   MOVE 'Y' TO WS-PS-PROT
                   MOVE 'PRIORITY' TO WS-PS-WHY(18:8)
               END-IF
           END-PERFORM
           PERFORM VARYING WS-SCAN-J FROM 1 BY 1
               UNTIL WS-SCAN-J > 88
               IF PS-NOTES(WS-SCAN-J:9) = 'VOLUNTEER'
                  OR PS-NOTES(WS-SCAN-J:9) = 'Volunteer'
                   MOVE 'Y' TO WS-PS-VOL
               END-IF
           END-PERFORM.
       PICK-BUMP-GROUP.
      *    Phase 1: volunteer groups, protected or not -
      *    volunteering waives protection. Phase 2: whole
      *    unprotected groups only; a protected
      *    non-volunteer is never picked. In each phase
      *    the smallest group covering the excess wins,
      *    else the largest; strict comparisons keep
      *    first-seen on ties.
           MOVE 0 TO WS-VICTIM-IDX
           PERFORM VARYING WS-PICK-PHASE FROM 1 BY 1
               UNTIL WS-PICK-PHASE > 2
                  OR WS-VICTIM-IDX > 0
               MOVE 0 TO WS-FIT-IDX WS-BIG-IDX
               MOVE 9999 TO WS-FIT-CNT
               MOVE 0 TO WS-BIG-CNT
               PERFORM VARYING WS-GRP-IDX FROM 1 BY 1
                   UNTIL WS-GRP-IDX > WS-GRP-COUNT
                   IF (WS-PICK-PHASE = 1
                      AND WS-G-VOL(WS-GRP-IDX) = 'Y')
                      OR (WS-PICK-PHASE = 2
                      AND WS-G-PROT(WS-GRP-IDX) = 'N')
                       IF WS-G-CNT(WS-GRP-IDX)
                              >= WS-PS-EXCESS
                          AND WS-G-CNT(WS-GRP-IDX)
                              < WS-FIT-CNT
                           MOVE WS-GRP-IDX TO WS-FIT-IDX
                           MOVE WS-G-CNT(WS-GRP-IDX)
                               TO WS-FIT-CNT
                       END-IF
                       IF WS-G-CNT(WS-GRP-IDX)
                              > WS-BIG-CNT
                           MOVE WS-GRP-IDX TO WS-BIG-IDX
                           MOVE WS-G-CNT(WS-GRP-IDX)
                               TO WS-BIG-CNT
                       END-IF
                   END-IF
               END-PERFORM
               IF WS-FIT-IDX > 0
                   MOVE WS-FIT-IDX TO WS-VICTIM-IDX
               ELSE
                   MOVE WS-BIG-IDX TO WS-VICTIM-IDX
               END-IF
           END-PERFORM.
       BUMP-PS-GROUP.
      *    Bump every active passenger of the victim PNR on
      *    this flight - the whole group, nobody split off.
      *    Seat text is kept; status becomes BUMPED,
      *    compensation accumulates on each record, and
      *    each passenger is written to STANDBY with the
      *    reason (VOLUNTEER or INVOLUNTARY).
           MOVE WS-G-PNR(WS-VICTIM-IDX) TO WS-TMP-PNR
           IF WS-G-VOL(WS-VICTIM-IDX) = 'Y'
               MOVE 'VOLUNTEER' TO WS-BUMP-REASON
           ELSE
               MOVE 'INVOLUNTARY' TO WS-BUMP-REASON
           END-IF
           MOVE 0 TO WS-KEY-COUNT WS-KEY-DONE
           MOVE LOW-VALUES TO PS-KEY
           EXEC CICS STARTBR
               FILE('PAXVSAM')
               RIDFLD(PS-KEY)
               GTEQ
               RESP(WS-RESP)
           END-EXEC
           MOVE 'N' TO WS-DONE
           IF WS-RESP NOT = RC-NORMAL
               MOVE 'Y' TO WS-DONE
           END-IF
           PERFORM UNTIL WS-DONE = 'Y'
               EXEC CICS READNEXT
                   FILE('PAXVSAM')
                   INTO(PS-REC)
                   RIDFLD(PS-KEY)
                   RESP(WS-RESP)
               END-EXEC
               IF WS-RESP NOT = RC-NORMAL
                   MOVE 'Y' TO WS-DONE
               ELSE
                   IF PS-FLIGHT = WS-OS-FLT
                      AND PS-PNR = WS-TMP-PNR
                      AND PS-STATUS = 'ACTIVE'
                      AND WS-KEY-COUNT < 30
                       ADD 1 TO WS-KEY-COUNT
                       MOVE PS-KEY
                           TO WS-K-KEY(WS-KEY-COUNT)
                   END-IF
               END-IF
           END-PERFORM
           EXEC CICS ENDBR
               FILE('PAXVSAM')
               RESP(WS-RESP)
           END-EXEC
           PERFORM VARYING WS-SCAN-I FROM 1 BY 1
               UNTIL WS-SCAN-I > WS-KEY-COUNT
               MOVE WS-K-KEY(WS-SCAN-I) TO PS-KEY
               EXEC CICS READ
                   FILE('PAXVSAM')
                   INTO(PS-REC)
                   RIDFLD(PS-KEY)
                   UPDATE
                   RESP(WS-RESP)
               END-EXEC
               IF WS-RESP = RC-NORMAL
                   MOVE 'BUMPED' TO PS-STATUS
                   ADD WS-BUMP-COMP-EACH TO PS-COMP
                   EXEC CICS REWRITE
                       FILE('PAXVSAM')
                       FROM(PS-REC)
                       RESP(WS-RESP)
                   END-EXEC
                   IF WS-RESP = RC-NORMAL
                       ADD 1 TO WS-KEY-DONE
                       PERFORM EVAL-PS-PROTECTION
                       MOVE PS-FLIGHT TO WS-SB-FLT
                       MOVE PS-PNR TO WS-SB-PNR
                       MOVE PS-SEAT TO WS-SB-SEAT
                       MOVE PS-NAME TO WS-SB-NAME
                       MOVE WS-BUMP-REASON TO WS-SB-REASON
                       MOVE WS-PS-PROT TO WS-SB-PROT
                       MOVE WS-PS-WHY TO WS-SB-WHY
                       MOVE WS-BUMP-COMP-EACH TO WS-SB-COMP
                       PERFORM WRITE-STANDBY
      *                Named bump output: seat, name, PNR,
      *                full reason, GBP 350 UK261 with
      *                units (voucher for a volunteer).
                       MOVE PS-SEAT(1:3) TO WS-BL-SEAT
                       MOVE PS-NAME(1:20) TO WS-BL-NAME
                       MOVE PS-PNR TO WS-BL-PNR
                       MOVE WS-BUMP-REASON TO WS-BL-REASON
                       IF WS-BUMP-REASON = 'VOLUNTEER'
                           MOVE 'voucher GBP 350 UK261 35000m'
                               TO WS-BL-COMP
                       ELSE
                           MOVE 'GBP 350 UK261 (35000 minor)'
                               TO WS-BL-COMP
                       END-IF
                       PERFORM ADD-BUMP-LINE
                   END-IF
               END-IF
           END-PERFORM
           IF WS-KEY-DONE > 0
               ADD WS-KEY-DONE TO WS-BUMPED
               ADD 1 TO WS-BUMP-GROUPS
               COMPUTE WS-COMP-AMT =
                   WS-KEY-DONE * WS-BUMP-COMP-EACH
               MOVE 'BUMP' TO WS-JEV
               MOVE WS-KEY-DONE TO WS-CNT-ED
               MOVE SPACES TO WS-JDET
               STRING WS-TMP-PNR ' ' WS-OS-FLT(1:6)
                   ' n' WS-CNT-ED ' '
                   WS-BUMP-REASON(1:3)
                   ' GBP 350 UK261 35000m ea'
                   DELIMITED BY SIZE INTO WS-JDET
               END-STRING
               PERFORM JOURNAL-IT
           END-IF.
       OP-OVERSELL-BKG.
           MOVE WS-RT-OPFLT TO FL-KEY
           EXEC CICS READ
               FILE('FLIGHTS')
               INTO(FL-REC)
               RIDFLD(FL-KEY)
               RESP(WS-RESP)
           END-EXEC
           IF WS-RESP NOT = RC-NORMAL
               MOVE SPACES TO WS-MSG
               STRING 'Flight ' WS-RT-OPFLT ' not in FLIGHTS'
                   DELIMITED BY SIZE INTO WS-MSG
               END-STRING
           ELSE
               MOVE FL-KEY TO WS-OS-FLT
               MOVE FL-CAP TO WS-OS-CAP
               MOVE 0 TO WS-BUMPED WS-TRIES
               PERFORM UNTIL WS-TRIES >= 999
                   ADD 1 TO WS-TRIES
                   PERFORM SCAN-OVERSALE
                   IF WS-OS-COUNT <= WS-OS-CAP
                       MOVE 999 TO WS-TRIES
                   ELSE
                       PERFORM BUMP-VICTIM
                   END-IF
               END-PERFORM
               MOVE WS-RT-OPFLT TO FL-KEY
               EXEC CICS READ
                   FILE('FLIGHTS')
                   INTO(FL-REC)
                   RIDFLD(FL-KEY)
                   RESP(WS-RESP)
               END-EXEC
               PERFORM BUILD-FL-LINE
               MOVE WS-FL-LINE TO WS-RT-OPLINE
               PERFORM FINALIZE-BUMP-LINES
               IF WS-BUMPED = 0
                   MOVE WS-OS-COUNT TO WS-COUNT-ED
                   MOVE WS-OS-CAP TO WS-CAP-ED
                   MOVE SPACES TO WS-MSG
                   STRING 'No oversell: active pax'
                       WS-COUNT-ED ' capacity' WS-CAP-ED
                       DELIMITED BY SIZE INTO WS-MSG
                   END-STRING
               ELSE
                   MOVE WS-BUMPED TO WS-CNT-ED
                   MOVE SPACES TO WS-MSG
                   STRING 'Bumped' WS-CNT-ED
                       ' bookings, volunteers first; '
                       'names/reasons below'
                       DELIMITED BY SIZE INTO WS-MSG
                   END-STRING
               END-IF
           END-IF.
       SCAN-OVERSALE.
      *    Count active passengers on WS-OS-FLT (either leg)
      *    and pick the bump victim: volunteers enrolled
      *    on STANDBY first, then lowest fare, then
      *    latest booking sequence. BOOKINGS carries no
      *    age/medical/priority, so protection applies
      *    on the PASSENGERS path only.
           PERFORM LOAD-VOLUNTEERS
           MOVE 0 TO WS-OS-COUNT WS-VICTIM-SEQ
           MOVE SPACES TO WS-VICTIM-PNR
           MOVE 'N' TO WS-VICTIM-VOL
           MOVE 999999999 TO WS-VICTIM-FARE
           MOVE SPACES TO BK-KEY
           EXEC CICS STARTBR
               FILE('BOOKINGS')
               RIDFLD(BK-KEY)
               GTEQ
               RESP(WS-RESP)
           END-EXEC
           MOVE 'N' TO WS-DONE
           IF WS-RESP NOT = RC-NORMAL
               MOVE 'Y' TO WS-DONE
           END-IF
           PERFORM UNTIL WS-DONE = 'Y'
               EXEC CICS READNEXT
                   FILE('BOOKINGS')
                   INTO(BK-REC)
                   RIDFLD(BK-KEY)
                   RESP(WS-RESP)
               END-EXEC
               IF WS-RESP NOT = RC-NORMAL
                   MOVE 'Y' TO WS-DONE
               ELSE
                   IF (BK-FLT = WS-OS-FLT
                      OR BK-FLT2 = WS-OS-FLT)
                      AND BK-STATUS NOT = 'CANCELLED'
                      AND BK-STATUS NOT = 'BUMPED'
                       ADD BK-PAX TO WS-OS-COUNT
                       MOVE WS-OS-FLT TO WS-VOL-FLT
                       MOVE BK-KEY TO WS-VOL-PNR
                       PERFORM CHECK-VOLUNTEER
                       MOVE WS-VOL-FLAG TO WS-CAND-VOL
                       IF (WS-CAND-VOL = 'Y'
                          AND WS-VICTIM-VOL = 'N')
                          OR (WS-CAND-VOL = WS-VICTIM-VOL
                          AND (BK-FARE < WS-VICTIM-FARE
                          OR (BK-FARE = WS-VICTIM-FARE
                          AND BK-SEQ > WS-VICTIM-SEQ)))
                           MOVE BK-KEY TO WS-VICTIM-PNR
                           MOVE BK-FARE TO WS-VICTIM-FARE
                           MOVE BK-SEQ TO WS-VICTIM-SEQ
                           MOVE BK-PAX TO WS-VICTIM-PAX
                           MOVE WS-CAND-VOL
                               TO WS-VICTIM-VOL
                       END-IF
                   END-IF
               END-IF
           END-PERFORM
           EXEC CICS ENDBR
               FILE('BOOKINGS')
               RESP(WS-RESP)
           END-EXEC.
       BUMP-VICTIM.
           MOVE WS-VICTIM-PNR TO BK-KEY
           EXEC CICS READ
               FILE('BOOKINGS')
               INTO(BK-REC)
               RIDFLD(BK-KEY)
               UPDATE
               RESP(WS-RESP)
           END-EXEC
           IF WS-RESP = RC-NORMAL
      *        Compensation is the full fare paid.
               MOVE BK-FARE TO WS-COMP-AMT
               ADD WS-COMP-AMT TO BK-COMP
               MOVE 'BUMPED' TO BK-STATUS
               MOVE BK-SEAT TO WS-SB-SEAT
               MOVE BK-NAME TO WS-SB-NAME
               MOVE SPACES TO BK-SEAT
               MOVE BK-PAX TO WS-VICTIM-PAX
               EXEC CICS REWRITE
                   FILE('BOOKINGS')
                   FROM(BK-REC)
                   RESP(WS-RESP)
               END-EXEC
               ADD 1 TO WS-BUMPED
               MOVE WS-OS-FLT TO WS-SB-FLT
               MOVE BK-KEY TO WS-SB-PNR
               IF WS-VICTIM-VOL = 'Y'
                   MOVE 'VOLUNTEER' TO WS-SB-REASON
               ELSE
                   MOVE 'INVOLUNTARY' TO WS-SB-REASON
               END-IF
               MOVE WS-SB-REASON TO WS-BUMP-REASON
               MOVE 'N' TO WS-SB-PROT
               MOVE SPACES TO WS-SB-WHY
               MOVE WS-COMP-AMT TO WS-SB-COMP
               PERFORM WRITE-STANDBY
      *        Named bump output with units (full fare
      *        paid, AUD minor units on this path).
               MOVE BK-SEAT(1:3) TO WS-BL-SEAT
               MOVE BK-NAME(1:20) TO WS-BL-NAME
               MOVE BK-KEY TO WS-BL-PNR
               MOVE WS-BUMP-REASON TO WS-BL-REASON
               MOVE WS-COMP-AMT TO WS-COMP-ED
               MOVE SPACES TO WS-BL-COMP
               STRING 'comp' WS-COMP-ED ' AUD minor'
                   DELIMITED BY SIZE INTO WS-BL-COMP
               END-STRING
               PERFORM ADD-BUMP-LINE
               MOVE 'BUMP' TO WS-JEV
               MOVE BK-FARE TO WS-FARE-ED
               MOVE WS-COMP-AMT TO WS-COMP-ED
               MOVE BK-SEQ TO WS-SEQ5-ED
               MOVE SPACES TO WS-JDET
               STRING BK-KEY ' ' WS-OS-FLT(1:6)
                   ' f' WS-FARE-ED ' c' WS-COMP-ED
                   ' s' WS-SEQ5-ED ' '
                   WS-BUMP-REASON(1:3)
                   DELIMITED BY SIZE INTO WS-JDET
               END-STRING
               PERFORM JOURNAL-IT
      *        The freed sellable seats go back on the flight.
               MOVE WS-OS-FLT TO WS-SV-FLT
               MOVE SPACES TO WS-SV-FLT2
               MOVE 'Y' TO WS-SV-CABIN
               MOVE WS-VICTIM-PAX TO WS-SV-PAX
               PERFORM FREE-INVENTORY
           END-IF.
       PROC-FMT.
           EXEC CICS RECEIVE
               MAP('FMTMAP')
               MAPSET('FLYMAP')
               INTO(FMTMAPI)
               RESP(WS-RESP)
           END-EXEC
           MOVE FMACTI TO WS-RT-FMACT
           MOVE FMFLTI TO WS-RT-FMFLT
           MOVE FMFROMI TO WS-RT-FMFROM
           MOVE FMTOI TO WS-RT-FMTO
           MOVE FMDEPI TO WS-RT-FMDEP
           MOVE FMARRI TO WS-RT-FMARR
           MOVE FMFAREI TO WS-RT-FMFARE
           MOVE FMCAPI TO WS-RT-FMCAP
           MOVE FMOVERI TO WS-RT-FMOVER
           MOVE FMFSTI TO WS-RT-FMFST
           MOVE FMOPERI TO WS-RT-FMOPER
           INSPECT WS-RT-FMACT CONVERTING WS-ALPHA-LOW
               TO WS-ALPHA-HIGH
           INSPECT WS-RT-FMFLT CONVERTING WS-ALPHA-LOW
               TO WS-ALPHA-HIGH
           INSPECT WS-RT-FMFROM CONVERTING WS-ALPHA-LOW
               TO WS-ALPHA-HIGH
           INSPECT WS-RT-FMTO CONVERTING WS-ALPHA-LOW
               TO WS-ALPHA-HIGH
           INSPECT WS-RT-FMOPER CONVERTING WS-ALPHA-LOW
               TO WS-ALPHA-HIGH
           PERFORM ENQ-BOOKING
           IF CA-COMP = 'ZORIN'
               MOVE SPACES TO WS-MSG
               STRING 'DENY_COMPANY flight maint is '
                   'FLYLO or DRAX'
                   DELIMITED BY SIZE INTO WS-MSG
               END-STRING
           ELSE
               EVALUATE WS-RT-FMACT
                   WHEN 'A'
                       PERFORM FM-ADD
                   WHEN 'R'
                       PERFORM FM-REMOVE
                   WHEN 'D'
                       PERFORM FM-DISPLAY
                   WHEN OTHER
                       MOVE 'Action is A R or D' TO WS-MSG
               END-EVALUATE
           END-IF
           PERFORM DEQ-BOOKING
           PERFORM SEND-FMT.
       FM-ADD.
           MOVE 'Y' TO WS-OK
           MOVE SPACES TO WS-NUM-X
           MOVE WS-RT-FMDEP TO WS-NUM-X
           PERFORM CONVERT-NUM
           MOVE WS-NUM-VAL TO WS-FM-DEP
           IF WS-NUM-OK NOT = 'Y'
               MOVE 'N' TO WS-OK
           END-IF
           MOVE SPACES TO WS-NUM-X
           MOVE WS-RT-FMARR TO WS-NUM-X
           PERFORM CONVERT-NUM
           MOVE WS-NUM-VAL TO WS-FM-ARR
           IF WS-NUM-OK NOT = 'Y'
               MOVE 'N' TO WS-OK
           END-IF
           MOVE SPACES TO WS-NUM-X
           MOVE WS-RT-FMFARE TO WS-NUM-X
           PERFORM CONVERT-NUM
           MOVE WS-NUM-VAL TO WS-FM-FARE
           IF WS-NUM-OK NOT = 'Y'
               MOVE 'N' TO WS-OK
           END-IF
           MOVE SPACES TO WS-NUM-X
           MOVE WS-RT-FMCAP TO WS-NUM-X
           PERFORM CONVERT-NUM
           MOVE WS-NUM-VAL TO WS-FM-CAP
           IF WS-NUM-OK NOT = 'Y'
               MOVE 'N' TO WS-OK
           END-IF
           MOVE SPACES TO WS-NUM-X
           MOVE WS-RT-FMOVER TO WS-NUM-X
           PERFORM CONVERT-NUM
           MOVE WS-NUM-VAL TO WS-FM-OVER
           IF WS-NUM-OK NOT = 'Y'
               MOVE 'N' TO WS-OK
           END-IF
           MOVE SPACES TO WS-NUM-X
           MOVE WS-RT-FMFST TO WS-NUM-X
           PERFORM CONVERT-NUM
           MOVE WS-NUM-VAL TO WS-FM-FST
           IF WS-NUM-OK NOT = 'Y'
               MOVE 'N' TO WS-OK
           END-IF
           IF WS-RT-FMOPER = SPACES
               MOVE 'FLYLO' TO WS-RT-FMOPER
           END-IF
           IF WS-OK NOT = 'Y'
              OR WS-RT-FMFLT = SPACES
              OR WS-RT-FMFROM = SPACES
              OR WS-RT-FMTO = SPACES
              OR WS-RT-FMFROM = WS-RT-FMTO
              OR WS-FM-CAP = 0
              OR WS-FM-FST > WS-FM-CAP
              OR WS-FM-DEP > 2359 OR WS-FM-ARR > 2359
               MOVE 'N' TO WS-OK
               MOVE SPACES TO WS-MSG
               STRING 'Flight, route, times, capacity and '
                   'first seats must be valid'
                   DELIMITED BY SIZE INTO WS-MSG
               END-STRING
           END-IF
           IF WS-OK = 'Y'
               MOVE WS-RT-FMFLT TO FL-KEY
               EXEC CICS READ
                   FILE('FLIGHTS')
                   INTO(FL-REC)
                   RIDFLD(FL-KEY)
                   RESP(WS-RESP)
               END-EXEC
               IF WS-RESP = RC-NORMAL
                   MOVE 'N' TO WS-OK
                   MOVE SPACES TO WS-MSG
                   STRING 'REJECT_DUPLICATE_FLIGHT '
                       WS-RT-FMFLT
                       DELIMITED BY SIZE INTO WS-MSG
                   END-STRING
               END-IF
           END-IF
           IF WS-OK = 'Y'
               MOVE SPACES TO FL-REC
               MOVE WS-RT-FMFLT TO FL-KEY
               MOVE WS-RT-FMFROM TO FL-FROM
               MOVE WS-RT-FMTO TO FL-TO
               MOVE WS-FM-DEP TO FL-DEP
               MOVE WS-FM-ARR TO FL-ARR
               MOVE WS-FM-FARE TO FL-FARE
               MOVE 'AUD' TO FL-CUR
               COMPUTE WS-COUNT = WS-FM-CAP + WS-FM-OVER
               IF WS-COUNT > 999
                   MOVE 999 TO FL-SEATS
               ELSE
                   MOVE WS-COUNT TO FL-SEATS
               END-IF
               MOVE WS-FM-CAP TO FL-CAP
               MOVE WS-FM-OVER TO FL-OVER
               MOVE WS-FM-FST TO FL-FSEATS
               MOVE 'ON_TIME' TO FL-STATUS
               MOVE WS-RT-FMOPER TO FL-OPER
               EXEC CICS WRITE
                   FILE('FLIGHTS')
                   FROM(FL-REC)
                   RIDFLD(FL-KEY)
                   RESP(WS-RESP)
               END-EXEC
               IF WS-RESP = RC-NORMAL
                   MOVE 'FLIGHT_ADD' TO WS-JEV
                   MOVE SPACES TO WS-JDET
                   STRING FL-KEY ' ' FL-FROM '-' FL-TO
                       ' cap ' FL-CAP ' over ' FL-OVER
                       DELIMITED BY SIZE INTO WS-JDET
                   END-STRING
                   PERFORM JOURNAL-IT
                   PERFORM BUILD-FL-LINE
                   MOVE WS-FL-LINE TO WS-RT-FMLINE
                   MOVE SPACES TO WS-MSG
                   STRING 'ADDED flight ' FL-KEY
                       ' sellable seats = capacity+overlimit'
                       DELIMITED BY SIZE INTO WS-MSG
                   END-STRING
               ELSE
                   MOVE WS-RESP TO WS-COUNT-ED
                   MOVE SPACES TO WS-MSG
                   STRING 'Flight write failed, CICS resp'
                       WS-COUNT-ED
                       DELIMITED BY SIZE INTO WS-MSG
                   END-STRING
               END-IF
           END-IF.
       FM-REMOVE.
           MOVE WS-RT-FMFLT TO FL-KEY
           EXEC CICS READ
               FILE('FLIGHTS')
               INTO(FL-REC)
               RIDFLD(FL-KEY)
               RESP(WS-RESP)
           END-EXEC
           IF WS-RESP NOT = RC-NORMAL
               MOVE SPACES TO WS-MSG
               STRING 'Flight ' WS-RT-FMFLT
                   ' not in FLIGHTS'
                   DELIMITED BY SIZE INTO WS-MSG
               END-STRING
           ELSE
               MOVE FL-KEY TO WS-OS-FLT
               PERFORM SCAN-OVERSALE
               IF WS-OS-COUNT > 0
                   MOVE WS-OS-COUNT TO WS-COUNT-ED
                   MOVE SPACES TO WS-MSG
                   STRING 'REJECT_HAS_BOOKINGS ' WS-RT-FMFLT
                       ' active pax' WS-COUNT-ED
                       DELIMITED BY SIZE INTO WS-MSG
                   END-STRING
               ELSE
                   MOVE WS-RT-FMFLT TO FL-KEY
                   EXEC CICS DELETE
                       FILE('FLIGHTS')
                       RIDFLD(FL-KEY)
                       RESP(WS-RESP)
                   END-EXEC
                   IF WS-RESP = RC-NORMAL
                       MOVE 'FLIGHT_REMOVE' TO WS-JEV
                       MOVE WS-RT-FMFLT TO WS-JDET
                       PERFORM JOURNAL-IT
                       MOVE SPACES TO WS-RT-FMLINE
                       MOVE SPACES TO WS-MSG
                       STRING 'REMOVED flight ' WS-RT-FMFLT
                           DELIMITED BY SIZE INTO WS-MSG
                       END-STRING
                   ELSE
                       MOVE WS-RESP TO WS-COUNT-ED
                       MOVE SPACES TO WS-MSG
                       STRING 'Remove failed, CICS resp'
                           WS-COUNT-ED
                           DELIMITED BY SIZE INTO WS-MSG
                       END-STRING
                   END-IF
               END-IF
           END-IF.
       FM-DISPLAY.
           MOVE WS-RT-FMFLT TO FL-KEY
           EXEC CICS READ
               FILE('FLIGHTS')
               INTO(FL-REC)
               RIDFLD(FL-KEY)
               RESP(WS-RESP)
           END-EXEC
           IF WS-RESP NOT = RC-NORMAL
               MOVE SPACES TO WS-MSG
               STRING 'Flight ' WS-RT-FMFLT
                   ' not in FLIGHTS'
                   DELIMITED BY SIZE INTO WS-MSG
               END-STRING
           ELSE
               PERFORM BUILD-FL-LINE
               MOVE WS-FL-LINE TO WS-RT-FMLINE
               MOVE 'Displayed from FLIGHTS' TO WS-MSG
           END-IF.
       PROC-PAX.
           EXEC CICS RECEIVE
               MAP('PAXMAP')
               MAPSET('FLYMAP')
               INTO(PAXMAPI)
               RESP(WS-RESP)
           END-EXEC
           MOVE PXACTI TO WS-RT-PXACT
           MOVE PXPNRI TO WS-RT-PXPNR
           MOVE PXFLTI TO WS-RT-PXFLT
           MOVE PXNAMEI TO WS-RT-PXNAME
           MOVE PXCABI TO WS-RT-PXCAB
           INSPECT WS-RT-PXACT CONVERTING WS-ALPHA-LOW
               TO WS-ALPHA-HIGH
           INSPECT WS-RT-PXPNR CONVERTING WS-ALPHA-LOW
               TO WS-ALPHA-HIGH
           INSPECT WS-RT-PXFLT CONVERTING WS-ALPHA-LOW
               TO WS-ALPHA-HIGH
           INSPECT WS-RT-PXCAB CONVERTING WS-ALPHA-LOW
               TO WS-ALPHA-HIGH
           IF WS-RT-PXCAB = SPACES
               MOVE 'Y' TO WS-RT-PXCAB
           END-IF
           MOVE SPACES TO WS-PS-ROWS
           MOVE 'N' TO WS-DETAIL-FLAG
           PERFORM ENQ-BOOKING
           IF CA-COMP NOT = 'FLYLO'
               MOVE SPACES TO WS-MSG
               STRING 'DENY_COMPANY passengers need '
                   'FLYLO/AGENT'
                   DELIMITED BY SIZE INTO WS-MSG
               END-STRING
           ELSE
               EVALUATE WS-RT-PXACT
                   WHEN 'A'
                       PERFORM PX-ADD
                   WHEN 'R'
                       PERFORM PX-REMOVE
                   WHEN 'D'
                       PERFORM PX-DISPLAY
                   WHEN 'V'
                       PERFORM PX-VOLUNTEER
                   WHEN OTHER
                       MOVE 'Action is A R D or V' TO WS-MSG
               END-EVALUATE
           END-IF
           PERFORM DEQ-BOOKING
           IF WS-DETAIL-FLAG = 'Y'
               PERFORM SEND-PAXDTL
           ELSE
               PERFORM SEND-PAX
           END-IF.
       PX-ADD.
           MOVE 'Y' TO WS-OK
           IF WS-RT-PXFLT = SPACES
              OR WS-RT-PXNAME = SPACES
              OR (WS-RT-PXCAB NOT = 'F'
              AND WS-RT-PXCAB NOT = 'Y')
               MOVE 'N' TO WS-OK
               MOVE 'Flight, name and cabin F/Y required'
                   TO WS-MSG
           END-IF
           IF WS-OK = 'Y'
      *        Same overbook limit as booking: active
      *        passengers + 1 must fit capacity+overlimit.
               MOVE WS-RT-PXFLT TO WS-CHK-FLT
               MOVE 1 TO WS-CHK-PAX
               MOVE WS-RT-PXCAB TO WS-CHK-CABIN
               PERFORM CHECK-ONE-LEG
           END-IF
           IF WS-OK = 'Y'
               MOVE FL-FARE TO WS-TOTAL-FARE
               IF WS-RT-PXCAB = 'F'
                   COMPUTE WS-TOTAL-FARE = WS-TOTAL-FARE * 3
               END-IF
               PERFORM NEXT-BK-SEQ
               MOVE 0 TO WS-TRIES
               MOVE RC-DUPREC TO WS-RESP
               PERFORM UNTIL WS-RESP NOT = RC-DUPREC
                          OR WS-TRIES >= 100
                   ADD 1 TO WS-TRIES
                   MOVE SPACES TO BK-REC
                   MOVE WS-NEXTSEQ TO WS-SEQ5-ED
                   STRING 'PNR' WS-SEQ5-ED
                       DELIMITED BY SIZE INTO BK-KEY
                   END-STRING
                   MOVE WS-RT-PXFLT TO BK-FLT
                   MOVE SPACES TO BK-FLT2
                   MOVE WS-RT-PXNAME TO BK-NAME
                   MOVE 1 TO BK-PAX
                   MOVE 'FLYLO' TO BK-COMPANY
                   MOVE 'FLYLO_VALUE' TO BK-RULE
                   MOVE WS-TOTAL-FARE TO BK-FARE
                   MOVE 'AUD' TO BK-CUR
                   MOVE 'CONFIRMED' TO BK-STATUS
                   MOVE 0 TO BK-BAG BK-COMP
                   MOVE 'N' TO BK-CHECKED BK-BOARDED
                   MOVE WS-RT-PXCAB TO BK-CABIN
                   MOVE SPACES TO BK-SEAT
                   MOVE WS-NEXTSEQ TO BK-SEQ
                   EXEC CICS WRITE
                       FILE('BOOKINGS')
                       FROM(BK-REC)
                       RIDFLD(BK-KEY)
                       RESP(WS-RESP)
                   END-EXEC
                   IF WS-RESP = RC-DUPREC
                       ADD 1 TO WS-NEXTSEQ
                   END-IF
               END-PERFORM
               IF WS-RESP NOT = RC-NORMAL
                   MOVE WS-RESP TO WS-COUNT-ED
                   MOVE SPACES TO WS-MSG
                   STRING 'Passenger write failed, resp'
                       WS-COUNT-ED
                       DELIMITED BY SIZE INTO WS-MSG
                   END-STRING
               ELSE
                   MOVE WS-RT-PXFLT TO WS-SV-FLT
                   MOVE 1 TO WS-SV-PAX
                   MOVE WS-RT-PXCAB TO WS-SV-CABIN
                   PERFORM DECREMENT-LEG
                   MOVE 'PAX_ADD' TO WS-JEV
                   MOVE SPACES TO WS-JDET
                   STRING BK-KEY ' ' BK-FLT ' '
                       WS-TOTAL-FARE ' AUD '
                       WS-RT-PXNAME(1:15)
                       DELIMITED BY SIZE INTO WS-JDET
                   END-STRING
                   PERFORM JOURNAL-IT
                   PERFORM BUILD-BK-LINE
                   MOVE WS-BK-LINE TO WS-RT-PXLINE
                   MOVE BK-KEY TO WS-RT-PXPNR
                   MOVE WS-TOTAL-FARE TO WS-FARE-ED
                   MOVE SPACES TO WS-MSG
                   STRING 'ADDED passenger ' BK-KEY
                       ' fare' WS-FARE-ED ' AUD'
                       DELIMITED BY SIZE INTO WS-MSG
                   END-STRING
               END-IF
           END-IF.
       PX-REMOVE.
           MOVE WS-RT-PXPNR TO BK-KEY
           EXEC CICS READ
               FILE('BOOKINGS')
               INTO(BK-REC)
               RIDFLD(BK-KEY)
               RESP(WS-RESP)
           END-EXEC
           IF WS-RESP NOT = RC-NORMAL
               MOVE SPACES TO WS-MSG
               STRING 'PNR ' WS-RT-PXPNR ' not in BOOKINGS'
                   DELIMITED BY SIZE INTO WS-MSG
               END-STRING
           ELSE
               PERFORM MG-REMOVE
               MOVE WS-RT-LINE TO WS-RT-PXLINE
           END-IF.
       PX-DISPLAY.
      *    D on PAXMAP: a PNR in PASSENGERS shows the whole
      *    group (header, protection, one line per
      *    passenger); a seat plus flight shows that
      *    passenger in full, every CSV field; anything
      *    else falls back to the BOOKINGS display.
           MOVE SPACES TO WS-PS-ROWS
           MOVE 0 TO WS-PS-FOUND
           PERFORM PX-SCAN-GROUP
           IF WS-PS-FOUND > 0
               MOVE SPACES TO WS-PS-ROW(1)
               STRING WS-TMP-FLT ' ' WS-TMP-ROUTE ' '
                   WS-TMP-PNR ' ' WS-TMP-GNAME
                   DELIMITED BY SIZE INTO WS-PS-ROW(1)
               END-STRING
               MOVE WS-ADJ-VIOL TO WS-FST-ED
               MOVE SPACES TO WS-PS-ROW(2)
               STRING WS-TMP-GTYPE ' protected '
                   WS-PS-GPROT ' ' WS-PS-GWHY
                   ' ADJ-VIOLATION' WS-FST-ED
                   DELIMITED BY SIZE INTO WS-PS-ROW(2)
               END-STRING
               MOVE WS-PS-ROW(1) TO WS-RT-PXLINE
               MOVE WS-PS-FOUND TO WS-COUNT-ED
               MOVE SPACES TO WS-MSG
               STRING 'PASSENGERS group ' WS-TMP-PNR
                   ' pax' WS-COUNT-ED ' protected '
                   WS-PS-GPROT ' adj-viol' WS-FST-ED
                   DELIMITED BY SIZE INTO WS-MSG
               END-STRING
           ELSE
               PERFORM PX-SEAT-DETAIL
               IF WS-PS-FOUND = 0
                   MOVE WS-RT-PXPNR TO BK-KEY
                   EXEC CICS READ
                       FILE('BOOKINGS')
                       INTO(BK-REC)
                       RIDFLD(BK-KEY)
                       RESP(WS-RESP)
                   END-EXEC
                   IF WS-RESP NOT = RC-NORMAL
                       MOVE SPACES TO WS-MSG
                       STRING 'PNR ' WS-RT-PXPNR
                           ' not in PASSENGERS/BOOKINGS'
                           DELIMITED BY SIZE INTO WS-MSG
                       END-STRING
                   ELSE
                       PERFORM BUILD-BK-LINE
                       MOVE WS-BK-LINE TO WS-RT-PXLINE
                       MOVE 'Displayed from BOOKINGS'
                           TO WS-MSG
                   END-IF
               END-IF
           END-IF.
       PX-SCAN-GROUP.
      *    Whole PNR group from PASSENGERS. Members are
      *    collected first so each child<12 can be flagged
      *    ADJ-VIOLATION when no adult 18+ of the same PNR
      *    sits beside them in the same row (C|D across
      *    the aisle is not beside). Display rows 3-10
      *    show the first 8 members.
           MOVE 'N' TO WS-PS-GPROT
           MOVE SPACES TO WS-PS-GWHY WS-TMP-FLT
               WS-TMP-ROUTE WS-TMP-PNR WS-TMP-GNAME
               WS-TMP-GTYPE
           MOVE 0 TO WS-MEM-COUNT
           MOVE LOW-VALUES TO PS-KEY
           EXEC CICS STARTBR
               FILE('PAXVSAM')
               RIDFLD(PS-KEY)
               GTEQ
               RESP(WS-RESP)
           END-EXEC
           MOVE 'N' TO WS-DONE
           IF WS-RESP NOT = RC-NORMAL
               MOVE 'Y' TO WS-DONE
           END-IF
           PERFORM UNTIL WS-DONE = 'Y'
               EXEC CICS READNEXT
                   FILE('PAXVSAM')
                   INTO(PS-REC)
                   RIDFLD(PS-KEY)
                   RESP(WS-RESP)
               END-EXEC
               IF WS-RESP NOT = RC-NORMAL
                   MOVE 'Y' TO WS-DONE
               ELSE
                   IF PS-PNR = WS-RT-PXPNR
                      AND (WS-RT-PXFLT = SPACES
                      OR PS-FLIGHT = WS-RT-PXFLT)
                       ADD 1 TO WS-PS-FOUND
                       IF WS-PS-FOUND = 1
                           MOVE PS-FLIGHT TO WS-TMP-FLT
                           MOVE PS-ROUTE TO WS-TMP-ROUTE
                           MOVE PS-PNR TO WS-TMP-PNR
                           MOVE PS-GROUP-NAME
                               TO WS-TMP-GNAME
                           MOVE PS-GROUP-TYPE
                               TO WS-TMP-GTYPE
                       END-IF
                       PERFORM EVAL-PS-PROTECTION
                       IF WS-PS-PROT = 'Y'
                           MOVE 'Y' TO WS-PS-GPROT
                       END-IF
                       IF WS-PS-WHY(1:7) NOT = SPACES
                           MOVE 'MEDICAL'
                               TO WS-PS-GWHY(1:7)
                       END-IF
                       IF WS-PS-WHY(9:8) NOT = SPACES
                           MOVE 'CHILD<12'
                               TO WS-PS-GWHY(9:8)
                       END-IF
                       IF WS-PS-WHY(18:8) NOT = SPACES
                           MOVE 'PRIORITY'
                               TO WS-PS-GWHY(18:8)
                       END-IF
                       PERFORM MEM-ADD-PS
                   END-IF
               END-IF
           END-PERFORM
           EXEC CICS ENDBR
               FILE('PAXVSAM')
               RESP(WS-RESP)
           END-EXEC
           PERFORM ADJ-EVAL-ALL
           PERFORM VARYING WS-MEM-IDX FROM 1 BY 1
               UNTIL WS-MEM-IDX > WS-MEM-COUNT
                  OR WS-MEM-IDX > 8
               COMPUTE WS-ROW-IDX = WS-MEM-IDX + 2
               MOVE WS-M-AGE(WS-MEM-IDX) TO WS-FST-ED
               MOVE SPACES TO WS-PS-ROW(WS-ROW-IDX)
               IF WS-M-ADJ(WS-MEM-IDX) = 'N'
                   STRING WS-M-SEAT(WS-MEM-IDX) ' '
                       WS-M-NAME(WS-MEM-IDX) ' age'
                       WS-FST-ED ' '
                       WS-M-DIET(WS-MEM-IDX)(1:18)
                       ' ' WS-M-STATUS(WS-MEM-IDX)
                       ' ADJ-VIOLATION'
                       DELIMITED BY SIZE
                       INTO WS-PS-ROW(WS-ROW-IDX)
                   END-STRING
               ELSE
                   STRING WS-M-SEAT(WS-MEM-IDX) ' '
                       WS-M-NAME(WS-MEM-IDX) ' age'
                       WS-FST-ED ' '
                       WS-M-DIET(WS-MEM-IDX)(1:18)
                       ' ' WS-M-STATUS(WS-MEM-IDX)
                       DELIMITED BY SIZE
                       INTO WS-PS-ROW(WS-ROW-IDX)
                   END-STRING
               END-IF
           END-PERFORM.
       PX-SEAT-DETAIL.
      *    Seat (e.g. 1A) in the PNR field plus flight in
      *    the flight field: the PAXDTL passenger detail
      *    screen, every CSV field verbatim (medical and
      *    notes wrap, never shortened), protection,
      *    child-adjacency flag, standby and cabin row.
           MOVE 0 TO WS-SEAT-ROW-N
           MOVE SPACE TO WS-SEAT-LETTER
           IF WS-RT-PXFLT NOT = SPACES
              AND WS-RT-PXPNR(1:1) IS NUMERIC
               PERFORM VARYING WS-SCAN-I FROM 1 BY 1
                   UNTIL WS-SCAN-I > 8
                   IF WS-RT-PXPNR(WS-SCAN-I:1) IS NUMERIC
                       MOVE WS-RT-PXPNR(WS-SCAN-I:1)
                           TO WS-DIGIT
                       COMPUTE WS-SEAT-ROW-N =
                           WS-SEAT-ROW-N * 10 + WS-DIGIT
                   ELSE
                       IF WS-RT-PXPNR(WS-SCAN-I:1)
                          NOT = SPACE
                           MOVE WS-RT-PXPNR(WS-SCAN-I:1)
                               TO WS-SEAT-LETTER
                       END-IF
                   END-IF
               END-PERFORM
           END-IF
           IF WS-SEAT-ROW-N >= 1 AND WS-SEAT-ROW-N <= 99
              AND WS-SEAT-LETTER >= 'A'
              AND WS-SEAT-LETTER <= 'Z'
               MOVE SPACES TO PS-REC
               MOVE WS-RT-PXFLT TO PS-FLIGHT
               MOVE WS-SEAT-ROW-N TO PS-SEAT-ROW
               MOVE WS-SEAT-LETTER TO PS-SEAT-LETTER
               EXEC CICS READ
                   FILE('PAXVSAM')
                   INTO(PS-REC)
                   RIDFLD(PS-KEY)
                   RESP(WS-RESP)
               END-EXEC
               IF WS-RESP = RC-NORMAL
                   MOVE 1 TO WS-PS-FOUND
                   PERFORM BUILD-PAX-DETAIL
                   MOVE 'Y' TO WS-DETAIL-FLAG
               END-IF
           END-IF.
       CHECK-ONE-LEG.
      *    WS-CHK-FLT / WS-CHK-PAX / WS-CHK-CABIN in,
      *    WS-OK out. The overbook limit is capacity +
      *    overlimit active passengers: booking past it
      *    is REJECT_OVERBOOK_LIMIT even if the sellable
      *    counter has drifted. The counter and the
      *    first-cabin count are checked too. FL-REC is
      *    left holding the flight.
           MOVE WS-CHK-FLT TO FL-KEY
           EXEC CICS READ
               FILE('FLIGHTS')
               INTO(FL-REC)
               RIDFLD(FL-KEY)
               RESP(WS-RESP)
           END-EXEC
           IF WS-RESP NOT = RC-NORMAL
               MOVE 'N' TO WS-OK
               MOVE SPACES TO WS-MSG
               STRING 'Flight ' WS-CHK-FLT
                   ' not in FLIGHTS'
                   DELIMITED BY SIZE INTO WS-MSG
               END-STRING
           ELSE
               COMPUTE WS-SELL-LIMIT = FL-CAP + FL-OVER
               PERFORM COUNT-ACTIVE-BKG
               IF WS-ACTIVE-BKG + WS-CHK-PAX
                      > WS-SELL-LIMIT
                   MOVE 'N' TO WS-OK
                   MOVE WS-ACTIVE-BKG TO WS-COUNT-ED
                   MOVE WS-SELL-LIMIT TO WS-SEQ7-ED
                   MOVE FL-CAP TO WS-CAP-ED
                   MOVE FL-OVER TO WS-FST-ED
                   MOVE SPACES TO WS-MSG
                   STRING 'REJECT_OVERBOOK_LIMIT '
                       WS-CHK-FLT ' active' WS-COUNT-ED
                       ' limit' WS-SEQ7-ED
                       ' cap' WS-CAP-ED
                       '+over' WS-FST-ED
                       DELIMITED BY SIZE INTO WS-MSG
                   END-STRING
               ELSE
                   IF FL-SEATS < WS-CHK-PAX
                      OR (WS-CHK-CABIN = 'F'
                      AND FL-FSEATS < WS-CHK-PAX)
                       MOVE 'N' TO WS-OK
                       MOVE FL-SEATS TO WS-SEATS-ED
                       MOVE SPACES TO WS-MSG
                       STRING 'REJECT_NO_SEATS '
                           WS-CHK-FLT ' sellable'
                           WS-SEATS-ED
                           ' (incl overlimit)'
                           DELIMITED BY SIZE INTO WS-MSG
                       END-STRING
                   END-IF
               END-IF
           END-IF.
       COUNT-ACTIVE-BKG.
      *    Active passengers on WS-CHK-FLT, either leg.
           MOVE 0 TO WS-ACTIVE-BKG
           MOVE SPACES TO BK-KEY
           EXEC CICS STARTBR
               FILE('BOOKINGS')
               RIDFLD(BK-KEY)
               GTEQ
               RESP(WS-RESP)
           END-EXEC
           MOVE 'N' TO WS-DONE
           IF WS-RESP NOT = RC-NORMAL
               MOVE 'Y' TO WS-DONE
           END-IF
           PERFORM UNTIL WS-DONE = 'Y'
               EXEC CICS READNEXT
                   FILE('BOOKINGS')
                   INTO(BK-REC)
                   RIDFLD(BK-KEY)
                   RESP(WS-RESP)
               END-EXEC
               IF WS-RESP NOT = RC-NORMAL
                   MOVE 'Y' TO WS-DONE
               ELSE
                   IF (BK-FLT = WS-CHK-FLT
                      OR BK-FLT2 = WS-CHK-FLT)
                      AND BK-STATUS NOT = 'CANCELLED'
                      AND BK-STATUS NOT = 'BUMPED'
                       ADD BK-PAX TO WS-ACTIVE-BKG
                   END-IF
               END-IF
           END-PERFORM
           EXEC CICS ENDBR
               FILE('BOOKINGS')
               RESP(WS-RESP)
           END-EXEC.
       CANON-SEAT.
      *    WS-SEAT-IN to canonical WS-SEAT-CANON: row
      *    without leading zeros plus one letter, so
      *    012A, 12a (already upper-cased) and 12A are
      *    one seat. WS-SEAT-OK is N for anything else.
           MOVE 0 TO WS-SEAT-ROW-N
           MOVE SPACE TO WS-SEAT-LETTER
           MOVE SPACES TO WS-SEAT-CANON
           MOVE 'Y' TO WS-SEAT-OK
           PERFORM VARYING WS-SCAN-I FROM 1 BY 1
               UNTIL WS-SCAN-I > 4
               IF WS-SEAT-IN(WS-SCAN-I:1) IS NUMERIC
                   IF WS-SEAT-LETTER NOT = SPACE
                       MOVE 'N' TO WS-SEAT-OK
                   END-IF
                   MOVE WS-SEAT-IN(WS-SCAN-I:1) TO WS-DIGIT
                   COMPUTE WS-SEAT-ROW-N =
                       WS-SEAT-ROW-N * 10 + WS-DIGIT
               ELSE
                   IF WS-SEAT-IN(WS-SCAN-I:1) = SPACE
                       CONTINUE
                   ELSE
                       IF WS-SEAT-IN(WS-SCAN-I:1) >= 'A'
                          AND WS-SEAT-IN(WS-SCAN-I:1)
                              <= 'Z'
                          AND WS-SEAT-LETTER = SPACE
                           MOVE WS-SEAT-IN(WS-SCAN-I:1)
                               TO WS-SEAT-LETTER
                       ELSE
                           MOVE 'N' TO WS-SEAT-OK
                       END-IF
                   END-IF
               END-IF
           END-PERFORM
           IF WS-SEAT-ROW-N < 1 OR WS-SEAT-ROW-N > 99
              OR WS-SEAT-LETTER = SPACE
               MOVE 'N' TO WS-SEAT-OK
           END-IF
           IF WS-SEAT-OK = 'Y'
               MOVE WS-SEAT-ROW-N TO WS-FST-ED
               IF WS-SEAT-ROW-N < 10
                   STRING WS-FST-ED(3:1) WS-SEAT-LETTER
                       DELIMITED BY SIZE
                       INTO WS-SEAT-CANON
                   END-STRING
               ELSE
                   STRING WS-FST-ED(2:2) WS-SEAT-LETTER
                       DELIMITED BY SIZE
                       INTO WS-SEAT-CANON
                   END-STRING
               END-IF
           END-IF.
       LOAD-VOLUNTEERS.
      *    STANDBY volunteers (reason VOLUNTEER, status
      *    STANDBY) into a table, so group/booking scans
      *    can test membership without a nested browse.
           MOVE 0 TO WS-VOL-COUNT
           MOVE SPACES TO WS-VOL-TBL
           MOVE LOW-VALUES TO SB-KEY
           EXEC CICS STARTBR
               FILE('STANDBY')
               RIDFLD(SB-KEY)
               GTEQ
               RESP(WS-RESP)
           END-EXEC
           MOVE 'N' TO WS-DONE
           IF WS-RESP NOT = RC-NORMAL
               MOVE 'Y' TO WS-DONE
           END-IF
           PERFORM UNTIL WS-DONE = 'Y'
               EXEC CICS READNEXT
                   FILE('STANDBY')
                   INTO(SB-REC)
                   RIDFLD(SB-KEY)
                   RESP(WS-RESP)
               END-EXEC
               IF WS-RESP NOT = RC-NORMAL
                   MOVE 'Y' TO WS-DONE
               ELSE
                   IF SB-REASON = 'VOLUNTEER'
                      AND SB-STATUS = 'STANDBY'
                      AND WS-VOL-COUNT < 200
                       ADD 1 TO WS-VOL-COUNT
                       MOVE SB-FLIGHT
                           TO WS-V-FLT(WS-VOL-COUNT)
                       MOVE SB-PNR
                           TO WS-V-PNR(WS-VOL-COUNT)
                   END-IF
               END-IF
           END-PERFORM
           EXEC CICS ENDBR
               FILE('STANDBY')
               RESP(WS-RESP)
           END-EXEC.
       CHECK-VOLUNTEER.
           MOVE 'N' TO WS-VOL-FLAG
           PERFORM VARYING WS-VOL-IDX FROM 1 BY 1
               UNTIL WS-VOL-IDX > WS-VOL-COUNT
               IF WS-V-FLT(WS-VOL-IDX) = WS-VOL-FLT
                  AND WS-V-PNR(WS-VOL-IDX) = WS-VOL-PNR
                   MOVE 'Y' TO WS-VOL-FLAG
               END-IF
           END-PERFORM.
       WRITE-STANDBY.
      *    Upsert one STANDBY record from WS-SB-*: a
      *    volunteer enrolment later bumped, or a bump
      *    after a manifest reload, rewrites the same
      *    flight+PNR+seat key and keeps its original
      *    standby sequence.
           MOVE 0 TO WS-SB-MAXSEQ
           MOVE LOW-VALUES TO SB-KEY
           EXEC CICS STARTBR
               FILE('STANDBY')
               RIDFLD(SB-KEY)
               GTEQ
               RESP(WS-RESP)
           END-EXEC
           MOVE 'N' TO WS-DONE
           IF WS-RESP NOT = RC-NORMAL
               MOVE 'Y' TO WS-DONE
           END-IF
           PERFORM UNTIL WS-DONE = 'Y'
               EXEC CICS READNEXT
                   FILE('STANDBY')
                   INTO(SB-REC)
                   RIDFLD(SB-KEY)
                   RESP(WS-RESP)
               END-EXEC
               IF WS-RESP NOT = RC-NORMAL
                   MOVE 'Y' TO WS-DONE
               ELSE
                   IF SB-SEQ > WS-SB-MAXSEQ
                       MOVE SB-SEQ TO WS-SB-MAXSEQ
                   END-IF
               END-IF
           END-PERFORM
           EXEC CICS ENDBR
               FILE('STANDBY')
               RESP(WS-RESP)
           END-EXEC
           COMPUTE WS-SB-NEXTSEQ = WS-SB-MAXSEQ + 1
           PERFORM BUILD-SB-REC
           EXEC CICS WRITE
               FILE('STANDBY')
               FROM(SB-REC)
               RIDFLD(SB-KEY)
               RESP(WS-RESP)
           END-EXEC
           IF WS-RESP = RC-DUPREC
               EXEC CICS READ
                   FILE('STANDBY')
                   INTO(SB-REC)
                   RIDFLD(SB-KEY)
                   UPDATE
                   RESP(WS-RESP)
               END-EXEC
               IF WS-RESP = RC-NORMAL
                   MOVE SB-SEQ TO WS-SB-NEXTSEQ
                   PERFORM BUILD-SB-REC
                   EXEC CICS REWRITE
                       FILE('STANDBY')
                       FROM(SB-REC)
                       RESP(WS-RESP)
                   END-EXEC
               END-IF
           END-IF.
       BUILD-SB-REC.
           MOVE SPACES TO SB-REC
           MOVE WS-SB-FLT TO SB-FLIGHT
           MOVE WS-SB-PNR TO SB-PNR
           MOVE WS-SB-SEAT TO SB-SEAT
           MOVE WS-SB-NAME TO SB-NAME
           MOVE WS-SB-REASON TO SB-REASON
           MOVE 'STANDBY' TO SB-STATUS
           MOVE WS-SB-COMP TO SB-COMP
           MOVE WS-SB-NEXTSEQ TO SB-SEQ
           MOVE WS-SB-PROT TO SB-PROT
           MOVE WS-SB-WHY TO SB-WHY.
       LOOKUP-STANDBY.
           MOVE 'N' TO WS-SB-FOUND
           MOVE SPACES TO SB-REC
           MOVE WS-SB-FLT TO SB-FLIGHT
           MOVE WS-SB-PNR TO SB-PNR
           MOVE WS-SB-SEAT TO SB-SEAT
           EXEC CICS READ
               FILE('STANDBY')
               INTO(SB-REC)
               RIDFLD(SB-KEY)
               RESP(WS-RESP)
           END-EXEC
           IF WS-RESP = RC-NORMAL
               MOVE 'Y' TO WS-SB-FOUND
           END-IF.
       MEM-ADD-PS.
      *    PS-REC (age already in WS-PS-AGE-NUM from
      *    EVAL-PS-PROTECTION) into the member table.
           IF WS-MEM-COUNT < 200
               ADD 1 TO WS-MEM-COUNT
               MOVE PS-PNR TO WS-M-PNR(WS-MEM-COUNT)
               MOVE PS-SEAT TO WS-M-SEAT(WS-MEM-COUNT)
               MOVE PS-SEAT-ROW TO WS-M-ROW(WS-MEM-COUNT)
               MOVE PS-SEAT-LETTER
                   TO WS-M-LETTER(WS-MEM-COUNT)
               MOVE WS-PS-AGE-NUM
                   TO WS-M-AGE(WS-MEM-COUNT)
               MOVE PS-STATUS
                   TO WS-M-STATUS(WS-MEM-COUNT)
               MOVE PS-NAME(1:24)
                   TO WS-M-NAME(WS-MEM-COUNT)
               MOVE PS-DIETARY(1:27)
                   TO WS-M-DIET(WS-MEM-COUNT)
               MOVE '-' TO WS-M-ADJ(WS-MEM-COUNT)
           END-IF.
       ADJ-EVAL-ALL.
      *    Flag every active child<12 with no adult 18+
      *    of the same PNR beside them in the same row.
      *    WS-M-ADJ: Y beside an adult, N ADJ-VIOLATION,
      *    - not an active child. WS-ADJ-VIOL counts N.
           MOVE 0 TO WS-ADJ-VIOL
           PERFORM VARYING WS-MEM-IDX FROM 1 BY 1
               UNTIL WS-MEM-IDX > WS-MEM-COUNT
               MOVE '-' TO WS-M-ADJ(WS-MEM-IDX)
               IF WS-M-STATUS(WS-MEM-IDX) = 'ACTIVE'
                  AND WS-M-AGE(WS-MEM-IDX) < 12
                   MOVE 'N' TO WS-M-ADJ(WS-MEM-IDX)
                   PERFORM ADJ-NEIGHBOURS
                   PERFORM VARYING WS-MEM-JDX FROM 1 BY 1
                       UNTIL WS-MEM-JDX > WS-MEM-COUNT
                       IF WS-MEM-JDX NOT = WS-MEM-IDX
                          AND WS-M-PNR(WS-MEM-JDX)
                              = WS-M-PNR(WS-MEM-IDX)
                          AND WS-M-ROW(WS-MEM-JDX)
                              = WS-M-ROW(WS-MEM-IDX)
                          AND (WS-M-LETTER(WS-MEM-JDX)
                                   = WS-ADJ-L1
                               OR WS-M-LETTER(WS-MEM-JDX)
                                   = WS-ADJ-L2)
                          AND WS-M-AGE(WS-MEM-JDX) >= 18
                          AND WS-M-STATUS(WS-MEM-JDX)
                              = 'ACTIVE'
                           MOVE 'Y'
                               TO WS-M-ADJ(WS-MEM-IDX)
                       END-IF
                   END-PERFORM
                   IF WS-M-ADJ(WS-MEM-IDX) = 'N'
                       ADD 1 TO WS-ADJ-VIOL
                   END-IF
               END-IF
           END-PERFORM.
       ADJ-NEIGHBOURS.
      *    Beside, in a 3-3 cabin A B C | D E F. The
      *    aisle is between C and D: C's only neighbour
      *    is B and D's only neighbour is E. C|D is NOT
      *    adjacent, and neither is the row in front or
      *    behind.
           MOVE SPACES TO WS-ADJ-L1 WS-ADJ-L2
           EVALUATE WS-M-LETTER(WS-MEM-IDX)
               WHEN 'A'
                   MOVE 'B' TO WS-ADJ-L1
               WHEN 'B'
                   MOVE 'A' TO WS-ADJ-L1
                   MOVE 'C' TO WS-ADJ-L2
               WHEN 'C'
                   MOVE 'B' TO WS-ADJ-L1
               WHEN 'D'
                   MOVE 'E' TO WS-ADJ-L1
               WHEN 'E'
                   MOVE 'D' TO WS-ADJ-L1
                   MOVE 'F' TO WS-ADJ-L2
               WHEN 'F'
                   MOVE 'E' TO WS-ADJ-L1
           END-EVALUATE.
       MG-VOLUNTEER.
      *    Enrol a BOOKINGS PNR as volunteer on STANDBY,
      *    one record per leg. Volunteers bump before
      *    any involuntary victim.
           IF BK-STATUS = 'CANCELLED'
              OR BK-STATUS = 'BUMPED'
               MOVE SPACES TO WS-MSG
               STRING 'REJECT_' BK-STATUS ' ' BK-KEY
                   DELIMITED BY SIZE INTO WS-MSG
               END-STRING
           ELSE
               MOVE BK-FLT TO WS-SB-FLT
               MOVE BK-KEY TO WS-SB-PNR
               MOVE BK-SEAT TO WS-SB-SEAT
               MOVE BK-NAME TO WS-SB-NAME
               MOVE 'VOLUNTEER' TO WS-SB-REASON
               MOVE 'N' TO WS-SB-PROT
               MOVE SPACES TO WS-SB-WHY
               MOVE 0 TO WS-SB-COMP
               PERFORM WRITE-STANDBY
               IF BK-FLT2 NOT = SPACES
                   MOVE BK-FLT2 TO WS-SB-FLT
                   PERFORM WRITE-STANDBY
               END-IF
               MOVE 'VOLUNTEER' TO WS-JEV
               MOVE SPACES TO WS-JDET
               STRING BK-KEY ' ' BK-FLT ' STANDBY'
                   DELIMITED BY SIZE INTO WS-JDET
               END-STRING
               PERFORM JOURNAL-IT
               MOVE SPACES TO WS-MSG
               STRING 'VOLUNTEER ' BK-KEY
                   ' bumps first; comp full fare '
                   'AUD minor if bumped'
                   DELIMITED BY SIZE INTO WS-MSG
               END-STRING
           END-IF.
       PX-VOLUNTEER.
      *    Enrol a whole PASSENGERS PNR group as
      *    volunteers on STANDBY. A protected group may
      *    volunteer; protection is recorded, and the
      *    group then bumps before unprotected groups.
           MOVE 0 TO WS-KEY-COUNT WS-KEY-DONE
           MOVE LOW-VALUES TO PS-KEY
           EXEC CICS STARTBR
               FILE('PAXVSAM')
               RIDFLD(PS-KEY)
               GTEQ
               RESP(WS-RESP)
           END-EXEC
           MOVE 'N' TO WS-DONE
           IF WS-RESP NOT = RC-NORMAL
               MOVE 'Y' TO WS-DONE
           END-IF
           PERFORM UNTIL WS-DONE = 'Y'
               EXEC CICS READNEXT
                   FILE('PAXVSAM')
                   INTO(PS-REC)
                   RIDFLD(PS-KEY)
                   RESP(WS-RESP)
               END-EXEC
               IF WS-RESP NOT = RC-NORMAL
                   MOVE 'Y' TO WS-DONE
               ELSE
                   IF PS-PNR = WS-RT-PXPNR
                      AND PS-STATUS = 'ACTIVE'
                      AND (WS-RT-PXFLT = SPACES
                      OR PS-FLIGHT = WS-RT-PXFLT)
                      AND WS-KEY-COUNT < 30
                       ADD 1 TO WS-KEY-COUNT
                       MOVE PS-KEY
                           TO WS-K-KEY(WS-KEY-COUNT)
                   END-IF
               END-IF
           END-PERFORM
           EXEC CICS ENDBR
               FILE('PAXVSAM')
               RESP(WS-RESP)
           END-EXEC
           IF WS-KEY-COUNT = 0
               MOVE SPACES TO WS-MSG
               STRING 'PNR ' WS-RT-PXPNR
                   ' no active PASSENGERS group'
                   DELIMITED BY SIZE INTO WS-MSG
               END-STRING
           ELSE
               PERFORM VARYING WS-SCAN-I FROM 1 BY 1
                   UNTIL WS-SCAN-I > WS-KEY-COUNT
                   MOVE WS-K-KEY(WS-SCAN-I) TO PS-KEY
                   EXEC CICS READ
                       FILE('PAXVSAM')
                       INTO(PS-REC)
                       RIDFLD(PS-KEY)
                       RESP(WS-RESP)
                   END-EXEC
                   IF WS-RESP = RC-NORMAL
                       PERFORM EVAL-PS-PROTECTION
                       MOVE PS-FLIGHT TO WS-SB-FLT
                       MOVE PS-PNR TO WS-SB-PNR
                       MOVE PS-SEAT TO WS-SB-SEAT
                       MOVE PS-NAME TO WS-SB-NAME
                       MOVE 'VOLUNTEER' TO WS-SB-REASON
                       MOVE WS-PS-PROT TO WS-SB-PROT
                       MOVE WS-PS-WHY TO WS-SB-WHY
                       MOVE 0 TO WS-SB-COMP
                       PERFORM WRITE-STANDBY
                       ADD 1 TO WS-KEY-DONE
                       MOVE PS-FLIGHT TO WS-TMP-FLT
      *                Name every volunteer with the
      *                voucher: e.g. Craig McAllister
      *                7A FL09W1 VOLUNTEER voucher
      *                GBP 350 UK261 (35000 minor).
                       IF WS-KEY-DONE <= 10
                           MOVE SPACES
                               TO WS-PS-ROW(WS-KEY-DONE)
                           STRING PS-SEAT(1:3) ' '
                               PS-NAME(1:20) ' '
                               PS-PNR ' VOLUNTEER    '
                               'voucher GBP 350 UK261 35000m'
                               DELIMITED BY SIZE
                               INTO WS-PS-ROW(WS-KEY-DONE)
                           END-STRING
                       END-IF
                   END-IF
               END-PERFORM
               MOVE 'VOLUNTEER' TO WS-JEV
               MOVE WS-KEY-DONE TO WS-CNT-ED
               MOVE SPACES TO WS-JDET
               STRING WS-RT-PXPNR ' ' WS-TMP-FLT(1:6)
                   ' n' WS-CNT-ED
                   ' VOL voucher GBP350 UK261'
                   DELIMITED BY SIZE INTO WS-JDET
               END-STRING
               PERFORM JOURNAL-IT
               MOVE 'VOLUNTEER voucher GBP 350 UK261 '
                   TO WS-RT-PXLINE
               MOVE '(35000 minor) each if bumped'
                   TO WS-RT-PXLINE(33:28)
               MOVE SPACES TO WS-MSG
               STRING 'VOLUNTEER ' WS-RT-PXPNR
                   ' pax' WS-CNT-ED
                   ' voucher GBP 350 UK261 (35000 '
                   'minor) ea'
                   DELIMITED BY SIZE INTO WS-MSG
               END-STRING
           END-IF.
       BUILD-PAX-DETAIL.
      *    PS-REC in, WS-PD-* out for PAXDTL. Fields are
      *    saved before the group scan and standby
      *    lookup overwrite PS-REC / SB-REC.
           PERFORM EVAL-PS-PROTECTION
           MOVE PS-FLIGHT TO WS-PD-FLT WS-TMP-FLT
           MOVE PS-ROUTE TO WS-PD-ROUTE
           MOVE PS-SEAT TO WS-PD-SEAT WS-TMP-SEAT
           MOVE PS-STATUS TO WS-PD-STAT WS-TMP-STATUS
           MOVE PS-PNR TO WS-PD-PNR WS-TMP-PNR
           MOVE PS-GROUP-NAME TO WS-PD-GRP
           MOVE PS-GROUP-TYPE TO WS-PD-GTYP
           MOVE PS-NAME TO WS-PD-NAME
           MOVE PS-AGE TO WS-PD-AGE
           MOVE WS-PS-AGE-NUM TO WS-TMP-AGE
           MOVE WS-PS-PROT TO WS-PS-GPROT
           MOVE WS-PS-WHY TO WS-PS-GWHY
           MOVE WS-PS-VOL TO WS-TMP-VOL
           MOVE PS-COMP TO WS-TMP-COMP
           IF WS-PS-PROT = 'Y'
               MOVE 'YES' TO WS-PD-PROT
           ELSE
               MOVE 'NO' TO WS-PD-PROT
           END-IF
           MOVE PS-DIETARY TO WS-PD-DIET
      *    Medical (file 80) and notes (file 96) in
      *    full over two 62-char screen lines each:
      *    line 1 chars 1-62, second line chars 63-80
      *    (medical) and 63-96 (notes). 62+62 >= both
      *    file widths, so nothing is truncated; the
      *    loader likewise rejects a CSV field longer
      *    than the file field instead of shortening.
           MOVE PS-MEDICAL(1:62) TO WS-PD-MED1
           MOVE PS-MEDICAL(63:18) TO WS-PD-MED2
           MOVE PS-NOTES(1:62) TO WS-PD-NOTE1
           MOVE PS-NOTES(63:34) TO WS-PD-NOTE2
      *    Adjacency against the whole group.
           MOVE 0 TO WS-MEM-COUNT
           MOVE LOW-VALUES TO PS-KEY
           EXEC CICS STARTBR
               FILE('PAXVSAM')
               RIDFLD(PS-KEY)
               GTEQ
               RESP(WS-RESP)
           END-EXEC
           MOVE 'N' TO WS-DONE
           IF WS-RESP NOT = RC-NORMAL
               MOVE 'Y' TO WS-DONE
           END-IF
           PERFORM UNTIL WS-DONE = 'Y'
               EXEC CICS READNEXT
                   FILE('PAXVSAM')
                   INTO(PS-REC)
                   RIDFLD(PS-KEY)
                   RESP(WS-RESP)
               END-EXEC
               IF WS-RESP NOT = RC-NORMAL
                   MOVE 'Y' TO WS-DONE
               ELSE
                   IF PS-FLIGHT = WS-TMP-FLT
                      AND PS-PNR = WS-TMP-PNR
                       PERFORM EVAL-PS-PROTECTION
                       PERFORM MEM-ADD-PS
                   END-IF
               END-IF
           END-PERFORM
           EXEC CICS ENDBR
               FILE('PAXVSAM')
               RESP(WS-RESP)
           END-EXEC
           PERFORM ADJ-EVAL-ALL
           MOVE '-' TO WS-ADJ-L1
           PERFORM VARYING WS-MEM-IDX FROM 1 BY 1
               UNTIL WS-MEM-IDX > WS-MEM-COUNT
               IF WS-M-SEAT(WS-MEM-IDX) = WS-TMP-SEAT
                   MOVE WS-M-ADJ(WS-MEM-IDX) TO WS-ADJ-L1
               END-IF
           END-PERFORM
           MOVE SPACES TO WS-PD-ADJ
           IF WS-TMP-STATUS NOT = 'ACTIVE'
               STRING 'n/a - passenger is ' WS-TMP-STATUS
                   DELIMITED BY SIZE INTO WS-PD-ADJ
               END-STRING
           ELSE
               IF WS-TMP-AGE < 12 AND WS-ADJ-L1 = 'N'
                   STRING 'ADJ-VIOLATION child<12, no '
                       'adult 18+ beside (C|D aisle '
                       'is not adjacent)'
                       DELIMITED BY SIZE INTO WS-PD-ADJ
                   END-STRING
               ELSE
                   IF WS-TMP-AGE < 12
                       STRING 'OK - adult 18+ beside, '
                           'same PNR and row'
                           DELIMITED BY SIZE
                           INTO WS-PD-ADJ
                       END-STRING
                   ELSE
                       IF WS-TMP-AGE >= 18
                           STRING 'n/a - adult 18+'
                               DELIMITED BY SIZE
                               INTO WS-PD-ADJ
                           END-STRING
                       ELSE
                           STRING 'n/a - age 12-17, '
                               'not child<12, not adult'
                               DELIMITED BY SIZE
                               INTO WS-PD-ADJ
                           END-STRING
                       END-IF
                   END-IF
               END-IF
           END-IF
      *    Standby record, if any.
           MOVE WS-TMP-FLT TO WS-SB-FLT
           MOVE WS-TMP-PNR TO WS-SB-PNR
           MOVE WS-TMP-SEAT TO WS-SB-SEAT
           PERFORM LOOKUP-STANDBY
           MOVE SPACES TO WS-PD-STBY
           IF WS-SB-FOUND = 'Y'
               MOVE SB-SEQ TO WS-CNT-ED
               IF SB-REASON = 'VOLUNTEER'
                   STRING SB-REASON ' ' SB-STATUS
                       ' seq' WS-CNT-ED
                       ' voucher GBP 350 UK261 35000m'
                       DELIMITED BY SIZE INTO WS-PD-STBY
                   END-STRING
               ELSE
                   IF SB-COMP = WS-BUMP-COMP-EACH
                       STRING SB-REASON ' ' SB-STATUS
                           ' seq' WS-CNT-ED
                           ' GBP 350 UK261 (35000 minor)'
                           DELIMITED BY SIZE
                           INTO WS-PD-STBY
                       END-STRING
                   ELSE
                       MOVE SB-COMP TO WS-COMP-ED
                       STRING SB-REASON ' ' SB-STATUS
                           ' seq' WS-CNT-ED
                           ' comp' WS-COMP-ED ' minor'
                           DELIMITED BY SIZE
                           INTO WS-PD-STBY
                       END-STRING
                   END-IF
               END-IF
               IF SB-REASON = 'VOLUNTEER'
                   MOVE 'Y' TO WS-TMP-VOL
               END-IF
           ELSE
               IF WS-TMP-VOL = 'Y'
                   MOVE 'VOLUNTEER in notes, not yet '
                       TO WS-PD-STBY
                   MOVE 'on STANDBY'
                       TO WS-PD-STBY(29:10)
               ELSE
                   MOVE 'not on STANDBY' TO WS-PD-STBY
               END-IF
           END-IF
      *    Cabin row diagram, * for this seat.
           MOVE '[A]' TO WS-CAB-A
           MOVE '[B]' TO WS-CAB-B
           MOVE '[C]' TO WS-CAB-C
           MOVE '[D]' TO WS-CAB-D
           MOVE '[E]' TO WS-CAB-E
           MOVE '[F]' TO WS-CAB-F
           MOVE SPACE TO WS-SEAT-LETTER
           PERFORM VARYING WS-SCAN-I FROM 1 BY 1
               UNTIL WS-SCAN-I > 4
               IF WS-TMP-SEAT(WS-SCAN-I:1) >= 'A'
                  AND WS-TMP-SEAT(WS-SCAN-I:1) <= 'Z'
                   MOVE WS-TMP-SEAT(WS-SCAN-I:1)
                       TO WS-SEAT-LETTER
               END-IF
           END-PERFORM
           EVALUATE WS-SEAT-LETTER
               WHEN 'A'
                   MOVE '[*]' TO WS-CAB-A
               WHEN 'B'
                   MOVE '[*]' TO WS-CAB-B
               WHEN 'C'
                   MOVE '[*]' TO WS-CAB-C
               WHEN 'D'
                   MOVE '[*]' TO WS-CAB-D
               WHEN 'E'
                   MOVE '[*]' TO WS-CAB-E
               WHEN 'F'
                   MOVE '[*]' TO WS-CAB-F
           END-EVALUATE
           MOVE SPACES TO WS-PD-CAB
           STRING WS-CAB-A WS-CAB-B WS-CAB-C
               ' | ' WS-CAB-D WS-CAB-E WS-CAB-F
               '  * = ' WS-TMP-SEAT
               '  | = aisle, C|D not adjacent'
               DELIMITED BY SIZE INTO WS-PD-CAB
           END-STRING
      *    Bump standing and compensation so far.
           MOVE WS-TMP-COMP TO WS-COMP-ED
           MOVE SPACES TO WS-PD-BUMP
           IF WS-TMP-VOL = 'Y'
               STRING 'VOLUNTEER bumps first; voucher '
                   'GBP 350 UK261 (35000 minor)'
                   DELIMITED BY SIZE INTO WS-PD-BUMP
               END-STRING
           ELSE
               IF WS-TMP-COMP = WS-BUMP-COMP-EACH
                   STRING 'Bumped: GBP 350 UK261 '
                       '(35000 minor) compensation'
                       DELIMITED BY SIZE INTO WS-PD-BUMP
                   END-STRING
               ELSE
                   IF WS-PS-GPROT = 'Y'
                       STRING 'PROT ' WS-PS-GWHY(1:26)
                           ' never invol comp' WS-COMP-ED
                           ' minor'
                           DELIMITED BY SIZE INTO WS-PD-BUMP
                       END-STRING
                   ELSE
                       STRING 'Unprotected, whole-group '
                           'bump GBP 350 UK261 35000m'
                           DELIMITED BY SIZE
                           INTO WS-PD-BUMP
                       END-STRING
                   END-IF
               END-IF
           END-IF
           MOVE SPACES TO WS-PS-ROW(1)
           STRING WS-TMP-FLT ' ' WS-PD-ROUTE
               ' seat ' WS-TMP-SEAT ' ' WS-TMP-PNR
               ' ' WS-TMP-STATUS
               DELIMITED BY SIZE INTO WS-PS-ROW(1)
           END-STRING
           MOVE WS-PS-ROW(1) TO WS-RT-PXLINE
           MOVE SPACES TO WS-MSG
           STRING 'Passenger ' WS-TMP-SEAT ' '
               WS-TMP-PNR ' protected ' WS-PS-GPROT
               DELIMITED BY SIZE INTO WS-MSG
           END-STRING.
       BACK-TO-PAX.
           MOVE CA-PXACT TO WS-RT-PXACT
           MOVE CA-PXPNR TO WS-RT-PXPNR
           MOVE CA-PXFLT TO WS-RT-PXFLT
           MOVE CA-PXNAME TO WS-RT-PXNAME
           MOVE CA-PXCAB TO WS-RT-PXCAB
           MOVE SPACES TO WS-PS-ROWS WS-RT-PXLINE
           MOVE 'Passenger maintenance' TO WS-MSG
           PERFORM SEND-PAX.
       PROC-PAXDTL.
      *    Enter on the detail screen goes back to
      *    passenger maintenance (PF12 likewise, via
      *    GO-BACK; PF3 exits as everywhere).
           EXEC CICS RECEIVE
               MAP('PAXDTL')
               MAPSET('FLYMAP')
               INTO(PAXDTLI)
               RESP(WS-RESP)
           END-EXEC
           PERFORM BACK-TO-PAX.
       CONVERT-NUM.
      *    Map numeric input is left-aligned with trailing
      *    spaces; collect digits, reject anything else.
           MOVE 0 TO WS-NUM-VAL
           MOVE 'Y' TO WS-NUM-OK
           PERFORM VARYING WS-I FROM 1 BY 1 UNTIL WS-I > 9
               MOVE WS-NUM-X(WS-I:1) TO WS-CHAR
               IF WS-CHAR = SPACE
                   CONTINUE
               ELSE
                   IF WS-CHAR IS NUMERIC
                       MOVE WS-CHAR TO WS-DIGIT
                       COMPUTE WS-NUM-VAL =
                           WS-NUM-VAL * 10 + WS-DIGIT
                   ELSE
                       MOVE 'N' TO WS-NUM-OK
                   END-IF
               END-IF
           END-PERFORM.
       JOURNAL-IT.
           EXEC CICS ENQ
               RESOURCE(WS-ENQ-JRN)
               LENGTH(16)
               RESP(WS-RESP)
           END-EXEC
           MOVE 0 TO WS-MAXSEQ
           MOVE 0 TO JR-KEY
           EXEC CICS STARTBR
               FILE('JOURNAL')
               RIDFLD(JR-KEY)
               GTEQ
               RESP(WS-RESP)
           END-EXEC
           MOVE 'N' TO WS-DONE
           IF WS-RESP NOT = RC-NORMAL
               MOVE 'Y' TO WS-DONE
           END-IF
           PERFORM UNTIL WS-DONE = 'Y'
               EXEC CICS READNEXT
                   FILE('JOURNAL')
                   INTO(JR-REC)
                   RIDFLD(JR-KEY)
                   RESP(WS-RESP)
               END-EXEC
               IF WS-RESP NOT = RC-NORMAL
                   MOVE 'Y' TO WS-DONE
               ELSE
                   IF JR-KEY > WS-MAXSEQ
                       MOVE JR-KEY TO WS-MAXSEQ
                   END-IF
               END-IF
           END-PERFORM
           EXEC CICS ENDBR
               FILE('JOURNAL')
               RESP(WS-RESP)
           END-EXEC
           COMPUTE WS-NEXTSEQ = WS-MAXSEQ + 1
           MOVE 0 TO WS-TRIES
           MOVE RC-DUPREC TO WS-RESP
           PERFORM UNTIL WS-RESP NOT = RC-DUPREC
                      OR WS-TRIES >= 100
               ADD 1 TO WS-TRIES
               MOVE SPACES TO JR-REC
               MOVE WS-NEXTSEQ TO JR-KEY
               MOVE WS-JEV TO JR-EVENT
               MOVE WS-JDET TO JR-DETAIL
               MOVE CA-USER TO JR-USER
               EXEC CICS WRITE
                   FILE('JOURNAL')
                   FROM(JR-REC)
                   RIDFLD(JR-KEY)
                   RESP(WS-RESP)
               END-EXEC
               IF WS-RESP = RC-DUPREC
                   ADD 1 TO WS-NEXTSEQ
               END-IF
           END-PERFORM
           EXEC CICS DEQ
               RESOURCE(WS-ENQ-JRN)
               LENGTH(16)
               RESP(WS-RESP)
           END-EXEC.
       ENQ-BOOKING.
      *    Serialises inventory/sequence scans. Released at
      *    task end by CICS if a path forgets the DEQ.
           EXEC CICS ENQ
               RESOURCE(WS-ENQ-BKG)
               LENGTH(16)
               RESP(WS-RESP)
           END-EXEC.
       DEQ-BOOKING.
           EXEC CICS DEQ
               RESOURCE(WS-ENQ-BKG)
               LENGTH(16)
               RESP(WS-RESP)
           END-EXEC.
       BUILD-FL-LINE.
           MOVE FL-FARE TO WS-FARE-ED
           MOVE FL-SEATS TO WS-SEATS-ED
           MOVE FL-CAP TO WS-CAP-ED
           MOVE FL-FSEATS TO WS-FST-ED
           MOVE SPACES TO WS-FL-LINE
           STRING FL-KEY ' ' FL-FROM '-' FL-TO ' '
               FL-DEP ' ' FL-ARR ' ' WS-FARE-ED ' '
               FL-CUR ' ' WS-SEATS-ED ' ' WS-CAP-ED ' '
               WS-FST-ED ' ' FL-STATUS ' ' FL-OPER
               DELIMITED BY SIZE INTO WS-FL-LINE
           END-STRING.
       BUILD-BK-LINE.
           MOVE BK-FARE TO WS-FARE-ED
           MOVE BK-COMP TO WS-COMP-ED
           MOVE SPACES TO WS-BK-LINE
           STRING BK-KEY ' ' BK-FLT ' ' BK-FLT2 ' '
               BK-NAME(1:20) ' ' BK-RULE(1:12) ' '
               WS-FARE-ED ' ' BK-CUR ' ' BK-STATUS
               ' bag' BK-BAG ' chk' BK-CHECKED
               ' brd' BK-BOARDED ' cab' BK-CABIN
               ' seat' BK-SEAT ' comp' WS-COMP-ED
               DELIMITED BY SIZE INTO WS-BK-LINE
           END-STRING.
       SEND-SIGNON.
           MOVE LOW-VALUES TO SGNMAPO
           MOVE WS-MSG TO SGMSGO
           MOVE 'SGNMAP' TO CA-SCREEN
           EXEC CICS SEND
               MAP('SGNMAP')
               MAPSET('FLYMAP')
               FROM(SGNMAPO)
               ERASE
               RESP(WS-RESP)
           END-EXEC
           MOVE SPACES TO WS-MSG.
       SEND-MENU.
           MOVE LOW-VALUES TO MENMAPO
           MOVE SPACES TO MNHEADO
           STRING CA-COMP '/' CA-ROLE '/' CA-RULE
               '  user ' CA-USER
               DELIMITED BY SIZE INTO MNHEADO
           END-STRING
           MOVE CA-MNOPT TO MNOPTO
           IF CA-MNSEL = SPACES
               MOVE 'Selection: type 1 to 8, then Enter'
                   TO MNSELO
           ELSE
               MOVE CA-MNSEL TO MNSELO
           END-IF
           MOVE WS-MSG TO MNMSGO
           MOVE 'MENMAP' TO CA-SCREEN
           EXEC CICS SEND
               MAP('MENMAP')
               MAPSET('FLYMAP')
               FROM(MENMAPO)
               ERASE
               RESP(WS-RESP)
           END-EXEC
           MOVE SPACES TO WS-MSG.
       SEND-FLIST.
           MOVE LOW-VALUES TO FLSMAPO
           MOVE WS-ROW(1) TO FLL01O
           MOVE WS-ROW(2) TO FLL02O
           MOVE WS-ROW(3) TO FLL03O
           MOVE WS-ROW(4) TO FLL04O
           MOVE WS-ROW(5) TO FLL05O
           MOVE WS-ROW(6) TO FLL06O
           MOVE WS-ROW(7) TO FLL07O
           MOVE WS-ROW(8) TO FLL08O
           MOVE WS-ROW(9) TO FLL09O
           MOVE WS-ROW(10) TO FLL10O
           MOVE WS-ROW(11) TO FLL11O
           MOVE WS-ROW(12) TO FLL12O
           MOVE WS-MSG TO FLMSGO
           MOVE 'FLSMAP' TO CA-SCREEN
           EXEC CICS SEND
               MAP('FLSMAP')
               MAPSET('FLYMAP')
               FROM(FLSMAPO)
               ERASE
               RESP(WS-RESP)
           END-EXEC
           MOVE SPACES TO WS-MSG.
       SEND-JLIST.
           MOVE LOW-VALUES TO JRNMAPO
           MOVE WS-ROW(1) TO JLL01O
           MOVE WS-ROW(2) TO JLL02O
           MOVE WS-ROW(3) TO JLL03O
           MOVE WS-ROW(4) TO JLL04O
           MOVE WS-ROW(5) TO JLL05O
           MOVE WS-ROW(6) TO JLL06O
           MOVE WS-ROW(7) TO JLL07O
           MOVE WS-ROW(8) TO JLL08O
           MOVE WS-ROW(9) TO JLL09O
           MOVE WS-ROW(10) TO JLL10O
           MOVE WS-ROW(11) TO JLL11O
           MOVE WS-ROW(12) TO JLL12O
           MOVE WS-MSG TO JRMSGO
           MOVE 'JRNMAP' TO CA-SCREEN
           EXEC CICS SEND
               MAP('JRNMAP')
               MAPSET('FLYMAP')
               FROM(JRNMAPO)
               ERASE
               RESP(WS-RESP)
           END-EXEC
           MOVE SPACES TO WS-MSG.
       SEND-SEARCH.
           MOVE LOW-VALUES TO SRCMAPO
           MOVE CA-SRFROM TO SRFROMO
           MOVE CA-SRTO TO SRTOO
           MOVE CA-SRRULE TO SRRULEO
           MOVE CA-SRPAX TO WS-FST-ED
           MOVE WS-FST-ED(2:2) TO SRPAXO
           MOVE CA-OFFER TO SROFFERO
           MOVE WS-MSG TO SRMSGO
           MOVE 'SRCMAP' TO CA-SCREEN
           EXEC CICS SEND
               MAP('SRCMAP')
               MAPSET('FLYMAP')
               FROM(SRCMAPO)
               ERASE
               RESP(WS-RESP)
           END-EXEC
           MOVE SPACES TO WS-MSG.
       SEND-BOOK.
           MOVE LOW-VALUES TO BOKMAPO
           MOVE CA-OFFER TO BKOFFERO
           MOVE WS-RT-BKNAME TO BKNAMEO
           MOVE WS-RT-BKCAB TO BKCABO
           MOVE WS-MSG TO BKMSGO
           MOVE 'BOKMAP' TO CA-SCREEN
           EXEC CICS SEND
               MAP('BOKMAP')
               MAPSET('FLYMAP')
               FROM(BOKMAPO)
               ERASE
               RESP(WS-RESP)
           END-EXEC
           MOVE SPACES TO WS-MSG.
       SEND-MANAGE.
           MOVE LOW-VALUES TO MNGMAPO
           MOVE WS-RT-PNR TO MGPNRO
           MOVE WS-RT-ACT TO MGACTO
           MOVE WS-RT-BAG TO MGBAGGO
           MOVE WS-RT-WAIV TO MGWAIVO
           MOVE WS-RT-SEAT TO MGSEATO
           MOVE WS-RT-LINE TO MGLINEO
           MOVE WS-MSG TO MGMSGO
           MOVE 'MNGMAP' TO CA-SCREEN
           EXEC CICS SEND
               MAP('MNGMAP')
               MAPSET('FLYMAP')
               FROM(MNGMAPO)
               ERASE
               RESP(WS-RESP)
           END-EXEC
           MOVE SPACES TO WS-MSG.
       SEND-CARGO.
           MOVE LOW-VALUES TO CGOMAPO
           MOVE WS-RT-CGACT TO CGACTO
           MOVE WS-RT-CGAWB TO CGAWBO
           MOVE WS-RT-CGFROM TO CGFROMO
           MOVE WS-RT-CGTO TO CGTOO
           MOVE WS-RT-CGLEN TO CGLENO
           MOVE WS-RT-CGWID TO CGWIDO
           MOVE WS-RT-CGHGT TO CGHGTO
           MOVE WS-RT-CGGROS TO CGGROSO
           MOVE WS-RT-CGLINE TO CGLINEO
           MOVE WS-MSG TO CGMSGO
           MOVE 'CGOMAP' TO CA-SCREEN
           EXEC CICS SEND
               MAP('CGOMAP')
               MAPSET('FLYMAP')
               FROM(CGOMAPO)
               ERASE
               RESP(WS-RESP)
           END-EXEC
           MOVE SPACES TO WS-MSG.
       SEND-OPS.
           MOVE LOW-VALUES TO OPSMAPO
           MOVE WS-RT-OPFLT TO OPFLTO
           MOVE WS-RT-OPACT TO OPACTO
           MOVE WS-RT-OPSTAT TO OPSTATO
           MOVE WS-RT-OPLINE TO OPLINEO
           MOVE WS-OP-ROW(1) TO OPB01O
           MOVE WS-OP-ROW(2) TO OPB02O
           MOVE WS-OP-ROW(3) TO OPB03O
           MOVE WS-OP-ROW(4) TO OPB04O
           MOVE WS-OP-ROW(5) TO OPB05O
           MOVE WS-OP-ROW(6) TO OPB06O
           MOVE WS-OP-ROW(7) TO OPB07O
           MOVE WS-OP-ROW(8) TO OPB08O
           MOVE WS-OP-ROW(9) TO OPB09O
           MOVE WS-OP-ROW(10) TO OPB10O
           MOVE WS-OP-ROW(11) TO OPB11O
           MOVE WS-MSG TO OPMSGO
           MOVE 'OPSMAP' TO CA-SCREEN
           EXEC CICS SEND
               MAP('OPSMAP')
               MAPSET('FLYMAP')
               FROM(OPSMAPO)
               ERASE
               RESP(WS-RESP)
           END-EXEC
           MOVE SPACES TO WS-MSG.
       SEND-FMT.
           MOVE LOW-VALUES TO FMTMAPO
           MOVE WS-RT-FMACT TO FMACTO
           MOVE WS-RT-FMFLT TO FMFLTO
           MOVE WS-RT-FMFROM TO FMFROMO
           MOVE WS-RT-FMTO TO FMTOO
           MOVE WS-RT-FMDEP TO FMDEPO
           MOVE WS-RT-FMARR TO FMARRO
           MOVE WS-RT-FMFARE TO FMFAREO
           MOVE WS-RT-FMCAP TO FMCAPO
           MOVE WS-RT-FMOVER TO FMOVERO
           MOVE WS-RT-FMFST TO FMFSTO
           MOVE WS-RT-FMOPER TO FMOPERO
           MOVE WS-RT-FMLINE TO FMLINEO
           MOVE WS-MSG TO FMMSGO
           MOVE 'FMTMAP' TO CA-SCREEN
           EXEC CICS SEND
               MAP('FMTMAP')
               MAPSET('FLYMAP')
               FROM(FMTMAPO)
               ERASE
               RESP(WS-RESP)
           END-EXEC
           MOVE SPACES TO WS-MSG.
       SEND-PAX.
           MOVE WS-RT-PXACT TO CA-PXACT
           MOVE WS-RT-PXPNR TO CA-PXPNR
           MOVE WS-RT-PXFLT TO CA-PXFLT
           MOVE WS-RT-PXNAME TO CA-PXNAME
           MOVE WS-RT-PXCAB TO CA-PXCAB
           MOVE LOW-VALUES TO PAXMAPO
           MOVE WS-RT-PXACT TO PXACTO
           MOVE WS-RT-PXPNR TO PXPNRO
           MOVE WS-RT-PXFLT TO PXFLTO
           MOVE WS-RT-PXNAME TO PXNAMEO
           MOVE WS-RT-PXCAB TO PXCABO
           MOVE WS-RT-PXLINE TO PXLINEO
           MOVE WS-PS-ROW(1) TO PXL01O
           MOVE WS-PS-ROW(2) TO PXL02O
           MOVE WS-PS-ROW(3) TO PXL03O
           MOVE WS-PS-ROW(4) TO PXL04O
           MOVE WS-PS-ROW(5) TO PXL05O
           MOVE WS-PS-ROW(6) TO PXL06O
           MOVE WS-PS-ROW(7) TO PXL07O
           MOVE WS-PS-ROW(8) TO PXL08O
           MOVE WS-PS-ROW(9) TO PXL09O
           MOVE WS-PS-ROW(10) TO PXL10O
           MOVE WS-MSG TO PXMSGO
           MOVE 'PAXMAP' TO CA-SCREEN
           EXEC CICS SEND
               MAP('PAXMAP')
               MAPSET('FLYMAP')
               FROM(PAXMAPO)
               ERASE
               RESP(WS-RESP)
           END-EXEC
           MOVE SPACES TO WS-MSG.
       SEND-PAXDTL.
           MOVE WS-RT-PXACT TO CA-PXACT
           MOVE WS-RT-PXPNR TO CA-PXPNR
           MOVE WS-RT-PXFLT TO CA-PXFLT
           MOVE WS-RT-PXNAME TO CA-PXNAME
           MOVE WS-RT-PXCAB TO CA-PXCAB
           MOVE LOW-VALUES TO PAXDTLO
           MOVE WS-PD-FLT TO PDFLTO
           MOVE WS-PD-ROUTE TO PDROUTEO
           MOVE WS-PD-SEAT TO PDSEATO
           MOVE WS-PD-STAT TO PDSTATO
           MOVE WS-PD-PNR TO PDPNRO
           MOVE WS-PD-GRP TO PDGRPO
           MOVE WS-PD-NAME TO PDNAMEO
           MOVE WS-PD-AGE TO PDAGEO
           MOVE WS-PD-PROT TO PDPROTO
           MOVE WS-PD-GTYP TO PDGTYPO
           MOVE WS-PD-DIET TO PDDIETO
           MOVE WS-PD-MED1 TO PDMED1O
           MOVE WS-PD-MED2 TO PDMED2O
           MOVE WS-PD-NOTE1 TO PDNOTE1O
           MOVE WS-PD-NOTE2 TO PDNOTE2O
           MOVE WS-PD-ADJ TO PDADJO
           MOVE WS-PD-STBY TO PDSTBYO
           MOVE WS-PD-CAB TO PDCABO
           MOVE WS-PD-BUMP TO PDBUMPO
           MOVE WS-MSG TO PDMSGO
           MOVE 'PAXDTL' TO CA-SCREEN
           EXEC CICS SEND
               MAP('PAXDTL')
               MAPSET('FLYMAP')
               FROM(PAXDTLO)
               ERASE
               RESP(WS-RESP)
           END-EXEC
           MOVE SPACES TO WS-MSG.
