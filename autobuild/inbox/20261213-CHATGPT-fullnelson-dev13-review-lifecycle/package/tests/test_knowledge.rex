/* Public synthetic examples. No actual restricted data. */
k=.NelsonInstitutionalKnowledge~new; s=.FullNelson~new
checks=0; failures=0; seen=.directory~new
call check 'independent version', k~revision=='nelson-institutions-20261212-r1'
do row over k~records
 parse var row id '|' country '|' long '|' exact '|' qualified
 call check 'stable unique id' id,\seen~hasIndex(id)
 seen[id]=1
 if id=='UNRESOLVED.CIC' then iterate
 if long<>'' then do
   a=s~inspect(long)
   call check 'long alias' id,a~institutionCandidates~hasItem(id)
   call check 'not restriction' id,a~verdict=='REVIEW' & a~countryCeiling~items==0 & \a~permitted
 end
 if exact<>'' then call check 'case exact' id,k~match(exact)~hasItem(id)
 if qualified<>'' then do
   call check 'qualified' id,k~match(qualified 'intelligence report')~hasItem(id)
   call check 'bare ambiguous' id,\k~match(qualified)~hasItem(id)
 end
end
call check 'no nested alias', k~match('Australian Secret Intelligence Service')~makeString('L',' ')=='AU.ASIS'
call check 'multiple explicit entities',k~match('Australian Secret Intelligence Service and MI6')~makeString('L',' ')=='AU.ASIS GB.SIS'
call check 'CIC unresolved', k~match('CIC intelligence report')~makeString('L',' ')=='UNRESOLVED.CIC'
call check 'CIC-A distinct',k~match('CIC-A public report')~makeString('L',' ')=='AU.CIC-A'
call check 'no generic UK inference',k~match('defence intelligence and security service')~items==0
a=s~inspect('ASIO and GCHQ'||'0a'x||'UKEO')
call check 'caveat independent',a~countryCeiling~makeString('L',' ')=='GB' & a~institutionCandidates~items==2
call check 'knowledge pin', a~institutionalRevision==k~revision
copy=a~institutionCandidates; copy~empty
call check 'detached evidence',a~institutionCandidates~items==2
copy=k~records; copy~empty
call check 'detached records',k~records~items==26
a=s~inspectSegments(.array~of('MI6 public statement',.nil))
call check 'segment gap retains candidates',a~coverage=='SEGMENT_GAP' & a~institutionCandidates~hasItem('GB.SIS') & \a~permitted
call check 'type gap',s~inspect(.nil)~institutionCandidates~items==0
call check 'no raw output',s~inspect('GCHQ private synthetic phrase')~institutionCandidates~makeString('L',' ')=='GB.GCHQ'
say checks-failures '/' checks 'INSTITUTIONAL KNOWLEDGE PASS'
exit failures
check: procedure expose checks failures
 use strict arg name,ok
 checks+=1
 if \ok then do; failures+=1; say 'FAIL' name; end
 return
::requires 'FullNelson.cls'
