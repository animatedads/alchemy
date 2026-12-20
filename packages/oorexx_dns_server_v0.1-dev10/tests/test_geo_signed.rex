numeric digits 20
file=.stream~new('fixtures/lab.zone'); file~open('READ'); zone=file~linein
rows=.array~new
do i=1 to 13; rows~append(file~linein); end
file~close
lf='0a'x
do mode over .array~of('NSEC','NSEC3')
  signer=.DnsLabSigner~new; crypto=.DnsLabCrypto~new
  signing=.DnsSecSigner~new(signer,crypto)
  inc=1767225600; exp=1893456000; lo=1796666400; hi=lo+1
  first=signing~build(zone,rows,mode,inc,exp,lo,hi)
  changed=.DnsRecordRepoint~prepare(zone,rows,'www.example.test.','A',.array~of('192.0.2.99'))
  second=signing~build(zone,changed,mode,inc,exp,lo,hi,first[1])
  m='DNSGEO1'||lf||'PREFIX 4 192.0.2.0/24 UK'||lf||'VIEW PRIMARY'||lf
  do line over first[1]; m||=line||lf; end
  m||='END'||lf||'VIEW STANDBY'||lf
  do line over second[1]; m||=line||lf; end
  m||='END'||lf
  v=.directory~new; v['geoMaterial']=m; routes=.directory~new; routes['DEFAULT']='PRIMARY'; routes['UK']='PRIMARY'; v['geoRoutes']=routes
  clock=.GeoClock~new(lo,hi)
  c=.DnsGeoGenerationCompiler~new(mode,signer~publicKey,crypto,clock)
  a=c~compile(zone,v)
  call ck a<>.nil,'signed bundle'
  q='43210100000100000000000103577757074578616d706c650454657374000001000100002904d0000080000000'x
  old=a~answerFrom(q,.false,'4','192.0.2.1')
  call ck old==first[4]~answer(q),'primary signed bytes'
  before=crypto~verifications; hashes=crypto~hashes
  routes['UK']='STANDBY'
  b=c~compile(zone,v)
  call ck b<>.nil,'signed rebind'
  call ck c~stats[1]=1 & c~stats[2]=1,'one compile one reuse'
  call ck b~answerFrom(q,.false,'4','192.0.2.1')==second[4]~answer(q),'standby signed bytes'
  call ck b~answerFrom(q,.false,'4','203.0.113.1')==old,'default unchanged'
  call ck a~answerFrom(q,.false,'4','192.0.2.1')==old,'prior immutable'
  call ck crypto~verifications=before & crypto~hashes=hashes,'zero crypto on rebind and positive query'
  call ck b~expiry=exp-300,'earliest expiry horizon'
  audit=b~amplification
  call ck audit~items=6 & audit[1]~items=5,'six per-view risk rows'
  audit[1][1]='changed'
  call ck b~amplification[1][1]=='UDP512','detached risk report'
  clock~set(exp,exp+1)
  call ck c~compile(zone,v)==.nil,'expired cannot rebind'
  say 'PASS' mode '12 signed geo-switch assertions'
end
exit 0
ck: procedure
  use arg ok,why
  if \ok then do; say 'FAIL' why; exit 1; end
  return
::class GeoClock
::method init
  expose lo hi
  use strict arg lo,hi
::method set
  expose lo hi
  use strict arg lo,hi
::method bounds
  expose lo hi
  return .array~of(lo,hi)
::requires 'DnsGeoGenerationCompiler.cls'
::requires 'DnsRepoint.cls'
::requires 'DnsSecSigner.cls'
::requires 'DnsLabCrypto.cls'
::requires 'DnsLabSigner.cls'
