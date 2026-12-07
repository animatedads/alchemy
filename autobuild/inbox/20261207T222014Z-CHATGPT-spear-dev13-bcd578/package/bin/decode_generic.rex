/* Generic PocketSphinx acoustic model with the frozen training vocabulary
   and same smoothed unigram weights. This is NOT Whisper. */
parse arg root modelDir pcm output seconds
if seconds=='' then seconds=12000
if root=='' | modelDir=='' | pcm=='' | output=='' then exit 2
numeric digits 18
a=.SpearFields~readRows(modelDir||'/freeze.tsv','component'||'09'x||'sha256')
if a[2]~items>0 | a[1]~items\=6 then exit 3
do r over a[1]
  if .SpearAudio~sha256(modelDir||'/'||r['component'])\==r['sha256'] then exit 3
end
a=.SpearFields~readRows(modelDir||'/generic-map.tsv','key'||'09'x||'word')
if a[2]~items>0 then exit 3
map=.directory~new
do r over a[1]; map[r['key']]=r['word']; end
g=.stream~new(modelDir||'/generic.jsgf'); g~open('READ'); grammar=g~charin(1,g~query('SIZE')); g~close
f=.stream~new(pcm); f~open('READ'); size=f~query('SIZE')
/* Match whole-ms clipping of the SPEAR arm exactly. */
size=(size%32)*32
raw=f~charin(1,size); f~close
started=time('R')
rows=SpearTeacherWordBatch(raw,root,modelDir||'/generic.dict',grammar,seconds)
f=.stream~new(output); f~open('WRITE REPLACE'); f~lineout('start_ms'||'09'x||'end_ms'||'09'x||'status'||'09'x||'text')
nwords=0
do r over rows
  keys=r[4]; text=''
  do i=1 to words(keys)
    k=word(keys,i)
    if \map~hasIndex(k) then exit 4
    text=strip(text map[k])
  end
  nwords+=words(text)
  f~lineout(r[1]||'09'x||r[2]||'09'x||r[3]||'09'x||text)
end
f~close
say 'GENERIC_CHUNKS' rows~items 'WORDS' nwords 'ELAPSED' time('E')
::requires 'lib/acoustic.cls'
::requires 'spearteacher' LIBRARY
