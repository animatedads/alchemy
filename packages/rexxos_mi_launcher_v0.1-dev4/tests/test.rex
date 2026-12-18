service=.LogService~new('mi-test')
target=.LogMemoryTarget~new('local',.Log~INTERNAL)
service~addTarget(target)
service~addRule(.LogRule~new('mi','mi','TestEmitter','EVENT',.Log~INTERNAL,.Log~INTERNAL,.Log~INFO,.nil,.array~of('local')))
logger=service~loggerFor(.TestEmitter~new,'EVENT',.array~new,.Log~INTERNAL)
b=.FixtureBackend~new('/bin/sleep'); r=.FixtureRegistrar~new
l=.MiLauncher~new('cats2',b,r,logger)
a=.MiLaunchSpec~new('mi1','cats2','1','mi.one','/image/one')
c=.MiLaunchSpec~new('mi2','cats2','1','mi.two','/image/two')
d=.MiLaunchSpec~new('mi3','cats2','1','mi.three','/image/three')
call check l~start(.MiLaunchSpec~new('mi1','other','1','mi.one','/image/one'))=='WRONG_OWNER','wrong owner refused'
call check l~start(a)=='STARTING','actual first child launched'
call check l~start(a)=='ALREADY_PRESENT','duplicate refused'
call check l~start(.MiLaunchSpec~new('mi3','cats2','1','mi.one','/image/three'))=='RESOURCE_CONFLICT','service collision refused'
call check l~start(.MiLaunchSpec~new('mi3','cats2','1','mi.three','/image/one'))=='RESOURCE_CONFLICT','root collision refused'
call check l~start(c)=='STARTING','actual second child launched'
call check l~count=2,'two children tracked'
call check l~exitSources~items=2,'two native exit sources'
mux=.POSIXProvider~new~openEventMux['MUX']
do row over l~exitSources; call check mux~register(row['HANDLE'])['OK'],'register MI exit with native mux'; end
call check l~start(d)=='CAPACITY','capacity bounded'
call check l~poll('mi1')=='STARTING','process alive is not registration'
r~mode='STALE'
call check l~poll('mi1')=='STARTING','stale incarnation refused'
r~mode='WRONG_SERVICE'
call check l~poll('mi1')=='STARTING','wrong service refused'
r~mode='UNVERIFIED'
call check l~poll('mi1')=='STARTING','unverified registration refused'
r~mode='VALID'
call check l~poll('mi1')=='REGISTERED','fixture registration first'
call check l~poll('mi2')=='REGISTERED','fixture registration second'
r~mode='MISSING'
call check l~poll('mi1')=='STARTING','registration withdrawal observed'
call check l~stop('mi1','old')=='STALE_INCARNATION','stale stop refused'
call check l~stop('mi1','1')=='EXITED','pidfd stop and reap first'
call check l~count=1,'first slot released'
call check mux~wait(0)['EVENTS']~items>=1,'mux observes closed MI source'
call check l~start(a)=='INCARNATION_REUSED','reuse incarnation refused'
call check l~stop('mi2','1')=='EXITED','pidfd stop and reap second'
call check l~count=0,'second slot released'
mux~close
call check target~count>=10,'structured logging delivered'
call check target~events[1]~payload['KIND']=='MI_START_REQUEST','request logged before launch'
b~duration='0.2'
call check l~start(d)=='STARTING','short-lived child started'
row=l~exitSources[1]; call check row['HANDLE']~waitExit(5000)['EXITED'],'actual spontaneous exit ready'
call check l~poll('mi3')=='EXITED','spontaneous exit reaped'
call check l~count=0,'spontaneous exit releases slot'
b~duration='30'
e=.MiLaunchSpec~new('mi1','cats2','2','mi.one','/image/one2')
call check l~start(e)=='STARTING','new incarnation permitted'
service~disable('test loss')
r~mode='VALID'
call check l~poll('mi1')=='QUARANTINED','registration logging failure quarantines'
call check l~stop('mi1','2')=='EXITED','safety stop after logging failure'
call check l~start(d)=='LOG_UNAVAILABLE','logging disabled prevents new launch'
call check l~count=0,'no child after refused launch'
/* Fresh service and real children for timeout / uncertain reaping tests. */
service=.LogService~new('mi-extra')
target=.LogMemoryTarget~new('local',.Log~INTERNAL)
service~addTarget(target)
service~addRule(.LogRule~new('mi','mi','TestEmitter','EVENT',.Log~INTERNAL,.Log~INTERNAL,.Log~INFO,.nil,.array~of('local')))
logger=service~loggerFor(.TestEmitter~new,'EVENT',.array~new,.Log~INTERNAL)
clock=.FixtureClock~new
b=.FixtureBackend~new('/bin/sleep'); r=.FixtureRegistrar~new
l=.MiLauncher~new('cats2',b,r,logger,2,100,clock)
call check l~start(a)=='STARTING','registration deadline child launched'
clock~value=99
call check l~poll('mi1')=='STARTING','before registration deadline'
clock~value=100; r~mode='VALID'
call check l~poll('mi1')=='QUARANTINED','late registration rejected at deadline'
call check target~events[target~count]~payload['KIND']=='MI_REGISTRATION_TIMEOUT','timeout structured event'
call check l~poll('mi1')=='QUARANTINED','late evidence cannot rearm'
call check l~stop('mi1','1')=='EXITED','timed out child can be stopped'
clock~value=200; r~mode='VALID'
call check l~start(c)=='STARTING','registration recovery child launched'
call check l~poll('mi2')=='REGISTERED','registration before deadline'
clock~value=500; r~mode='MISSING'
call check l~poll('mi2')=='STARTING','lost registration receives new deadline'
clock~value=599; r~mode='VALID'
call check l~poll('mi2')=='REGISTERED','registration recovered before new deadline'
call check l~stop('mi2','1')=='EXITED','recovered child stopped'
clock~value=1000; r~clock=clock; r~mode='SLOW'
call check l~start(d)=='STARTING','slow registrar child launched'
call check l~poll('mi3')=='QUARANTINED','deadline rechecked after slow registrar'
call check l~stop('mi3','1')=='EXITED','slow registrar child stopped'
b~duration='0.2'; b~reapMode='UNCERTAIN'; r~mode='MISSING'
call check l~start(e)=='STARTING','reap failure child launched'
row=l~exitSources[1]; call check row['HANDLE']~waitExit(5000)['EXITED'],'reap failure child actually exited'
call check l~poll('mi1')=='REAP_UNCERTAIN','uncertain reap not reported exited'
call check l~count=1,'uncertain reap retains capacity'
b~reapMode='NORMAL'
call check l~poll('mi1')=='EXITED','confirmed reap releases instance'
call check l~count=0,'no remaining tracked child'
b~duration='30'; b~spawnMode='ERROR'
f=.MiLaunchSpec~new('mi4','cats2','1','mi.four','/image/four')
call check l~start(f)=='START_UNCERTAIN','backend exception treated as uncertain effect'
call check l~start(f)=='RECONCILIATION_REQUIRED','uncertain start blocks further launch'
call check target~events[target~count]~payload['KIND']=='MI_START_UNCERTAIN','uncertain start recorded'
/* The production argv contract is checked without invoking namespaces. */
prod=.MiChildBackend~new('/not/executed')
call check \prod~spawn(a)['STARTED'],'missing digest refuses production spawn before process effect'
sealed=.MiLaunchSpec~new('mi5','cats2','1','mi.five','/image/five',copies('a',64))
args=prod~argv(sealed)
call check args~items=7 & args[7]==copies('a',64),'approved digest passed as separate argv element'
/* HALT represented by ooRexx syntax 4.x at the method boundary. */
clock~value=0
b=.FixtureBackend~new('/bin/sleep'); r=.FixtureRegistrar~new
l=.MiLauncher~new('cats2',b,r,logger,2,100,clock)
call check l~start(a)=='STARTING','interrupt fixture child launched'
r~mode='HALT'
call check haltPoll(l)=='4.1','registrar interrupt propagated'
call check l~poll('mi1')=='QUARANTINED','interrupted poll retains quarantine'
call check l~stop('mi1','1')=='EXITED','interrupted child safely reaped'
b~spawnMode='HALT'
call check haltStart(l,c)=='4.1','spawn interrupt propagated'
call check l~start(d)=='RECONCILIATION_REQUIRED','interrupted spawn blocks new launch'
call check l~count=0,'interrupt fixtures leave no tracked children'
/* A stop interrupt is ambiguous after the signal side effect. Quarantine
   before propagating so the supervisor cannot mistake it for a live MI. */
b=.StopFixtureBackend~new('/not/executed')
r=.FixtureRegistrar~new
l=.MiLauncher~new('cats2',b,r,logger,2,100,clock)
g=.MiLaunchSpec~new('mi6','cats2','1','mi.six','/image/six')
call check l~start(g)=='STARTING','stop interrupt fixture child tracked'
call check haltStop(l,'mi6','1')=='4.1','stop interrupt propagated'
call check l~poll('mi6')=='QUARANTINED','interrupted stop remains quarantined'
b~handle~mode='NORMAL'
call check l~stop('mi6','1')=='EXITED','confirmed retry reaps interrupted stop'
call check l~count=0,'interrupted stop releases slot only after reap'
say 'MI SUITE PASSED' 
exit 0
haltPoll: procedure
 use arg l
 signal on syntax name caughtPoll
 x=l~poll('mi1')
 return x
 caughtPoll:
 return condition('O')['CODE']
haltStart: procedure
 use arg l,spec
 signal on syntax name caughtStart
 x=l~start(spec)
 return x
 caughtStart:
 return condition('O')['CODE']
haltStop: procedure
 use arg l,id,incarnation
 signal on syntax name caughtStop
 x=l~stop(id,incarnation)
 return x
 caughtStop:
 return condition('O')['CODE']
check: procedure
 use arg ok,label
 if \ok then do; say 'FAIL' label; exit 1; end
 say 'PASS' label
 return
::requires 'MiLauncher.cls'
::requires 'POSIXProvider.cls'
::requires 'Process.cls'
::class TestEmitter
::class FixtureBackend subclass MiChildBackend
::attribute duration
::attribute reapMode
::attribute spawnMode
::method init
 use strict arg helper
 self~init:super(helper)
 self~duration='30'; self~reapMode='NORMAL'; self~spawnMode='NORMAL'
::method argv
 use strict arg spec
 return .array~of('/bin/sleep',self~duration)
::method reap
 use strict arg pid
 if self~reapMode=='UNCERTAIN' then return .ProcessResult~new(.false,pid,'GONE')
 return self~reap:super(pid)
::method spawn
 use strict arg spec
 if self~spawnMode=='HALT' then raise syntax 4.1
 if self~spawnMode=='ERROR' then raise syntax 93.900 array('fixture exception')
 return self~spawn:super(spec)
::class FixtureClock
::attribute value
::method init
 self~value=0
::method now
 return self~value
::class FixtureRegistrar
::attribute mode
::attribute clock
::method init
 self~mode='MISSING'; self~clock=.nil
::method observe
 use strict arg id,owner,incarnation,service,identity
 if self~mode=='HALT' then raise syntax 4.1
 if self~mode=='MISSING' then return .nil
 p=.Directory~new; p['MI']=id; p['MU']=owner; p['INCARNATION']=incarnation; p['SERVICE']=service; p['PROCESS_IDENTITY']=identity; p['VERIFIED']=.true
 select
 when self~mode=='STALE' then p['INCARNATION']='0'
 when self~mode=='WRONG_SERVICE' then p['SERVICE']='wrong'
 when self~mode=='UNVERIFIED' then p['VERIFIED']=.false
 when self~mode=='SLOW' then self~clock~value=self~clock~value+100
 otherwise nop
 end
 return p
::class StopFixtureBackend subclass MiChildBackend
::attribute handle
::method init
 use strict arg helper
 self~init:super(helper)
 self~handle=.StopFixtureHandle~new
::method argv
 use strict arg spec
 return .array~of('/not/executed')
::method spawn
 use strict arg spec
 out=.Directory~new; out['STARTED']=.true; out['PID']=99999; out['HANDLE']=self~handle; out['IDENTITY']='fixture-stop'
 return out
::method reap
 use strict arg pid
 return .ProcessResult~new(.true,pid,'EXIT')
::class StopFixtureHandle
::attribute mode
::method init
 self~mode='HALT'
::method signal
 if self~mode=='HALT' then raise syntax 4.1
 out=.Directory~new; out['OK']=.true
 return out
::method waitExit
 out=.Directory~new; out['OK']=.true; out['EXITED']=.false
 if self~mode=='NORMAL' then out['EXITED']=.true
 return out
::method close
 return .true
