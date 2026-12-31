/* corpus.rex FOLDER - the C corpus of oorexx_rexxmas_c_interpreter (165 programs that return, 75 that must be refused)
 * on the CppInterpreter.cls that REXX_PATH finds first.
 * Architecture: Tom Dyer. Code: Claude (Opus 5.6), 25 December 2026.
 * Two programs differ on purpose, because C++20 is not C there:
 *   conditional_short_promotion.c  the manifest wants 4; g++ and clang++ give 2 as C++
 *   shift_negative.c               a left shift of a negative number is defined since C++20
 * Exit 0 where nothing else differs. */
parse arg folder
folder = strip(folder)
manifest = .stream~new(folder"/manifest.tsv")
if manifest~query("exists") == "" then do
  say "corpus: no manifest.tsv in" folder "- not run"
  exit 2
end
lines = manifest~arrayIn; manifest~close
onPurpose = "conditional_short_promotion.c shift_negative.c"
good = 0; all = 0; differ = .array~new
do l over lines
  parse var l file "09"x kind "09"x want "09"x .
  if wordpos(kind, "RETURN REFUSE") = 0 then iterate
  all += 1
  source = .stream~new(folder"/"file); text = source~charIn(1, source~chars); source~close
  have = answer(text)
  if kind == "RETURN" then ok = have == want; else ok = left(have, 7) == "REFUSED"
  if ok then good += 1
  else if wordpos(file, onPurpose) > 0 then say "on purpose:" file "- the manifest says" kind strip(left(want, 20)) || ", here" left(have, 100)
  else differ~append(file":" kind strip(left(want, 20)) || ", here" left(have, 150))
end
do x over differ; say "DIFFERS" x; end
say good "of" all "as the manifest says"
exit differ~items > 0

answer: procedure
  use arg text
  signal on syntax name refused
  e = .CppEngine~new; e~stepLimit = 100000      -- limit.c loops for ever on purpose; the default of 10,000,000 steps cost over five minutes a run (found by Claude (Opus 5.6), REQ-00016761)
  r = e~run(text)
  if r~isA(.CppValue) then return r~toString
  return r~string
refused:
  return "REFUSED" condition("O")~message
::requires "CppInterpreter.cls"
