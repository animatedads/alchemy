/* Lexical stage has no audio or acoustic model inputs. */
parse arg modelDir phoneticFile expectedMs output
if modelDir=='' | phoneticFile=='' | output=='' | \datatype(expectedMs,'W') then exit 2
a=.SpearFields~readRows(modelDir||'/freeze.tsv','component'||'09'x||'sha256')
if a[2]~items>0 | a[1]~items\=6 then exit 3
found=0
do r over a[1]
  if r['component']=='lexicon.tsv' | r['component']=='wordcounts.tsv' then do
    if .SpearAudio~sha256(modelDir||'/'||r['component'])\==r['sha256'] then exit 3
    found+=1
  end
end
if found\=2 then exit 3
lex=.SpearLexicon~load(modelDir||'/lexicon.tsv')
a=.SpearFields~readRows(modelDir||'/wordcounts.tsv','word'||'09'x||'count')
if a[2]~items>0 then exit 3
counts=.directory~new
do r over a[1]
  if \datatype(r['count'],'W') | r['count']<0 | counts~hasIndex(r['word']) then exit 3
  counts[r['word']]=r['count']
end
decoder=.SpearPhoneLexicon~new(lex,counts)
groups=.SpearPhoneFile~read(phoneticFile,expectedMs)
f=.stream~new(output)
if f~open('WRITE REPLACE')\=='READY:' then exit 3
f~lineout('start_ms'||'09'x||'end_ms'||'09'x||'status'||'09'x||'text')
started=time('R'); nwords=0
do g over groups
  answer=decoder~decode(g[3]); nwords+=words(answer)
  f~lineout(.array~of(g[1],g[2],'OK',answer)~toString('L','09'x))
end
f~close
say 'PHONE_TO_WORD_CHUNKS' groups~items 'WORDS' nwords 'ELAPSED' time('E')
::requires 'lib/phonetic.cls'
