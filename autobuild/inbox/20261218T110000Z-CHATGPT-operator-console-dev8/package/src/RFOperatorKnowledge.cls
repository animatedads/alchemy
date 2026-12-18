/* Native RF operator knowledge projection (read-only).
   Gopher operational authority: MCP project.components.list/sphere.check.
   SSC historical authority: SemanticSourceMcpOperations; never modify/accept source.
   All caller identities arrive from an already verified operator transport. */
::class RFOperatorKnowledge public
::attribute principal get

::method init
  expose project ssc principal recentIds
  use strict arg projectTransport,sscOperations=.nil
  if projectTransport==.nil | \projectTransport~hasMethod('INVOKE') then raise syntax 88.900 array('Authenticated project transport with invoke required')
  principal=projectTransport~principal~string~strip
  if principal='' | principal~upper='ANONYMOUS' | principal~upper='CHATGPT' then raise syntax 88.900 array('Verified human principal required')
  project=projectTransport
  ssc=sscOperations
  recentIds=.array~new

::method sphereCatalogue
  expose project
  args=.directory~new;args['componentKind']='sphere'
  r=project~invoke('project.components.list',args)
  if \r~ok then return r
  if r~value==.nil | \r~value~hasIndex('components') then return .RFOperatorResult~failure('SPHERE_CATALOG_MALFORMED')
  if \r~value['components']~isA(.Array) then return .RFOperatorResult~failure('SPHERE_CATALOG_NOT_ARRAY')
  return .RFOperatorResult~success(r~value['components'],'SPHERES_LISTED')

::method sphereInspect
  expose project recentIds
  use strict arg sphereId,componentId=''
  sphereId=sphereId~string~strip
  componentId=componentId~string~strip
  if sphereId='' | sphereId~length>200 then return .RFOperatorResult~failure('SPHERE_ID_REQUIRED')
  if componentId<>'' & componentId<>('sphere:'||sphereId) then return .RFOperatorResult~failure('SPHERE_COMPONENT_MISMATCH')
  args=.directory~new;args['sphereId']=sphereId
  if componentId<>'' then args['componentId']=componentId
  outcome=project~invoke('sphere.check',args)
  /* A successful authority lookup is session evidence; it is NOT a catalogue.
     Do not cache failed IDs or invent a title, count, revision or source hash. */
  if outcome~ok then do
    updated=.array~new
    do old over recentIds
      if old<>sphereId then updated~append(old)
    end
    updated~append(sphereId)
    if updated~items>20 then do
      bounded=.array~new
      do i=updated~items-19 to updated~items
        bounded~append(updated[i])
      end
      updated=bounded
    end
    recentIds=updated
  end
  return outcome

::method recentlyResolved
  expose recentIds
  out=.array~new
  do i=recentIds~items to 1 by -1
    out~append(recentIds[i])
  end
  return out

::method sscHistory
  use strict arg objectId
  args=.directory~new;args['object_id']=objectId
  return self~sscRead('source.history',args)

::method sscObjects
  use strict arg sourceUnitId
  args=.directory~new;args['source_unit_object_id']=sourceUnitId
  return self~sscRead('source.objects_in',args)

::method sscPackageManifest
  use strict arg objectId
  args=.directory~new;args['roots']=.array~of(objectId)
  r=self~sscRead('source.get_package',args)
  if \r~ok then return r
  original=r~value
  if \original~hasIndex('manifest') then return .RFOperatorResult~failure('SSC_PACKAGE_MANIFEST_MISSING')
  if \original~hasIndex('resolution_policy') then return .RFOperatorResult~failure('SSC_PACKAGE_POLICY_MISSING')
  if original['manifest']==.nil | original['resolution_policy']==.nil then return .RFOperatorResult~failure('SSC_PACKAGE_MANIFEST_MALFORMED')
  projected=.directory~new
  projected['manifest']=original['manifest']
  projected['resolution_policy']=original['resolution_policy']
  if original['files']<>.nil then projected['file_count']=original['files']~items
  else projected['file_count']=0
  projected['source_object_id']=objectId
  return .RFOperatorResult~success(projected,'SSC_PACKAGE_MANIFEST_ONLY')

/* Read-only inspection of one SSC QUALIFIED deployment. Unlike development
   source.get_package, this operation is required to preserve its exact sealed
   dependency closure and must never float to a new provider. */
::method sscDeploymentManifest
  use strict arg deploymentId
  deploymentId=deploymentId~string~strip
  if deploymentId='' | deploymentId~length>512 then return .RFOperatorResult~failure('SSC_DEPLOYMENT_ID_REQUIRED')
  args=.directory~new
  args['deployment_id']=deploymentId
  reply=self~sscRead('source.get_deployment_package',args)
  if \reply~ok then return reply
  authoritative=reply~value
  if \authoritative~hasIndex('resolution_policy') then return .RFOperatorResult~failure('SSC_SEALED_POLICY_MISSING')
  if authoritative['resolution_policy']\=='sealed-deployment-exact-closure' then return .RFOperatorResult~failure('SSC_DEPLOYMENT_NOT_SEALED')
  if \authoritative~hasIndex('manifest') then return .RFOperatorResult~failure('SSC_SEALED_MANIFEST_MISSING')
  manifest=authoritative['manifest']
  if manifest==.nil | \manifest~isA(.Array) then return .RFOperatorResult~failure('SSC_SEALED_MANIFEST_MALFORMED')
  /* Source bytes must never be projected to the browser. */
  projected=.directory~new
  projected['deployment_id']=deploymentId
  projected['resolution_policy']=authoritative['resolution_policy']
  projected['manifest']=manifest
  if authoritative~hasIndex('resource_manifest') then projected['resource_manifest']=authoritative['resource_manifest']
  if authoritative~hasIndex('files') then do
    files=authoritative['files']
    if files<>.nil then projected['file_count']=files~items
    else projected['file_count']=0
  end
  else projected['file_count']=0
  return .RFOperatorResult~success(projected,'SSC_SEALED_MANIFEST_ONLY')

::method sscRead
  expose ssc principal
  use strict arg operation,args
  if operation<>'source.history' & operation<>'source.objects_in' & operation<>'source.get_package' & operation<>'source.get_deployment_package' then return .RFOperatorResult~failure('SSC_READ_OPERATION_NOT_ALLOWED')
  if ssc==.nil then return .RFOperatorResult~failure('SSC_AUTHORITY_NOT_CONFIGURED')
  if \ssc~hasMethod('DISPATCH') then return .RFOperatorResult~failure('SSC_DISPATCH_UNAVAILABLE')
  result=ssc~dispatch(operation,args,principal)
  if result==.nil | \result~isA(.Directory) then return .RFOperatorResult~failure('SSC_MALFORMED_REPLY')
  if \result~hasIndex('ok') then return .RFOperatorResult~failure('SSC_NO_STATUS')
  if result['ok']<>1 & result['ok']<>.true then return .RFOperatorResult~failure('SSC_OPERATION_REJECTED')
  return .RFOperatorResult~success(result,'SSC_READ_OK')

::requires 'RFOperatorMailbox.cls'
