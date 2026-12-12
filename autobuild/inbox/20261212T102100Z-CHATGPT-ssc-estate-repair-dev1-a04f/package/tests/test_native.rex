/* Native ooRexx r13938 repair gates; only in-memory fixtures, never a live SSC write. */
signal on syntax name failed
mut=.SemanticSourceMutationService~new(.RepairRepository~new,.RepairBranches~new,.RepairSql~new)
proposal=mut~proposeEdit('obj-method','rev-current','::method answer','tom','exact')
call must proposal['status']='PROPOSED','exact-base remains proposed'
call must proposal['conflict']=0,'exact-base is not a branch conflict'
stale=mut~proposeEdit('obj-method','rev-old','::method answer','tom','stale')
call must stale['status']='BRANCH_CONFLICT','stale edit creates conflict'
call must stale['branch_id']<>'','stale edit carries branch id'
call must stale['conflict']=1,'stale conflict flag retained'
reader=.RepairReader~new
ops=.SemanticSourceMcpOperations~new(.RepairRepository~new,reader)
found=.false
do op over ops~operations
 if op='source.get_deployment_package' then found=.true
end
call must found,'sealed source read advertised'
args=.directory~new
args['deployment_id']='dep-qualified-001'
reply=ops~dispatch('source.get_deployment_package',args,'tom')
call must reply['ok']=1,'authenticated SSC read'
call must reply['resolution_policy']='sealed-deployment-exact-closure','exact sealed policy returned'
call must reader~lastId='dep-qualified-001','exact deployment id forwarded'
call must reply['resource_manifest']~items=0,'resource manifest included'
bad=ops~dispatch('source.get_deployment_package',args,'')
call must bad['ok']=0,'anonymous sealed read denied'
bad=ops~dispatch('source.get_deployment_package',.directory~new,'tom')
call must bad['ok']=0,'missing deployment id denied'
args['deployment_id']='floating'
bad=ops~dispatch('source.get_deployment_package',args,'tom')
call must bad['ok']=0,'floating deployment denied'
resolver=.SscSealedDeploymentDependencyResolver~new(.RepairModules~new,.RepairReader~new)
r=resolver~resolve('dep-qualified-001')
call must r~satisfied,'sealed dependency model satisfied'
call must r~asTsv~items>=2,'sealed dependency receipt evidence'
say 'PASS: SSC_R13938_ESTATE_REPAIR 15/15'
exit 0
must: procedure
 use strict arg conditionValue, description
 if \conditionValue then do;say 'FAIL' description;exit 1;end
return
failed:
 say 'FAIL SYNTAX' condition('D')
 exit 1
::class RepairSql
::method execute
 use strict arg statement
 d=.RepairResult~new
 if pos('object_kind',statement)>0 then do
  row=.directory~new;row['object_kind']='METHOD'
  d~rows~append(row)
 end
 return d
::class RepairResult
::attribute status
::attribute message
::attribute rows
::method init
 self~status='SUCCESS';self~message='';self~rows=.array~new
::class RepairRepository
::method proposeRevision
 use strict arg objectId,baseRevision,sourceText,principal,reason=''
 d=.directory~new
 if baseRevision='rev-old' then do
  d['conflict']=1;d['revision_id']='rev-proposed-b';d['current_revision_id']='rev-current'
  d['status']='CONFLICT'
 end
 else do
  d['conflict']=0;d['revision_id']='rev-proposed-a';d['current_revision_id']='rev-current'
  d['status']='PROPOSED'
 end
 return d
::class RepairBranches
::method createConflictBranch
 use strict arg branchId,moduleId,baseDeploymentId,objectId,baseRevisionId,currentRevisionId,candidateRevisionId,createdAt,principal
 return branchId
::class RepairReader
::attribute lastId
::method init
 self~lastId=''
::method getDeploymentPackage
 use strict arg deploymentId,projectId='default'
 self~lastId=deploymentId
 pkg=.RepairPackage~new
 if deploymentId='floating' then pkg~resolutionPolicy='latest-accepted-unless-pinned'
 return pkg
::class RepairPackage
::attribute files
::attribute manifest
::attribute resourceManifest
::attribute resolutionPolicy
::method init
 self~files=.directory~new
 self~manifest=.array~new
 item=.directory~new
 item['module_id']='module-fixture';item['deployment_id']='dep-qualified-001'
 item['object_id']='obj-method';item['revision_id']='rev-current'
 item['source_sha256']='test-hash';item['relative_path']='src/fixture.cls';item['resolution']='sealed'
 self~manifest~append(item)
 self~resourceManifest=.array~new
 self~resolutionPolicy='sealed-deployment-exact-closure'
::class RepairModules
::method deployment
 use strict arg deploymentId
 d=.directory~new;d['deployment_id']=deploymentId;d['module_id']='module-fixture'
 d['deployment_sequence']=1;d['manifest_sha256']='fixture-immutable-hash';d['status']='QUALIFIED'
 return d
::method sealedDependencies
 use strict arg deploymentId
 return .RepairResult~new
::requires 'SemanticSourceMutationService.cls'
::requires 'SemanticSourceMcpOperations.cls'
::requires 'SscSealedDeploymentDependencies.cls'
