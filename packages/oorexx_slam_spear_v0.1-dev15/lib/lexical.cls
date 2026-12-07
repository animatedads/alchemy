/* Frozen training-vocabulary decoder. No evaluation references in input. */
::class SpearLexicalDecoder public
::method init
  expose parameters words scale penalty vocab
  use strict arg model,lexicon,counts,scale=0.2,penalty=1
  parameters=.array~new; words=.array~new; vocab=.directory~new
  do p over model~phones
    a=model~parameters(p); d=model~duration(p)
    if d==.nil then iterate
    parameters~append(.array~of(p,a[1],a[2],d[2]))
  end
  do w over lexicon~allIndexes~sort
    if counts~hasIndex(w) then n=counts[w]
    else n=0
    words~append(.array~of(w,lexicon[w]~copy,n))
    vocab[w]=.true
  end
  if model~phoneCount('SIL')>0 & model~duration('SIL')\==.nil then words~append(.array~of('@SIL',.array~of('SIL'),0))
::method decode
  expose parameters words scale penalty
  use strict arg frames
  return SpearLexicalDecode(frames,parameters,words,scale,penalty)
::method vocabulary
  expose vocab
  return vocab~copy
::requires 'lib/acoustic.cls'
::requires 'spearlexical' LIBRARY
