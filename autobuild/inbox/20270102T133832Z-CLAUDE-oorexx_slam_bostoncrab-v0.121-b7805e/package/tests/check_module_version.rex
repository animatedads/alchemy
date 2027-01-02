/* check_module_version.rex: every Boston Crab class answers ~module_version
 * and ~module_lastChanged (an Alchemy rule from Tom Dyer).
 * Architecture: Tom Dyer.  Coding: Claude (Opus 5.5), 3 December 2026.
 * Run from the package root.  Text check: each ::class in the package's own
 * .cls and .rex files (contrib/ and the pitfall cases are not ours) defines
 * both methods.  Run-time check: the classes that load without a database
 * answer a version no later than the package's and a date as YYYY-MM-DD.
 * Prints FAIL lines and one PASS or FAIL summary; exit 0 only if all pass. */
fails = 0
classes = 0
call SysFileTree '*', 'f.', 'FOS'
do i = 1 to f.0
  fn = f.i~changeStr('\', '/')
  if fn~pos('/contrib/') > 0 then iterate
  if fn~pos('/pitfall_cases/') > 0 then iterate
  ext = fn~substr(fn~lastPos('.') + 1)
  if wordpos(ext, 'cls rex') = 0 then iterate
  src = .stream~new(f.i)~arrayIn
  cur = ''
  have = 0
  do ln over src
    if ln~strip~left(8)~lower == '::class ' then do
      if cur \== '' then call done cur, have, fn
      cur = ln~strip~word(2)
      have = 0
      want = ''
      vSeen = ''
      dSeen = ''
      classes = classes + 1
      iterate
    end
    if cur == '' then iterate
    w = ln~strip~lower
    if w == '::method module_version' then have = have + 1
    if w == '::method module_lastchanged' then have = have + 1
    /* class and instance methods must say the same (v0.33: Reader's
       instance lastChanged lagged a day behind its class method) */
    if w~left(23) == '::method module_version' then want = 'v'
    else if w~left(27) == '::method module_lastchanged' then want = 'd'
    else if w~word(1) == 'return' then do
      if want == 'v' then do
        if vSeen == '' then vSeen = w~word(2)
        else if w~word(2) \== vSeen then call fail cur 'in' fn 'answers two module_version values:' vSeen w~word(2)
      end
      if want == 'd' then do
        if dSeen == '' then dSeen = w~word(2)
        else if w~word(2) \== dSeen then call fail cur 'in' fn 'answers two module_lastChanged values:' dSeen w~word(2)
      end
      want = ''
    end
    else want = ''
  end
  if cur \== '' then call done cur, have, fn
end

pkgVer = .stream~new('integration.json')~charIn(1, 400)
parse var pkgVer '"version"' . '"' pkgVer '"'
do c over .array~of(.ConceptStore, .Lexicon, .Entity, .Rule, .Reader, .Realiser, .RexxPitfallChecker, .RexxPitfall)
  v = c~module_version
  d = c~module_lastChanged
  if \datatype(v, 'N') then call fail c~id 'module_version is not a number:' v
  else if later(v, pkgVer) then call fail c~id 'module_version' v 'is later than the package' pkgVer
  if \(d~length = 10 & d~substr(5, 1) == '-' & d~substr(8, 1) == '-' & datatype(d~changeStr('-', ''), 'W')) then call fail c~id 'module_lastChanged is not YYYY-MM-DD:' d
end

if fails = 0 then say 'PASS module_version and module_lastChanged on all' classes 'classes'
else say 'FAIL module_version:' fails 'problem(s)'
exit (fails > 0)

/* v0.100: versions are compared part by part; as numbers 0.100 is 0.1 and
   every class seemed later than the package (Claude (Sonnet 5.6)) */
later: procedure
  parse arg a1 '.' a2, b1 '.' b2
  if a1 \= b1 then return a1 > b1
  return a2 > b2

done: procedure expose fails
  use arg dnClass, dnHave, dnFile
  if dnHave < 2 then call fail dnClass 'in' dnFile 'lacks module_version or module_lastChanged'
  return

fail: procedure expose fails
  use arg flMsg
  fails = fails + 1
  say 'FAIL' flMsg
  return

::requires 'reader.cls'
::requires 'realiser.cls'
::requires 'PitfallChecker.cls'
