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
/* text hashed). v0.48: SHA-256 is crypto.cls (oorexx_crypto_v0.8.6); a    */
/* program calls bostonFastCrypto() first so that it runs on OpenSSL       */
/* through Foreign Runtime, with crypto's native ooRexx as the fallover. E03 is local to its reading; outside it, an entity is      */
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
::requires 'crypto.cls'
::requires 'boston_crypto.cls'

::class BostonReading public
::method module_version class
  return "0.113"
::method module_lastChanged class
  return "2027-01-01"
::method module_version
  return "0.113"
::method module_lastChanged
  return "2027-01-01"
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
  /* the compiled vocabulary's SHA-256 (v0.48; a checksum in v0.47) */
  if reader~vocabFp == '' then reader~vocabFp = vocabularySha256(reader~dataDir)
  rdr['vocabulary'] = reader~vocabFp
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
  id = 'sha256:'.SHA256~new(idSource)~digest~lower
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
    if p['HASPERF'] == 1 then if p['MODAL'] \== '' then d['perfect'] = .json~true      /* "could have won" (v0.87) */
    if p~hasIndex('USEDTO') then d['formerly'] = .json~true      /* "used to live in London" (v0.108) */
    if p~hasIndex('EACH') then d['eachOther'] = .json~true      /* each of them does it to the others (v0.111) */
    if p~hasIndex('BEENTO') then d['been'] = .json~true      /* "has been to Paris": was there, not said to be there now (v0.88) */
    if p~hasIndex('COULD') then d['modalWord'] = 'could'      /* v0.85 */
    if p~hasIndex('HAVETO') then d['modalWord'] = p['HAVETO'] 'to'      /* "had to leave" (v0.111) */
    if p['ASPECT'] \== '' then d['aspect'] = self~ref(p['ASPECT'])
    if reader~stillSo(p) then d['perfect'] = .json~true      /* still so: "has lived here for ten years" (v0.111) */
    if p['PROG'] == 1 then d['underWay'] = .json~true   /* "was baking" (v0.77) */
    if p~hasIndex('LINE') then d['line'] = p['LINE']
    roles = .Directory~new
    do rn over p['ROLES']~allIndexes
      v = p['ROLES'][rn]
      /* a clause held as a proposition: its id (v0.46) */
      if v~isInstanceOf(.Directory) then if v~hasIndex('ID') then v = v['ID']
      if \v~isInstanceOf(.String) then iterate
      if v == '' then iterate
      /* "six feet tall": a foot that measures is not the end of a leg (v0.91) */
      if rn == 'counted' then if v~left(6) == 'KINDS:' then if p['ROLES']~hasIndex('measure') | p['ROLES']~hasIndex('by') then do
        ph = reader~lex~phrasalFor(v~substr(7), '*unit')
        if ph \== .nil then v = 'KINDS:'ph['CONCEPT']
      end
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
    if p~hasIndex('SUBJTO') then d['toOf'] = 'subject'      /* v0.87: "your trip to Paris was" */
    if p~hasIndex('ASKSROLE') then d['asksRole'] = p['ASKSROLE']      /* v0.86: the role the answer fills */
    if p~hasIndex('ASKSOF') then d['asksOf'] = self~ref(p['ASKSOF'])
    /* v0.74: "Only the green match lit the stove": the subject is the only
       one that does it. The say-back does not say "only"; this field does. */
    if p['ONLY'] == 1 then d['only'] = .json~true
    /* v0.76: "If Kim ate two acorns."; "eight acorns in total" */
    if p~hasIndex('PRESENT') then d['tense'] = 'present'     /* absent: past (v0.79) */
    if p~hasIndex('SUPPOSED') then d['supposed'] = .json~true
    if p~hasIndex('GIVEN') then d['given'] = self~refList(p['GIVEN']~makeString('L', ' '))   /* "If X, Y": Y, given X (v0.78) */
    /* v0.79: "After X, Y": Y's link is after, linked to X */
    if p~hasIndex('DESCRIBES') then d['describes'] = self~ref1(p['DESCRIBES'])     /* "a site that charges money" (v0.80) */
    if p~hasIndex('SCALE') then d['scale'] = self~ref1(p['SCALE'])      /* taller: tall (v0.92) */
    if p~hasIndex('ASBEFORE') then d['asBefore'] = self~ref1(p['ASBEFORE'])      /* "Then Tom did": the deed of that statement (v0.94) */
    /* v0.94: a pronoun that agrees with more than one thing: the others */
    if p~hasIndex('ALSOFITS') then do
      cl = .Array~new
      do cw over p['ALSOFITS']
        if p['ROLES']~hasIndex(cw[1]) then if p['ROLES'][cw[1]] \== cw[3] then iterate
        cd = .Directory~new
        cd['role'] = cw[1]
        cd['word'] = cw[2]
        cd['also'] = self~refList(cw[4])
        cl~append(cd)
      end
      if cl~items > 0 then d['alsoFits'] = cl
    end
    if p~hasIndex('MORE') then d['more'] = p['MORE']            /* more or less careful (v0.81) */
    if p~hasIndex('HEDGE') then d['hedge'] = p['HEDGE']         /* perhaps, probably, reportedly: supposed, not told (v0.81) */
    if p~hasIndex('CHOICE') then d['choice'] = .json~true       /* "tea or milk": one of them (v0.82) */
    if p~hasIndex('NOSUBJ') then d['none'] = .json~true         /* "no dog ran" */
    if p~hasIndex('WHICH') then d['which'] = p['GAP']         /* says which: "the food that I had" (v0.84) */
    if p~hasIndex('WH') then d['open'] = p['WH']                /* "if Tom ran", "what you think" */
    if p['SUPPOSED'] == 'asked' | p~hasIndex('ASKED') then d['asked'] = .json~true
    if p~hasIndex('LINK') then do
      d['link'] = p['LINK']
      d['linked'] = self~refList(p['LINKED']~makeString('L', ' '))
    end
    if p['TOTAL'] == 1 then d['total'] = .json~true
    if p~hasIndex('WHEN') then d['when'] = self~ref(p['WHEN'])
    if p~hasIndex('NOTQUITE') then d['notQuite'] = p['NOTQUITE']      /* almost, hardly: supposed, not told (v0.90) */
    if p~hasIndex('ANOTHER') then d['another'] = .json~true          /* "another question" (v0.90) */
    if p~hasIndex('PASSED') then d['passedOver'] = p['PASSED']   /* "already" (v0.77) */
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
    /* v0.71: which one of a numbered series, "the second school" is 2 */
    if datatype(e~ordval, 'W') then d['ordinal'] = e~ordval
    if e~plural == 1 then d['plural'] = .json~true
    /* v0.73: what is left; a share (1 of 3) or a number (amount) of a whole */
    if e~remaining == 1 then d['remaining'] = .json~true
    /* v0.78: "the rest"; "18 more", of the kind of an earlier thing */
    if e~restOf == 1 then d['rest'] = .json~true
    if e~fullName \== '' then d['fullName'] = e~fullName     /* v0.79 */
    if e~unnamed \== '' then d['unnamed'] = e~unnamed      /* "I recommend her" (v0.81) */
    if e~demo \== '' then d['demo'] = e~demo      /* this, that: pointed at (v0.80) */
    if e~person \== '' then d['person'] = e~person    /* writer, reader, we (v0.79) */
    if e~kindFrom \== '' then d['kindFrom'] = self~ref(e~kindFrom)
    if e~share == '' then if e~shareWords \== '' then d['some'] = e~shareWords
    if e~share \== '' then do
      sh = .Directory~new
      sh['part'] = e~share~word(1) + 0
      sh['of'] = e~share~word(2) + 0
      d['share'] = sh
    end
    if e~ofWhole \== '' then d['of'] = self~ref(e~ofWhole)
    if e~hypo == 1 then d['hypothetical'] = .json~true
    do f over .array~of('owner', 'partOf', 'loc', 'holder', 'home', 'relation', 'relOf', 'locInfer')
      v = e~send(f)
      if v \== '' then do
        if f == 'locInfer' then d['locInferredFrom'] = self~ref(v)
        else d[f] = self~ref(v)
      end
    end
    if e~members \== '' then d['members'] = self~refList(e~members)
    if e~choice == 1 then d['choice'] = .json~true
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
  /* v0.79: the reader checks itself. A word of a line that was read, and
     that is neither said back in some form nor listed as passed over, is
     listed as lost: the reading is not the whole of the line. */
  do ld over lines
    if \ld~hasIndex('read') | ld~hasIndex('unread') then iterate
    ls = self~lostWords(reader, ld)
    if ls~items > 0 then ld['lost'] = ls
  end
  tree['lines'] = lines
  /* v0.71: words taken as kinds under the unknownKinds switch; the key is
     there whenever the switch was on, so an empty list says "none" */
  if reader~unknownKinds then do
    kt = .Array~new
    do kd over reader~kindsTaken
      d = .Directory~new
      d['word'] = kd['WORD']
      d['concept'] = self~ref(kd['CONCEPT'])
      d['line'] = kd['LINE']
      if kd['NEW'] then d['unknown'] = .json~true
      kt~append(d)
    end
    tree['kindsTaken'] = kt
  end
  /* v0.92: senses chosen by what an adjective is said of */
  sc = reader~chosenSenses
  if sc~items > 0 then do
    sa = .Array~new
    do k over sc~allIndexes~sort
      d = .Directory~new
      d['chosen'] = self~ref(k)
      d['first'] = self~ref(sc[k])
      sa~append(d)
    end
    tree['senses'] = sa
  end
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
::method lostWords
  use arg reader, ld
  lex = reader~lex
  have = .StringTable~new
  do r over ld['read']
    p = reader~props[r['ref']~id]
    do w over reader~tokens(r['said']~changeStr('"', ' '))
      have[w] = 1
      if w~pos('-') > 0 then do hw over w~translate(' ', '-')~subWords      /* "10-gallon" (v0.82) */
        have[hw] = 1
      end
    end
  end
  if have~hasIndex('anything') then have['thing'] = 1
  if have~hasIndex('another') then have['else'] = 1
  do pid over reader~order
    p = reader~props[pid]
    if p['LINE'] \== ld['line'] then iterate
    if p~hasIndex('OTHERWORDS') then do w over p['OTHERWORDS']~subWords      /* v0.111: "is Kim's", said "Kim owns" */
      have[w] = 1
    end
    if p~hasIndex('PASSED') then do w over p['PASSED']~makeString('L', ' ')~subWords
      have[w] = 1
    end
  end
  do eid over reader~ents~allIndexes
    e = reader~ents[eid]
    if e~fullName \== '' then if have~hasIndex(e~name~word(1)) then do w over e~fullName~subWords
      have[w] = 1
    end
  end
  /* what the things of the line are: "all the operating systems", said back
     "MacOS and Linux", has lost nothing */
  cset = ''
  do pid over reader~props~allIndexes
    p = reader~props[pid]
    if p['LINE'] \== ld['line'] then iterate
    if p['EVENT'] \== .nil then cset = cset p['EVENT'] lex~cs~parent(p['EVENT'])     /* "seen", said back "saw" */
    do v over p['ROLES']~allItems
      if \v~isA(.String) then iterate
      do x over v~translate('  ', '@:')~subWords
        if \reader~ents~hasIndex(x) then do
          cset = cset x      /* a kind: "every operating system" */
          iterate
        end
        do m over (x reader~ents[x]~members)~subWords
          if reader~ents~hasIndex(m) then cset = cset reader~ents[m]~concept reader~ents[m]~attrs
        end
      end
    end
  end
  out = .Array~new
  toks = reader~tokens(ld['text']~changeStr('"', ' '))
  do i = 1 to toks~items
    w = toks[i]
    if have~hasIndex(w) then iterate
    if \datatype(w~changeStr('-', '')~changeStr("'", '')~changeStr(',', '')~changeStr('.', ''), 'A') then iterate
    if wordpos(w, 'am is are was were be been being have has had having do does did not no none nothing anything everyone everybody going never of to how why if that as so and or but also too the a an this these those there here then than it he she they we you i me him her us them his its their my your our mine who what which when where while for in on at by from with into onto will would can could may might shall should must get let each every both all any some') > 0 then iterate
    if lex~find(toks, i, 'noun verb adj adv num') == .nil then if lex~entries~hasIndex(w) then iterate
    v = lex~wordNum(w)      /* "ten", said back "10 years old" (v0.113) */
    if v \== '' then if have~hasIndex(v) then iterate
    ok = .false
    do c over lex~candidates(toks, i)
      if c['LEN'] \= 1 then iterate
      e = c['E']
      do k over .Array~of('N/'e['CONCEPT']'/sg', 'N/'e['CONCEPT']'/pl', 'A/'e['CONCEPT'], 'NUM/'e['CONCEPT'], 'V/'e['CONCEPT']'/base', 'V/'e['CONCEPT']'/past', 'V/'e['CONCEPT']'/past/pp', 'V/'e['CONCEPT']'/pres3', 'V/'e['CONCEPT']'/ing', 'ADV/'e['CONCEPT'])
        b = lex~label(k)
        if b \== '' then do x over b~subWords
          if have~hasIndex(x) then ok = .true
        end
      end
      if ok then leave
    end
    if \ok then do s = max(1, i - 2) to i while \ok
      do c over lex~candidates(toks, s)
        if s + c['LEN'] <= i then iterate      /* does not reach this word */
        do x over cset~subWords
          if x == c['E']['CONCEPT'] then ok = .true
          else if lex~cs \== .nil then if lex~cs~isa(x, c['E']['CONCEPT']) then ok = .true
        end
      end
    end
    if \ok then out~append(w)
  end
  return out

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
  if t~left(2) == 'D:' then do      /* how much of the next one: very, quite (v0.83) */
    d = .Directory~new
    d['degree'] = t~substr(3)
    return d
  end
  if t~left(2) == 'W:' then do      /* the word itself: first, revised (v0.81) */
    d = .Directory~new
    d['word'] = t~substr(3)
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
  /* v0.50: a reference JSON cannot carry exactly is refused, not mangled */
  do e over .array~of(l~from, l~to)
    if e~isInstanceOf(.ExternalRef) then if \e~roundTrips then return .false
  end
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
      /* v0.50 (ChatGPT, REQ-00008721): where both keys are given both must
         match; a name whose synset differs here is a conflict, never an
         alias for this build's concept */
      if c \== .nil then do
        if \x~hasIndex('oewn') then return c
        if c~oewn == x['oewn'] then return c
        u = .UnknownConcept~new(x['concept'], x['oewn'], 'conflict', c~oewn)
        unknown~append(u)
        return u
      end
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
  return "0.48"
::method module_lastChanged class
  return "2026-12-09"
::method module_version
  return "0.48"
::method module_lastChanged
  return "2026-12-09"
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
  return "0.50"
::method module_lastChanged class
  return "2026-12-09"
::method module_version
  return "0.50"
::method module_lastChanged
  return "2026-12-09"
::attribute id get
::attribute oewn get
/* "unknown": the build has no concept of that name; "conflict" (v0.50): it
   has one, but with another OEWN synset, so the name is not taken as it */
::attribute reason get
/* for a conflict, the synset the build's concept of that name has */
::attribute buildOewn get
::method init
  expose id oewn reason buildOewn
  use arg id, oewn = '', reason = 'unknown', buildOewn = ''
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
  return "0.50"
::method module_lastChanged class
  return "2026-12-09"
::method module_version
  return "0.50"
::method module_lastChanged
  return "2026-12-09"
::constant KINDS "wikidata wikipedia"
::attribute kind get
::attribute id get
::attribute fields get
/* JSON types (v0.50, ChatGPT, REQ-00008721): json.cls writes a plain
   numeric Rexx string as a number, so "001" became 1. Values keep the type
   json.cls gave them when read (.JsonString for a JSON string); a value
   built in Rexx is a .JsonString, except a canonical whole number under a
   key in NUMERIC, which stays a number. */
::constant NUMERIC "pageid revision"
::method init
  expose kind id fields
  use arg kind, d
  fields = .Directory~new
  if d~isInstanceOf(.String) then do
    id = .ExternalRef~typed('', d)
    return
  end
  id = .ExternalRef~typed('', d[kind])
  do k over d~allIndexes
    if k \== kind then fields[k] = .ExternalRef~typed(k, d[k])
  end
::method typed class
  use arg key, v
  if \v~isInstanceOf(.String) then return v
  if v~isA(.JsonString) then return v
  if wordpos(key, .ExternalRef~NUMERIC) > 0 then if datatype(v, 'W') then if v == v + 0 then return v
  return .JsonString~new(v)
/* .false when a value cannot come back from JSON exactly: json.cls passes a
   literal \uXXXX through unescaped by design and reads it back as the
   character (its notes, lines 67 to 76). Links with such a reference are
   refused (v0.50). */
::method roundTrips
  expose id fields
  if .ExternalRef~hasEscape(id) then return .false
  do k over fields~allIndexes
    if .ExternalRef~hasEscape(fields[k]) then return .false
  end
  return .true
::method hasEscape class
  use arg v
  if \v~isInstanceOf(.String) then return .false
  p = v~pos('5c'x'u')
  do while p > 0
    if verify(v~substr(p + 2, 4), '0123456789abcdefABCDEF') = 0 & v~length >= p + 5 then return .true
    p = v~pos('5c'x'u', p + 1)
  end
  return .false
::method field
  expose fields
  use arg k
  return fields[k]
::method string
  expose kind id
  return kind':'id
::method makeJson
  expose kind id fields
  t = '{'.json~toJson(.JsonString~new(kind))':'.json~toJson(id)
  ks = fields~allIndexes~sort
  do k over ks
    t = t','.json~toJson(.JsonString~new(k))':'.json~toJson(fields[k])
  end
  return t'}'

/* a claim that joins two references (v0.47): "denotes" (a reading's entity
   is this thing in the world) or "matches" (a Wikidata class is this
   concept), or another kind its author names. status is candidate or
   accepted; by names who made the claim. Boston keeps links and does not
   reason with them. */
::class BostonLink public
::method module_version class
  return "0.50"
::method module_lastChanged class
  return "2026-12-09"
::method module_version
  return "0.50"
::method module_lastChanged
  return "2026-12-09"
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
    if wordpos(k, 'link from to by status score') = 0 then l~extra[k] = .ExternalRef~typed(k, d[k])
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
  t = '{"link":'.json~toJson(.JsonString~new(link))',"from":'from~makeJson',"to":'to~makeJson
  t = t',"by":'.json~toJson(.JsonString~new(by))',"status":'.json~toJson(.JsonString~new(status))
  if score \== '' then t = t',"score":'score
  ks = extra~allIndexes~sort
  do k over ks
    t = t','.json~toJson(.JsonString~new(k))':'.json~toJson(extra[k])
  end
  return t'}'

/* SHA-256 of the compiled vocabulary (v0.48): each .words file by name,
   length and bytes, in one digest */
::routine vocabularySha256
  use arg dir
  buf = .MutableBuffer~new
  do f over .array~of('concepts.words', 'lexicon.words', 'rules.words')
    s = .Stream~new(dir'/'f)
    if s~open('read') \= 'READY:' then do
      buf~append(f, ' -', '0A'x)
      iterate
    end
    t = s~charIn(1, s~chars)
    s~close
    buf~append(f, ' ', t~length, '0A'x, t)
  end
  return .SHA256~new(buf~string)~digest~lower

