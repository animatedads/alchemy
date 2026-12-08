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
/* v0.47: a reading has an id, "sha256:<hex>", the SHA-256 of what was      */
/* given to the Reader and the build that read it (~idSource gives the     */
/* text hashed). E03 is local to its reading; outside it, an entity is      */
/* {"entity":"E03","reading":"sha256:..."} (BostonRef~fullJson). A          */
/* reference to a thing in the world is an ExternalRef, {"wikidata":"Q1"}   */
/* or {"wikipedia":"enwiki","pageid":N,"revision":R,...}; a claim that      */
/* joins two references is a BostonLink ("denotes", "matches"), kept under  */
/* "links". Boston keeps both through the JSON exactly; it does not reason  */
/* with them.                                                               */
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
  return "0.47"
::method module_lastChanged class
  return "2026-12-08"
::method module_version
  return "0.47"
::method module_lastChanged
  return "2026-12-08"
::constant SCHEMA "alchemy.bostoncrab.reading/1"
::attribute tree get
::attribute reader get
::attribute unknown get
::attribute id get
::attribute idSource get

/* from a Reader that has read; findingTexts: the findings in English, in
   the order of rd~findings (read_story renders them), or .nil */
::method init
  expose tree reader unknown id idSource
  use arg reader, findingTexts = .nil, sourceFile = ''
  unknown = .Array~new
  id = ''
  idSource = ''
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
  /* the build (v0.47): every class that reads, reasons or says, with its
     version, and the compiled vocabulary's fingerprint */
  b = ''
  do c over .array~of(.ConceptStore, .Concept, .Lexicon, .Entity, .Rule, .Reader, .StoryRules, .Realiser, .BostonReading)
    b = b c~id'='c~module_version
  end
  rdr['build'] = b~strip
  rdr['vocabulary'] = reader~vocabulary
  tree['reader'] = rdr
  /* the reading's id: SHA-256 of the schema, the build and every input,
     one per line. The same inputs on the same build give the same entity
     and proposition numbers, so {"entity":"E03","reading":id} never
     changes its meaning */
  idSource = .MutableBuffer~new
  idSource~append(self~SCHEMA, '0A'x, rdr['build'], '0A'x, rdr['vocabulary'], '0A'x)
  do x over reader~inputs
    idSource~append(x, '0A'x)
  end
  idSource = idSource~string
  id = 'sha256:'readingSha256(idSource)
  tree['id'] = id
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
  expose reader id
  use arg t
  cs = reader~cs
  if t~left(1) == 'E' then if datatype(t~substr(2), 'W') then return .BostonRef~new('entity', t, id)
  if t~left(1) == 'P' then if datatype(t~substr(2), 'W') then return .BostonRef~new('proposition', t, id)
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
  expose tree id
  /* entities and propositions of this reading are written short, {"entity":
     "E03"}; those of another reading carry it (v0.47) */
  old = .BostonRef~writing
  .BostonRef~writing = id
  signal on syntax name restore
  text = .json~toJson(tree, .true)
  .BostonRef~writing = old
  return text
restore:
  .BostonRef~writing = old
  raise propagate

/* the claims that join references (v0.47), in the order added */
::method links
  expose tree
  if \tree~hasIndex('links') then return .Array~new
  return tree['links']~copy

/* add a BostonLink; .false for anything else */
::method addLink
  expose tree
  use arg l
  if \l~isInstanceOf(.BostonLink) then return .false
  if \tree~hasIndex('links') then tree['links'] = .Array~new
  tree['links']~append(l)
  return .true

/* a Reading from its JSON, on any Reader of a build: concepts become this
   build's Concept objects by name; a name this build does not know stays
   an UnknownConcept, listed in ~unknown, never aliased to another */
::method fromJson class
  use arg text, reader
  r = self~new(.nil)
  r~setFrom(.json~fromJson(text), reader)
  return r

::method setFrom
  expose tree reader unknown id
  use arg raw, reader
  id = ''
  if raw~isInstanceOf(.Directory) then if raw~hasIndex('id') then id = raw['id']
  tree = self~revive(raw)

::method revive private
  expose reader unknown id
  use arg x
  if x~isInstanceOf(.Directory) then do
    keys = x~allIndexes
    /* an entity or proposition, of this reading or (with "reading") of
       another; a thing in the world; a claim joining two (v0.47) */
    do kind over .array~of('entity', 'proposition')
      if \x~hasIndex(kind) then iterate
      if \x[kind]~isInstanceOf(.String) then iterate
      if x~items = 1 then return .BostonRef~new(kind, x[kind], id)
      if x~items = 2 then if x~hasIndex('reading') then return .BostonRef~new(kind, x[kind], x['reading'])
    end
    do kind over .ExternalRef~KINDS~subWords
      if x~hasIndex(kind) then if x[kind]~isInstanceOf(.String) then if \x~hasIndex('link') then return .ExternalRef~new(kind, x)
    end
    if x~hasIndex('link') then if x~hasIndex('from') then if x~hasIndex('to') then do
      d = .Directory~new
      do k over keys
        d[k] = self~revive(x[k])
      end
      l = .BostonLink~fromDirectory(d)
      if l \== .nil then return l
      return d
    end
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
    if sd~hasIndex('refers') then do
      sg~putMetadata('REFERS', self~idOf(sd['refers']))
      /* E03 means something only in its reading (v0.47) */
      if sd['refers']~isInstanceOf(.BostonRef) then if sd['refers']~reading \== '' then
        sg~putMetadata('READING', sd['refers']~reading)
    end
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
  return "0.47"
::method module_lastChanged class
  return "2026-12-08"
::method module_version
  return "0.47"
::method module_lastChanged
  return "2026-12-08"
::attribute kind get
::attribute id get
::attribute reading get
/* the reading being written (BostonReading~toJson sets it): its own
   entities and propositions are written short */
::attribute writing class
::method init
  expose kind id reading
  use arg kind, id, reading = ''
  if reading == .nil then reading = ''
::method string
  expose id
  return id
::method makeString
  expose id
  return id
::method makeJson
  expose kind id reading
  w = .BostonRef~writing
  if w == .nil then w = ''
  if reading == '' | reading == w then return '{"'kind'":"'id'"}'
  return self~fullJson
/* the reference as it stands outside its reading (v0.47) */
::method fullJson
  expose kind id reading
  if reading == '' then return '{"'kind'":"'id'"}'
  return '{"'kind'":"'id'","reading":"'reading'"}'

/* a concept name that this build does not know: kept as written */
::class UnknownConcept public
::method module_version class
  return "0.47"
::method module_lastChanged class
  return "2026-12-08"
::method module_version
  return "0.47"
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

/* a thing in the world (v0.47): {"wikidata":"Q42"}, or a source,
   {"wikipedia":"enwiki","pageid":N,"revision":R,"section":"..."}. The first
   key names the kind and holds the id; any other keys (a redirect's
   "resolved", a "revision") are kept as given. Boston does not resolve or
   reason with these; it keeps them exactly. */
::class ExternalRef public
::method module_version class
  return "0.47"
::method module_lastChanged class
  return "2026-12-08"
::method module_version
  return "0.47"
::method module_lastChanged
  return "2026-12-08"
::constant KINDS "wikidata wikipedia"
::attribute kind get
::attribute id get
::attribute fields get
::method init
  expose kind id fields
  use arg kind, d
  fields = .Directory~new
  if d~isInstanceOf(.String) then do
    id = d
    return
  end
  id = d[kind]
  do k over d~allIndexes
    if k \== kind then fields[k] = d[k]
  end
::method field
  expose fields
  use arg k
  return fields[k]
::method string
  expose kind id
  return kind':'id
::method makeJson
  expose kind id fields
  t = '{'.json~toJson(kind)':'.json~toJson(id)
  ks = fields~allIndexes~sort
  do k over ks
    t = t','.json~toJson(k)':'.json~toJson(fields[k])
  end
  return t'}'

/* a claim that joins two references (v0.47): "denotes" (a reading's entity
   is this thing in the world) or "matches" (a Wikidata class is this
   concept), or another kind its author names. status is candidate or
   accepted; by names who made the claim. Boston keeps links and does not
   reason with them. */
::class BostonLink public
::method module_version class
  return "0.47"
::method module_lastChanged class
  return "2026-12-08"
::method module_version
  return "0.47"
::method module_lastChanged
  return "2026-12-08"
::attribute link get
::attribute from get
::attribute to get
::attribute by get
::attribute status get
::attribute score get
::attribute extra get
/* .BostonLink~new(kind, from, to, by, status = 'candidate', score = '') */
::method init
  expose link from to by status score extra
  use arg link, from, to, by, status = 'candidate', score = ''
  extra = .Directory~new
  ok = .BostonLink~valid(link, from, to, by, status, score)
  if ok \== '' then raise syntax 93.900 array('BostonLink:' ok)
/* a Directory read from JSON as a link, or .nil if it is not a valid one */
::method fromDirectory class
  use arg d
  st = 'candidate'
  if d~hasIndex('status') then st = d['status']
  sc = ''
  if d~hasIndex('score') then sc = d['score']
  by = ''
  if d~hasIndex('by') then by = d['by']
  if self~valid(d['link'], d['from'], d['to'], by, st, sc) \== '' then return .nil
  l = self~new(d['link'], d['from'], d['to'], by, st, sc)
  do k over d~allIndexes
    if wordpos(k, 'link from to by status score') = 0 then l~extra[k] = d[k]
  end
  return l
/* '' when valid, else what is wrong */
::method valid class
  use arg link, from, to, by, status, score
  if \link~isInstanceOf(.String) then return 'link must be a word'
  if link == '' | verify(link, 'abcdefghijklmnopqrstuvwxyz-') > 0 then return 'link must be a lower-case word'
  if \.BostonLink~isRef(from) then return 'from must be a reference'
  if \.BostonLink~isRef(to) then return 'to must be a reference'
  if \by~isInstanceOf(.String) then return 'by must name who made the claim'
  if by == '' then return 'by must name who made the claim'
  if wordpos(status, 'candidate accepted') = 0 then return 'status must be candidate or accepted'
  if score \== '' then if \datatype(score, 'N') then return 'score must be a number'
  return ''
::method isRef class
  use arg x
  if x == .nil then return .false
  do c over .array~of(.BostonRef, .ExternalRef, .Concept, .UnknownConcept)
    if x~isInstanceOf(c) then return .true
  end
  return .false
::method makeJson
  expose link from to by status score extra
  t = '{"link":'.json~toJson(link)',"from":'from~makeJson',"to":'to~makeJson
  t = t',"by":'.json~toJson(by)',"status":'.json~toJson(status)
  if score \== '' then t = t',"score":'score
  ks = extra~allIndexes~sort
  do k over ks
    t = t','.json~toJson(k)':'.json~toJson(extra[k])
  end
  return t'}'

/* SHA-256 (FIPS 180-4) of a string, as lower-case hex (v0.47). Words are
   numbers for adding and rotating and 4-byte strings for the logic; about
   50 microseconds a byte, 16 times quicker than the estate's crypto.cls
   in pure Rexx. Checked against sha256sum in tests/check_reading_id.rex. */
::routine readingSha256
  numeric digits 12
  use arg msg
  M = 4294967296
  do n = 0 to 32
    P.n = 2 ** n
  end
  k = '428a2f98 71374491 b5c0fbcf e9b5dba5 3956c25b 59f111f1 923f82a4 ab1c5ed5',
      'd807aa98 12835b01 243185be 550c7dc3 72be5d74 80deb1fe 9bdc06a7 c19bf174',
      'e49b69c1 efbe4786 0fc19dc6 240ca1cc 2de92c6f 4a7484aa 5cb0a9dc 76f988da',
      '983e5152 a831c66d b00327c8 bf597fc7 c6e00bf3 d5a79147 06ca6351 14292967',
      '27b70a85 2e1b2138 4d2c6dfc 53380d13 650a7354 766a0abb 81c2c92e 92722c85',
      'a2bfe8a1 a81a664b c24b8b70 c76c51a3 d192e819 d6990624 f40e3585 106aa070',
      '19a4c116 1e376c08 2748774c 34b0bcb5 391c0cb3 4ed8aa4a 5b9cca4f 682e6ff3',
      '748f82ee 78a5636f 84c87814 8cc70208 90befffa a4506ceb bef9a3f7 c67178f2'
  do i = 0 to 63
    K.i = x2d(word(k, i + 1))
  end
  h = '6a09e667 bb67ae85 3c6ef372 a54ff53a 510e527f 9b05688c 1f83d9ab 5be0cd19'
  do i = 0 to 7
    H.i = x2d(word(h, i + 1))
  end
  len = msg~length
  pad = 64 - ((len + 9) // 64)
  if pad = 64 then pad = 0
  msg = msg || '80'x || '00'x~copies(pad) || d2c(len * 8, 8)
  FF = 'ffffffff'x
  do blk = 1 to msg~length by 64
    do t = 0 to 15
      W.t = c2d(substr(msg, blk + 4 * t, 4))
    end
    do t = 16 to 63
      x = W.[t - 15]
      y = W.[t - 2]
      s0 = c2d(bitxor(bitxor(d2c(x % P.7 + (x // P.7) * P.25, 4), d2c(x % P.18 + (x // P.18) * P.14, 4)), d2c(x % P.3, 4)))
      s1 = c2d(bitxor(bitxor(d2c(y % P.17 + (y // P.17) * P.15, 4), d2c(y % P.19 + (y // P.19) * P.13, 4)), d2c(y % P.10, 4)))
      W.t = (W.[t - 16] + s0 + W.[t - 7] + s1) // M
    end
    a = H.0; b = H.1; c = H.2; d = H.3
    e = H.4; f = H.5; g = H.6; hh = H.7
    As = d2c(a, 4); Bs = d2c(b, 4); Cs = d2c(c, 4)
    Es = d2c(e, 4); Fs = d2c(f, 4); Gs = d2c(g, 4)
    do t = 0 to 63
      S1 = c2d(bitxor(bitxor(d2c(e % P.6 + (e // P.6) * P.26, 4), d2c(e % P.11 + (e // P.11) * P.21, 4)), d2c(e % P.25 + (e // P.25) * P.7, 4)))
      ch = c2d(bitxor(bitand(Es, Fs), bitand(bitxor(Es, FF), Gs)))
      t1 = hh + S1 + ch + K.t + W.t
      S0 = c2d(bitxor(bitxor(d2c(a % P.2 + (a // P.2) * P.30, 4), d2c(a % P.13 + (a // P.13) * P.19, 4)), d2c(a % P.22 + (a // P.22) * P.10, 4)))
      mj = c2d(bitxor(bitxor(bitand(As, Bs), bitand(As, Cs)), bitand(Bs, Cs)))
      hh = g; g = f; f = e; Gs = Fs; Fs = Es
      e = (d + t1) // M; Es = d2c(e, 4)
      d = c; c = b; b = a; Cs = Bs; Bs = As
      a = (t1 + S0 + mj) // M; As = d2c(a, 4)
    end
    H.0 = (H.0 + a) // M; H.1 = (H.1 + b) // M; H.2 = (H.2 + c) // M; H.3 = (H.3 + d) // M
    H.4 = (H.4 + e) // M; H.5 = (H.5 + f) // M; H.6 = (H.6 + g) // M; H.7 = (H.7 + hh) // M
  end
  out = ''
  do i = 0 to 7
    out = out || d2x(H.i, 8)
  end
  return out~lower

::routine readingSha256Public public
  use arg msg
  return readingSha256(msg)
