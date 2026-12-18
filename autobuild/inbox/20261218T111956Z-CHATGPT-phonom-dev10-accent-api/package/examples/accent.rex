/* Run from package root with REXX_PATH=src. */
p = .PhonomPredictor~new('model-gb')
profile = p~loadAccentProfile('accents/en-GB-glottal-variants.tsv')
say 'Profile:' profile~id
say 'Canonical evidence:' p~allophonesToPhonemes('b ɹ ɪ Q ɪ ʃ', profile)
do phoneSet over p~wordToPhonemes('water', profile)
  say 'Dictionary pronunciation:' phoneSet
end
do pronunciation over p~wordToAllophones('water', profile)
  say pronunciation~word':' pronunciation~phonemes '->' pronunciation~allophones
end
do candidate over p~predictAllophones('', 'b ɹ ɪ Q ɪ ʃ', '', 5, 'COMPLETE', 'PREFIX', profile)
  say 'Prediction:' candidate['WORD'] candidate['PHONES'] candidate['SCORE']
end
::requires 'PhonomPredictor.cls'

