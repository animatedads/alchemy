numeric digits 30
model=.KeynoteNocFixture~makeModel
t=1859284800
p=model~project(.TimeClockInterval~new(t+20,t+25,'fixture-clock','POLICY_AUTHORISED'))
call check p['evidence']=='QUALIFICATION_FIXTURE','native collector fixture is not promoted'
call check p['freshnessAuthority']=='SINGLE_TIME_SERVICE_INTERVAL','estate time contract'
call check p['centres'][1]['freshness']=='FRESH','bounded interval agreement'
call check p['centres'][1]['queueDepth']==7,'native queue gauge'
call check p['centres'][2]['metricAggregation']=='SUPPRESSED_INCOMPLETE_OR_MIXED_TIMES','mixed-time aggregate suppressed'
call check p['centres'][2]['queueDepth']==.nil,'no mixed-time queue total'
call check p['centres'][2]['series']~items==2,'per-source history retained'
call check p['centres'][3]['observationState']=='INCOMPLETE','expected missing source'
call check p['centres'][3]['freshness']=='UNKNOWN','missing source overrides aggregate freshness only'
call check p['centres'][4]['observationState']=='UNOBSERVED','unobserved site retained'
call check p['centres'][4]['freshness']=='UNKNOWN','unobserved freshness unknown'
call check p['links']~items==1 & p['operationalRelationships']~items==0,'topology distinct from runtime'
p2=model~project(.TimeClockInterval~new(t+30,t+31,'fixture-clock','POLICY_AUTHORISED'))
call check p2['centres'][1]['freshness']=='INDETERMINATE','fresh boundary crossed'
p2=model~project(.TimeClockInterval~new(t+120,t+121,'fixture-clock','POLICY_AUTHORISED'))
call check p2['centres'][1]['freshness']=='INDETERMINATE','stale boundary crossed'
p2=model~project(.TimeClockInterval~new(t+130,t+140,'fixture-clock','POLICY_AUTHORISED'))
call check p2['centres'][1]['freshness']=='STALE','bounded stale'
call check p2['centres'][1]['health']=='HEALTHY','stale does not invent failure'
p2=model~project(.TimeClockInterval~new(t-1,t+1,'fixture-clock','POLICY_AUTHORISED'))
call check p2['centres'][1]['freshness']=='UNKNOWN','possibly future publication'
p2=model~project(.TimeClockInterval~new(t+20,t+20,'fixture-clock','UNVERIFIED'))
call check p2['centres'][1]['freshness']=='UNKNOWN','unverified clock denied freshness'
call check p2['centres'][1]['services'][1]['freshness']['code']=='CLOCK_UNVERIFIED','unverified reason visible'
if arg(1) \== '' then do
  out=.stream~new(arg(1))
  out~open('WRITE REPLACE')
  out~lineout(.JSON~toJson(p))
  out~close
end
say 'PASS native Keynote collector interval read model'
exit 0
check: procedure
  use strict arg ok,label
  if \ok then do
    say 'FAIL' label
    exit 1
  end
  say 'PASS' label
  return
::requires 'KeynoteNocFixture.cls'
::requires 'json.cls'
