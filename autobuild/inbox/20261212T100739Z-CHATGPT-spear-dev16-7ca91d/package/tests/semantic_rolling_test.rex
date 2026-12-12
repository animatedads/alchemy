/* Consume the actual generated rolling graph, not a supplied word span. */
parse arg topicRoot phonomRoot graph
if topicRoot=='' | phonomRoot=='' | graph=='' then exit 2
numeric digits 18
m=.TopicModel~load(topicRoot)
p=.SpearGraphTopicScorer~new(m)
d=.SpearAudio~sha256(graph)
paths=.SpearSemanticGraph~decode(phonomRoot,graph,d,p,.array~of(16,1,.5,2,12,1.5,0,2))
if paths~items=0 then exit 1
/* Independently compare every selected path to the measured arc table. */
f=.stream~new(graph); if f~open('READ')\=='READY:' then exit 2
header=f~linein
events=.array~new; prior=-1; tab='09'x
do while f~lines>0
  line=f~linein
  vals=line~makeArray(tab)
  if vals~items\=14 then exit 3
  if vals[1]<>prior then do
    prior=vals[1]
    events~append(.array~new)
  end
  events[events~items]~append(vals)
end
f~close
do path over paths
  rows=path~events
  if rows~items\=events~items then exit 1
  do i=1 to rows~items
    r=rows[i]; found=0; chosen=.nil
    do arc over events[i]
      if arc[13]=1 then chosen=arc
      if arc[4]==r~phone & arc[5]==r~variant & arc[1]=r~startMs & arc[2]=r~endMs then found+=1
    end
    if found\=1 | chosen==.nil then exit 1
    if (r~phone=='SIL')\=(chosen[4]=='SIL') then exit 1
    if \r~selected then do
      if \r~eligible | r~acousticDelta>chosen[11]+2 then exit 1
    end
    if r~topicBonus\=0 then exit 1
  end
  if \path~sentence~isA(.TopicSentence) then exit 1
end
say 'PASS' paths~items 'native semantic paths over' events~items 'actual rolling events; full supported timeline and seam controls'
exit 0
::requires 'lib/semantic_graph.cls'
