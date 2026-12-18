/* No external service, native ooRexx read-only integration test. */
project=.RFOperatorFixtureTransport~new
ssc=.RFOperatorFixtureSSC~new
k=.RFOperatorKnowledge~new(project,ssc)
r=k~sphereCatalogue
call assert r~ok,'sphere catalogue'
call assert r~value~items=3,'three fixture spheres'
r=k~sphereInspect('semantic-source-control','sphere:semantic-source-control')
call assert r~ok,'sphere provenance fixture'
call assert r~value['status']='FIXTURE_ONLY','explicit fixture source'
call assert k~recentlyResolved~items=1,'successful sphere lookup retained as session history'
recent=k~recentlyResolved
call assert recent[1]='semantic-source-control','session history exact sphere identity'
r=k~sphereInspect('semantic-source-control','sphere:not-the-sphere')
call assert \r~ok & r~code='SPHERE_COMPONENT_MISMATCH','component/sphere mismatch rejected before connector'
r=k~sscHistory('oorexx://demo/ExampleClass')
call assert r~ok,'SSC native history'
call assert r~value['revisions'][1]['revision_id']='rev-fixture-17','exact history'
r=k~sscObjects('oorexx://demo/unit')
call assert r~ok,'SSC source unit objects'
r=k~sscPackageManifest('oorexx://demo/ExampleClass')
call assert r~ok,'SSC accepted package manifest'
call assert \r~value~hasIndex('files'),'package omits source bytes'
r=k~sscDeploymentManifest('deploy-fixture-001')
call assert r~ok,'SSC exact sealed deployment manifest'
call assert r~value['resolution_policy']='sealed-deployment-exact-closure','SSC sealed policy retained'
call assert \r~value~hasIndex('files'),'SSC sealed view never exports source bytes'
call assert r~value['manifest'][1]['deployment_id']='deploy-fixture-001','SSC exact deployment ID pinned'
r=k~sscDeploymentManifest('bad-floating')
call assert \r~ok & r~code='SSC_DEPLOYMENT_NOT_SEALED','SSC floating package rejected'
r=k~sscDeploymentManifest('')
call assert \r~ok & r~code='SSC_DEPLOYMENT_ID_REQUIRED','SSC blank ID rejected'
r=k~sscRead('source.accept_revision',.directory~new)
call assert \r~ok,'SSC mutation denied'
k2=.RFOperatorKnowledge~new(project)
r=k2~sscHistory('oorexx://demo/ExampleClass')
call assert \r~ok & r~code='SSC_AUTHORITY_NOT_CONFIGURED','SSC unavailable fails closed'
say 'PASS RF_OPERATOR_KNOWLEDGE_NATIVE'
exit 0
assert: procedure
  use arg ok,label
  if \ok then do;say 'FAIL' label;exit 1;end
  return
::requires '../src/RFOperatorFixtureTransport.cls'
::requires '../src/RFOperatorFixtureSSC.cls'
::requires '../src/RFOperatorKnowledge.cls'
