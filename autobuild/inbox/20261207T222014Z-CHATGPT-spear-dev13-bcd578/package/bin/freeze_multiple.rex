parse arg modelDir vtts
if vtts=='' | modelDir=='' then exit 2
lex=.SpearLexicon~load(modelDir||'/lexicon.tsv')
counts=.directory~new; cueCount=0
do j=1 to words(vtts)
  cues=.SpearCaption~read(word(vtts,j))
  cueCount+=cues~items
  do c over cues
  n=.SpearCaption~normalize(c['RAW'])
  do i=1 to words(n)
    w=word(n,i)
    if \lex~hasIndex(w) then iterate
    if \counts~hasIndex(w) then counts[w]=0
    counts[w]+=1
  end
  end
end
f=.stream~new(modelDir||'/wordcounts.tsv'); f~open('WRITE REPLACE'); f~lineout('word'||'09'x||'count')
do w over lex~allIndexes~sort
  n=0; if counts~hasIndex(w) then n=counts[w]
  f~lineout(w||'09'x||n)
end
f~close
/* Freeze a generic-model comparison grammar with the exact same word
   pronunciation and Laplace-smoothed counts, using safe opaque tokens. */
d=.stream~new(modelDir||'/generic.dict'); d~open('WRITE REPLACE')
g=.stream~new(modelDir||'/generic.jsgf'); g~open('WRITE REPLACE')
map=.stream~new(modelDir||'/generic-map.tsv'); map~open('WRITE REPLACE'); map~lineout('key'||'09'x||'word')
g~lineout('#JSGF V1.0; grammar spear_words; public <utt> = (')
i=0
do w over lex~allIndexes~sort
  i+=1; token='w_'||right(i,5,'0'); n=0
  if counts~hasIndex(w) then n=counts[w]
  d~lineout(token lex[w]~toString('L',' '))
  map~lineout(token||'09'x||w)
  sep=''
  if i>1 then sep='| '
  g~lineout(sep||'/'||(n+1)||'/ '||token)
end
g~lineout(')+;'); g~close; d~close; map~close
/* Fixed before viewing either holdout: 0.2 acoustic scale and 1 word penalty.
   Not calibrated for real speech. */
f=.stream~new(modelDir||'/freeze.tsv'); f~open('WRITE REPLACE'); f~lineout('component'||'09'x||'sha256')
do name over .array~of('speaker-model.tsv','lexicon.tsv','wordcounts.tsv','generic.dict','generic.jsgf','generic-map.tsv')
  f~lineout(name||'09'x||.SpearAudio~sha256(modelDir||'/'||name))
end
f~close
say 'FROZEN_LEXICON' lex~items 'CAPTION_COUNT' cueCount
::requires 'lib/caption.cls'
