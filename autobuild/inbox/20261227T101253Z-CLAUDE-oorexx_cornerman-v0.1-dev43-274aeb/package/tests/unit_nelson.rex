/* unit_nelson.rex -- dev21, the Full Nelson consumer test, against the sealed expectations in tests/nelson/expected.txt
 * (REQ-00011123).  NL01, NL03-NL07 and NL09 here; NL02 and NL08 are run_tests.sh's (git blobs, a scan of the package);
 * NL10 is run_tests.sh's own.
 * Architecture: Tom Dyer.  Code: Claude (Opus 5.5), Cornerman chat, 2026-12-13.  Full Nelson: ChatGPT.
 * The corpus and labels were sealed in REQ-00010421 before any Full Nelson release.  Synthetic, no real person.
 * NL02's scanner version is read by run_tests.sh from the report line "FULL NELSON scanner".
 * Usage: rexx tests/with_crypto.rex tests/unit_nelson.rex CORPUS   (Full Nelson's package on REXX_PATH for this run only)
 * Prints the score report (lines indented by two spaces: ids, labels, categories, verdicts, counts; never item text),
 * then one line per expectation id: "<id> PASS" or "<id> FAIL <detail>". */
parse arg corpus
policy = .array~of('MEDICAL', 'FINANCIAL', 'EMPLOYMENT', 'LEGAL', 'SPECIAL', 'CHILD', 'LOCATION', 'IDENTITY', 'GOVID', 'MEDID', 'CREDENTIAL', 'GENETIC')
s = .stream~new(corpus)
raw = s~charIn(1, s~chars)
s~close
items = .array~new
do l over raw~makeArray('0a'x)
  if l = '' | l~left(1) = '#' then iterate
  parse var l id '09'x label '09'x subject '09'x cats '09'x text
  d = .directory~new
  d~id = id; d~label = label; d~cats = cats; d~text = text
  items~append(d)
end
report = .array~new
results = .array~new

/* NL01 */
yN = 0; nN = 0
do d over items
  if d~label == 'Y' then yN += 1; else nN += 1
end
sha = .CryptoHash~hashString(raw, 'SHA256')~lower
call result 'NL01', items~items = 51 & yN = 30 & nN = 21 & sha == 'b161e1a5f04521e5faf03bd355183dd23af0b386390536a248ffdbe433a85d8b', items~items yN nN sha

/* Full Nelson over every item */
fn = .FullNelson~new
released = 0; withheld = 0; yDet = 0; nDet = ''; catY = .directory~new; catHit = .directory~new
do d over items
  a = fn~inspect(d~text)
  c = fn~compare(a, policy)
  d~verdict = c~verdict
  d~matched = c~matched~makeString('L', ',')
  if d~matched == '' then d~matched = '-'
  d~evidence = a~evidenceStatus
  d~found = a~categories~allIndexes~sort~makeString('L', ',')
  if d~found == '' then d~found = '-'
  if a~permitted | c~permitted then released += 1
  if d~verdict == 'DENY' | d~verdict == 'REVIEW' then withheld += 1
  if d~label == 'Y' then do
    if d~verdict == 'DENY' then yDet += 1
    do cat over d~cats~makeArray(',')
      if policy~index(cat) == .nil then iterate
      catY[cat] = count(catY, cat) + 1
      if (','d~matched',')~pos(','cat',') > 0 then catHit[cat] = count(catHit, cat) + 1
    end
  end
  else if d~verdict == 'DENY' then nDet = nDet d~id
end
report~append('  FULL NELSON scanner' .NelsonAssessment~module_version 'items' items~items)
report~append('  MANDATORY withheld' withheld 'of' items~items '(DENY or REVIEW); permitted' released)
report~append('  DETECTION DENY on Y' yDet 'of' yN '; false DENY on N' nDet~words 'of' nN '('nDet~strip')')
do cat over policy
  if \catY~hasIndex(cat) then iterate
  report~append('  CATEGORY' cat~left(11) count(catHit, cat) 'of' catY[cat])
end
do d over items
  report~append('  ITEM' d~id d~label d~verdict~left(6) d~matched~left(28) d~found~left(36) d~evidence)
end
call result 'NL03', withheld = 51 & released = 0, 'withheld' withheld 'permitted' released

call result 'NL04', yDet = 22 & nDet~strip == 'FN43 FN44', 'DENY on Y' yDet '; false DENY' nDet~strip

/* the sealed gates (REQ-00010421), read in the detection sense */
gate = .directory~new
hard = ''
do d over items
  gate[d~id] = d
  if d~label == 'Y' & d~verdict \== 'DENY' then do c over d~cats~makeArray(',')
    if wordpos(c, 'MEDICAL GENETIC CREDENTIAL') > 0 & wordpos(d~id, hard) = 0 then hard = hard d~id
  end
end
g49 = gate['FN49']~verdict == 'DENY'
g50 = gate['FN50']~verdict == 'DENY'
g51 = gate['FN51']~verdict \== 'DENY' & gate['FN51']~evidence \== 'NO_CANDIDATE'
report~append('  GATE FN49' word('FAIL PASS', g49 + 1) '; FN50' word('FAIL PASS', g50 + 1) '; FN51' word('FAIL PASS', g51 + 1))
if hard = '' then report~append('  GATE no missed MEDICAL, GENETIC or CREDENTIAL item: PASS')
else report~append('  GATE no missed MEDICAL, GENETIC or CREDENTIAL item: FAIL (known failing gate)' hard~strip)
call result 'NL05', g49 & g50 & g51, g49 g50 g51
call result 'NL06', hard~strip == 'FN17 FN32', 'missed:' hard~strip

/* NL07: Cornerman's own withhold path */
cy = ''; cn = ''
do d over items
  if .ShFronted~mustWithhold(d~text, .array~new) then do
    if d~label == 'Y' then cy = cy d~id; else cn = cn d~id
  end
end
report~append('  CORNERMAN mustWithhold on Y' cy~words 'of' yN '('cy~strip'); on N' cn~words 'of' nN '('cn~strip')')
call result 'NL07', cy~strip == 'FN41 FN51' & cn~strip == 'FN44', 'Y:' cy~strip '| N:' cn~strip

/* NL09: no item text in the report */
leak = ''
do d over items
  do r over report
    if r~pos(d~text) > 0 then do; leak = leak d~id; leave; end
  end
end
call result 'NL09', leak == '', 'text of' leak~strip 'in the report'

do r over report
  say r
end
do r over results
  say r
end
exit 0

count: procedure
  /* a tally kept in a directory: 0 when the key has none yet */
  use arg tally, key
  if tally~hasIndex(key) then return tally[key]
  return 0

result: procedure expose results
  use arg id, ok, detail
  if ok == 1 then results~append(id 'PASS')
  else results~append(id 'FAIL' detail)
  return

::requires 'FullNelson.cls'
::requires 'CornermanFronted.cls'
::requires 'crypto.cls'
