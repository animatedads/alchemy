/* check_classes.rex - each class that a file of src names must be visible in
   that file. ooRexx finds this out only when the line runs.
   Architecture: Tom Dyer. Code: Claude (Opus 5.6), 29 Dec 2026. */
parse source . . me; here = me~left(me~lastPos("/")); call SysFileTree here"../src/*.cls", "F.", "FO"; bad = 0; n = 0
do i = 1 to F.0
  p = .Package~new(F.i); s = .stream~new(F.i); text = s~charIn(1, s~chars); s~close; seen = .set~new
  /* without comments and strings */
  clean = ""; k = 1
  do while k <= text~length
    c = text~subChar(k)
    select
      when text~substr(k, 2) == "/*" then k = text~pos("*/", k) + 2
      when c == '"' | c == "'" then do; k = text~pos(c, k + 1) + 1; clean = clean || " "; end
      otherwise do; e = text~verify("/""'", "M", k + 1); if e = 0 then e = text~length + 1; clean = clean || text~substr(k, e - k); k = e; end
    end
  end
  letters = xrange("A", "Z") || xrange("a", "z"); k = 0
  do forever
    k = clean~pos(".", k + 1); if k = 0 then leave
    if k > 1 then if clean~subChar(k - 1)~verify(letters || "0123456789_.]") = 0 then iterate
    e = clean~verify(letters || "0123456789_", "N", k + 1); if e = 0 then e = clean~length + 1
    name = clean~substr(k + 1, e - k - 1)
    if name = "" then iterate
    if name~left(1)~verify(letters) > 0 | seen~hasIndex(name~upper) then iterate
    seen~put(name~upper); n = n + 1
    if wordpos(name~upper, "NIL TRUE FALSE LOCAL ENVIRONMENT CONTEXT ENDOFLINE METHODS ROUTINES RESOURCES RS LINE") > 0 then iterate
    if p~findClass(name) == .nil then do; bad = bad + 1; say "FAIL" F.i~substr(F.i~lastPos("/") + 1) "uses ."name "and does not load it"; end
  end
end
if bad = 0 then say "PASS each class can be seen where it is used:" n "names in" F.0 "files"
exit bad > 0
