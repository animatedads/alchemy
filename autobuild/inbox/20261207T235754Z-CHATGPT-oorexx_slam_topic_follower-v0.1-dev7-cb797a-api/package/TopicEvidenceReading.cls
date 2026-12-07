/* Explicit, versioned documentary companion using Boston v0.43 Concept
   serialization. This is not the Boston proposition schema, nor a
   Structured Utterance seal. No automatic file writing or permission grant. */
::class TopicEvidenceReading public
::constant SCHEMA 'alchemy.topic-follower.evidence/1'
::attribute tree get
::attribute unknown get
::method init
  expose tree unknown
  use strict arg tree
  unknown = .array~new
::method fromEvidence class
  use strict arg evidence,allowFull = .false
  if \evidence~isA(.TopicUtteranceEvidence) then raise syntax 93.900 array('TopicUtteranceEvidence required')
  if evidence~mode == 'FULL_INTERNAL' & allowFull \== .true then raise syntax 93.900 array('explicit internal documentary export required')
  root = .directory~new
  root['schema'] = self~SCHEMA
  root['mode'] = evidence~mode
  root['skipped'] = evidence~skipped
  if evidence~utterance \== .nil then root['utteranceId'] = evidence~utterance~utteranceId
  entries = .array~new
  ids = .table~new
  do o over evidence~observations
    id = entries~items + 1
    ids[o] = id
    d = .directory~new
    d['id'] = id
    d['text'] = o~string
    d['lemma'] = o~lexeme~lemma
    d['concept'] = o~concept
    ss = .array~new
    do sense over o~senses
      n = .directory~new
      n['concept'] = sense~concept
      n['probability'] = sense~probability
      ss~append(n)
    end
    d['senses'] = ss
    slices = .array~new
    do slice over o~slices
      item = .directory~new
      item['ordinal'] = slice~ordinal
      item['offset'] = slice~offset
      item['length'] = slice~length
      item['observationOffset'] = slice~observationOffset
      slices~append(item)
    end
    d['slices'] = slices
    v = .directory~new
    do node over o~votes~allIndexes
      v[node~id] = o~votes[node]
    end
    d['votes'] = v
    entries~append(d)
  end
  root['observations'] = entries
  segments = .array~new
  do seg over evidence~segments
    d = .directory~new
    d['ordinal'] = seg~ordinal
    if seg~segment \== .nil then d['segmentId'] = seg~segment~segmentId
    d['text'] = seg~string
    d['sep'] = seg~separatorBefore
    a = .array~new
    do o over seg~observations
      a~append(ids[o])
    end
    d['observations'] = a
    d['local'] = self~rankTree(seg~localRanks,ids)
    segments~append(d)
  end
  root['segments'] = segments
  root['local'] = self~rankTree(evidence~localRanks,ids)
  root['document'] = self~rankTree(evidence~documentRanks,ids)
  return self~new(root)
::method rankTree class private
  use strict arg ranks,ids
  out = .directory~new
  do rank over ranks~allItems
    d = .directory~new
    d['state'] = rank~state
    d['support'] = rank~support
    d['weight'] = rank~weight
    a = .array~new
    do o over rank~sources
      if \ids~hasIndex(o) then raise syntax 93.900 array('rank source is not in observation collection')
      a~append(ids[o])
    end
    d['sources'] = a~sort
    out[rank~node~id] = d
  end
  return out
::method toJson
  expose tree
  return .json~toJson(self~wireTree(tree),.true)
/* The estate json.cls intentionally coerces numerical Rexx strings and
   passes literal Unicode escape spellings through. For source text and
   identifiers this would change bytes (e.g. "001" or "\u0041"). Preserve
   those fields as actual JSON strings while leaving native concepts and
   numeric evidence to the common serializer. */
::method wireTree private
  use strict arg item
  if item~isA(.Directory) then do
    out = .directory~new
    do key over item~allIndexes
      v = item[key]
      if wordpos(key~lower,'text lemma sep utteranceid segmentid') > 0 then out[key] = .TopicJsonLiteral~new(v)
      else out[key] = self~wireTree(v)
    end
    return out
  end
  if item~isA(.Array) then do
    a = .array~new
    do v over item
      a~append(self~wireTree(v))
    end
    return a
  end
  return item
::method fromJson class
  use strict arg text,store
  raw = .json~fromJson(text)
  if \raw~isA(.Directory) then raise syntax 93.900 array('evidence must be a JSON object')
  if raw['schema'] \== self~SCHEMA then raise syntax 93.900 array('unknown topic evidence schema')
  if raw['mode'] \== 'FULL_INTERNAL' & raw['mode'] \== 'PUBLIC_ONLY' then raise syntax 93.900 array('unknown evidence mode')
  if \raw['observations']~isA(.Array) | \raw['segments']~isA(.Array) then raise syntax 93.900 array('missing observation or segment array')
  archive = self~new(raw)
  archive~hydrate(store)
  return archive
::method hydrate private
  expose tree unknown
  use strict arg store
  tree = self~revive(tree,store)
::method revive private
  expose unknown
  use strict arg item,store
  if item~isA(.Directory) then do
    if item~hasIndex('concept') & (item~items == 1 | (item~items == 2 & item~hasIndex('oewn'))) then do
      if item['concept']~isA(.String) then do
        name = item['concept']
        sid = item['oewn']
        if sid == .nil then sid = ''
        c = store~concept(name)
        if c \== .nil then do
          /* Name is the Boston canonical key. If both identifiers are
             present, require agreement; never silently alias conflicts. */
          if sid == '' | c~oewn == sid then return c
        end
        c = .UnknownConcept~new(name,sid)
        unknown~append(c)
        return c
      end
    end
    d = .directory~new
    do key over item~allIndexes
      d[key] = self~revive(item[key],store)
    end
    return d
  end
  if item~isA(.Array) then do
    a = .array~new
    do x over item
      a~append(self~revive(x,store))
    end
    return a
  end
  return item
::method observation
  expose tree
  use strict arg id
  if \datatype(id,'W') then return .nil
  if id < 1 | id > tree['observations']~items then return .nil
  o = tree['observations'][id]
  if o['id'] \== id then return .nil
  return o
::method supportingObservations
  use strict arg rank
  a = .array~new
  do id over rank['sources']
    o = self~observation(id)
    if o == .nil then raise syntax 93.900 array('dangling observation reference')
    a~append(o)
  end
  return a

::class TopicJsonLiteral
::method init
  expose value
  use strict arg value
::method makeJson
  expose value
  out = '22'x
  do i = 1 to value~length
    ch = value~substr(i,1)
    select
      when ch == '22'x then out ||= '5c22'x
      when ch == '5c'x then out ||= '5c5c'x
      when ch <= '1f'x then out ||= '5c753030'x || ch~c2x
      otherwise out ||= ch
    end
  end
  return out || '22'x

::requires 'TopicUtteranceBridge.cls'
::requires 'reading.cls'
::requires 'json.cls'
