/* Published SPEAR / Boston / Topic Follower / Structured Utterance seam.
   Timed events are authored, not new acoustic evidence. */
parse arg compiled topic
reader=.Reader~new(compiled);store=reader~cs
model=.TopicModel~load(topic,compiled,store)
battle=store~concept('battle');betrothal=store~concept('betrothal')
if battle==.nil | betrothal==.nil then exit 3
planner=.ConceptEmphasis~new(store,.array~of(.array~of(battle,'INFORMATION','qualify',.6),.array~of(betrothal,'INFORMATION','acknowledge',.3)))
seg=.StructuredUtteranceSegment~new('s1','engagement','INFORMATION')
if \seg~seal~ok then exit 4
m=.directory~new;m['schema']='performance-slam.turn-timeline/1';m['durationMs']=400
s=.directory~new;s['startMs']=0;s['endMs']=400;s['role']='self';m['turns']=.array~of(s)
timeline=.TurnTimeline~new(m,400)
count=0
do i=1 to 2
  if i=1 then do;context='military';target=battle;cue='qualify';end
  else do;context='bride wedding';target=betrothal;cue='acknowledge';end
  session=model~session~observe(context);sentence=session~observeSentence('engagement');o=sentence[1]
  call check o~concept==target
  call check o~senses~items=2
  /* Same timed closure and phone marker in both cases; not an ASR decode. */
  row=.array~of(0,400,'T',1,1,0,1,o,0,0,0)
  path=.SpearGraphPath~new(.array~of(.array~of(row),0))
  r=planner~plan(path,.array~of(.array~of(0,400,1,seg,target,240)),timeline)
  call check r~items=1
  call check r[1]['concept']==target
  call check r[1]['observation']~senses~items=2
  call check r[1]['segment']==seg
  call check r[1]['cue']==cue
  call check r[1]['accentMs']==240
end
say 'PASS' count 'native inter-SLAM emphasis checks'
exit 0
check:
  use strict arg truth
  if \truth then raise syntax 88.900 array('Native assertion' count+1)
  count+=1
  return
::requires 'ConceptEmphasis.cls'
::requires 'TurnTimeline.cls'
::requires 'lib/semantic_graph.cls'
::requires 'reader.cls'
::requires 'StructuredUtterance.cls'
