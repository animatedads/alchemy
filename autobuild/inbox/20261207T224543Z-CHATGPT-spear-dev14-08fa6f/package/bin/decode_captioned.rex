/* Recognition receives raw PCM and a frozen model pack, never captions. */
parse arg modelDir pcm output seconds
if modelDir=='' | pcm=='' | output=='' then exit 2
if seconds=='' then seconds=12000
if \datatype(seconds,'W') | seconds<1000 | seconds>20000 then exit 2
numeric digits 18
a=.SpearFields~readRows(modelDir||'/freeze.tsv','component'||'09'x||'sha256')
if a[2]~items>0 | a[1]~items\=6 then exit 3
do r over a[1]
 if .SpearAudio~sha256(modelDir||'/'||r['component'])\==r['sha256'] then exit 3
end
model=.SpearAcousticModel~load(modelDir||'/speaker-model.tsv')
lex=.SpearLexicon~load(modelDir||'/lexicon.tsv')
a=.SpearFields~readRows(modelDir||'/wordcounts.tsv','word'||'09'x||'count')
if a[2]~items>0 then exit 3
counts=.directory~new
do r over a[1]
  if \datatype(r['count'],'W') | r['count']<0 then exit 3
  counts[r['word']]=r['count']
end
dec=.SpearLexicalDecoder~new(model,lex,counts,0.2,1)
totalMs=.stream~new(pcm)~query('SIZE')%32
f=.stream~new(output); f~open('WRITE REPLACE'); f~lineout('start_ms'||'09'x||'end_ms'||'09'x||'status'||'09'x||'text')
started=time('R'); chunks=0; nwords=0
do st=0 to totalMs-1 by seconds
  en=min(totalMs,st+seconds)
  if en-st<25 then do; f~lineout(st||'09'x||en||'09'x||'REJECT'||'09'x); iterate; end
  features=SpearFeatures(.SpearAudio~slice(pcm,st,en))
  answer=dec~decode(features)
  status='OK'
  if answer[2]==.nil then status='REJECT'
  f~lineout(st||'09'x||en||'09'x||status||'09'x||answer[1])
  chunks+=1; nwords+=words(answer[1])
end
f~close
say 'DECODE_CHUNKS' chunks 'WORDS' nwords 'ELAPSED' time('E')
::requires 'lib/lexical.cls'
::requires 'spearacoustic' LIBRARY
