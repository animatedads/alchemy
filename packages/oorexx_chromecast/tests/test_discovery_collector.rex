call main
exit 0
main:
  collector=.CastDiscoveryCollector~new
  svc='_googlecast._tcp.local'
  inst='Study TV._googlecast._tcp.local'
  host='study.local'
  ptr=.MdnsRecord~new(svc,.MdnsRecordType~PTR,1,120,inst)
  discoveredServices=collector~ingestMessage(single(ptr))
  call assert discoveredServices~items=0,'PTR alone is not a complete service'
  sd=.directory~new
  sd['priority']=0; sd['weight']=0; sd['port']=8009; sd['target']=host
  srv=.MdnsRecord~new(inst,.MdnsRecordType~SRV,1,120,sd)
  discoveredServices=collector~ingestMessage(single(srv))
  call assert discoveredServices~items=1,'SRV completes named service'
  call assert discoveredServices[1]~host=host,'target preserved'
  txt=.directory~new; txt['fn']='Study TV'; txt['md']='Chromecast'
  discoveredServices=collector~ingestMessage(single(.MdnsRecord~new(inst,.MdnsRecordType~TXT,1,120,txt)))
  call assert discoveredServices[1]~friendlyName='Study TV','late TXT merged'
  addr='c0a80164'x
  discoveredServices=collector~ingestMessage(single(.MdnsRecord~new(host,.MdnsRecordType~A,1,120,'192.168.1.100',addr)))
  call assert discoveredServices[1]~primaryAddress='192.168.1.100','late IPv4 merged'
  call assert collector~recordCount=4,'four unique records'
  collector~ingestMessage(single(.MdnsRecord~new(host,.MdnsRecordType~A,1,120,'192.168.1.100',addr)))
  call assert collector~recordCount=4,'duplicate coalesced'
  discoveredServices=collector~ingestMessage(single(.MdnsRecord~new(inst,.MdnsRecordType~SRV,1,0,sd)))
  call assert discoveredServices~items=0,'goodbye SRV removes service'
  collector~reset
  call assert collector~recordCount=0,'reset discards unaged records'
  say 'PASS Chromecast split-response discovery collector'
  return
single:
  use strict arg record
  a=.array~of(record); empty=.array~new
  return .MdnsMessage~new(0,0,empty,a,empty,empty)
assert:
  use strict arg ok, reason
  if \ok then do
    say 'FAIL' reason
    exit 1
  end
  return
::requires '../src/CastDiscoveryCollector.cls'
