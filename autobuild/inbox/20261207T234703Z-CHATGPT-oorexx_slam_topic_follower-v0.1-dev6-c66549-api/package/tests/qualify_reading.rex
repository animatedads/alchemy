parse arg root storyFile
reader = .Reader~new(root)
m = .GraphTopicModel~new(root,reader~cs)
bridge = .TopicUtteranceBridge~new(m)
checks = 0
fails = 0
u = .StructuredUtterance~new('archive-case')
a = .StructuredUtteranceSegment~new('s1','navy warship sub','INFORMATION','NONE','PUBLIC')
b = .StructuredUtteranceSegment~new('s2','marine','INFORMATION','NONE','PUBLIC')
c = .StructuredUtteranceSegment~new('s3','nuclear weapon ballistic missile nuclear warhead','INFORMATION','NONE','PUBLIC','','RETAIN',' ')
do s over .array~of(a,b,c)
  call check s~seal~ok,'segment seals'
  u~addSegment(s)
end
call check u~seal~ok,'utterance seals'
ev = bridge~analyseInternal(u)~value
call check denied(ev),'full archive requires explicit opt-in'
r = .TopicEvidenceReading~fromEvidence(ev,.true)
call check r~observation(3)['concept'] == reader~cs~concept('oewn:04354832-n'),'native concept before serialization'
call check r~observation(3)['senses']~items == 2,'native alternatives before serialization'
j = r~toJson
call check j~pos('"C.') == 0,'no compiled ids'
call check j~pos('"oewn":"04354832-n"') > 0,'canonical Boston reference shape'
rd2 = .Reader~new(root)
r2 = .TopicEvidenceReading~fromJson(j,rd2~cs)
call check r2~unknown~items == 0,'all concepts known'
call check r2~observation(3)['concept'] == rd2~cs~concept('oewn:04354832-n'),'rehydrates receiver native concept'
call check r2~observation(3)['concept'] \== r~observation(3)['concept'],'no cross-store identity conflation'
call check r2~toJson == j,'deterministic JSON round trip'
call check r2~tree['segments'][1]['text'] == a~text,'segment exact source text'
call check r2~tree['segments'][2]['sep'] == b~separatorBefore,'separator round trip'
call check r2~tree['segments'][1]['observations'][3] == r2~tree['segments'][2]['observations'][1],'same observation id on split'
call check r2~observation(3)['slices'][2]['observationOffset'] == 4,'slice offset round trip'
call check r2~observation(3)['senses'][2]['concept'] == rd2~cs~concept('oewn:07713570-n'),'alternative concept retained'
rank = r2~tree['document']['naval-operations']
call check r2~supportingObservations(rank)~hasItem(r2~observation(3)),'rank resolves to same native record'
call check rank['state'] == 'LOCKED','rank state retained'
call check r2~observation(999) == .nil,'missing observation checked'
/* A present source name with a conflicting synset is never aliased. */
broken = j~changeStr('"oewn":"04354832-n"','"oewn":"07713570-n"')
r3 = .TopicEvidenceReading~fromJson(broken,rd2~cs)
call check r3~unknown~items > 0,'conflicting identity flagged'
call check r3~observation(3)['concept']~isA(.UnknownConcept),'conflicting concept remains unknown'
call check r3~toJson == broken,'conflict retained as written'
safe = .TopicEvidenceReading~fromEvidence(bridge~analysePublic(u)~value)
call check \safe~tree~hasIndex('utteranceId'),'public archive omits raw source id'
call check \safe~tree['segments'][1]~hasIndex('segmentId'),'public archive omits segment id'
/* Real Boston v0.43 JSON reading -> sealed StructuredUtterance -> Topic Follower. */
rdStory = .Reader~new(root)
rdStory~readFile(storyFile)
live = .BostonReading~new(rdStory,.nil,storyFile)
bc = .BostonReading~fromJson(live~toJson,reader)
call check bc~toJson == live~toJson,'actual runtime Boston JSON is valid and stable'
call check bc~unknown~items == 0,'real Boston JSON round-trips into store'
p = bc~utterance('P05')
call check p \== .nil & p~sealed,'actual Boston utterance is sealed'
before = p~canonicalText
ev2 = bridge~analyseInternal(p)~value
call check ev2~utterance == p,'preserve actual Boston source'
call check ev2~observations~items > 0,'actual Boston output analysed'
call check ev2~segments[1]~segment == p~segments[1],'source segment reference'
call check ev2~segments[1]~segment~privacyClass == 'UNKNOWN','no privacy authority invented'
call check p~canonicalText == before,'preserve Boston metadata and seal'
all = .StructuredUtteranceRenderer~renderDelivery(p)
call check all~value~strip == bc~tree['propositions']['P05']['said']~strip,'exact natural text'
pub = bridge~analysePublic(p)~value
call check pub~observations~items == 0,'UNKNOWN Boston segments never public'
/* Lossless text for RFC/code inputs that look numeric or contain a
   literal backslash-u escape. Numeric scores remain JSON numbers. */
literal = .StructuredUtterance~new('0001')
raw1 = .StructuredUtteranceSegment~new('0002','001','INFORMATION','NONE','PUBLIC')
raw2 = .StructuredUtteranceSegment~new('0003','Literal ' || '5c'x || 'u0041','INFORMATION','NONE','PUBLIC','','RETAIN',' ')
do s over .array~of(raw1,raw2)
  call check s~seal~ok,'literal segment seals'
  literal~addSegment(s)
end
call check literal~seal~ok,'literal utterance seals'
lit = .TopicEvidenceReading~fromEvidence(bridge~analyseInternal(literal)~value,.true)
litJson = lit~toJson
lit2 = .TopicEvidenceReading~fromJson(litJson,rd2~cs)
call check lit2~tree['utteranceId'] == '0001','numeric-looking source id preserved'
call check lit2~tree['segments'][1]['text'] == '001','numeric-looking source text preserved'
call check lit2~tree['segments'][1]['segmentId'] == '0002','numeric-looking segment id preserved'
call check lit2~tree['segments'][2]['text'] == raw2~text,'literal escape spelling preserved'
call check lit2~toJson == litJson,'lossless literal archive round trip'
say 'TOPIC_READING_CHECKS' checks 'FAILED' fails
exit (fails > 0)
check:
  use strict arg ok,msg
  checks += 1
  if \ok then do
    say 'FAIL:' msg
    fails += 1
  end
  return
denied: procedure
  use strict arg ev
  signal on syntax name rejected
  a = .TopicEvidenceReading~fromEvidence(ev)
  return .false
rejected:
  return .true
::requires 'TopicEvidenceReading.cls'
