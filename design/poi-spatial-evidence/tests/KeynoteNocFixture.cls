/* Only synthetic estate identifiers and deliberately fixed test instants. */
::class KeynoteNocFixture public
::method makeModel class
  collector = .InstrumentationCollector~new(20)
  transport = .InstrumentationLocalCollectorTransport~new(.InstrumentationCollectorService~new(collector),'demo-publisher')
  a = self~site('A','demo-a','Google',55.86,-4.25)
  b = self~site('B','demo-b','Azure',45.10,24.37)
  c = self~site('C','demo-c','Independent',35.68,139.69)
  c['services'] = .array~of('instrumentation://fixture/ldap/ldap-c@demo-c')
  d = self~site('D','demo-d','Google',37.77,-122.42)
  link = .directory~new
  link['from']='A'; link['to']='B'; link['kind']='FABRIC'; link['authority']='QUALIFICATION_FIXTURE'
  model = .KeynoteNocReadModel~new(collector,.array~of(a,b,c,d),.array~of(link))
  self~publish(transport,'demo-a','queue-fabric','queue-a','QUEUE_FABRIC',7,'2028-12-01T12:00:00Z',1859284800)
  self~publish(transport,'demo-b','queue-fabric','queue-b','QUEUE_FABRIC',4,'2028-12-01T12:00:00Z',1859284800)
  self~publish(transport,'demo-b','imap','imap-b','IMAP',3,'2028-12-01T12:00:10Z',1859284810)
  self~publish(transport,'demo-c','queue-fabric','queue-c','QUEUE_FABRIC',8,'2028-12-01T12:00:00Z',1859284800)
  return model
::method site class private
  use strict arg id,node,provider,lat,lon
  site=.directory~new
  site['id']=id; site['name']='Synthetic centre 'id; site['semanticRef']='fixture://site/'id
  site['estateId']='fixture'; site['nodeId']=node; site['mi']='MI-'id; site['mu']='MU-DEMO'
  site['provider']=provider; site['latitude']=lat; site['longitude']=lon
  site['coordinateAuthority']='QUALIFICATION_FIXTURE'; site['deploymentAuthority']='QUALIFICATION_FIXTURE'
  return site
::method publish class private
  use strict arg transport,node,service,instance,kind,value,stamp,epoch
  id=.InstrumentationCodec~identity('fixture',service,instance,node,'MI-DEMO',kind)
  emitter=.InstrumentationEmitter~new(id)
  emitter~setHealth(.InstrumentationHealth~HEALTHY)
  reg=.InstrumentationRegistry~new
  reg~register(service,emitter)
  publisher=.InstrumentationPublisher~new(instance,.InstrumentationService~new(reg),transport,'noc')
  if node == 'demo-a' then do
    emitter~gaugeSet(.InstrumentationVocabulary~QUEUE_DEPTH,6,'messages')
    if \publisher~publish('2028-12-01T11:59:50Z',1859284790)~ok then raise syntax 93.900 array('Fixture history rejected')
  end
  emitter~gaugeSet(.InstrumentationVocabulary~QUEUE_DEPTH,value,'messages')
  if \publisher~publish(stamp,epoch)~ok then raise syntax 93.900 array('Fixture publication rejected')
::class KeynoteFixtureClock public
::method init
  expose interval
  use strict arg interval
::method currentInterval
  expose interval
  return interval
::requires 'KeynoteNocReadModel.cls'
