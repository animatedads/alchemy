/* reading.cls - a Boston Crab reading as objects, and as JSON (v0.43).    */
/* Architecture: Tom Dyer. Code: Claude (Opus 5.5).                        */
/*                                                                          */
/* Tom's rule (7 Dec 2026): data out of a SLAM is rich and object-driven,   */
/* flattened as late as possible; a file reads naturally with the concepts  */
/* embedded. So a Reading holds objects: Concept objects (reader.cls),      */
/* entity and proposition references, and the said-back sentences as       */
/* segments that each keep their entity or concept. The JSON is written     */
/* by the objects themselves (~makeJson, through ooRexx's json.cls) at the  */
/* last moment, and read back into the same objects.                        */
/*                                                                          */
/* In the file a concept is {"concept":"battle","oewn":"00955670-n"}, an    */
/* entity {"entity":"E03"}, a proposition {"proposition":"P05"}. The        */
/* compiled id C.nnnn never appears: it changes between builds.             */
/*                                                                          */
/*   rd~readFile(file)                                                      */
/*   r = .BostonReading~new(rd, findingTexts)   -- texts: optional .Array    */
/*   json = r~toJson                                                        */
/*   r2 = .BostonReading~fromJson(json, rd)     -- any Reader on a build     */
/*   su = r~utterance('P05')    -- a sealed StructuredUtterance (v0.3)      */

::requires 'reader.cls'
::requires 'realiser.cls'
::requires 'json.cls'
::requires 'StructuredUtterance.cls'

::class BostonReading public
::method module_version class
  return "0.46"
::method module_lastChanged class
  return "2026-12-08"
::method module_version
  return "0.46"
::method module_lastChanged
  return "2026-12-08"
::constant SCHEMA "alchemy.bostoncrab.reading/1"
::attribute tree get
::attribute reader get
::attribute unknown get

/* from a Reader that has read; findingTexts: the findings in English, in
   the order of rd~findings (read_story renders them), or .nil */
::method init
  expose tree reader unknown
  use arg reader, findingTexts = .nil, sourceFile = ''
  unknown = .Array~new
  if reader == .nil then do
    tree = .Directory~new
    return
  end
  rz = .Realiser~new(reader)
  rz~marking = .true
  cs = reader~cs
  tree = .Directory~new
  tree['schema'] = self~SCHEMA
  rdr = .Directory~new
  rdr['package'] = 'oorexx_slam_bostoncrab'
  rdr['version'] = .Reader~module_version
  tree['reader'] = rdr
  src = .Directory~new
  src['file'] = sourceFile
  tree['source'] = src
  /* propositions, each with the sentence said back from it. Every
     proposition is here (v0.46): one that is only the content of another
     (what someone said) is marked inside, and has no sentence of its own */
  props = .Directory~new
  said = .Directory~new
  narrated = .StringTable~new
  do pid over reader~order
    narrated[pid] = 1
  end
  do pid over reader~props~allIndexes
    p = reader~props[pid]
    d = .Directory~new
    if \narrated~hasIndex(pid) then d['inside'] = .json~true
    d['act'] = p['ACT']
    if p['EVENT'] \== '' then d['event'] = self~ref(p['EVENT'])
    if p['POL'] == '-' then d['polarity'] = 'not'
    if p['MODAL'] \== '' then d['modal'] = self~ref(p['MODAL'])
    if p['ASPECT'] \== '' then d['aspect'] = self~ref(p['ASPECT'])
    if p~hasIndex('LINE') then d['line'] = p['LINE']
    roles = .Directory~new
    do rn over p['ROLES']~allIndexes
      v = p['ROLES'][rn]
      /* a clause held as a proposition: its id (v0.46) */
      if v~isInstanceOf(.Directory) then if v~hasIndex('ID') then v = v['ID']
      if \v~isInstanceOf(.String) then iterate
      if v == '' then iterate
      roles[rn] = self~ref(v)
    end
    if roles~items > 0 then d['roles'] = roles
    if p~hasIndex('SPEAKER') then if p['SPEAKER'] \== '' then d['speaker'] = self~ref(p['SPEAKER'])
    if p~hasIndex('ADDRESSEE') then if p['ADDRESSEE'] \== '' then d['addressee'] = self~ref(p['ADDRESSEE'])
    /* the rest of what the graph held (v0.46), so nothing is lost when
       graph.words goes: words as plain text, ids as references */
    if p~hasIndex('SVERB') then if p['SVERB'] \== '' then d['speechVerb'] = self~ref(p['SVERB'])
    if p~hasIndex('SOURCE') then if p['SOURCE'] \== '' then d['speechSource'] = self~ref(p['SOURCE'])
    if p~hasIndex('ASKS') then if p['ASKS'] \== '' then d['asks'] = p['ASKS']
    if p~hasIndex('FRAG') then if p['FRAG'] \== '' then d['fragment'] = p['FRAG']
    if p~hasIndex('TIER') then if p['TIER'] \== '' then d['tier'] = p['TIER']
    if p~hasIndex('SECTION') then if p['SECTION'] \== '' then d['section'] = p['SECTION']
    if p~hasIndex('REPORT') then if p['REPORT'] \== '' then d['report'] = p['REPORT']
    if p~hasIndex('COMPANY') then if p['COMPANY'] \== '' then d['companyOf'] = p['COMPANY']
    if p~hasIndex('COUNTED') then if p['COUNTED'] \== '' then d['counted'] = p['COUNTED']
    if p~hasIndex('NOTE') then if p['NOTE'] \== '' then d['note'] = p['NOTE']
    if p~hasIndex('TEXT') then if p['TEXT'] \== '' then d['words'] = p['TEXT']
    props[pid] = d
  end
  /* the sentences said back, in the story's order: the realiser says "a
     brass key" the first time and "the brass key" after (v0.46: they were
     said in the order of the table, so first mentions moved) */
  do pid over reader~order
    p = reader~props[pid]
    d = props[pid]
    s = rz~sentence(p)
    d['said'] = rz~plain(s)
    segs = .Array~new
    do g over rz~segments(s)
      sd = .Directory~new
      sd['text'] = g['TEXT']
      if g['SEP'] \== ' ' then sd['sep'] = g['SEP']
      if g['ENTITY'] \== '' then sd['refers'] = self~ref(g['ENTITY'])
      if g['CONCEPT'] \== '' then sd['concept'] = self~ref(g['CONCEPT'])
      if g['WITHIN'] \== '' then do
        w = .Array~new
        do e over g['WITHIN']~subWords
          w~append(self~ref(e))
        end
        sd['within'] = w
      end
      segs~append(sd)
    end
    d['segments'] = segs
    said[pid] = d
  end
  tree['propositions'] = props
  /* entities */
  ents = .Directory~new
  do eid over reader~ents~allIndexes
    e = reader~ents[eid]
    d = .Directory~new
    if e~concept \== '' then d['concept'] = self~ref(e~concept)
    if e~name \== '' then d['name'] = e~name
    if e~attrs \== '' then d['attrs'] = self~refList(e~attrs)
    if e~amount \== '' then d['amount'] = self~ref(e~amount)
    if e~plural == 1 then d['plural'] = .json~true
    if e~hypo == 1 then d['hypothetical'] = .json~true
    do f over .array~of('owner', 'partOf', 'loc', 'holder', 'home', 'relation', 'relOf', 'locInfer')
      v = e~send(f)
      if v \== '' then do
        if f == 'locInfer' then d['locInferredFrom'] = self~ref(v)
        else d[f] = self~ref(v)
      end
    end
    if e~members \== '' then d['members'] = self~refList(e~members)
    ents[eid] = d
  end
  tree['entities'] = ents
  /* the source, line by line, in order: what each line said back, and
     what was not read and why */
  lines = .Array~new
  byLine = .Directory~new
  do k = 1 to reader~lineTexts~last
    if reader~lineTexts[k] == .nil then iterate
    ld = .Directory~new
    ld['line'] = k
    t = reader~lineTexts[k]
    if t~strip~left(1) == '#' then ld['heading'] = t~strip~strip('L', '#')~strip
    else ld['text'] = t
    lines~append(ld)
    byLine[k] = ld
  end
  do pid over reader~order
    p = reader~props[pid]
    if \p~hasIndex('LINE') then iterate
    ld = byLine[p['LINE']]
    if ld == .nil then iterate
    if \ld~hasIndex('read') then ld['read'] = .Array~new
    r = .Directory~new
    r['ref'] = self~ref(pid)
    r['said'] = said[pid]['said']
    ld['read']~append(r)
  end
  do u over reader~unreadAt
    if \u~hasIndex('LINE') then iterate
    ld = byLine[u['LINE']]
    if ld == .nil then iterate
    if \ld~hasIndex('unread') then ld['unread'] = .Array~new
    ld['unread']~append(u['TEXT'])
  end
  tree['lines'] = lines
  /* findings */
  fs = .Array~new
  n = 0
  do fd over reader~findings
    n = n + 1
    d = .Directory~new
    do key over fd~allIndexes
      v = fd[key]
      if v~isInstanceOf(.String) then do
        if v == '' then iterate
        /* words stay words: a finding's own TEXT is the words it is about
           (v0.46: it overwrote the English) */
        if key == 'TEXT' then d['words'] = v
        else if wordpos(key, 'TYPE VERDICT') > 0 then d[key~lower] = v
        else d[key~lower] = self~ref(v)
      end
      else if v~isInstanceOf(.Array) then do
        a = .Array~new
        do x over v
          if x~isInstanceOf(.String) then a~append(self~ref(x))
        end
        d[key~lower] = a
      end
    end
    if findingTexts \== .nil then if findingTexts[n] \== .nil then d['text'] = findingTexts[n]
    fs~append(d)
  end
  tree['findings'] = fs

/* ---- references: a value from the graph as objects --------------------
   E03 -> entity, P05 -> proposition, C.0123 -> Concept,
   C.0122@E08 -> {"via": Concept, "to": entity}, C@CLOCK:540 -> clock,
   EVERY:/KIND:/KINDS:/COUNT:/N: -> their objects, numbers -> numbers,
   several words -> an array, anything else -> the string */
::method ref
  use arg v
  if v~words > 1 then return self~refList(v)
  return self~ref1(v)

::method refList
  use arg v
  a = .Array~new
  do t over v~subWords
    a~append(self~ref1(t))
  end
  return a

::method ref1
  expose reader
  use arg t
  cs = reader~cs
  if t~left(1) == 'E' then if datatype(t~substr(2), 'W') then return .BostonRef~new('entity', t)
  if t~left(1) == 'P' then if datatype(t~substr(2), 'W') then return .BostonRef~new('proposition', t)
  /* a precondition path: agent.loc~C.0020 is, patient.loc!~C.0114 is not
     (v0.46: they went out as text, with the compiled id in them) */
  tp = t~pos('~')
  if tp > 2 then if t~left(tp - 1)~pos('.') > 1 then if verify(t~left(tp - 1), 'abcdefghijklmnopqrstuvwxyz.-!') = 0 then do
    path = t~left(tp - 1)
    d = .Directory~new
    if path~right(1) == '!' then do
      d['path'] = path~left(path~length - 1)
      d['isNot'] = self~ref1(t~substr(tp + 1))
    end
    else do
      d['path'] = path
      d['is'] = self~ref1(t~substr(tp + 1))
    end
    return d
  end
  if t~left(5) == 'NOUN:' then do
    d = .Directory~new
    d['noun'] = self~ref1(t~substr(6))
    return d
  end
  if t~pos('@') > 1 then do
    parse var t c '@' rest
    d = .Directory~new
    d['via'] = self~ref1(c)
    if rest \== '' then d['to'] = self~ref1(rest)
    return d
  end
  if t~left(6) == 'CLOCK:' then do
    d = .Directory~new
    d['clock'] = t~substr(7)
    return d
  end
  do pre over .array~of('EVERY', 'KIND')
    if t~left(pre~length + 1) == pre':' then do
      d = .Directory~new
      d[pre~lower] = self~ref1(t~substr(pre~length + 2))
      return d
    end
  end
  if t~left(6) == 'KINDS:' then do
    d = .Directory~new
    d['kinds'] = self~refList(t~substr(7)~translate('  ', '/+'))
    return d
  end
  if t~left(6) == 'COUNT:' then do
    parse var t 'COUNT:' cc ':' nc ':' nv
    d = .Directory~new
    d['of'] = self~ref1(cc)
    d['number'] = self~ref1(nc)
    d['value'] = nv
    return d
  end
  if t~left(2) == 'N:' then do
    d = .Directory~new
    d['name'] = t~substr(3)~translate(' ', '_')
    return d
  end
  if t~left(2) == 'C.' | t~left(2) == 'X.' then do
    c = cs~conceptById(t)
    if c \== .nil then return c
  end
  return t

/* ---- JSON ------------------------------------------------------------ */
::method toJson
  expose tree
  return .json~toJson(tree, .true)

/* a Reading from its JSON, on any Reader of a build: concepts become this
   build's Concept objects by name; a name this build does not know stays
   an UnknownConcept, listed in ~unknown, never aliased to another */
::method fromJson class
  use arg text, reader
  r = self~new(.nil)
  r~setFrom(.json~fromJson(text), reader)
  return r

::method setFrom
  expose tree reader unknown
  use arg raw, reader
  tree = self~revive(raw)

::method revive private
  expose reader unknown
  use arg x
  if x~isInstanceOf(.Directory) then do
    keys = x~allIndexes
    isRef = .false
    if x~hasIndex('concept') then if x['concept']~isInstanceOf(.String) then
      if x~items = 1 | (x~items = 2 & x~hasIndex('oewn')) then isRef = .true
    if isRef then do
      c = reader~cs~concept(x['concept'])
      if c \== .nil then return c
      u = .UnknownConcept~new(x['concept'], x['oewn'])
      unknown~append(u)
      return u
    end
    if x~items = 1 then if x[keys[1]]~isInstanceOf(.String) then do
      if x~hasIndex('entity') then return .BostonRef~new('entity', x['entity'])
      if x~hasIndex('proposition') then return .BostonRef~new('proposition', x['proposition'])
    end
    d = .Directory~new
    do k over keys
      d[k] = self~revive(x[k])
    end
    return d
  end
  if x~isInstanceOf(.Array) then do
    a = .Array~new
    do y over x
      a~append(self~revive(y))
    end
    return a
  end
  return x

/* ---- the said-back sentence of a proposition as a sealed
   StructuredUtterance (structured_utterance v0.3): one segment per run,
   with metadata REFERS (entity id), CONCEPT and OEWN, WITHIN, and a
   lineage edge to the source line. Built on demand: an utterance is a full
   Alchemy object. Boston cannot judge privacy, so it is UNKNOWN. */
::method utterance
  expose tree
  use arg pid
  props = tree['propositions']
  if props == .nil then return .nil
  d = props[pid]
  if d == .nil then return .nil
  u = .StructuredUtterance~new('BOSTONCRAB:'pid, 'SLAM', 'TEXT')
  n = 0
  do sd over d['segments']
    n = n + 1
    sep = ' '
    if sd~hasIndex('sep') then sep = sd['sep']
    sg = .StructuredUtteranceSegment~new(pid'-'n, sd['text'], 'INFORMATION', 'NONE', 'UNKNOWN', '', 'RETAIN', sep, 100)
    if sd~hasIndex('refers') then sg~putMetadata('REFERS', self~idOf(sd['refers']))
    if sd~hasIndex('concept') then do
      c = sd['concept']
      sg~putMetadata('CONCEPT', c~id)
      if c~oewn \== '' then sg~putMetadata('OEWN', c~oewn)
    end
    if sd~hasIndex('within') then do
      w = ''
      do x over sd['within']
        w = w self~idOf(x)
      end
      sg~putMetadata('WITHIN', w~strip)
    end
    if d~hasIndex('line') then
      sg~addLineage(.UtteranceLineageEdge~new(pid'-'n'-L', 'DERIVED_FROM_EXTERNAL_DATA', 'LINE:'d['line'], 'UNKNOWN', 'UNKNOWN', 'SLAM', 'BOSTONCRAB'))
    r = sg~seal
    if \r~ok then return .nil
    u~addSegment(sg)
  end
  r = u~seal
  if \r~ok then return .nil
  return u

::method idOf private
  use arg x
  if x~isInstanceOf(.BostonRef) then return x~id
  if x~hasMethod('ID') then return x~id
  return x~string

/* an entity or proposition, by id, in the file and in memory */
::class BostonRef public
::method module_version class
  return "0.46"
::method module_lastChanged class
  return "2026-12-08"
::method module_version
  return "0.46"
::method module_lastChanged
  return "2026-12-08"
::attribute kind get
::attribute id get
::method init
  expose kind id
  use arg kind, id
::method string
  expose id
  return id
::method makeString
  expose id
  return id
::method makeJson
  expose kind id
  return '{"'kind'":"'id'"}'

/* a concept name that this build does not know: kept as written */
::class UnknownConcept public
::method module_version class
  return "0.46"
::method module_lastChanged class
  return "2026-12-08"
::method module_version
  return "0.46"
::method module_lastChanged
  return "2026-12-08"
::attribute id get
::attribute oewn get
::method init
  expose id oewn
  use arg id, oewn = ''
  if oewn == .nil then oewn = ''
::method string
  expose id
  return id
::method makeJson
  expose id oewn
  if oewn == '' then return '{"concept":'.json~toJson(id)'}'
  return '{"concept":'.json~toJson(id)',"oewn":'.json~toJson(oewn)'}'
