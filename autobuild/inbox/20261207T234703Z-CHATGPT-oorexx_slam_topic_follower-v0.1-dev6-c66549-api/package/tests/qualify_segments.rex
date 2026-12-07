parse arg root
reader = .Reader~new(root)
model = .GraphTopicModel~new(root,reader~cs)
bridge = .TopicUtteranceBridge~new(model)
checks = 0
fails = 0
u = .StructuredUtterance~new('split-test')
a = .StructuredUtteranceSegment~new('s1','navy warship sub','INFORMATION','NONE','PUBLIC')
b = .StructuredUtteranceSegment~new('s2','marine ballistic','INFORMATION','NONE','PUBLIC')
c = .StructuredUtteranceSegment~new('s3','missile nuclear','INFORMATION','NONE','PUBLIC','','RETAIN',' ')
d = .StructuredUtteranceSegment~new('s4','weapon nuclear warhead','INFORMATION','NONE','PUBLIC','','RETAIN',' ')
do s over .array~of(a,b,c,d)
  call check s~seal~ok,'segment seals'
  u~addSegment(s)
end
call check u~seal~ok,'utterance seals'
before = u~canonicalText
res = bridge~analyseInternal(u)
call check res~ok,'analysis succeeds'
ev = res~value
obs = ev~observations
call check obs~items == 6,'unique observation collection'
call check obs[3]~string == 'submarine','word split without separator'
call check obs[4]~string == 'ballistic missile','compound split with separator'
call check obs[5]~string == 'nuclear weapon','second compound split'
call check obs[6]~string == 'nuclear warhead','compound within one segment'
sub = obs[3]
missile = obs[4]
call check sub~concept == reader~cs~concept('oewn:04354832-n'),'native selected concept'
call check sub~slices~items == 2,'two native slices'
call check sub~slices[1]~segment == a & sub~slices[2]~segment == b,'original segment identity'
call check sub~slices[1]~offset == 14 & sub~slices[1]~length == 3,'first slice offset'
call check sub~slices[2]~offset == 1 & sub~slices[2]~length == 6,'second slice offset'
call check sub~slices[2]~observationOffset == 4,'split word observation offset'
call check missile~slices[2]~observationOffset == 11,'separator accounted for'
call check missile~slices[1]~string == 'ballistic' & missile~slices[2]~string == 'missile','exact slice strings'
call check ev~segments[1]~observations[3] == sub & ev~segments[2]~observations[1] == sub,'same observation in both collections'
call check ev~segments[2]~observations[2] == missile & ev~segments[3]~observations[1] == missile,'same compound, not duplicate'
naval = model~nodes['naval-operations']
nuclear = model~nodes['nuclear-arms']
call check ev~segments[1]~localRanks[naval]~support == 2,'partial word does not vote before completion'
call check ev~segments[2]~localRanks[naval]~state == 'LOCKED','naval lock after completion'
call check ev~segments[2]~localRanks[nuclear]~support == 0,'future missile does not vote'
call check ev~segments[3]~localRanks[nuclear]~support == 1,'only completed ballistic missile votes'
call check ev~documentRanks[nuclear]~support == 3,'three independent completed compounds'
call check ev~documentRanks[nuclear]~sources~hasItem(missile),'rank supports same source object'
call check u~canonicalText == before,'source untouched'
pub = bridge~analysePublic(u)~value
call check pub~observations[3]~slices[1]~segment == .nil,'public projection not raw reference'
call check pub~observations[3]~string == 'submarine','permitted public split recognised'
gap = .StructuredUtterance~new('gap')
s1 = .StructuredUtteranceSegment~new('a','ballistic','INFORMATION','NONE','PUBLIC')
s2 = .StructuredUtteranceSegment~new('b','private','INFORMATION','CUSTSENSITIVE','CUSTOMER_SENSITIVE','','ABSTRACT_ONLY',' ')
s3 = .StructuredUtteranceSegment~new('c','missile','INFORMATION','NONE','PUBLIC','','RETAIN',' ')
do s over .array~of(s1,s2,s3)
  call check s~seal~ok,'gap segment seals'
  gap~addSegment(s)
end
call check gap~seal~ok,'gap utterance seals'
safe = bridge~analysePublic(gap)~value
call check safe~observations~items == 2,'no stitching across withheld segment'
call check safe~observations[1]~string == 'ballistic' & safe~observations[2]~string == 'missile','no hidden word in lexical run'
call check safe~observations[2]~slices[1]~ordinal == 3,'source ordinal preserved'
say 'SEGMENT_BOUNDARY_CHECKS' checks 'FAILED' fails
exit (fails > 0)
check:
  use strict arg ok,msg
  checks += 1
  if \ok then do
    say 'FAIL:' msg
    fails += 1
  end
  return
::requires 'TopicUtteranceBridge.cls'
::requires 'reader.cls'
