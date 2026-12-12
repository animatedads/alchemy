/* Word scorer: embedded captions are weak references, not manual truth. */
parse arg vtt prediction modelDir expectedMs
if vtt=='' | prediction=='' | modelDir=='' | \datatype(expectedMs,'W') then exit 2
numeric digits 18
if \ .SpearPhonom~verifyModel(modelDir) then exit 3
lex=.directory~new
f=.stream~new(modelDir||'/words.tsv')
if f~open('READ')\=='READY:' then exit 3
do while f~lines>0
  parse value f~linein with word '09'x .
  if word\=='' then lex[word]=1
end
f~close
cues=.SpearCaption~read(vtt); ref=.array~new; hyp=.array~new; oov=0
do c over cues
  n=.SpearCaption~normalize(c['RAW'])
  do i=1 to words(n)
    word=word(n,i); ref~append(word)
    if \lex~hasIndex(word) then oov+=1
  end
end
a=.SpearFields~readRows(prediction,space('start_ms end_ms status text',1,'09'x))
if a[2]~items>0 | a[1]~items\=1 then exit 3
r=a[1][1]
if r['start_ms']\=0 | r['end_ms']\=expectedMs | r['status']\=='OK' then exit 3
do i=1 to words(r['text']); hyp~append(word(r['text'],i)); end
d=SpearWordErrors(ref,hyp)
say 'REFERENCE_WORDS' ref~items 'PREDICTED_WORDS' hyp~items 'REFERENCE_OOV' oov 'OOV_RATE' oov/ref~items
say 'SUBSTITUTIONS' d[1] 'DELETIONS' d[2] 'INSERTIONS' d[3] 'WER' d[5]/d[4]
::requires 'lib/phonom.cls'
::requires 'lib/caption.cls'
::requires 'spearlexical' LIBRARY
