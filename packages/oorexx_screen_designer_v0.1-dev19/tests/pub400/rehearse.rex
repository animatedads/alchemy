/* rehearse.rex -- the kit in PASE of AlchemyOS4; t14_pub400.rex starts it with the path.   SAY=1 prints the answers.
   Architecture: Tom Dyer.  Code: Claude (Opus 5.6). */
here = filespec("location", .context~package~name)"kit/"; bad = 0
root = SysTempFileName("/tmp/pub-??????"); s = .As400System~new(root); j = s~newJob("H", "QSECOFR"); ignore = j~do("CRTLIB MYLIB"); ignore = s~pase~shell(j, "mkdir kit")
call SysFileTree here"*", "F.", "FO"
do i = 1 to f.0; x = .stream~new(f.i); t = x~charIn(1, x~chars)~changeStr("sleep 60", ":"); x~close; s~pase~world~file("/home/QSECOFR/kit/"filespec("name", f.i), t, "0755"); end
r = s~pase~shell(j, "cd kit; ./run.sh MYLIB"); call check "it runs to its end", textOf(r)~pos("=== 99 end") > 0, textOf(r)
/* AlchemyOS4 has no DSPJOBLOG to a file: the log of deck 5 is read where it prints it */
log = ""; do x over s~library("QGPL")~find("QPRINT", "*OUTQ")~files; if x~name == "QPJOBLOG" & x~job~string~pos("SDWAG5") > 0 then log = x~lines~toString("L", "0a"x); end
t = textOf(s~pase~shell(j, "cat /home/QSECOFR/kit/answers/raw.txt"))
if value("SAY", , "ENVIRONMENT") \== "" then say t
do n over .array~of("SDDO", "SDQSCR", "SDCUSTM", "SDSAL", "SDWRKS", "SDSH", "SDA", "SDP", "SDMNT", "SDWRKCU", "SDTX4", "SDWAG4", "SDTX5", "SDWAG5"); call check n "is made", t~pos("SD" n "made") > 0; end
do w over .array~of("SMITH         420.00      64.00", "JONES         546.00      89.20", "BROWN          80.00       0.00", "TOTAL       1,046.00"); call check w, log~pos(w) > 0, log; end
a = textOf(s~pase~shell(j, "cat /home/QSECOFR/kit/answers/*.txt")); call check "no name of the user or the library in any answer", a~length > 5000 & a~pos("MYLIB") = 0 & a~upper~pos("QSECOFR") = 0, a~length
r = s~pase~shell(j, "/home/QSECOFR/kit/cleanup.sh MYLIB; ls /QSYS.LIB/MYLIB.LIB | wc -l"); ls = textOf(r)~makeArray("0a"x); call check "nothing of it stays", ls[ls~items]~strip == "0", ls~toString("L", "0a"x)
s~powerDown; address system "rm -rf '"root"'"; exit bad > 0
textOf: x = arg(1)[1]; if x~isA(.Array) then return x~toString("L", "0a"x); return x~string
check: if arg(2) then return; bad += 1; say "FAILED" arg(1); if arg(3, "E") then say arg(3)~string~left(1500); return
::requires "As400System.cls"
