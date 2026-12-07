pcm = copies('0000'x,400)
a = SpearFeatures(pcm)
say 'frames' a~items 'dimension' a[1]~items
m = .SpearAcousticModel~new
m~add('AA',a)
say 'count' m~count
say 'cost' m~costs('AA',a)[1]
m~save('work/smoke_model.tsv')
m2 = .SpearAcousticModel~load('work/smoke_model.tsv')
say 'roundtrip' m2~count m2~costs('AA',a)[1]
::requires 'lib/acoustic.cls'
::requires 'spearacoustic' LIBRARY
