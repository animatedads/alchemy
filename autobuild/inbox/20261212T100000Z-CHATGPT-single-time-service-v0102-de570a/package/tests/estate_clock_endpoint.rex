/* Architecture: Tom Dyer. Native regression: ChatGPT GPT-6.2.
 * Independent finite point oracle; no host clock or network dependencies.
 * The virtual clock is evidence, not authentication. */
numeric digits 30
svc=.TimeValidityWindow~new
count=0
do origin over .array~of(-2208988800,0,2147483647,253402300799,99999999999999999999999999990)
  do first=-3 to 3
    do last=first to 3
      do start=-2 to 2
        do finish=start+1 to 2
          inside=0
          early=0
          expired=0
          do point=first to last
            select
              when point<start then early=early+1
              when point>=finish then expired=expired+1
              otherwise inside=inside+1
            end
          end
          width=last-first+1
          select
            when early=width then expected='DEFINITELY_TOO_EARLY'
            when expired=width then expected='DEFINITELY_EXPIRED'
            when inside=width then expected='INSIDE_TIME_WINDOW'
            otherwise expected='INDETERMINATE'
          end
          do state over .array~of('UNVERIFIED','POLICY_AUTHORISED')
            source='HOST'
            if state=='UNVERIFIED' then source='VIRTUAL'
            clock=.TimeClockInterval~new(origin+first,origin+last,source,state)
            answer=svc~assess(origin+start,origin+finish,clock)
            label=origin first last start finish state
            call check answer['status']==expected,'classification' label
            call check answer['timeCriterionSatisfied']==(inside=width & state=='POLICY_AUTHORISED'),'time criterion' label
            call check answer['clockLowerPosix']=origin+first & answer['clockUpperPosix']=origin+last,'clock bounds' label
            call check answer['notBeforePosix']=origin+start & answer['notAfterExclusivePosix']=origin+finish,'validity bounds' label
            call check answer['clockSourceId']==source & answer['clockAuthorityState']==state,'provenance' label
            call check answer['authorisesUse']==.false & answer['isCertificateValidation']==.false,'no authority' label
            count=count+1
          end
        end
      end
    end
  end
end
say 'PASS finite clock oracle:' count 'interval/state combinations'

/* Exercise the actual public endpoint, not merely its reply constructor. */
p=.TzifZoneProvider~new('fixtures','2025b-test-snapshot')
s=.SingleTimeService~new
s~registerZone(p~load('Europe/London'))
s~registerZone(p~load('Australia/Sydney'))
e=.TimeServiceEndpoint~new(s)
a=.directory~new
a['zone']='Europe/London'
a['local']='2026-10-25T01:30:00'
r=e~request('time.zone.resolve',a)
call check r~ok,'fold request success'
fold=r~result
call check fold['status']=='FOLD' & fold['candidates']~items=2,'two fold candidates'
a['local']='2026-03-29T01:30:00'
r=e~request('time.zone.resolve',a)
call check r~ok,'gap request success'
call check r~result['status']=='GAP' & r~result['candidates']~items=0,'gap is explicit'
call check fold['status']=='FOLD','earlier reply remains stable'
a['local']='2026-10-26T09:00:00'
r=e~request('time.zone.resolve',a)
call check r~ok,'unique request success'
call check r~result['status']=='UNIQUE' & r~result['candidates']~items=1,'unique candidate'
instant=r~result['candidates'][1]['instantPosixSeconds']
b=.directory~new
b['fromZone']='Europe/London'; b['toZone']='Australia/Sydney'
b['instantPosixSeconds']=instant
r=e~request('time.zone.compare',b)
call check r~ok,'zone compare success'
call check r~result['differenceSeconds']=39600,'zone compare offset'
c=.directory~new
c['id']='school'; c['zone']='Europe/London'
c['anchorLocal']='2026-10-26T09:00:00'
c['fromLocal']='2026-10-26T00:00:00'; c['throughLocal']='2026-10-30T23:59:59'
c['frequency']='WEEKLY'; c['weekdays']='MO,TU,WE,TH,FR'
r=e~request('time.recurrence.expand',c)
call check r~ok,'recurrence success'
call check r~result['generatedCount']=5,'five weekday occurrences'
do op over .array~of('time.event.resolve','time.authority.info','time.impact.analyze')
  r=e~request(op,.directory~new)
  call check \r~ok & r~fault=='INVALID_ARGUMENT_OR_RULE_COVERAGE' & r~result==.nil,'missing authority/catalog' op
end
r=e~request('time.zone.resolve',.directory~new)
call check \r~ok & r~fault=='INVALID_ARGUMENT_OR_RULE_COVERAGE' & r~result==.nil,'missing fields rejected'
r=e~request('time.zone.resolve','not a map')
call check \r~ok & r~fault=='INVALID_ARGUMENT_OR_RULE_COVERAGE','non-map rejected'
do op over .array~of('time.validity.assess','time.unpublished','zoneResolve','time.authority.write')
  r=e~request(op,a)
  call check \r~ok & r~fault=='NOT_FOUND' & r~result==.nil,'unpublished method' op
end
call check e~notify('time.recurrence.expand',c)==.false,'no automatic dispatch'
r=e~request('time.zone.resolve',a)
call check r~ok & r~result['status']=='UNIQUE','healthy after rejection'
say 'PASS direct endpoint: fold/gap/unique, compare, recurrence, rejection, no authority/dispatch'
exit 0
check: procedure
  use strict arg ok, label
  if \ok then do
    say 'FAIL:' label
    exit 1
  end
  return
::requires 'TimeValidityWindow.cls'
::requires 'TimeServiceEndpoint.cls'
::requires 'TzifZoneProvider.cls'
