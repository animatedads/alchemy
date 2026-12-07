/* Independent audit on a private trace, without any caption input.
   Prove every arc exists in the graph and every completed known word
   has a matching observed pronunciation (ignoring observed SIL).
   Only aggregate evidence is printed. */
parse arg model graph trace cap mode
if mode=='' then mode='word'
if mode\=='word' & mode\=='phone' then exit 2
if model=='' | graph=='' | trace=='' | \datatype(cap,'N') then exit 2
numeric digits 18
profile=.SpearPhonom~profile(model)
lex=.directory~new
f=.stream~new(model||'/words.tsv')
if f~open('READ')\=='READY:' then exit 3
tab='09'x
do while f~lines>0
  parse value f~linein with w (tab) . (tab) . (tab) p
  lex[w]=p
end
f~close
g=.stream~new(graph); t=.stream~new(trace)
if g~open('READ')\=='READY:' | t~open('READ')\=='READY:' then exit 3
if g~linein\==.SpearHypothesis~header then exit 3
if t~linein\==space('start_ms end_ms canonical variant completed_word original_selected local_delta fusion_eligible',1,tab) then exit 3
last=0; events=0; nwords=0; unknown=0; changed=0; phoneSeq=''
line=g~linein
do while t~lines>0
  q=.SpearFields~split(t~linein)
  if q~items\=8 | q[1]\=last | q[2]<=last then exit 3
  matched=0; chosenDelta=''; eligible=''; chosenPhone=''
  do while line\==''
    a=.SpearFields~split(line)
    if a~items\=14 then exit 3
    if a[1]\=q[1] then leave
    if a[2]\=q[2] then exit 3
    if a[13]=1 then do; chosenDelta=a[11]; chosenPhone=a[4]; end
    if a[4]==q[3] & a[5]==q[4] then do
      if a[13]\=q[6] | a[14]\=q[8] then exit 3
      if a[11]\=='NA' then if a[11]\=q[7] then exit 3
      eligible=a[14]; matched+=1
    end
    if g~lines=0 then line=''
    else line=g~linein
  end
  if matched\=1 | chosenDelta=='' then exit 3
  if q[6]=0 then do
    if eligible=0 | cap<0 | q[7]>chosenDelta+cap+.000001 then exit 3
    changed+=1
  end
  if mode=='phone' then do
    if q[5]\=='' | (q[3]=='SIL')\=(chosenPhone=='SIL') then exit 3
  end
  else if q[3]\=='SIL' then phoneSeq=space(phoneSeq q[3])
  if q[5]\=='' then do
    if phoneSeq=='' then exit 3
    nwords+=1
    if q[5]=='<unk>' then unknown+=1
    else do
      if \lex~hasIndex(q[5]) then exit 3
      found=0; variants=lex[q[5]]
      do while variants\==''
        parse var variants variant '|' variants
        if .SpearPhonom~projectPronunciation(variant,profile)==phoneSeq then found=1
      end
      if \found then do; say 'FAIL pronunciation not supported by acoustic trace'; exit 3; end
    end
    phoneSeq=''
  end
  last=q[2]; events+=1
end
if line\=='' | phoneSeq\=='' | g~lines>0 then exit 3
g~close; t~close
say 'PASS trace membership, cap, mode:' mode 'full timeline:' events 'events' nwords 'words' unknown 'unknown' changed 'changed' last 'ms'
::requires 'lib/phonom.cls'
::requires 'lib/hypothesis.cls'
