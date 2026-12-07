/* Single-process qualification with synthetic fixtures. */
failures = 0; checks = 0
s = .SpearScorer~new
c = .SpearCorpus~new
call check s~distance('the cat sat','the cat sat')~toString('L',' ') == '0 0 0 3 0','exact'
call check s~distance('one','two')~toString('L',' ') == '1 0 0 1 1','substitution'
call check s~distance('one two three','one three')~toString('L',' ') == '0 1 0 3 1','deletion'
call check s~distance('one three','one two three')~toString('L',' ') == '0 0 1 2 1','insertion'
call check s~distance('one two','')~toString('L',' ') == '0 2 0 2 2','rejection'
call check s~distance('','one two')~toString('L',' ') == '0 0 2 0 2','no reference'
call check s~distance('','')~toString('L',' ') == '0 0 0 0 0','empty pair'
call check s~distance('001','1')~toString('L',' ') == '1 0 0 1 1','strict token equality'
call check s~distance('one','one two three')~toString('L',' ') == '0 0 2 1 2','WER may exceed 100 percent'
r = c~validate('fixtures/valid.tsv')
call check r['errors']~items = 0,'valid manifest'
call check r['training']~items = 2,'training count'
call check r['testing']~items = 3,'sealed test count'
call check r['duration']['ref-B'||'09'x||'train'] = 2000,'per-speaker duration'
a = s~score(r,'fixtures/predictions.tsv')
call check a['errors']~items = 0,'score valid predictions'
call check a['metrics']['total']~toString('L',' ') == '1 2 1 7 4 1','S D I N error reject'
call check abs(a['metrics']['micro_wer'] - 4/7) < 0.00000001,'micro WER'
call check a['metrics']['macro_wer'] = 0.7,'macro WER'
call check a['metrics']['unseen_macro_wer'] = 0.7,'unseen macro WER'
call check a['metrics']['seen_macro_wer'] == .nil,'no enrolled-speaker test'
call check a['metrics']['unseen_speakers'] = 2,'unseen speaker count'
do name over .array~of('leak','permission','unverified','duplicate','overlap','unknown','partial_overlap','dev_speaker_leak','empty','invalid_columns')
  bad = c~validate('fixtures/'||name||'.tsv')
  call check bad['errors']~items > 0,'reject' name
end
bad = s~score(r,'fixtures/incomplete.tsv')
call check bad['errors']~items > 0,'missing prediction refused'
call check bad['metrics']~items = 0,'no score on incomplete submission'
bad = s~score(c~validate('fixtures/leak.tsv'),'fixtures/predictions.tsv')
call check bad['errors']~items > 0,'invalid corpus refused'
do name over .array~of('duplicate_predictions','non_test_predictions','reject_text')
  bad = s~score(r,'fixtures/'||name||'.tsv')
  call check bad['errors']~items > 0,'reject' name
  call check bad['metrics']~items = 0,'no score' name
end
mixed = s~score(c~validate('fixtures/mixed.tsv'),'fixtures/mixed_predictions.tsv')
call check mixed['errors']~items = 0,'mixed seen and unseen validation'
call check mixed['metrics']['seen_macro_wer'] = 0,'seen speaker macro WER'
call check mixed['metrics']['unseen_macro_wer'] = 0.7,'unseen speaker unaffected by known voice'
v = c~verifySources(c~validate('fixtures/verified_source.tsv'))
call check v[1] = 1 & v[2]~items = 0,'actual source SHA-256 with quoted path'
v = c~verifySources(c~validate('fixtures/mismatched_source.tsv'))
call check v[1] = 0 & v[2]~items = 1,'actual source SHA-256 mismatch refused'
/* Exhaustively compare over 31 binary-token sequences (length 0..4).
   Reference uses a full ordinary edit-distance table with separately
   implemented recurrence. 961 pairs. */
seq = .array~of('')
do n = 1 to 4
  do k = 0 to 2**n-1
    t = ''
    do bit = 0 to n-1
      if ((k % (2**bit)) // 2) = 0 then t = t 'a'
      else t = t 'b'
    end
    seq~append(strip(t))
  end
end
badPairs = 0
do x over seq
  do y over seq
    got = s~distance(x,y)
    expected = refDistance(x,y)
    if got[5] \= expected | got[1]+got[2]+got[3] \= expected then badPairs += 1
  end
end
call check badPairs = 0,'961 exhaustive edit-distance cross-checks'
say checks 'checks;' failures 'failures'
exit (failures > 0)

check: procedure expose checks failures
  use arg condition, label
  checks += 1
  if condition then say 'PASS' label
  else do
    say 'FAIL' label
    failures += 1
  end
  return

refDistance: procedure
  use arg x,y
  n = words(x); m = words(y)
  do i = 0 to n
    d.i.0 = i
  end
  do j = 0 to m
    d.0.j = j
  end
  do i = 1 to n
    ii = i-1
    do j = 1 to m
      jj = j-1
      penalty = (word(x,i) \== word(y,j))
      d.i.j = min(d.ii.j+1,d.i.jj+1,d.ii.jj+penalty)
    end
  end
  return d.n.m
::requires 'lib/spear.cls'
