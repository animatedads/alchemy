/* Run from package root with REXX_PATH=src. */
p = .PhonomPredictor~new('model-gb','accents/en-GB-glottal-variants.tsv')
say 'Profile:' p~accentProfile~id
say 'Canonical evidence:' p~allophonesToPhonemes('b ɹ ɪ Q ɪ ʃ')
do wordText over .array~of('british','pin','spin','milk','water')
  do v over p~wordToAllophones(wordText)
    say v~word':' v~phonemes '->' v~allophones
  end
end
do candidate over p~predictAllophones(.nil,'B R IH Q IH SH','',5,'COMPLETE')
  say 'Prediction:' candidate['WORD']
end
::requires 'PhonomPredictor.cls'
