/* growth.rex FILE.svg - an RPG IV program draws how this platform grew.  Architecture: Tom Dyer.  Code: Claude (Opus 5.6).
 * GROWDATA (CL) fills the file with SQL, GROWCHT (RPG IV) reads it and calls GDDM; what is written is what the 5292 shows. */
parse arg target .; if target == "" then do; say sourceline(1); exit 2; end
here = filespec("location", .context~package~name); root = SysTempFileName("/tmp/as400-growth-??????"); s = .As400System~new(root); j = s~newJob("HOST", "QSECOFR"); do l over s~attach(j, here"GROWTH", "GROWTH"); say l; end
do c over .array~of("CHGCURLIB GROWTH", "CALL GROWDATA", "DSPPFM GROWTH"); o = j~do(c); say o~text; if \o~ok then exit 1; end
w = .As400Session~new(s); ignore = w~send("USER=QSECOFR"); ignore = w~send("CMDLINE=CHGCURLIB GROWTH"); why = w~send("CMDLINE=CALL GROWCHT"); if why \== "" | \w~inPicture then do; say why w~text; exit 1; end
f = .stream~new(target); f~open("write replace"); f~charOut(w~port~svg); f~close; ignore = w~send("F3"); say "After F3:" word("the program did not end. The menu is there.", 1)~left(0) || w~state; s~powerDown; address system "rm -rf '"root"'"
::requires "As400Session.cls"
