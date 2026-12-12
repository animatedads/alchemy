/* Architecture: Tom Dyer. Qualification fixture: ChatGPT.
   Synthetic unsigned DNS packet-engine service, NOT a production authority,
   signer, network listener or deployment control interface. */
::class DnsGridProbe public
::method init
  expose snapshots selected
  records=.array~of( -
    'example.test. 6 300 026e73076578616d706c650474657374000561646d696e076578616d706c650474657374000000000100000e1000000258000151800000003c', -
    'example.test. 2 300 026e73076578616d706c65047465737400', -
    'example.test. 15 300 000a046d61696c076578616d706c65047465737400', -
    'example.test. 16 300 0568656c6c6f', -
    'www.example.test. 1 120 c000020a', -
    'www.example.test. 28 120 20010db8000000000000000000000010', -
    'ns.example.test. 1 300 c0000235', -
    'mail.example.test. 1 300 c0000219', -
    'alias.example.test. 5 120 03777777076578616d706c65047465737400', -
    'deep.branch.example.test. 1 300 c000020a')
  primary=.DnsSnapshot~new('example.test.',records)
  records[5]='www.example.test. 1 120 c000020b'
  standby=.DnsSnapshot~new('example.test.',records)
  snapshots=.array~of(primary,standby)
  selected='1'
::attribute state get
  expose selected
  return selected
::attribute state set
  expose selected
  use strict arg s
  if s\=='1' & s\=='2' then raise syntax 88.900 array('DNS probe invalid state')
  selected=s
::method effects
  use strict arg request
  return 'NONE'
::method handle
  expose snapshots selected
  use strict arg request,world
  parse var request verb mode packet expected extra
  if verb=='SELECT-FIXTURE' & mode=='2' & packet=='' then do
    selected='2'
    return 'FIXTURE 2'
  end
  if verb\=='QUERY' | (mode\=='UDP' & mode\=='TCP') | extra\=='' then raise syntax 88.900 array('DNS probe invalid request')
  if packet=='' | length(packet)//2<>0 | \datatype(packet,'X') then raise syntax 88.900 array('DNS probe invalid packet')
  reply=snapshots[selected]~answer(x2c(packet),mode=='TCP')
  actual='DROP'
  if reply<>.nil then actual=c2x(reply)
  if actual\==translate(expected) then raise syntax 88.900 array('DNS probe byte mismatch',selected,actual,expected)
  return 'WIRE '||actual
::requires 'DnsSnapshot.cls'
