/* Run from package root. */
parse arg command manifest predictions
if command \== 'validate' & command \== 'score' & command \== 'verify' then do
  say 'Usage: rexx bin/spear.rex validate manifest.tsv'
  say '       rexx bin/spear.rex verify manifest.tsv'
  say '       rexx bin/spear.rex score manifest.tsv predictions.tsv'
  exit 2
end
if manifest == '' | (command == 'score' & predictions == '') then exit 2
report = .SpearCorpus~new~validate(manifest)
do e over report['errors']
  say 'ERROR' e
end
if report['errors']~items > 0 then exit 1
say 'VALID' report['rows']~items 'rows;' report['training']~items 'training;' report['testing']~items 'test'
keys = report['duration']~allIndexes~sort
do k over keys
  say 'DURATION_MS' k report['duration'][k]
end
if command == 'verify' then do
  v = .SpearCorpus~new~verifySources(report)
  do e over v[2]
    say 'ERROR' e
  end
  say 'VERIFIED_SOURCES' v[1]
  if v[2]~items > 0 then exit 1
end
if command == 'score' then do
  s = .SpearScorer~new~score(report,predictions)
  do e over s['errors']
    say 'ERROR' e
  end
  if s['errors']~items > 0 then exit 1
  say 'S D I N ERR REJECT:' s['metrics']['total']~toString('L',' ')
  say 'MICRO_WER' s['metrics']['micro_wer']
  say 'MACRO_WER' s['metrics']['macro_wer']
  say 'SEEN_SPEAKERS' s['metrics']['seen_speakers'] 'MACRO_WER' s['metrics']['seen_macro_wer']
  say 'UNSEEN_SPEAKERS' s['metrics']['unseen_speakers'] 'MACRO_WER' s['metrics']['unseen_macro_wer']
  do k over s['speakers']~allIndexes~sort
    a = s['speakers'][k]
    say 'SPEAKER' k 'WER' a[5]/a[4] 'S D I N ERR REJECT:' a~toString('L',' ')
  end
end
exit 0
::requires 'lib/spear.cls'
