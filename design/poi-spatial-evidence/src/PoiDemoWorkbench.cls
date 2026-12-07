/* Fixed synthetic demonstration: no person-location ingest, real identities,
   media fetching, inferred associations or network endpoints. */
::class PoiDemoWorkbench public
::method snapshot
  projection = .PoiSceneProjection~new
  inspector = .PoiEvidenceInspector~new
  scene = .Wire3DScene~new('poi-synthetic','POI / SPATIAL EVIDENCE')
  objects = .directory~new
  places = .array~of( -
    .array~of('central','Glasgow Central Station','2028-12-01','PHOTO',-4,0,1), -
    .array~of('airport','Glasgow Airport','2028-12-02','VIDEO',-1,1,-1), -
    .array~of('valcea','Ramnicu Valcea, Romania','2028-12-03','AUDIO',4,2,1))
  details = .array~new
  do entry over places
    recordId = 'fixture-'entry[1]
    observation = .PoiSceneObservation~new(recordId,'FICTIONAL_SCENARIO',entry[1],entry[3], -
      'DATE_ONLY','UNLINKED','NO_RUN_RECORDED','UNREVIEWED','SCENARIO_MARKER')
    projection~addObservation(observation)
    row = inspector~inspect(observation,'NO_MEDIA','SCHEMATIC','DATE_ONLY', -
      'NO_IDENTITY_ASSERTED','NOT_ESTABLISHED','NOT_ASSESSED')
    row['placeLabel'] = entry[2]
    row['mediaType'] = entry[4]
    row['mediaSpan'] = 'NOT_AVAILABLE'
    row['automation'] = 'NO_RUN_RECORDED'
    row['timeAuthority'] = 'UNRESOLVED_SINGLE_TIME_SERVICE'
    row['coordinates'] = 'SCHEMATIC_NOT_GEOGRAPHIC'
    details~append(row)
    node = .Wire3DSpatialObject~new(recordId,'fixture://poi/'entry[1], -
      .Wire3DRepresentation~new('sphere',entry[2],'ordinary'))
    node~moveTo(entry[5],entry[6],entry[7])~scaleTo(0.42,0.42,0.42)
    node~describe('displayColor',.array~of(0.24,0.72,0.78,1))
    node~describe('date',entry[3])~describe('coordinateAuthority','SCHEMATIC_ONLY')
    scene~add(node)
    objects[recordId] = node
  end
  /* No spatial/temporal association is inferred. Edges stay empty. */
  frame = scene~snapshot
  do nodeState over frame['nodes']
    node = objects[nodeState['id']]
    nodeState['modelMatrix'] = .Wire3DMathsAdapter~columnMajor(.Wire3DMathsAdapter~transform(node~transform))
  end
  camera = .Wire3DSpatialCamera~new(.Wire3DVector3~new(0,6,16),.Wire3DVector3~new(0,1,0))
  cameraState = camera~asDirectory
  cameraState['viewMatrix'] = .Wire3DMathsAdapter~columnMajor(camera~viewTransform)
  frame['camera'] = cameraState
  contract = .directory~new
  contract['matrixStorage'] = 'COLUMN_MAJOR'
  contract['vectorConvention'] = 'COLUMN_VECTOR'
  contract['clipConvention'] = 'OPENGL'
  contract['projectionAuthority'] = 'VIEWPORT_ADAPTER'
  contract['mathAuthority'] = 'OOREXX_MATHS_V0.8'
  frame['rendererContract'] = contract
  payload = .directory~new
  payload['schema'] = 'poi.synthetic-workbench/0.3'
  payload['evidence'] = 'SYNTHETIC_FIXTURE'
  payload['scene'] = frame
  payload['inspection'] = details
  payload['semanticState'] = projection~sceneState
  return payload

::requires 'PoiSceneProjection.cls'
::requires 'PoiEvidenceInspector.cls'
::requires 'Wire3DCore.cls'
::requires 'Wire3DMathsAdapter.cls'
