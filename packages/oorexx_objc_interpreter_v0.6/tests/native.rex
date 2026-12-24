/* native.rex [FILE ..] -- umi/objc_run.rex in the genuine native ooRexx of a
 *  µMI (ChatGPT, rexxos_micro_mi dev37, commissioning transport v1; 64 MiB of
 *  heap), named by GRID_UMI_NATIVE. Every program must give the same bytes
 *  there as here. Without the executable nothing is checked, and it says so.
 *  Architecture: Tom Dyer. Code: Claude (Opus 5.6), 2026-12-24. */
parse source . . me
here = me~left(me~lastPos("/")); exe = value("GRID_UMI_NATIVE", , "ENVIRONMENT")
if exe == "" then do; say "native µMI: NOT CHECKED, GRID_UMI_NATIVE names no executable"; exit 0; end
files = .sysCArgs; n = 0; bad = 0; engine = file(here"../umi/objc_run.rex")
if files~items = 0 then do d over .array~of("replay", "same", "random_kept", "every")
  call SysFileTree here || d"/*.m", "f.", "FO"; do i = 1 to f.0; files~append(f.i); end
end
do f over files
  q = .OcRequest~new(file(f)); if SysFileExists(f".input") then q~input = file(f".input"); q~calls = .true; q = q~string; n = n + 1
  frame = "UMIIN001" || le(1, 8) || le(n, 8) || le(0, 8) || le(engine~length, 4) || le(q~length, 4) || le(0, 8) || engine || q
  a = SysTempFileName("/tmp/umi?????"); answer = SysTempFileName("/tmp/umo?????")
  call charout a, frame, 1; call stream a, "c", "close"
  address system "'"exe"' <'"a"' >'"answer"'"; code = rc; r = file(answer); call SysFileDelete a; call SysFileDelete answer
  got = "exit" code
  if code = 0 & r~length >= 64 then if r~left(8) == "UMIOUT01" & r~substr(17, 8) == le(n, 8) & r~substr(25, 8) == le(0, 8) then got = r~substr(65, c2d(r~substr(33, 4)~reverse))
  if got \== ocRun(q) then do; bad = bad + 1; say "WRONG" f~substr(f~lastPos("/") + 1) got~length got~left(200); end
end
say (n - bad) "of" n "programs give the same bytes in the native µMI"
exit bad > 0
le: return d2c(arg(1), arg(2))~reverse
file: procedure
  parse arg f; t = charin(f, 1, chars(f)); call stream f, "c", "close"; return t
::requires "OcRun.cls"
