/* test_flylo_os4.rex - FlyLo RPG/DDS on AlchemyOS4 dev33, live.
   Architecture: Tom Dyer.  Attaches FLYLO library, drives 5250
   session through sign-on/menu/screens, checks PFs by SQL.
   Env: source ~/workspace/os4-test/env.sh first (REXX_PATH). */
.local~checks = 0; .local~bad = 0
here = filespec("location", .context~package~name)
root = SysTempFileName("/tmp/flylo-os4-??????")
s = .As400System~new(root); j = s~newJob("HOST", "QSECOFR"); .local~j = j; .local~s = s
t = s~attach(j, here"../FLYLO")~makeString("L", "0A"x)
call check "attach: no NOT created", t~pos("NOT created") = 0, t
call host "ADDLIBLE FLYLO"
call host "CALL FLSEED"
call shows "DSPPFM FLYLO/FLIGHTS", "7 records", "seeded flights"
call host "CALL FLSEED"
call shows "DSPPFM FLYLO/FLIGHTS", "7 records", "seed idempotent"
/* load every record: 15 more flights, list must page over all 21 */
do i = 1 to 15
  call host "RUNSQL SQL('INSERT INTO FLYLO/FLIGHTS VALUES(''FL9" || right(i, 3, "0") || "'', ''SYD'', ''MEL'', 900, 1030, 10000, ''AUD'', 10, 10, 0, 0, ''ON_TIME'', ''FLYLO'')')"
end
w = .As400Session~new(s, "DSP01"); .local~w = w
call turn "USER=QSECOFR", "AlchemyOS4 Main Menu", "os4 signon"
call turn "CMDLINE=ADDLIBLE FLYLO", "Main Menu", "libl"
call turn "CMDLINE=CALL FLYRUN", "FlyLo Green Screen Sign-On", "flylo signon"
call turn "SCOMP=ACME; SROLE=AGENT; SUSER=X1", "DENY_COMPANY", "unknown company"
call turn "SCOMP=FLYLO; SROLE=OPERATOR; SUSER=X1", "DENY_ROLE", "wrong role"
call turn "SCOMP=FLYLO; SROLE=AGENT; SUSER=AGENT01", "FlyLo Main Menu", "agent menu"
call turn "MNOPT=1", "22 flights loaded", "every flight record loaded"
call turn "", "page from 12", "flights page 2"
call turn "F12", "FlyLo Main Menu", "back to menu"
/* LIGHT zero through fare, then VALUE booking in F */
call turn "MNOPT=2", "Journey Search", "search screen"
call turn "SRFROM=SYD; SRTO=LON; SRRULE=FLYLO_LIGHT; SRPAX=1", "ZERO_THROUGH_FARES", "light zero"
call turn "F12", "FlyLo Main Menu", "menu"
call turn "MNOPT=2", "Journey Search", "search again"
call turn "SRFROM=SYD; SRTO=LON; SRRULE=DRAX_FREIGHT; SRPAX=1", "DENY_COMPANY", "other ruleset"
call turn "F12", "FlyLo Main Menu", "menu"
call turn "MNOPT=2", "Journey Search", "search value"
call turn "SRFROM=SYD; SRTO=LON; SRRULE=FLYLO_VALUE; SRPAX=1", "245000 AUD", "value offer"
call turn "", "FlyLo Booking", "booking screen"
call turn "BKNAME=SMITH; BKTOKEN=TOK1; BKACC=Y; BKCONF=Y; BKCLASS=F", "CONFIRMED PNR1", "booked F"
call turn "F12", "FlyLo Main Menu", "menu after book"
/* manage: board before checkin, checkin, bag, seat, downgrade */
call turn "MNOPT=3", "Manage Booking", "manage"
call turn "MGPNR=PNR1; MGACT=B", "REJECT_SEQUENCE", "board before checkin"
call turn "F12", "FlyLo Main Menu", "menu"
call turn "MNOPT=3", "Manage Booking", "manage again"
call turn "MGPNR=PNR1; MGACT=C", "SEAT 1A assigned PNR1", "checkin auto-seat"
call turn "F12", "FlyLo Main Menu", "menu"
call turn "MNOPT=3", "Manage Booking", "manage bag"
call turn "MGPNR=PNR1; MGACT=G; MGBAGG=24000", "REJECT_INCLUDED_PIECE_OVERWEIGHT", "bag overweight"
call turn "F12", "FlyLo Main Menu", "menu"
call turn "MNOPT=9", "Manage Booking", "seat/downgrade screen"
call turn "MGPNR=PNR1; MGACT=S; MGSEAT=1A", "SEAT 1A assigned", "seat assign"
call turn "F12", "FlyLo Main Menu", "menu"
call turn "MNOPT=9", "Manage Booking", "downgrade screen"
call turn "MGPNR=PNR1; MGACT=W", "DOWNGRADED F-Y comp 220500", "downgrade comp 30pct of 735000"
call turn "F12", "FlyLo Main Menu", "menu"
/* flight + passenger maintenance */
call turn "MNOPT=7", "Flight Maintenance", "flight maint"
call turn "FMACT=A; FMFLT=FL7001; FMFROM=SYD; FMTO=BNE; FMDEP=700; FMARR=830; FMFARE=15000; FMCAP=2; FMOVER=2; FMFSEAT=0; FMOPER=FLYLO", "ADDED flight FL7001", "add small flight cap2 over2"
call turn "F12", "FlyLo Main Menu", "menu"
call turn "MNOPT=8", "Passenger Maintenance", "pax maint"
do i = 1 to 4
  call turn "PXACT=A; PXFLT=FL7001; PXNAME=PAX" || i || "; PXCLASS=Y", "ADDED passenger", "oversell add pax" i
  call turn "F12", "FlyLo Main Menu", "menu pax"
  if i < 4 then call turn "MNOPT=8", "Passenger Maintenance", "pax again"
end
/* 5th passenger: sellable exhausted */
call turn "MNOPT=8", "Passenger Maintenance", "pax full"
call turn "PXACT=A; PXFLT=FL7001; PXNAME=PAX5; PXCLASS=Y", "REJECT_OVERSOLD_FULL", "oversell limit"
call turn "F12", "FlyLo Main Menu", "menu"
/* check in all four (PNR2..PNR5), then DRAX departs: bump 2 */
do i = 2 to 5
  call turn "MNOPT=3", "Manage Booking", "checkin oversold"
  call turn "MGPNR=PNR" || i || "; MGACT=C", "CHECKEDIN", "checked PNR" i
  call turn "F12", "FlyLo Main Menu", "menu"
end
call turn "F3", "AlchemyOS4 Main Menu", "sign off flylo"
call shows "RUNSQL SQL('SELECT PNR, CABIN, FARE, BSTATUS FROM FLYLO/BOOKINGS')", "PNR1", "booking in PF"
call shows "RUNSQL SQL('SELECT SEATS, FSEATS FROM FLYLO/FLIGHTS WHERE FLTNO = ''FL1001''')", "184", "seat sold incl oversell pool"
call turn "CMDLINE=CALL FLYRUN", "Sign-On", "signon drax"
call turn "SCOMP=DRAX; SROLE=OPERATOR; SUSER=OPS01", "FlyLo Main Menu", "drax menu"
call turn "MNOPT=2", "DENY_COMPANY", "drax cannot book"
call turn "F12", "FlyLo Main Menu", "menu"
call turn "MNOPT=5", "FlyLo Operations", "ops"
call turn "OPFLT=FL7001; OPSTAT=DEPARTED", "bumped bookings 2", "oversell bump at departure"
call turn "F12", "FlyLo Operations", "menu5 chains to passenger bump"
call turn "", "bumped 0", "no manifest passengers FL7001"
call turn "F12", "FlyLo Main Menu", "menu"
/* cargo: drax operates, zorin cannot */
call turn "MNOPT=4", "FlyLo Cargo", "cargo drax"
call turn "CGACT=Q; CGFROM=SYD; CGTO=SIN; CGLEN=100; CGWID=50; CGHGT=40; CGGROSS=20000", "BOOKED AWB1", "cargo volumetric booked"
call turn "F12", "FlyLo Main Menu", "menu"
call turn "F3", "AlchemyOS4 Main Menu", "off"
call turn "CMDLINE=CALL FLYRUN", "Sign-On", "zorin signon"
call turn "SCOMP=ZORIN; SROLE=FORWARDER; SUSER=FWD01", "FlyLo Main Menu", "zorin menu"
call turn "MNOPT=4", "FlyLo Cargo", "cargo zorin"
call turn "CGACT=O; CGAWB=AWB1", "DENY_OPERATOR_AUTHORITY", "zorin cannot operate"
call turn "F12", "FlyLo Main Menu", "menu"
call turn "MNOPT=7", "DENY_COMPANY", "zorin no flight maint"
call turn "F12", "FlyLo Main Menu", "menu"
call turn "F3", "AlchemyOS4 Main Menu", "off zorin"
call shows "RUNSQL SQL('SELECT PNR, BSTATUS, COMP FROM FLYLO/BOOKINGS WHERE BSTATUS = ''BUMPED''')", "75000", "bump comp fare+60000"
call shows "RUNSQL SQL('SELECT JEVENT, JDETAIL FROM FLYLO/JOURNAL WHERE JEVENT = ''BUMP''')", "lowest-fare/latest", "bump journalled"
call shows "RUNSQL SQL('SELECT JEVENT FROM FLYLO/JOURNAL WHERE JEVENT = ''DOWNGRADE''')", "DOWNGRADE", "downgrade journalled"
/* passenger data: every record, preserved, protected bump */
call host "CALL FLYLO/FLLOAD"
call shows "DSPPFM FLYLO/PASSENGERS", "180 records", "180 passengers loaded"
call shows "RUNSQL SQL('SELECT PNAME, PMED FROM FLYLO/PASSENGERS WHERE PSEAT = ''1D''')", "EpiPen", "medical preserved"
call shows "RUNSQL SQL('SELECT PGRP, PNOTES FROM FLYLO/PASSENGERS WHERE PSEAT = ''1A''')", "Priority Boarding", "group/notes preserved"
call shows "RUNSQL SQL('SELECT COUNT(*) FROM FLYLO/PASSENGERS WHERE PPROT = ''Y''')", "149", "protected passengers"
/* v0.3: volunteers recorded on screen (menu 12), individually.
   Three of five McAllisters volunteer; capacity 177, excess 3.
   Departing from menu 5 must bump them (split group), nobody
   involuntary, voucher by volunteering not by name. */
call host "RUNSQL SQL('UPDATE FLYLO/FLIGHTS SET CAPACITY = 177 WHERE FLTNO = ''FL-404''')"
call turn "CMDLINE=CALL FLYRUN", "Sign-On", "drax bump signon"
call turn "SCOMP=DRAX; SROLE=OPERATOR; SUSER=OPS01", "FlyLo Main Menu", "drax bump menu"
call turn "MNOPT=12", "FlyLo Volunteer", "volunteer screen"
call turn "VOSEAT=7A; VOVOL=Y", "VOLUNTEER recorded Craig McAllister", "volunteer Craig on screen"
call turn "F12", "FlyLo Main Menu", "menu vol1"
call turn "MNOPT=12", "FlyLo Volunteer", "volunteer screen 2"
call turn "VOSEAT=7B; VOVOL=Y", "VOLUNTEER recorded Callum McAllister", "volunteer Callum medical waived"
call turn "F12", "FlyLo Main Menu", "menu vol2"
call turn "MNOPT=12", "FlyLo Volunteer", "volunteer screen 3"
call turn "VOSEAT=7C; VOVOL=Y", "VOLUNTEER recorded Dean McAllister", "volunteer Dean on screen"
call turn "F12", "FlyLo Main Menu", "menu vol3"
call turn "MNOPT=5", "FlyLo Operations", "ops depart menu5"
call turn "OPFLT=FL-404; OPSTAT=DEPARTED", "passenger bump next", "menu5 depart chains bump"
call turn "F12", "FlyLo Operations", "bump screen preset DEPARTING"
call turn "", "bumped 3", "menu5 depart bumps passengers"
call turn "F12", "FlyLo Main Menu", "menu after depart"
call turn "MNOPT=10", "FlyLo Operations", "bump again screen"
call turn "OPFLT=FL-404; OPSTAT=DEPARTED", "already DEPARTED", "Enter departed no rebump"
call turn "F12", "FlyLo Main Menu", "menu"
call turn "F3", "AlchemyOS4 Main Menu", "off drax bump"
call shows "RUNSQL SQL('SELECT COUNT(*) FROM FLYLO/PASSENGERS WHERE PSTATUS = ''BUMPED''')", "3", "3 volunteers bumped split group"
call shows "DSPPFM FLYLO/STANDBY", "3 records", "standby holds volunteers"
call shows "RUNSQL SQL('SELECT COUNT(*) FROM FLYLO/STANDBY WHERE SREASON = ''VOLUNTEER''')", "3", "all bumped are volunteers"
call shows "RUNSQL SQL('SELECT PSTATUS FROM FLYLO/PASSENGERS WHERE PSEAT = ''7D''')", "CHECKEDIN", "Jamie stays split group"
call shows "RUNSQL SQL('SELECT PSTATUS FROM FLYLO/PASSENGERS WHERE PSEAT = ''7E''')", "CHECKEDIN", "Ross stays split group"
call shows "RUNSQL SQL('SELECT JDETAIL FROM FLYLO/JOURNAL WHERE JEVENT = ''BUMP_PAX''')", "voucher GBP350", "volunteer voucher journalled"
call shows "RUNSQL SQL('SELECT SREASON, SNAME FROM FLYLO/STANDBY WHERE SSEQ = 1')", "VOLUNTEER", "volunteer bumped first"
/* involuntary: reset flight, capacity 175, excess 2, menu 10 */
call host "RUNSQL SQL('UPDATE FLYLO/FLIGHTS SET CAPACITY = 175, STATUS = ''ON_TIME'' WHERE FLTNO = ''FL-404''')"
call turn "CMDLINE=CALL FLYRUN", "Sign-On", "involuntary signon"
call turn "SCOMP=DRAX; SROLE=OPERATOR; SUSER=OPS01", "FlyLo Main Menu", "involuntary menu"
call turn "MNOPT=10", "FlyLo Operations", "involuntary bump screen"
call turn "OPFLT=FL-404; OPSTAT=DEPARTED", "GBP 350.00 UK261", "involuntary comp units shown"
call turn "F12", "FlyLo Main Menu", "menu involuntary"
call turn "F3", "AlchemyOS4 Main Menu", "off involuntary"
call shows "RUNSQL SQL('SELECT COUNT(*) FROM FLYLO/PASSENGERS WHERE PSTATUS = ''BUMPED''')", "5", "5 bumped total"
call shows "RUNSQL SQL('SELECT COUNT(*) FROM FLYLO/STANDBY WHERE SREASON = ''INVOLUNTARY''')", "2", "2 involuntary whole group"
call shows "RUNSQL SQL('SELECT COUNT(*) FROM FLYLO/PASSENGERS WHERE PSTATUS = ''BUMPED'' AND PPROT = ''Y'' AND PPNR <> ''FL09W1''')", "0", "no protected involuntary bump"
call shows "RUNSQL SQL('SELECT JEVENT, JDETAIL FROM FLYLO/JOURNAL WHERE JEVENT = ''BUMP_PAX''')", "standby", "passenger bump journalled"
call shows "DSPPFM FLYLO/STANDBY", "5 records", "standby file holds bumped"
call turn "CMDLINE=CALL FLYRUN", "Sign-On", "detail signon"
call turn "SCOMP=FLYLO; SROLE=AGENT; SUSER=AGENT01", "FlyLo Main Menu", "detail menu"
call turn "MNOPT=11", "Passenger Detail", "detail screen"
call turn "PDSEAT=1E", "needs aisle seat", "detail medical second line full"
call turn "F12", "FlyLo Main Menu", "menu"
call turn "MNOPT=11", "Passenger Detail", "detail again"
call turn "PDSEAT=1D", "EpiPen", "detail medical shown"
call turn "F12", "FlyLo Main Menu", "menu"
call turn "F3", "AlchemyOS4 Main Menu", "off detail"
/* report batch */
call host "CALL FLYLO/FLBATCH"
call shows "WRKUSRJOB *ALL", "FLYLO", "batch report job"
call shows "DSPPFM FLYLO/JOURNAL", "records", "journal has records"
s~powerDown
say; say .checks "checks," .bad "failed"
exit .bad > 0
turn: procedure
  y = .w~send(arg(1))
  call check arg(3), y == "" & .w~text~pos(arg(2)) > 0, y .w~text
  return
host: procedure expose j
  o = j~do(arg(1)); call check "host:" arg(1), o~ok, o~text; return
shows: procedure expose j
  o = j~do(arg(1)); call check arg(3), o~ok & o~text~pos(arg(2)) > 0, o~text; return
check: procedure
  .local~checks = .checks + 1; if arg(2) then return
  .local~bad = .bad + 1; say "FAILED" arg(1)
  if arg(3, "E") then say "       got:" arg(3)~left(600)
  return
::requires "As400Session.cls"
