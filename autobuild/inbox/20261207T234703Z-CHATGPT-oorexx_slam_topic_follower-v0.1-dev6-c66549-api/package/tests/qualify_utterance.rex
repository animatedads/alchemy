/* Actual sealed StructuredUtterance v0.3 and Boston v0.42 store. */
parse arg root
r = .Reader~new(root)
m = .GraphTopicModel~new(root,r~cs)
b = .TopicUtteranceBridge~new(m)
checks = 0
failures = 0
u = .StructuredUtterance~new('test-utterance')
call check \b~analyseInternal(u)~ok,'unsealed refused'
call check \b~analysePublic(.nil)~ok,'nil refused'
call check \b~analysePublic('not an utterance')~ok,'wrong class refused'
a = .StructuredUtteranceSegment~new('s1','navy warship naval submarine','INFORMATION','NONE','PUBLIC')
p = .StructuredUtteranceSegment~new('s2','ballistic missile nuclear weapon nuclear warhead','INFORMATION','CUSTSENSITIVE','CUSTOMER_SENSITIVE','[CUSTOMER_SENSITIVE_INFORMATION]','ABSTRACT_ONLY',' ')
edge = .UtteranceLineageEdge~new('edge-1','DERIVED_FROM_CUSTOMER_FACT','customer:private','CUSTOMER_SENSITIVE')
p~addLineage(edge)
q = .StructuredUtteranceSegment~new('s3','nuclear reactor turbine motor propeller','SALESPROP','NONE','PUBLIC','','RETAIN',' ')
z = .StructuredUtteranceSegment~new('s4','submarine sandwich','INFORMATION','NONE','PUBLIC','','RETAIN',' ')
d = .StructuredUtteranceSegment~new('s5','sonar','INFORMATION','NONE','PUBLIC','','DROP',' ')
do seg over .array~of(a,p,q,z,d)
  call check seg~seal~ok,'segment sealed'
  u~addSegment(seg)
end
act = .UtteranceCommunicativeAct~new('act-1','SALESPROP')
act~addSegmentId(q~segmentId)
call check act~seal~ok,'act sealed'
u~addAct(act)
useEdge = .UtteranceInformationUseEdge~new('use-1',p~segmentId,edge~edgeId,act~actId,'JUSTIFICATION','SUPPORTIVE_CONTEXT')
call check useEdge~seal~ok,'information use sealed'
u~addInformationUse(useEdge)
intent = .UtteranceGenerationIntent~new('intent-1',act~actId,'OFFER_ANCILLARY','SUPPORTIVE_COMMERCIAL','EXTRA_BAG_PURCHASE','MODEL','test',96)
intent~addInformationUseId(useEdge~useEdgeId)
call check intent~seal~ok,'intent sealed'
u~addGenerationIntent(intent)
call check u~seal~ok,'sealed real utterance'
before = u~canonicalText
res = b~analyseInternal(u)
call check res~ok,'internal analysis succeeds'
ev = res~value
call check ev~utterance == u,'original sealed utterance reference'
call check ev~utterance~generationIntents[1] == intent,'actual generation intent retained'
call check ev~utterance~informationUses[1] == useEdge,'actual information use retained'
call check ev~utterance~segments[2]~lineage[1] == edge,'actual lineage retained'
call check ev~segments[1]~segment == a,'exact segment identity'
call check ev~segments[1]~observations[4]~concept == r~cs~concept('oewn:04354832-n'),'native concept identity'
call check ev~segments[1]~observations[4]~offset == 20,'offset segment relative'
call check ev~segments[1]~observations[4]~string == 'submarine','word string'
call check ev~segments[2]~observations[1]~string == 'ballistic missile','compound retained'
call check ev~segments[2]~observations[1]~offset == 1,'compound starts at segment offset'
nuclear = m~nodes['nuclear-arms']
engineering = m~nodes['propulsion-power']
naval = m~nodes['naval-operations']
call check ev~documentRanks[nuclear]~state == 'LOCKED','internal nuclear topic'
call check ev~documentRanks[engineering]~state == 'LOCKED','internal engineering topic'
call check ev~segments[1]~localRanks[naval]~state == 'LOCKED','native local naval topic'
call check ev~segments[1]~localRanks[nuclear]~state == 'TRACKING','snapshot does not use future data'
call check ev~documentRanks[nuclear]~sources~hasItem(ev~segments[2]~observations[1]),'rank source is actual observation object'
pub = b~analysePublic(u)
call check pub~ok,'public-only analysis succeeds'
safe = pub~value
call check safe~utterance == .nil,'no raw utterance reference'
call check safe~segments~items == 2 & safe~skipped == 3,'protected and cross-act dependent public-looking segments excluded'
call check safe~segments[1]~segment == .nil & safe~segments[2]~segment == .nil,'no segment references'
call check safe~segments[1]~caption~stamp == 1 & safe~segments[2]~caption~stamp == 4,'only positional stamps'
call check safe~documentRanks[nuclear]~support == 0,'no sensitive cue or private context in public result'
call check safe~documentRanks[engineering]~support == 0,'no cross-act semantic leakage'
call check safe~documentRanks[naval]~state == 'LOCKED','public document evidence preserved'
call check safe~localRanks[naval]~support == 0,'protected gap resets local context'
call check safe~segments[2]~observations[1]~string == 'submarine sandwich','no cross-gap phrase join'
call check u~canonicalText == before,'sealed source unchanged'
/* Collections returned by the bridge retain references but do not alias the
   companion list itself. Graph ranks are not cryptographically sealed. */
arr = ev~segments
arr~empty
call check ev~segments~items == 5,'copy of companion collection'
/* Fresh sessions, including after prior private runs. */
second = b~analysePublic(u)~value
call check second~documentRanks[nuclear]~support == 0,'no private history carried between runs'
say 'STRUCTURED_TOPIC_CHECKS' checks 'FAILED' failures
exit (failures > 0)
check:
  use strict arg ok,msg
  checks += 1
  if \ok then do
    say 'FAIL:' msg
    failures += 1
  end
  return
::requires 'TopicUtteranceBridge.cls'
::requires 'reader.cls'
