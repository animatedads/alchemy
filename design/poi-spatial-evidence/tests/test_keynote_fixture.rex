d = .directory~new
d['id']='A'; d['semanticRef']='fixture://A'; d['deploymentAuthority']='QUALIFICATION_FIXTURE'
b = .directory~new
b['id']='B'; b['semanticRef']='fixture://B'; b['deploymentAuthority']='QUALIFICATION_FIXTURE'
o1 = observation('fixture://A',100,'HEALTHY','cpuPct',35)
o2 = observation('fixture://A',200,'UNKNOWN','rttMs',18)
o3 = observation('fixture://missing',300,'HEALTHY','cpuPct',21)
o4 = observation('fixture://B',400,'HEALTHY','cpuPct',10)
o4['timeAuthority']='UNRESOLVED'
input = .directory~new
input['schema']='wire3d.noc.collector-join/0.2'
input['evidence']='QUALIFICATION_FIXTURE'
input['deployments']=.array~of(d,b)
input['observations']=.array~of(o1,o2,o3,o4)
p = .KeynoteCollectorFixtureProjection~new~project(input)
a = p['centres'][1]
call check p['evidence']=='QUALIFICATION_FIXTURE','fixture not promoted'
call check a['health']=='UNKNOWN','latest health only'
call check \a~hasIndex('cpuPct'),'no mixed observation generations'
call check a['rttMs']==18,'latest metric'
call check p['centres'][2]['observationState']=='UNOBSERVED','expected site retained'
call check p['unmatched']~items==2,'unresolved and unmatched retained'
call check p['operationalCorrelations']~items==0,'no fabricated correlation'
say 'PASS native Keynote qualification fixture projection'
exit 0
observation: procedure
  use strict arg ref,epoch,health,key,v
  o=.directory~new; o['semanticRef']=ref; o['observedPosixSeconds']=epoch
  o['timeAuthority']='SYNTHETIC_RESOLVED_INSTANT'; o['health']=health
  o['metrics']=.directory~new; o['metrics'][key]=v
  return o
check: procedure
  use strict arg ok, label
  if \ok then do
    say 'FAIL:' label
    exit 1
  end
  return
::requires 'KeynoteCollectorFixtureProjection.cls'
