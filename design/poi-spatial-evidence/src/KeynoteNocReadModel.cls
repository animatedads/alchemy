/* Qualification-only native collector read model.
 * No production authority, browser clock, role tables or media access.
 * A trusted host supplies the fixture collector and clock interval.
 */
::class KeynoteNocReadModel public
::method init
  expose noc
  use strict arg collector,sites,links
  if \collector~isA(.InstrumentationCollector) then raise syntax 93.900 array('InstrumentationCollector required')
  if \sites~isA(.Array) | \links~isA(.Array) then raise syntax 93.900 array('Catalogue arrays required')
  if sites~items > 500 | links~items > 2000 then raise syntax 93.900 array('Qualification catalogue exceeds bounds')
  ids = .directory~new
  do site over sites
    if site['deploymentAuthority'] \== 'QUALIFICATION_FIXTURE' then raise syntax 93.900 array('Fixture catalogue required')
    id = site['id']
    if id == .nil | id == '' then raise syntax 93.900 array('Missing site identity')
    if ids~hasIndex(id) then raise syntax 93.900 array('Duplicate site identity')
    ids[id] = .true
  end
  noc = .Wire3DInstrumentationNoc~new(collector,.InstrumentationCodec~copyValue(sites),.InstrumentationCodec~copyValue(links))
  if \collector~subscribe(noc) then raise syntax 93.900 array('Collector subscription failed')
::method project
  expose noc
  use strict arg clock
  numeric digits 30
  if \clock~isA(.TimeClockInterval) then raise syntax 93.900 array('TimeClockInterval required')
  fresh = 30; stale = 120
  lower = .nil
  if clock~authorityState == 'POLICY_AUTHORISED' then lower = clock~lower
  /* Single native projection; use publication evidence attached to each
     assessment, NOT another collector query at the other clock bound. */
  d = noc~projection('',lower,fresh,stale,0,100,50)
  d['evidence'] = 'QUALIFICATION_FIXTURE'
  d['authority'] = 'READ_ONLY_FIXTURE_PROJECTION'
  d['sourceAuthorities'] = .array~of('QUALIFICATION_FIXTURE')
  d['clockLowerPosix'] = clock~lower
  d['clockUpperPosix'] = clock~upper
  d['clockSourceId'] = clock~sourceId
  d['clockAuthorityState'] = clock~authorityState
  d['clockMode'] = 'SYNTHETIC_QUALIFICATION'
  d~remove('freshnessPosixSeconds')
  d['freshnessAuthority'] = 'SINGLE_TIME_SERVICE_INTERVAL'
  d['freshWithinSeconds'] = fresh
  d['staleAfterSeconds'] = stale
  d['metricAggregation'] = 'LATEST_REPORTED_SAMPLES_NOT_ATOMIC'
  do centre over d['centres']
    worst = ''
    stamps = .directory~new
    do service over centre['services']
      a = self~freshness(service['freshness'],clock,fresh,stale)
      service['freshness'] = a
      service['evidence'] = 'QUALIFICATION_FIXTURE'
      worst = self~worse(worst,a['status'])
      stamps[service['observedAt']] = .true
    end
    if worst == '' then worst = 'UNKNOWN'
    if centre['missingExpectedServiceCount'] > 0 then worst = 'UNKNOWN'
    centre['freshness'] = worst
    centre['evidence'] = 'QUALIFICATION_FIXTURE'
    centre['sampleTimestampCount'] = stamps~items
    centre['metricAggregation'] = 'LATEST_REPORTED_SAMPLES_NOT_ATOMIC'
    /* No single current total for differing, missing or incomplete
       source observations. Keep the native per-source series intact. */
    if stamps~items \== 1 | stamps~hasIndex('') | centre['missingExpectedServiceCount'] > 0 then do
      centre['metricAggregation'] = 'SUPPRESSED_INCOMPLETE_OR_MIXED_TIMES'
      do field over .array~of('queueDepth','requestRate','inflight','cpuPct','rttMs','networkMbps','memoryResidentBytes','memoryManagedBytes','storageFreeBytes','storageCapacityBytes','progressActive')
        centre[field] = .nil
      end
    end
  end
  return d
::method freshness private
  use strict arg original,clock,fresh,stale
  numeric digits 30
  a = .directory~new
  a['status'] = 'UNKNOWN'
  a['code'] = 'CLOCK_UNVERIFIED'
  if clock~authorityState \== 'POLICY_AUTHORISED' then return a
  if original == .nil then do
    a['code'] = 'NO_PUBLICATION_EVIDENCE'
    return a
  end
  pub = original['publication']
  if pub == .nil then do
    a['code'] = original['code']
    return a
  end
  a['publication'] = pub
  published = pub['published_posix_seconds']
  if published == .nil | \datatype(published,'W') then do
    a['code'] = 'NO_AUTHORITATIVE_PUBLICATION_TIME'
    return a
  end
  lo = clock~lower - published; hi = clock~upper - published
  a['ageLowerSeconds'] = lo; a['ageUpperSeconds'] = hi
  if lo < 0 then do
    a['code'] = 'PUBLICATION_MAY_BE_IN_FUTURE'
    return a
  end
  l = self~category(lo,fresh,stale)
  h = self~category(hi,fresh,stale)
  if l \== h then do
    a['status'] = 'INDETERMINATE'
    a['code'] = 'CLOCK_INTERVAL_CROSSES_THRESHOLD'
  end
  else do
    a['status'] = l
    a['code'] = 'BOUND_AGREEMENT'
  end
  return a
::method category private
  use strict arg age,fresh,stale
  if age <= fresh then return 'FRESH'
  if age <= stale then return 'LATE'
  return 'STALE'
::method worse private
  use strict arg l,r
  order = .array~of('','FRESH','LATE','STALE','INDETERMINATE','UNKNOWN')
  if order~index(r) > order~index(l) then return r
  return l
::requires 'Wire3DInstrumentationNoc.cls'
::requires 'TimeValidityWindow.cls'
