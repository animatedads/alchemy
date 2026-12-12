/* Provisional embedded-caption comparison, not independent verified WHAT?. */
parse arg vtt predictions modelDir expectedMs
if vtt=='' | predictions=='' | modelDir=='' | \datatype(expectedMs,'W') then exit 2
numeric digits 18
cues=.SpearCaption~read(vtt)
lex=.SpearLexicon~load(modelDir||'/lexicon.tsv')
ref=.array~new; hyp=.array~new; oov=0
do c over cues
  n=.SpearCaption~normalize(c['RAW'])
  do i=1 to words(n)
    w=word(n,i); ref~append(w)
    if \lex~hasIndex(w) then oov+=1
  end
end
a=.SpearFields~readRows(predictions,'start_ms'||'09'x||'end_ms'||'09'x||'status'||'09'x||'text')
if a[2]~items>0 | a[1]~items=0 then exit 3
last=0; rejects=0
do r over a[1]
  if r['start_ms']\=last | r['end_ms']<=last then exit 3
  if r['status']\=='OK' & r['status']\=='REJECT' then exit 3
  if r['status']=='REJECT' then do
    rejects+=1
    if r['text']\=='' then exit 3
  end
  last=r['end_ms']
  do i=1 to words(r['text']); hyp~append(word(r['text'],i)); end
end
if last\=expectedMs then exit 3
d=SpearWordErrors(ref,hyp)
say 'REFERENCE_WORDS' ref~items 'PREDICTED_WORDS' hyp~items 'REFERENCE_OOV' oov 'OOV_RATE' oov/ref~items
say 'SUBSTITUTIONS' d[1] 'DELETIONS' d[2] 'INSERTIONS' d[3] 'WER' d[5]/d[4] 'REJECTED_CHUNKS' rejects
::requires 'lib/caption.cls'
::requires 'spearlexical' LIBRARY
