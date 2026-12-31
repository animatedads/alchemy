/* one_text.rex [DIR ..] -- every kept program through the single text for a µMI (umi/objc_run.rex) and through the classes: the
 *  recordings must be the same, byte for byte. Two things may differ: where in our own source something went wrong, which a
 *  message about a wrong argument names, and the step at which a program without end has used up ooRexx's stack. Architecture: Tom Dyer. Code: Claude (Opus 5.6), 2026-12-30. */
parse source . . me; here = me~left(me~lastPos("/")); dirs = .sysCArgs; n = 0; bad = 0
one = .context~package~loadPackage(here"../umi/objc_run.rex")~findRoutine("ocRun")
if dirs~items = 0 then dirs = .array~of("replay", "same", "random_kept", "every", "apple", "notes", "refuse")
do d over dirs
  call SysFileTree here || d"/*.m", "f.", "FO"
  do i = 1 to f.0
    q = .OcRequest~new(file(f.i)); if SysFileExists(f.i".input") then q~input = file(f.i".input"); q~calls = .true; q = q~string; n = n + 1
    x = ocRun(q); y = one~call(q); if x \== y then if ends(x, "STACK_DEPTH") & ends(y, "STACK_DEPTH") then iterate
    if placeless(x) \== placeless(y) then do; bad = bad + 1; say "OTHER" f.i~substr(here~length + 1); end
  end
end
say (n - bad) "of" n "programs give the same bytes from the single text as from the classes"
exit bad > 0
ends: return arg(1)~pos("0a"x || "END code" arg(2) || "0a"x) > 0
placeless: procedure                            /* END what .. (line 1214 of OcEveryNS.cls)) */
  parse arg r; k = r~pos("0a"x || "END what "); if k = 0 then return r; e = r~pos("0a"x, k + 1); w = r~substr(k, e - k); a = w~lastPos(" (line "); if a = 0 then return r
  return r~left(k - 1) || w~left(a - 1) || r~substr(e)
file: procedure; parse arg f; t = charin(f, 1, chars(f)); call stream f, "c", "close"; return t
::requires "OcRun.cls"
