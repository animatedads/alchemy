/* Joint fixed-boundary graph decoding. No audio/teacher/caption inputs. */
parse arg model graph sha phones wordsFile trace expectedMs beam useContext weight cap unknownCost wordBias
numeric digits 18
if model=='' | graph=='' | sha=='' | phones=='' | wordsFile=='' | trace=='' then exit 2
if \datatype(expectedMs,'W') | \datatype(beam,'W') | \datatype(useContext,'W') then exit 2
do x over .array~of(weight,cap,unknownCost,wordBias)
  if \datatype(x,'N') then exit 2
end
if phones==wordsFile | phones==trace | trace==wordsFile | graph==phones | graph==wordsFile | graph==trace then exit 2
started=time('R')
out=.SpearPhonom~decode(model,graph,sha,beam,useContext,weight,cap,unknownCost,wordBias)
rows=out[1]
if rows[rows~items][2]\=expectedMs then exit 3
p=.stream~new(phones); w=.stream~new(wordsFile); t=.stream~new(trace)
if p~open('WRITE REPLACE')\=='READY:' | w~open('WRITE REPLACE')\=='READY:' | t~open('WRITE REPLACE')\=='READY:' then exit 3
p~lineout(.SpearPhoneFile~header)
w~lineout(space('start_ms end_ms status text',1,'09'x))
t~lineout(space('start_ms end_ms canonical variant completed_word original_selected local_delta fusion_eligible',1,'09'x))
last=0; nphones=0; nwords=0; nunknown=0; changed=0; acoust=0; textParts=.array~new
do q over rows
  if q[1]\=last | q[2]<=q[1] then exit 3
  if q[8]=0 & q[6]=0 then exit 3
  p~lineout(.array~of(0,expectedMs,q[1],q[2],q[3])~toString('L','09'x))
  t~lineout(q~toString('L','09'x))
  if q[3]\=='SIL' then nphones+=1
  if q[5]\=='' then do
    textParts~append(q[5]); nwords+=1
    if q[5]=='<unk>' then nunknown+=1
  end
  changed+=(q[6]=0); if q[8] then acoust+=q[7]
  last=q[2]
end
if last\=expectedMs then exit 3
w~lineout(.array~of(0,expectedMs,'OK',textParts~toString('L',' '))~toString('L','09'x))
p~close; w~close; t~close
say 'EVENTS' rows~items 'PHONES' nphones 'WORDS' nwords 'UNKNOWN' nunknown 'CHANGED' changed
say 'OBJECTIVE' out[2] 'ACOUSTIC_DELTA_SUM' acoust 'ELAPSED' time('E')
say 'BEAM' beam 'CONTEXT' useContext 'WEIGHT' weight 'CAP' cap 'UNKNOWN_COST' unknownCost 'WORD_BIAS' wordBias
::requires 'lib/phonom.cls'
::requires 'lib/phonetic.cls'
