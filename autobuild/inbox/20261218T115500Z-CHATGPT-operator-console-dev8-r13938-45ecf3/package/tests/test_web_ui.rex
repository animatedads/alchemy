/* Requires ooRexx 5.3, existing HTTPS Server and Foreign Runtime class paths.
   Test makes no socket and never contacts remote Rasen Falcon. */
fixture=.RFOperatorFixtureTransport~new
knowledge=.RFOperatorKnowledge~new(fixture,.RFOperatorFixtureSSC~new)
ui=.RFOperatorWebController~new(fixture,8447,'../web/operator.css',.true,knowledge)
headers=.directory~new;headers['host']='127.0.0.1:8447'
req=.HttpRequest~new('GET','/','/','','HTTP/1.1',headers,'',.false,'127.0.0.1:34219','TLSv1.3','TEST',1)
r=ui~index(req)
call assert r~status=200,'index status 200'
call contains r~body,'Requests &amp; enquiries','inbox heading'
call contains r~body,'Confirm Sydney Harbour SLAM job','fixture row'
call contains r~body,'/request?id=REQ-00004217','row link'
headers['cookie']=r~headers['Set-Cookie']
req=.HttpRequest~new('GET','/request?id=REQ-00004217','/request','id=REQ-00004217','HTTP/1.1',headers,'',.false,'127.0.0.1:34219','TLSv1.3','TEST',1)
r=ui~detail(req)
call assert r~status=200,'detail status 200'
call contains r~body,'Conversation history','thread visible'
call contains r~body,'Confirm job','authorisation controls visible'
call contains r~body,'name="body"','composer present'
call contains r~body,'/respond/prepare','native post action'
call assert r~body~pos('<script')=0,'no JavaScript in rendered UI'
req=.HttpRequest~new('GET','/spheres','/spheres','','HTTP/1.1',headers,'',.false,'127.0.0.1:34219','TLSv1.3','TEST',1)
r=ui~spheres(req)
call assert r~status=200,'Gopher spheres GET'
call contains r~body,'SLAM450 navigation','sphere catalogue fixture'
call contains r~body,'Inspect provenance','sphere detail link'
call contains r~body,'Resolve a sphere directly','direct lookup available with populated catalogue'
call contains r~body,'/?filter=all&amp;component=sphere%3Aslam450-navigation','related request is exact component scope'
req=.HttpRequest~new('GET','/sphere?id=semantic-source-control','/sphere','id=semantic-source-control','HTTP/1.1',headers,'',.false,'127.0.0.1:34219','TLSv1.3','TEST',1)
r=ui~sphere(req)
call assert r~status=200,'standalone resolver route GET'
call contains r~body,'FIXTURE_ONLY','fixture provenance explicitly labelled'
req=.HttpRequest~new('GET','/spheres','/spheres','','HTTP/1.1',headers,'',.false,'127.0.0.1:34219','TLSv1.3','TEST',1)
r=ui~spheres(req)
call contains r~body,'Resolved in this session','successful Gopher lookup tracked without fabricated catalogue'
call contains r~body,'/sphere?id=semantic-source-control','recent resolved exact ID link'
req=.HttpRequest~new('GET','/ssc?object=oorexx%3A%2F%2Fdemo%2FExampleClass','/ssc','object=oorexx%3A%2F%2Fdemo%2FExampleClass','HTTP/1.1',headers,'',.false,'127.0.0.1:34219','TLSv1.3','TEST',1)
r=ui~ssc(req)
call assert r~status=200,'SSC GET'
call contains r~body,'rev-fixture-17','SSC history'
call contains r~body,'an inbox reply does not accept a revision','SSC boundary message'
say 'PASS RF_OPERATOR_WEB_UI_HTML_SPHERES_SSC' 
exit 0
assert: procedure
  use arg ok,label
  if \ok then do;say 'FAIL' label;exit 1;end
  return
contains: procedure
  use arg body,term,label
  if body~pos(term)=0 then do;say 'FAIL' label;exit 1;end
  return
::requires '../src/RFOperatorFixtureTransport.cls'
::requires '../src/RFOperatorFixtureSSC.cls'
::requires '../src/RFOperatorKnowledge.cls'
::requires '../src/RFOperatorWebController.cls'
::requires 'https_server.cls'
