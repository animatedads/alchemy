/* Native replacement candidate for the dev29.25 browser fixture join.
   Only accepts explicitly labelled qualification fixtures. Live NOC must
   use Wire3DInstrumentationNoc over the authorised Instrumentation collector.
   No clock, transport, service-control, or inferred deployment authority. */
::class KeynoteCollectorFixtureProjection public
::method project
  use strict arg input
  if input['schema'] \== 'wire3d.noc.collector-join/0.2' | -
     input['evidence'] \== 'QUALIFICATION_FIXTURE' then
    raise syntax 93.900 array ('Explicit qualification fixture required')
  deployments = input['deployments']
  observations = input['observations']
  if \deployments~isA(.Array) | \observations~isA(.Array) then
    raise syntax 93.900 array ('Arrays required')
  if deployments~items > 5000 | observations~items > 50000 then
    raise syntax 93.900 array ('Fixture exceeds bounds')
  byRef = .directory~new
  byId = .directory~new
  centres = .array~new
  latest = .directory~new
  seen = .directory~new
  mismatches = .array~new
  do d over deployments
    ref = d['semanticRef']; id = d['id']
    if ref == .nil | ref == '' | id == .nil | id == '' then
      raise syntax 93.900 array ('Explicit deployment identity required')
    if byRef~hasIndex(ref) | byId~hasIndex(id) then
      raise syntax 93.900 array ('Duplicate deployment identity')
    if d['deploymentAuthority'] \== 'QUALIFICATION_FIXTURE' then
      raise syntax 93.900 array ('Fixture deployment authority required')
    c = .directory~new
    do key over .array~of('id','name','semanticRef','provider','mu','mi','estateId', -
      'latitude','longitude','coordinateAuthority','deploymentAuthority')
      if d~hasIndex(key) then c[key] = d[key]
    end
    c['health'] = 'UNKNOWN'
    c['freshness'] = 'FIXTURE'
    c['observationState'] = 'UNOBSERVED'
    c['services'] = .array~new
    c['series'] = .array~new
    centres~append(c)
    byRef[ref] = c
    byId[id] = c
  end
  do o over observations
    ref = o['semanticRef']
    if \byRef~hasIndex(ref) then do
      mismatches~append(self~reason(ref,'UNMATCHED_DEPLOYMENT'))
      iterate
    end
    epoch = o['observedPosixSeconds']
    if epoch == .nil | \datatype(epoch,'W') | o['timeAuthority'] \== 'SYNTHETIC_RESOLVED_INSTANT' then do
      mismatches~append(self~reason(ref,'UNRESOLVED_TIME'))
      iterate
    end
    epoch = epoch + 0
    key = length(ref)':'ref':'epoch
    if seen~hasIndex(key) then raise syntax 93.900 array ('Ambiguous equal-time observation')
    seen[key] = .true
    if latest~hasIndex(ref) then do
      prior = latest[ref]
      if epoch < prior['observedPosixSeconds'] then iterate
    end
    latest[ref] = o
  end
  do ref over latest~allIndexes
    o = latest[ref]
    c = byRef[ref]
    c['observationState'] = 'OBSERVED_FIXTURE'
    c['observedPosixSeconds'] = o['observedPosixSeconds']
    c['timeAuthority'] = o['timeAuthority']
    c['observationAuthority'] = 'QUALIFICATION_FIXTURE'
    if o~hasIndex('health') then c['health'] = o['health']
    values = o['metrics']
    if values \== .nil then do key over .array~of('cpuPct','networkMbps','queueDepth','rttMs')
      if values~hasIndex(key) then c[key] = values[key]
    end
  end
  p = .directory~new
  p['schema'] = 'wire3d.world-noc/0.3'
  p['evidence'] = 'QUALIFICATION_FIXTURE'
  p['authority'] = 'READ_ONLY_FIXTURE_PROJECTION'
  p['centres'] = centres
  p['unmatched'] = mismatches
  /* The bounded fixture join does not own or manufacture topology/events. */
  p['links'] = .array~new
  p['operationalRelationships'] = .array~new
  p['operationalEvents'] = .array~new
  p['operationalCorrelations'] = .array~new
  return p
::method reason private
  use strict arg ref, explanation
  d = .directory~new
  d['semanticRef'] = ref
  d['reason'] = explanation
  return d
