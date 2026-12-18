/* Estate r13938 native read-only sealed SSC projector proof. */
fixture=.RFOperatorFixtureTransport~new
knowledge=.RFOperatorKnowledge~new(fixture,.RFOperatorFixtureSSC~new)
reply=knowledge~sscDeploymentManifest('deploy-test-001')
call check reply~ok,'sealed-deployment reader succeeds'
call check reply~value['resolution_policy']='sealed-deployment-exact-closure','exact sealed policy'
call check \reply~value~hasIndex('files'),'source bytes not projected'
call check reply~value['file_count']=1,'file count retained without bytes'
reply=knowledge~sscDeploymentManifest('bad-floating')
call check \reply~ok,'floating policy fails closed'
reply=knowledge~sscRead('source.accept_revision',.directory~new)
call check \reply~ok,'write operation refused'
say 'PASS RF_OPERATOR_SSC_SEALED_NATIVE 6/6'
exit 0
check: procedure
 use strict arg ok,description
 if \ok then do
   say 'FAIL' description
   exit 1
 end
return
::requires '../src/RFOperatorFixtureTransport.cls'
::requires '../src/RFOperatorFixtureSSC.cls'
::requires '../src/RFOperatorKnowledge.cls'
