/* Contract integration test, requires ooRexx 5.3+ and four source dependencies.
 * Set REXX_PATH to HttpsServer/rexx, RPC core/src, JSON RPC/src and src.
 */
checks=0
call assert .true, .true, 'test harness'
svc = .TestService~new
coreRegistry = .RpcServiceRegistry~new
coreRegistry~registerMethod('catalog','lookup',svc,'lookup')
coreRegistry~freeze
coreDispatcher = .RpcServiceDispatcher~new(coreRegistry)
policy = .TestAuthority~new
handler = .RpcHttpsJsonGateway~new(coreRegistry,coreDispatcher,policy,4096)
handler~registry~registerOperation('catalog.lookup','catalog','lookup')
handler~registry~freeze
request = newRequest('POST','{"jsonrpc":"2.0","method":"catalog.lookup","params":[],"id":"r1"}')
response = handler~handle(request)
call assert response~status,200,'success status'
call checkContains response~body,'"result"','registered object call'
call checkContains response~body,'"ok"','service return value'
call assert svc~calls,1,'called once'
policy~permit=.false
response=handler~handle(newRequest('POST','{"jsonrpc":"2.0","method":"catalog.lookup","params":[],"id":2}'))
call checkContains response~body,'-32001','per-operation deny'
call assert svc~calls,1,'no invocation on denied operation'
policy~permit=.true
policy~authenticated=.false
response=handler~handle(newRequest('POST','{"jsonrpc":"2.0","method":"catalog.lookup","params":[],"id":2}'))
call assert response~status,401,'authentication fail closed'
call assert svc~calls,1,'no invocation unauthenticated'
policy~authenticated=.true
policy~misbound=.true
response=handler~handle(newRequest('POST','{"jsonrpc":"2.0","method":"catalog.lookup","id":2}'))
call assert response~status,401,'stale session binding rejected'
policy~misbound=.false
response=handler~handle(newRequest('POST','{"jsonrpc":"2.0","method":"secret.erase","id":2}'))
call checkContains response~body,'-32601','unpublished method rejected'
call assert svc~calls,1,'no reflection into arbitrary method'
response=handler~handle(newRequest('POST','{"jsonrpc":"2.0","method":"catalog.lookup","params":[]}'))
call assert response~status,204,'notification response'
call assert svc~calls,2,'notification invoked once'
response=handler~handle(newRequest('GET','{}'))
call assert response~status,405,'GET rejected'
request = newRequest('POST','{}')
h = request~headers
h['content-type']='text/plain'
response=handler~handle(request)
call assert response~status,415,'unsupported content type'
request = newRequest('POST','{}')
h = request~headers
h['content-encoding']='gzip'
response=handler~handle(request)
call assert response~status,415,'unsupported encoding'
request = newRequest('POST',copies('x',5000))
response=handler~handle(request)
call assert response~status,413,'size limit'
request = newRequest('POST','{}','')
response=handler~handle(request)
call assert response~status,403,'TLS required'
request = newRequest('POST','{}','TLSv1.3',.false)
response=handler~handle(request)
call assert response~status,403,'context required'
call assert policy~authorizedCount,3,'authorize executed for every published call'
/* Expanded security and JSON-RPC batch coverage. */
policy~authenticated=.false
request=newRequest('POST','{"jsonrpc":"2.0","method":"catalog.lookup","id":5}')
request~headers['x-user']='admin'
request~headers['x-forwarded-for']='127.0.0.1'
response=handler~handle(request)
call assert response~status,401,'untrusted identity headers ignored'
policy~authenticated=.true
policy~identity='   '
response=handler~handle(newRequest('POST','{"jsonrpc":"2.0","method":"catalog.lookup","id":2}'))
call assert response~status,401,'blank identity rejected'
policy~identity='test-fixture:verified-subject'
response=handler~handle(newRequest('POST','{}','TLSv1.3',.true,''))
call assert response~status,401,'empty exchange ID rejected'
response=handler~handle(newRequest('POST','{}','TLSv1.3',.true,'test-request-id',''))
call assert response~status,401,'empty peer rejected'
policy~misbound='peer'
response=handler~handle(newRequest('POST','{}'))
call assert response~status,401,'peer mismatch rejected'
policy~misbound='generation'
response=handler~handle(newRequest('POST','{}'))
call assert response~status,401,'TLS generation mismatch rejected'
policy~misbound=.false
policy~faultLogin=.true
response=handler~handle(newRequest('POST','{}'))
call assert response~status,401,'authentication authority exception closed'
policy~faultLogin=.false
policy~faultAccess=.true
response=handler~handle(newRequest('POST','{"jsonrpc":"2.0","method":"catalog.lookup","id":5}'))
call checkContains response~body,'-32001','authorization authority exception closed'
call assert svc~calls,2,'authorization fault did not execute operation'
policy~faultAccess=.false
response=handler~handle(newRequest('POST','{"jsonrpc":"2.0","method":"catalog.lookup","id":5}'))
call assert response~status,200,'authorized after authority recovered'
call assert svc~calls,3,'single recovered invocation'
response=handler~handle(newRequest('POST','[{"jsonrpc":"2.0","method":"catalog.lookup","id":1},{"jsonrpc":"2.0","method":"secret.erase","id":2}]'))
call checkContains response~body,'-32601','batch unknown method rejected'
call checkContains response~body,'"result"','batch authorized result returned'
call assert svc~calls,4,'batch invoked only registered method'
policy~permit=.false
response=handler~handle(newRequest('POST','[{"jsonrpc":"2.0","method":"catalog.lookup","id":1},{"jsonrpc":"2.0","method":"catalog.lookup","id":2}]'))
call checkContains response~body,'-32001','batch each operation denied'
call assert svc~calls,4,'no batch side effects on denial'
policy~permit=.true
response=handler~handle(newRequest('POST','[]'))
call checkContains response~body,'-32600','empty batch is invalid JSON-RPC'
response=handler~handle(newRequest('POST','{"jsonrpc":'))
call checkContains response~body,'-32700','malformed JSON does not execute'
call assert svc~calls,4,'malformed JSON no side effects'
/* Batch-count admission is atomic: no earlier authorized operation may run. */
limited = .RpcHttpsJsonGateway~new(coreRegistry,coreDispatcher,policy,4096,2)
limited~registry~registerOperation('catalog.lookup','catalog','lookup')
limited~registry~freeze
response = limited~handle(newRequest('POST','[{"jsonrpc":"2.0","method":"catalog.lookup","id":11},{"jsonrpc":"2.0","method":"catalog.lookup","id":12},{"jsonrpc":"2.0","method":"catalog.lookup","id":13}]'))
call assert response~status,413,'three operations exceed batch ceiling of two'
call checkContains response~body,'batch operation limit','oversize batch reports limit'
call assert svc~calls,4,'oversize batch caused zero service effects'
response = limited~handle(newRequest('POST','[{"jsonrpc":"2.0","method":"catalog.lookup","id":11},{"jsonrpc":"2.0","method":"catalog.lookup","id":12}]'))
call assert response~status,200,'two operations accepted at limit'
call assert svc~calls,6,'exact batch ceiling executes both operations'
response = limited~handle(newRequest('POST','{"jsonrpc":"2.0","method":"catalog.lookup","id":14}'))
call assert response~status,200,'single operation unaffected by batch cap'
call assert svc~calls,7,'single accepted operation invoked'
response = limited~handle(newRequest('POST','{"jsonrpc":'))
call checkContains response~body,'-32700','malformed JSON remains JSON-RPC parse error'
call assert svc~calls,7,'malformed request has no side effects'
response = limited~handle(newRequest('POST','[]'))
call checkContains response~body,'-32600','empty array still handled by JSON-RPC'
call assert svc~calls,7,'empty batch has no side effects'
policy~authenticated=.false
response = limited~handle(newRequest('POST','[{"jsonrpc":"2.0","method":"catalog.lookup","id":11},{"jsonrpc":"2.0","method":"catalog.lookup","id":12},{"jsonrpc":"2.0","method":"catalog.lookup","id":13}]'))
call assert response~status,401,'unauthenticated request denied before batch parsing'
call assert svc~calls,7,'authentication denial does not run operations'
policy~authenticated=.true
call testFrozenRegistration handler~registry
say 'PASS' checks 'RPC HTTPS gateway native ooRexx registered-object and policy checks'
exit 0

newRequest:
  use strict arg method, body, tls='TLSv1.3', withContext=.true, requestId='test-request-id', peer='127.0.0.1'
  headers=.Directory~new
  headers['content-type']='application/json'
  r=.HttpRequest~new(method,'/rpc','/rpc','','HTTP/1.1',headers,body,.false,peer,tls,'cipher',1)
  if withContext then r~attachContext(.HttpExchangeContext~new(requestId,r))
  return r
assert:
  use arg observed,expected,label
  checks += 1
  if observed \== expected then do
    say 'FAIL' label 'expected' expected 'got' observed
    exit 1
  end
  return
checkContains:
  use arg haystack,needle,label
  checks += 1
  if pos(needle,haystack)==0 then do
    say 'FAIL' label
    exit 1
  end
  return
testFrozenRegistration:
  use arg registry
  signal on syntax name blocked
  registry~registerOperation('unpublished','catalog','lookup')
  say 'FAIL frozen public operation registry accepted a new operation'
  exit 1
blocked:
  say 'Expected registry freeze rejection' rc sigl condition('C') condition('D')
  signal off syntax
  checks += 1
  return
::class TestService
::attribute calls get
::method init
  expose calls
  calls=0
::method lookup
  expose calls
  use strict arg params,context
  calls += 1
  return .JsonString~new('ok')
::class TestAuthority
::attribute identity
::attribute authenticated
::attribute permit
::attribute authorizedCount get
::attribute misbound
::attribute faultLogin
::attribute faultAccess
::method init
  expose identity authenticated permit authorizedCount misbound faultLogin faultAccess
  identity='test-fixture:verified-subject'
  authenticated=.true
  permit=.true
  authorizedCount=0
  misbound=.false
  faultLogin=.false
  faultAccess=.false
::method authenticate
  expose identity authenticated misbound faultLogin
  use strict arg request,exchange
  if faultLogin then raise syntax 93.900 additional('test authentication authority failed')
  if \authenticated then return .nil
  if misbound \== .false then return .TestStaleIdentity~new(misbound)
  return .RpcHttpsIdentityAttestation~new(identity,request)
::method authorizeOperation
  expose permit authorizedCount faultAccess
  use strict arg principal,service,operation,exchange
  authorizedCount += 1
  if faultAccess then raise syntax 93.900 additional('test authorization authority failed')
  return permit
::class TestStaleIdentity subclass RpcHttpsIdentityAttestation
::method init
  expose identityId requestId peerAddress tlsGeneration
  use strict arg defect
  identityId='bad'
  requestId='test-request-id'
  peerAddress='127.0.0.1'
  tlsGeneration=1
  select
    when defect == 'peer' then peerAddress='203.0.113.10'
    when defect == 'generation' then tlsGeneration=2
    otherwise requestId='not-current-request'
  end
/* Regression: only import gateway. Dependencies are its responsibility. */
::requires 'RpcHttpsJsonGateway.cls'
