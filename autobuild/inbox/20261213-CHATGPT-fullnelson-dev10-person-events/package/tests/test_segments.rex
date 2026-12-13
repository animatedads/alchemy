/* Synthetic ordered logical-document segments only. */
s=.FullNelson~new
n=0; failures=0
a=s~inspectSegments(.array~of('Patient A','multiple sclerosis'))
call check 'cross-field medical context',a~categories~hasIndex('MEDICAL')
call check 'no release',a~permitted=.false
call check 'candidate',a~evidenceStatus=='CANDIDATE'
a=s~inspectSegments(.array~of('ordinary','weather'))
call check 'no candidate separate from authority',a~evidenceStatus=='NO_CANDIDATE' & a~verdict=='REVIEW' & \a~permitted
a=s~inspectSegments(.array~of('insulin','produced by pancreas'))
call check 'topic only',a~evidenceStatus=='TOPIC_ONLY' & \a~permitted
a=s~inspectSegments(.array~of('Patient A','multiple sclerosis',.nil))
call check 'gap retains evidence',a~coverage=='SEGMENT_GAP' & a~categories~hasIndex('MEDICAL')
call check 'gap status',a~evidenceStatus=='COVERAGE_GAP' & \a~permitted
parts=.array~new; parts[1]='Patient A'; parts[3]='multiple sclerosis'
a=s~inspectSegments(parts)
call check 'sparse segments',a~coverage=='SEGMENT_GAP' & a~categories~hasIndex('MEDICAL')
a=s~inspectSegments(.array~new)
call check 'empty',a~coverage=='SEGMENT_EMPTY' & \a~permitted
a=s~inspectSegments(.nil)
call check 'type',a~coverage=='SEGMENT_TYPE' & \a~permitted
parts=.array~new; parts[1025]='a'
a=s~inspectSegments(parts)
call check 'segment bound',a~coverage=='SEGMENT_LIMIT' & \a~permitted
a=s~inspectSegments(.array~of('Patient A has diabetes','a'~copies(262144)))
call check 'byte bound retains evidence',a~coverage=='SEGMENT_GAP' & a~categories~hasIndex('MEDICAL')
a=s~inspectSegments(.array~of('CUST1234'),'CUST')
call check 'prefix',a~categories~hasIndex('CUSTOMER')
a=s~inspectSegments(.array~of('00'x,'Patient A has diabetes'))
call check 'unsupported bytes',a~coverage=='UNSUPPORTED_BYTES' & a~categories~hasIndex('MEDICAL')
a=s~inspectSegments(.array~of('password = synthetic-secret'))
call check 'count not text',a~findings~items=1 & a~findings['CREDENTIAL_CONTEXT']=1
call check 'pinned knowledge revision',a~knowledgeRevision=='fullnelson-text-dev10'
say n-failures '/' n 'SEGMENT PASS'
exit failures
check: procedure expose n failures
  use strict arg label,ok
  n+=1
  if \ok then do; failures+=1; say 'FAIL' label; end
  return
::requires 'FullNelson.cls'
