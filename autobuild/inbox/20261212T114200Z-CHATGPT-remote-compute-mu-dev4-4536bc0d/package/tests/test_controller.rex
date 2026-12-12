/* Native controller qualification; the in-memory CAS journal is TEST ONLY. */
fields=.Directory~new
fields['jobId']='j1'; fields['backend']='colab'
w=.Directory~new; w['resource']='CPU'; fields['workload']=w
fields['inputRef']='storage:in'; fields['outputRef']='storage:out'
fields['lease']=.Directory~new; fields['entitlement']=.Directory~new
j=.TestJournal~new; a=.TestAuthority~new; ent=.TestAuthority~new; s=.TestStorage~new; p=.TestProvider~new
c=.RemoteComputeMUController~new(j,a,ent,s,p,.TestIdentity~new)
call ok c~dispatch(fields)['outcome']='SUBMITTED', 'dispatch confirmed'
call ok p~submits=1,'single side effect'
call ok c~dispatch(fields)['outcome']='SUBMITTED','exact replay no submit'
call ok p~submits=1,'replay no side effect'
call ok c~refresh('j1')['outcome']='RUNNING','provider running'
p~state='SUCCEEDED'
call ok c~refresh('j1')['outcome']='SUCCEEDED','output committed'
call ok s~commits=1,'storage commit once'
call ok c~refresh('j1')['outcome']='SUCCEEDED','terminal replay'
call ok s~commits=1,'no repeat commit'
fields['jobId']='j2'; a~allowed=.false
call ok c~dispatch(fields)['outcome']='PLACEMENT_DENIED','placement denial'
call ok p~submits=1,'denial no submit'
a~allowed=.true
ent~allowed=.false
call ok c~dispatch(fields)['outcome']='WLU_DENIED','independent WLU denial'
ent~allowed=.true
p~uncertain=.true
call ok c~dispatch(fields)['outcome']='UNCERTAIN','reply lost after effect'
call ok p~submits=2,'one ambiguous submit'
call ok c~dispatch(fields)['outcome']='UNCERTAIN','uncertain replay not resubmitted'
call ok p~submits=2,'uncertain replay no second effect'
call ok c~cancel('j2')['outcome']='UNCERTAIN','uncertain cancel not confirmed'
p~uncertain=.false
call ok c~recover('j2')['outcome']='SUBMITTED','reconcile by stable key'
call ok p~submits=2,'recovery no submit'
call ok c~cancel('j2')['outcome']='CANCEL_REQUESTED','cancel request not confirmation'
call ok c~refresh('j2')['outcome']='CANCELLED','provider confirms cancel'
fields['jobId']='j3'; j~fail=.true
call ok c~dispatch(fields)['outcome']='JOURNAL_CONFLICT_OR_UNAVAILABLE','journal fail closed'
call ok p~submits=2,'journal failure prevents provider effect'
j~fail=.false
fields['jobId']='j1'; fields['inputRef']='storage:changed'
call ok c~dispatch(fields)['outcome']='JOB_ID_CONFLICT','same job changed intent rejected'
fields['jobId']='j4'; fields['backend']='windows_container'
w=.Directory~new; w['hostOS']='linux'; w['imageDigest']='sha256:abc'; fields['workload']=w
call ok c~dispatch(fields)['outcome']='WINDOWS_HOST_AND_IMAGE_REQUIRED','no linux windows container'
fields['jobId']='j5'; fields['backend']='zerogpu'
w=.Directory~new; w['space']='org/space'; fields['workload']=w
call ok c~dispatch(fields)['outcome']='ZEROGPU_OPERATION_REQUIRED','zerogpu operation mandatory'
fields['jobId']='j6'; fields['backend']='colab'; w=.Directory~new; w['resource']='CPU'; fields['workload']=w
p~state='SUCCEEDED'; s~uncertain=.true
call ok c~dispatch(fields)['outcome']='SUBMITTED','another native job submitted'
before=s~commits
call ok c~refresh('j6')['outcome']='COMMITTING','storage unknown commits held'
call ok s~commits==before+1,'storage effect issued once'
s~uncertain=.false
call ok c~recover('j6')['outcome']='SUCCEEDED','read-only storage receipt reconciliation'
call ok s~commits==before+1,'reconciliation does not repeat storage commit'
call ok .RemoteComputeMUController~module_version=='0.1-dev4','estate version metadata'
say 'PASS native Remote Compute MU controller (28 checks)'
exit 0
::routine ok
 use strict arg b, msg
 if \b then do; say 'FAIL' msg; exit 1; end
::class TestJournal
::attribute fail
::method init
 expose records fail
 records=.Directory~new; fail=.false
::method read
 expose records
 use strict arg id
 if \records~hasIndex(id) then return .nil
 return records[id]~copy
::method compareAndWrite
 expose records fail
 use strict arg id, rev, d
 if fail then return 'ERROR'
 if rev==-1 then do
   if records~hasIndex(id) then return 'CONFLICT'
 end
 else do
   if \records~hasIndex(id) then return 'CONFLICT'
   if records[id]['revision']\==rev then return 'CONFLICT'
 end
 records[id]=d~copy
 return 'DURABLE'
::class TestAuthority
::attribute allowed
::method init
 expose allowed
 allowed=.true
::method check
 expose allowed
 use strict arg receipt, fields
 if allowed then return 'ALLOW'
 return 'DENY'
::class TestStorage
::attribute commits
::attribute uncertain
::method init
 expose commits uncertain
 commits=0; uncertain=.false
::method inputReady
 use strict arg ref
 return 'READY'
::method outputCommit
 expose commits uncertain
 use strict arg ref, digest, sz, key
 commits+=1
 if uncertain then return .nil
 r=.Directory~new; r['outcome']='COMMITTED'; r['dispatchKey']=key
 return r
::method reconcileOutput
 expose commits
 use strict arg ref, key
 if commits==0 then return .nil
 r=.Directory~new; r['outcome']='COMMITTED'; r['dispatchKey']=key
 return r
::class TestProvider
::attribute submits
::attribute uncertain
::attribute state
::method init
 expose submits uncertain state known cancelled
 submits=0; uncertain=.false; state='RUNNING'; known=.Directory~new; cancelled=.Directory~new
::method submit
 expose submits uncertain known
 use strict arg fields, key
 submits+=1; known[key]='remote_'||fields['jobId']
 if uncertain then return .nil
 r=.Directory~new; r['outcome']='SUBMITTED'; r['dispatchKey']=key; r['remoteId']=known[key]
 return r
::method reconcile
 expose known
 use strict arg key
 if \known~hasIndex(key) then return .nil
 r=.Directory~new; r['dispatchKey']=key; r['remoteId']=known[key]
 return r
::method cancel
 expose cancelled
 use strict arg id
 cancelled[id]=1
 return 'REQUESTED'
::method poll
 expose state cancelled
 use strict arg id
 r=.Directory~new; r['remoteId']=id
 if cancelled~hasIndex(id) then r['state']='CANCELLED'
 else r['state']=state
 r['outputDigest']=copies('a',64); r['outputSize']=8
 return r
::class TestIdentity
::method fingerprint
 use strict arg fields
 /* trusted fake for tests, each altered inputRef returns a different digest */
 if fields['inputRef']=='storage:changed' then return copies('b',64)
 return copies('a',64)
::method dispatchKey
 use strict arg fields
 return copies('c',64)
::requires 'RemoteComputeMUController.cls'
