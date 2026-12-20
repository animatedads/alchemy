file=.stream~new('fixtures/lab.zone'); file~open('READ')
zone=file~linein; rows=.array~new
do while file~lines>0; rows~append(file~linein); end
file~close
lf='0a'x
material='DNSGEO1'||lf||'PREFIX 4 192.0.2.0/24 UK'||lf||'PREFIX 4 198.51.100.0/24 US'||lf||'PREFIX 4 192.0.2.80/28 BLOCK'||lf||'PREFIX 6 2001:db8:1::/48 US'||lf
do id over .array~of('UK1','UK2','US1')
  material||='VIEW '||id||lf
  do line over rows
    if left(line,19)=='www.example.test. 1' then do
      select
        when id=='UK1' then line='www.example.test. 1 30 c000020a'
        when id=='UK2' then line='www.example.test. 1 30 c000020b'
        otherwise line='www.example.test. 1 30 c633640a'
      end
    end
    material||=line||lf
  end
  material||='END'||lf
end
v=.directory~new; v['zone']=zone; v['epoch']=1; v['revision']=1; v['holder']='TEST'; v['digest']=copies('A',64)
v['geoMaterial']=material; v['geoRoutes']=.directory~new
v['geoRoutes']['UK']='UK1'; v['geoRoutes']['US']='US1'; v['geoRoutes']['DEFAULT']='UK1'
compiler=.DnsGeoGenerationCompiler~new
a=.Authority~new(v,compiler)
n=.Nudge~new
active=.DnsActiveView~new(zone,a,a,compiler)
call ck active~install(v)=='INSTALLED','initial'
q='123401000001000000000000'x||.DnsWire~encodeName('www.example.test.')||'00010001'x
guard=.DnsUdpGuard~new(10,10,100,100,1024,8)
udp=.DnsGuardedUdpResponder~new(active,guard)
udpUK=udp~reply('4','192.0.2.1',q,0)
call ck right(udpUK,4)=='c000020a'x,'guarded responder returns compiled UK view'
udpUS=udp~reply('6','2001:db8:1::1',q,0)
call ck right(udpUS,4)=='c633640a'x,'guarded responder returns compiled US IPv6 view'
call ck guard~stats[1]=2 & guard~stats[2]=0 & guard~stats[3]=0,'both regional replies passed UDP guard'
call ck right(active~answerFrom(q,.false,'4','192.0.2.1'),4)=='c000020a'x,'UK'
call ck right(active~answerFrom(q,.false,'6','2001:db8:1::1'),4)=='c633640a'x,'US v6'
call ck right(active~answerFrom(q,.false,'4','198.51.100.1'),4)=='c633640a'x,'US v4'
call ck right(active~answerFrom(q,.true,'4','203.0.113.1'),4)=='c000020a'x,'default'
r=active~answerFrom(q,.false,'4','192.0.2.81')
call ck c2d(substr(r,4,1))//16=5 & c2d(substr(r,7,2))=0,'block REFUSED'
call ck active~answer(q)==.nil,'source required'
call ck active~expiryTicket==.nil,'unsigned timer'
p=.DnsPeerView~new(active,'4','192.0.2.1')
call ck right(p~answer(q),4)=='c000020a'x,'TCP peer before'
cmd=.DnsRepoint~new(a,n)
call ck cmd~repoint(zone,'UK','UK2',1,1,copies('A',64))=='COMMITTED_NUDGED','command'
call ck n~count=1,'nudge after receipt'
call ck right(p~answer(q),4)=='c000020a'x,'no immediate local mutation'
call ck active~install(a~current)=='INSTALLED','new committed generation'
call ck right(p~answer(q),4)=='c000020b'x,'same TCP peer new view'
call ck right(active~answerFrom(q,.false,'4','198.51.100.1'),4)=='c633640a'x,'US unchanged'
call ck active~install(v)=='STALE','stale generation'
call ck cmd~repoint(zone,'UK','UK1',1,1,copies('A',64))=='STALE','stale monitor'
call ck cmd~repoint(zone,'UK','MISSING',1,2,copies('B',64))=='INVALID_ROUTE','unknown deployment'
call ck n~count=1,'no nudge on failure'
call ck compiler~stats[1]=1,'single compile'
call ck compiler~stats[2]>=2,'route-only reuse'
changed=.DnsRecordRepoint~prepare(zone,rows,'www.example.test.','A',.array~of('192.0.2.99','192.0.2.100'))
call ck changed<>.nil,'prepare new ordinary RRset'
snap=.DnsSnapshot~new(zone,changed)
r=snap~answer(q)
call ck c2d(substr(r,7,2))=2,'two replacement addresses'
call ck .DnsRecordRepoint~prepare(zone,rows,'www.example.test.','A',.array~of('not-an-ip'))==.nil,'invalid target'
call ck .DnsRecordRepoint~prepare(zone,rows,'missing.example.test.','A',.array~of('192.0.2.99'))==.nil,'must replace existing'
changed6=.DnsRecordRepoint~prepare(zone,rows,'www.example.test.','AAAA',.array~of('2001:db8::99'))
call ck changed6<>.nil,'prepare AAAA'
changedAlias=.DnsRecordRepoint~prepare(zone,rows,'alias.example.test.','CNAME',.array~of('standby.example.test.'))
call ck changedAlias<>.nil,'prepare CNAME'
call ck .DnsRecordRepoint~prepare(zone,rows,'alias.example.test.','CNAME',.array~of('a.example.test.','b.example.test.'))==.nil,'CNAME single target'
client=.DnsRepointClient~new(.TestIngress~new)
call ck client~repoint(zone,'UK','UK2',1,1,copies('A',64))=='DNS.REPOINT UK UK2 1 1','bound ingress mapping'
say 'PASS 30 geo generation, fenced switch and peer assertions, including guarded regional replies'
exit 0
ck: procedure
  use arg ok,why
  if \ok then do; say 'FAIL' why; exit 1; end
  return
::class Authority
::method init
  expose current compiler
  use strict arg current,compiler
::method current
  expose current
  return current
::method verifyCommitted
  use strict arg v
  return v
::method persistVerified
  use strict arg v
  return .true
::method commitRoute
  expose current compiler
  use strict arg zone,tag,target,e,r,d
  if current['zone']\==zone then return 'WRONG_ZONE'
  plan=.DnsRepoint~planRoute(current,tag,target,e,r,d,compiler)
  if plan[1]\=='PREPARED' then return plan[1]
  next=plan[2]
  next['epoch']=e; next['revision']=r+1; next['holder']='TEST'; next['digest']=copies('B',64)
  current=next
  return 'COMMITTED'
::class TestIngress
::method invoke
  use strict arg action,fields
  return action fields['policy'] fields['target'] fields['epoch'] fields['revision']
::class Nudge
::attribute count get
::method init
  expose count
  count=0
::method publish
  expose count
  use strict arg zone
  count+=1
  return .true
::requires 'DnsActiveView.cls'
::requires 'DnsUdpGuard.cls'
::requires 'DnsGuardedUdpResponder.cls'
::requires 'DnsGeoGenerationCompiler.cls'
::requires 'DnsRepoint.cls'
::requires 'DnsPeerView.cls'
