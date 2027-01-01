/* hear.rex -- plays a known programme on the best provider, for a recording (tests/hear.sh):
   0.5 s A5 in the middle; A4 left at half; C6 right; two at once; a loop stopped.
   Architecture: Tom Dyer.  Coding: Claude (Opus 5.6).  CPL 1.0. */
s = .GameSound~new
s~add("a5", .GameTone~sweep(880, 880, 300)); s~add("a4", .GameTone~sweep(440, 440, 300)); s~add("c6", .GameTone~sweep(1046.5, 1046.5, 300))
call time "R"
say "provider:" s~openBest "in" time("E")~format(, 2) "s"
do line over s~tried
  say "  not" line
end
call SysSleep 0.5
call time "R"
s~play("a5"); say "a call takes" (time("E") * 1000)~format(, 2) "ms"; call SysSleep 1
s~play("a4", 0.5, -1); call SysSleep 1
s~play("c6", 1, 1); call SysSleep 1
s~play("a4"); s~play("c6"); call SysSleep 1
s~loop("a5", 0.5); call SysSleep 1.2; s~stop("a5"); call SysSleep 0.8
s~close
exit 0
::requires "GameSound.cls"
