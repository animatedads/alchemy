/* Native r13938 server-rendered UI test. HTTPS request shim in test fixtures only. */
fixture=.RFOperatorFixtureTransport~new
knowledge=.RFOperatorKnowledge~new(fixture,.RFOperatorFixtureSSC~new)
ui=.RFOperatorWebController~new(fixture,8447,'../web/operator.css',.true,knowledge)
h=.directory~new
h['host']='127.0.0.1:8447'
r=ui~ssc(.HttpRequest~new('GET','/ssc','/ssc','','HTTP/1.1',h,'',.false,'127.0.0.1:34219','TLSv1.3','TEST',1))
call check r~status=200,'SSC page loads'
call check pos('action="/ssc/deployment"',r~body)>0,'sealed deployment form present'
call check pos('QUALIFIED sealed deployment ID',r~body)>0,'exact deployment label present'
cs='name="csrf" type="hidden" value="'
i=pos(cs,r~body)
call check i>0,'CSRF form token present'
start=i+cs~length
csend=pos('"',r~body,start)
token=r~body~substr(start,csend-start)
call check token~length=64,'CSPRNG emits 32-byte hex token'
h['cookie']=r~headers['Set-Cookie']
h['content-type']='application/x-www-form-urlencoded'
h['origin']='https://127.0.0.1:8447'
form='csrf='||token||'&deploymentId=dep-qualified-123'
r=ui~sscDeployment(.HttpRequest~new('POST','/ssc/deployment','/ssc/deployment','','HTTP/1.1',h,form,.false,'127.0.0.1:34219','TLSv1.3','TEST',2))
call check r~status=200,'valid read-only sealed POST'
call check pos('dep-qualified-123',r~body)>0,'correct deployment visible'
call check pos('sealed-deployment-exact-closure',r~body)>0,'sealed policy visible'
call check pos('FIXTURE_SOURCE_BYTES_NEVER_EXPOSE',r~body)=0,'SSC source bytes omitted'
h['origin']='https://outside.example'
r=ui~sscDeployment(.HttpRequest~new('POST','/ssc/deployment','/ssc/deployment','','HTTP/1.1',h,form,.false,'127.0.0.1:34219','TLSv1.3','TEST',3))
call check r~status=403,'wrong origin rejected'
say 'PASS RF_OPERATOR_SSC_SEALED_HTML 10/10'
exit 0
check: procedure
 use strict arg ok,label
 if \ok then do; say 'FAIL' label;exit 1; end
 return
::requires '../src/RFOperatorFixtureTransport.cls'
::requires '../src/RFOperatorFixtureSSC.cls'
::requires '../src/RFOperatorKnowledge.cls'
::requires '../src/RFOperatorWebController.cls'
::requires 'https_server.cls'
