/* Live-reproduced gap: project components list is empty, sphere.check works. */
project=.RFEmptySphereCatalogue~new
knowledge=.RFOperatorKnowledge~new(project)
result=knowledge~sphereCatalogue
call assert result~ok & result~value~items=0,'empty catalogue is valid observation'
result=knowledge~sphereInspect('semantic-source-control')
call assert result~ok,'direct resolution works without catalogue'
recent=knowledge~recentlyResolved
call assert recent~items=1 & recent[1]='semantic-source-control','only resolved ID recorded'
result=knowledge~sphereInspect('missing-sphere')
call assert \result~ok & knowledge~recentlyResolved~items=1,'failed lookup not recorded'
fixture=.RFOperatorFixtureTransport~new
/* Browser renders direct lookup even when the injected project catalogue is empty. */
ui=.RFOperatorWebController~new(fixture,8447,'../web/operator.css',.true,knowledge)
h=.directory~new;h['host']='127.0.0.1:8447'
req=.HttpRequest~new('GET','/spheres','/spheres','','HTTP/1.1',h,'',.false,'127.0.0.1:34219','TLSv1.3','TEST',1)
r=ui~spheres(req)
call assert r~status=200,'empty-index browser returns 200'
call assert pos('0 sphere catalogue entries',r~body)>0,'empty authoritative catalogue shown'
call assert pos('Resolve a sphere directly',r~body)>0,'direct lookup stays available'
call assert pos('Resolved in this session',r~body)>0,'past verified lookups visible'
say 'PASS RF_SPHERE_INDEX_GAP'
exit 0
assert: procedure
  use arg ok,label
  if \ok then do;say 'FAIL' label;exit 1;end
  return
::class RFEmptySphereCatalogue public
::method principal
  return 'LOCAL-DEMO-OPERATOR'
::method invoke
  use strict arg toolName,args
  select
    when toolName='project.components.list' then do
      d=.directory~new;d['components']=.array~new;d['count']=0
      return .RFOperatorResult~success(d,'COMPONENTS_LISTED')
    end
    when toolName='sphere.check' then do
      if args['sphereId']='missing-sphere' then return .RFOperatorResult~failure('UNKNOWN_SPHERE')
      d=.directory~new;d['sphereId']=args['sphereId'];d['status']='FIXTURE_ONLY'
      return .RFOperatorResult~success(d,'SPHERE_RESOLVED')
    end
    otherwise return .RFOperatorResult~failure('TOOL_NOT_ALLOWED')
  end
::requires '../src/RFOperatorFixtureTransport.cls'
::requires '../src/RFOperatorKnowledge.cls'
::requires '../src/RFOperatorWebController.cls'
::requires 'https_server.cls'
