/* recorded.rex - programs that are recorded step by step answer as they do without it.
 * Architecture: Tom Dyer.  Code: Claude (Opus 5.6), 26 December 2026.
 * A look at every variable at every step must not refuse what the program never reads. */
parse source . . me
here = left(me, lastpos("/", me)); head = readAll(here"prelude.h"); good = 0; bad = 0
call SysFileTree here"small/v36_*.cpp", "found.", "FO"
do i = 1 to found.0
  name = substr(found.i, lastpos("/", found.i) + 1)
  if wordpos(substr(name, 5, 2), "d1 g8 g9 h2 k1") = 0 then iterate
  want = readAll(left(found.i, length(found.i) - 4)".exp"); got = runOne(head || readAll(found.i))
  if got == "OK "want then good += 1; else do; bad += 1; say "FAIL" name "want ["want"] got ["got"]"; end
end
got = runOne('int main(){ char a[4]="abc"; char b[4]; memcpy(b,a,4); struct S{ char t[3]; int k; } s; s.k=1; return b[1]-98; }')
if got == "OK " then good += 1; else do; bad += 1; say "FAIL memcpy, recorded:" got; end
say good "recorded ok," bad "fail"
exit bad > 0
readAll: procedure
  parse arg path
  s = .stream~new(path); text = s~charin(1, s~chars); s~close
  return text
runOne: procedure
  parse arg source
  signal on syntax
  e = .CppEngine~new; e~recording = 1; e~run(source)
  return "OK "e~output
  syntax:
  return "REFUSED" condition("O")~message
::requires "CppInterpreter.cls"
