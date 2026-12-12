/* Diagnostic only: feed canonical dictionary pronunciations from the
   reference captions to the lexical stage. Not an ASR prediction. */
parse arg dictionary vtt modelDir expectedMs output
if dictionary=='' | vtt=='' | modelDir=='' | output=='' | \datatype(expectedMs,'W') then exit 2
numeric digits 18
cues=.SpearCaption~read(vtt); d=.SpearCaption~annotate(cues,dictionary)
lex=.SpearLexicon~load(modelDir||'/lexicon.tsv')
a=.SpearFields~readRows(modelDir||'/wordcounts.tsv','word'||'09'x||'count')
if a[2]~items>0 then exit 3
counts=.directory~new
do r over a[1]
  if \datatype(r['count'],'W') | r['count']<0 then exit 3
  counts[r['word']]=r['count']
end
decoder=.SpearPhoneLexicon~new(lex,counts)
groups=.directory~new
do c over cues
  st=min(expectedMs-1,c['START'])%12000*12000
  if \groups~hasIndex(st) then groups[st]=.array~new
  do i=1 to words(c['PHONES']); groups[st]~append(word(c['PHONES'],i)); end
end
f=.stream~new(output)
if f~open('WRITE REPLACE')\=='READY:' then exit 3
f~lineout('start_ms'||'09'x||'end_ms'||'09'x||'status'||'09'x||'text')
do st=0 to expectedMs-1 by 12000
  en=min(expectedMs,st+12000); answer=''
  if groups~hasIndex(st) then answer=decoder~decode(groups[st])
  f~lineout(.array~of(st,en,'OK',answer)~toString('L','09'x))
end
f~close
say 'ORACLE_ONLY_NOT_ASR'
::requires 'lib/caption.cls'
::requires 'lib/phonetic.cls'
