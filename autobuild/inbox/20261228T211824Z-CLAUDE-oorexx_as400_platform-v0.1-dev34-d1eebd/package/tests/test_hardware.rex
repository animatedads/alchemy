/* test_hardware.rex - hardware resources, and which files a program in a scratch library uses.  Architecture: Tom Dyer.  Code: Claude (Opus 5.6). */
.local~checks = 0; .local~bad = 0
root = SysTempFileName("/tmp/as400-test-??????"); s = .As400System~new(root); .local~j = s~newJob("H", "QSECOFR")
say "the disk under the system"
call says "WRKHDWRSC *STG", "DC01        STORAGE FABRIC  Operational   Storage provider storage.local", "a storage controller"; call says "WRKHDWRSC *STG", "DD001     POOL            Operational   Storage pool SYSBAS", "  and its unit"
address system "/bin/df -Pk --" root with output using (df.); total = (df.2~word(2) / 1024)~format(, 0)~strip; o = .j~do("DSPHDWRSC *STG DD001"); call check "its size is the measured one", o~text~changeStr(",", "")~pos("Size MB  . . . . . . . :" total) > 0, total o~text; call check "the path on the host is not told", o~text~pos(root) = 0
call says "DSPHDWRSC *STG DD001", "Serial number . . . . . : ", "a serial number stays blank"; call check "  and nobody says that this disk is safe", o~text~pos("Safety class") = 0 & o~text~pos("Service state") = 0; call check "  and no world wide port name is made up", o~text~upper~pos("WORLD") = 0; call says "WRKDSKSTS", "SYSBAS      storage.local", "WRKDSKSTS"; call refuses "DSPHDWRSC *STG DC09", "ALC0076", "a resource that is not there"; call says "WRKHDWRSC *CSA", "no such resources", "none is said to be none"
say "lines, displays, processor, cryptography"
call ok "CRTLINETH ETHLINE TEXT('Office')"; call ok "ADDTCPIFC '127.0.0.9' ETHLINE AUTOSTART(*NO)"; call says "WRKHDWRSC *CMN", "CMN01       ELAN            Varied off    Line ETHLINE", "a line"; call says "DSPHDWRSC *CMN CMN01", "Internet address  . . . : 127.0.0.9", "  with its address"; call says "WRKHDWRSC *LWS", "Controller QPACTL01", "a controller"; call says "DSPHDWRSC *PRC CEC01", "oorexx_asm_machine 0.1-dev", "the processor is the emulator, with the version of its package"; call says "WRKHDWRSC *CRP", "LIBCRYPTO", "cryptography"; call says "DSPHDWRSC", "PRC01", "*AHW: all"
say "pools that the host gives"
p = .context~package~loadPackage("StorageFabric.cls"); w = p~findClass("StorageWorkspaceManager")~new; pool = p~findClass("StoragePool"); seen = p~findClass("StorageCapacityObservation")
w~registerPool(pool~new("AUDIO", "drive.one", "/x", "domain-a", "DURABLE", 0, "NODE1", "UK")); w~registerPool(pool~new("SCRATCH", "local.two", "/y", "domain-b", "WORKSPACE", 0, "NODE2", "UK")); w~registerPool(pool~new("OTHER", "local.two", "/z", "domain-c", "BOTH", 0, "NODE3")); w~observeCapacity(seen~new("domain-b", 2097152000, 1048576000, "now")); ignore = w~allocate("SCRATCH", 104857600, "test"); s~hardware~storage(w, .array~of("NODE1", "NODE2"))
o = .j~do("WRKHDWRSC *STG"); call check "two providers, two pools; the third node is not ours", o~lines~items = 5 & o~text~pos("OTHER") = 0 & o~text~pos("DC02") > 0, o~text; call says "WRKHDWRSC *STG", "Not detected  Storage pool AUDIO", "one that was never measured"; call says "DSPHDWRSC *STG DD002", "Reserved, MB  . . . . . : 100", "what is reserved"; call says "DSPHDWRSC *STG DD001", "Safety class  . . . . . : SAFE", "what the host says of its pool"; call says "WRKDSKSTS", "2,000        1,000     50.0", "WRKDSKSTS"; call says "WRKDSKSTS", "not detected", "  and what it cannot say"
say "on a terminal"
t = .As400Session~new(s, "DSP01"); v = .directory~new; call turn "USER=QSECOFR"; if t~state == "SIGNON" then nop; call turn "CMDLINE=WRKHDWRSC *STG"; call check "Work with Storage Resources", t~text~pos("Work with Storage Resources") > 0, t~text; call turn "OPT03=7"; if t~text~pos("Resource name") = 0 then call turn "OPT.3=7"; call check "7 is the detail", t~text~pos("Resource name . . . . . :") > 0, t~text
say "a scratch library: whose orders are posted?"
src = root".src"; call SysMkDir src; call write "ORDERS.pf", "     A          R ORDERF", "     A            NUM            3S 0", "     A            STATE          1A", "     A          K NUM"; call write "POSTORD.rpgle", "     FORDERS    UF   E           K DISK", "     C                   READ      ORDERS", "     C                   DOW       NOT %EOF(ORDERS)", "     C                   EVAL      STATE = 'P'", "     C                   UPDATE    ORDERF", "     C                   READ      ORDERS", "     C                   ENDDO", "     C                   EVAL      *INLR = *ON"
ignore = s~attach(.j, src, "LIVE"); call ok "CRTLIB SCRATCH"; call ok "RUNSQL SQL('INSERT INTO LIVE/ORDERS VALUES(1, ''O'')')"; call ok "CPYF LIVE/ORDERS SCRATCH/ORDERS CRTFILE(*YES)"; call ok "CRTDUPOBJ POSTORD LIVE *PGM TOLIB(SCRATCH)"
do x over .array~of("CHGCURLIB LIVE|LIVE|the library of the program is not searched", "ADDLIBLE SCRATCH|LIVE|the current library comes before the user part", "CHGCURLIB SCRATCH|SCRATCH|the current library", "OVRDBF ORDERS SCRATCH/ORDERS|SCRATCH|an override comes first", "CHGLIBL LIBL(SCRATCH LIVE QGPL) CURLIB(QGPL)|SCRATCH|the user part, in its order")
  parse var x how "|" where "|" why; .local~j = s~newJob("K", "QSECOFR"); call ok "CHGCURLIB LIVE"; do l over .array~of("LIVE", "SCRATCH"); call ok "RUNSQL SQL('UPDATE" l"/ORDERS SET STATE = ''O''')"; end
  call ok how; call ok "CALL SCRATCH/POSTORD"; r = ""; do l over .array~of("LIVE", "SCRATCH"); if .j~do("RUNSQL SQL('SELECT STATE FROM" l"/ORDERS')")~lines[2]~strip == "P" then r = r l; end; call check how":" why, r~strip == where, r; .j~end
end
s~powerDown; address system "rm -rf '"root"' '"src"'"
say; say .checks "checks," .bad "failed"; exit .bad > 0
turn: ignore = t~send(arg(1)"; ENTER"); return
write: procedure expose src; f = .stream~new(src"/"arg(1)); f~open("write replace"); do i = 2 to arg(); f~lineOut(arg(i)); end; f~close; return
says: o = .j~do(arg(1)); call check arg(3), o~text~pos(arg(2)) > 0, o~text; return
ok: o = .j~do(arg(1)); call check arg(1), o~ok, o~text; return
refuses: o = .j~do(arg(1)); id = ""; if o~message \== .nil then id = o~message~id; call check arg(3), id == arg(2), o~text; return
check: procedure
  .local~checks = .checks + 1; if arg(2) then return
  .local~bad = .bad + 1; say "FAILED" arg(1); if arg(3, "E") then say "       got:" arg(3)
  return
::requires "As400System.cls"
::requires "As400Session.cls"
