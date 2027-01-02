/* reader.cls - a concept reader. English in, concepts out.                */
/* The reasoning works on concept ids (C.nnnn) and entity ids (Ennn) only. */
/* English exists in the lexicon and nowhere else; glosses are never read  */
/* by the reasoning (the gloss-scramble test proves it).                   */
/* Architecture: Tom Dyer. Code: Claude (Opus 5.5).                        */

::requires 'story_rules.cls'
/* v0.79: the vocabulary a process has parsed, kept by the content of its
   file, so a changed file is parsed again. One of each kind is kept. A
   service that reads a story a request parsed it afresh each time. */
::class VocabHeld
::method module_version class
  return "0.79"
::method module_lastChanged class
  return "2026-12-24"
::method module_version
  return "0.79"
::method module_lastChanged
  return "2026-12-24"
::method init class
  expose texts tables
  texts = .StringTable~new
  tables = .StringTable~new
::method held class
  expose texts tables
  use strict arg kind, text
  if \texts~hasIndex(kind) then return .nil
  if texts[kind] \== text then return .nil
  return tables[kind]
::method hold class
  expose texts tables
  use strict arg kind, text, table
  texts[kind] = text
  tables[kind] = table

::routine vocabText
  use strict arg file
  s = .Stream~new(file)
  if s~open('read') \= 'READY:' then raise syntax 98.900 array('cannot read the vocabulary' file)
  text = ''
  if s~chars > 0 then text = s~charin(1, s~chars)
  s~close
  return text

::class ConceptStore public
/* Boston Crab version and date this class last changed */
::method module_version class
  return "0.110"
::method module_lastChanged class
  return "2027-01-01"
::method module_version
  return "0.110"
::method module_lastChanged
  return "2027-01-01"
::attribute parentOf unguarded
::attribute partOfDef unguarded
::attribute gloss unguarded
::attribute withinDef unguarded
::attribute byName unguarded
::attribute instances unguarded
::attribute lex unguarded
::attribute nextX unguarded
::attribute synsets unguarded
::attribute ilis unguarded

::method init
  expose parentOf partOfDef gloss withinDef byName instances lex nextX synsets synsetOf ilis iliSyn
  use arg file
  synsets   = .nil
  synsetOf  = .nil
  ilis      = .nil
  iliSyn    = .nil
  self~iliFile = ''
  byName    = .StringTable~new
  instances = .StringTable~new
  lex       = .nil
  nextX     = 0
  parentOf  = .StringTable~new
  partOfDef = .StringTable~new
  gloss     = .StringTable~new
  withinDef = .StringTable~new
  /* v0.79: a vocabulary read once in a process is not parsed again; the
     tables are copied, since a text adds to its own (.VocabHeld) */
  text = vocabText(file)
  held = .VocabHeld~held('concepts', text)
  if held \== .nil then do
    byName    = held['byName']~copy
    parentOf  = held['parentOf']~copy
    partOfDef = held['partOfDef']~copy
    gloss     = held['gloss']~copy
    withinDef = held['withinDef']~copy
    return
  end
  do ln over text~makeArray
    if ln~strip == '' then iterate
    parse var ln id '|' g '|' pid '|' defs
    parentOf[id] = pid
    gloss[id] = g
    byName[g~strip] = id
    do while defs \== ''
      parse var defs d ';' defs
      parse var d k '=' v
      if k~strip == 'part-of' then partOfDef[id] = v~strip
      /* the northeast is within the north and within the east */
      if k~strip == 'within' then withinDef[id] = v~strip
    end
  end
  held = .Directory~new
  held['byName']    = byName~copy
  held['parentOf']  = parentOf~copy
  held['partOfDef'] = partOfDef~copy
  held['gloss']     = gloss~copy
  held['withinDef'] = withinDef~copy
  .VocabHeld~hold('concepts', text, held)

/* ---- concept objects (v0.40) -------------------------------------
   The boundary with other programs (Topic Follower) is by the concept's
   source name: a hand concept by its name (say, river-bank), a WordNet
   concept as lemma~synset-pos (engagement~00955670-n). The compiled id
   (C.nnnn) is internal: the gloss-scramble test renumbers it on purpose.
   One Concept instance per concept per store, so == is identity. */

/* the Concept for a source name, or .nil. With a synset map loaded, an
   OEWN synset id also names its concept: "oewn:00955670-n" (battle) */
::method concept
  expose byName synsets iliSyn
  use arg name
  if name~left(5) == 'oewn:' then do
    if synsets == .nil then return .nil
    sid = name~substr(6)
    if \synsets~hasIndex(sid) then return .nil
    name = synsets[sid]
  end
  /* v0.50: an ILI id names a concept too, "ili:i35545" (battle), when
     wordnet/wn_ili.words is loaded; ILI is a candidate join only */
  if name~left(4) == 'ili:' then do
    self~needIli
    if iliSyn == .nil then return .nil
    if \iliSyn~hasIndex(name~substr(5)) then return .nil
    return self~concept('oewn:'iliSyn[name~substr(5)])
  end
  /* a whole number in digits ("12", "3000") is a concept under number,
     made when first asked for (v0.55): the number words are concepts, and
     a text may write any number. Its name is the digits, so it is the
     same concept in every build and a reading that names it reads back. */
  if \byName~hasIndex(name) then if self~isNumeral(name) then return self~extend(name, 'number')
  if \byName~hasIndex(name) then return .nil
  return self~conceptById(byName[name])

/* digits only, no sign, no leading zero, at most 15 */
::method isNumeral
  use arg name
  if name == '' | name~length > 15 then return .false
  /* v0.60: a decimal, "3.5", "0.25": digits, one point, digits */
  if name~countStr('.') = 1 then do
    parse var name whole '.' frac
    if whole == '' | frac == '' then return .false
    if verify(whole || frac, '0123456789') > 0 then return .false
    if whole~length > 1 then if whole~left(1) == '0' then return .false
    return .true
  end
  if verify(name, '0123456789') > 0 then return .false
  if name~length > 1 then if name~left(1) == '0' then return .false
  return .true

/* wordnet/wn_ili.words (synset|ili, "#" lines are provenance), from Open
   English WordNet 2025 by wordnet/build_ili.rex (v0.50). A synset with no
   line has no ILI. */
::attribute iliFile unguarded      /* read when an ILI is first asked for (v0.79) */
::method needIli
  expose ilis iliFile
  if ilis \== .nil | iliFile == '' then return
  self~loadIliMap(iliFile)

::method loadIliMap
  expose ilis iliSyn
  use arg file
  ilis = .StringTable~new
  iliSyn = .StringTable~new
  s = .Stream~new(file)
  if s~open('read') \= 'READY:' then return .false
  do while s~lines > 0
    ln = s~linein
    if ln~left(1) == '#' then iterate
    parse var ln sid '|' ili
    if sid~strip == '' | ili~strip == '' then iterate
    ilis[sid~strip] = ili~strip
    iliSyn[ili~strip] = sid~strip
  end
  s~close
  return .true

/* the ILI id of a concept name, through its OEWN synset, or '' (v0.50) */
::method iliOf
  expose ilis
  use arg name
  self~needIli
  if ilis == .nil then return ''
  sid = self~synsetOf(name)
  if sid == '' then return ''
  if \ilis~hasIndex(sid) then return ''
  return ilis[sid]

/* wordnet/wn_map.words (synset|name): which concept each OEWN synset
   was imported as. A name, once given, is never changed by the import. */
::method loadSynsetMap
  expose synsets synsetOf
  use arg file
  synsets = .StringTable~new
  synsetOf = .StringTable~new
  if \SysFileExists(file) then return .false
  text = vocabText(file)
  held = .VocabHeld~held('synsets', text)
  if held == .nil then do
    do ln over text~makeArray
      parse var ln sid '|' g
      if sid~strip \== '' then do
        if \synsets~hasIndex(sid~strip) then synsets[sid~strip] = g~strip      /* the first stands (v0.110) */
        synsetOf[g~strip] = sid~strip
      end
    end
    held = .Directory~new~~put(synsets, 'synsets')~~put(synsetOf, 'synsetOf')
    .VocabHeld~hold('synsets', text, held)
  end
  synsets = held['synsets']~copy
  synsetOf = held['synsetOf']~copy
  return .true

/* the OEWN synset a concept name was imported from, or '' (v0.43) */
::method synsetOf
  expose synsetOf
  use arg name
  if synsetOf == .nil then return ''
  if \synsetOf~hasIndex(name) then return ''
  return synsetOf[name]

/* the Concept for a compiled id, or .nil; internal ids only */
::method conceptById
  expose instances parentOf gloss
  use arg cid
  if cid == '' then return .nil
  if instances~hasIndex(cid) then return instances[cid]
  if \gloss~hasIndex(cid) then return .nil
  c = .Concept~new(self, cid, gloss[cid])
  instances[cid] = c
  return c

/* a concept another program coined, under a parent this store knows
   (tf:skirmish under engagement~00955670-n). It lives for this store
   only. Returns its Concept, or .nil if the parent is unknown. */
::method extend
  expose byName parentOf gloss nextX
  use arg name, parentName
  if byName~hasIndex(name) then return self~concept(name)
  if \byName~hasIndex(parentName) then return .nil
  nextX = nextX + 1
  cid = 'X.'||nextX
  parentOf[cid] = byName[parentName]
  gloss[cid] = name
  byName[name] = cid
  return self~conceptById(cid)

/* the lexicon's word for a compiled id: noun, verb, adjective; '' if none */
::method wordFor
  expose lex
  use arg cid
  if lex == .nil then return ''
  do key over .array~of('N/'cid'/sg', 'V/'cid'/base', 'V/'cid'/past', 'A/'cid, 'N/'cid'/pl')
    w = lex~label(key)
    if w \== '' then return w
  end
  return ''

/* true if concept id is, or descends from, concept anc */
::method isa
  expose parentOf
  use arg id, anc
  if id == '' then return .false
  cur = id
  do 64
    if cur == anc then return .true
    if \parentOf~hasIndex(cur) then return .false
    cur = parentOf[cur]
    if cur == '' then return .false
  end
  return .false

/* the values a value falls within: northeast -> north east */
::method within
  expose withinDef
  use arg id
  if withinDef~hasIndex(id) then return withinDef[id]
  return ''

::method parent
  expose parentOf
  use arg id
  if parentOf~hasIndex(id) then return parentOf[id]
  return ''

::method wholeOf
  expose partOfDef
  use arg id
  if partOfDef~hasIndex(id) then return partOfDef[id]
  return ''

/* a nose is part of an animal because a body part is: the slot inherited.
   Used only to identify a seen part with its owner ("It was Molly") */
::method wholeOfKind
  expose partOfDef
  use arg id
  do 40 while id \== ''
    if partOfDef~hasIndex(id) then return partOfDef[id]
    id = self~parent(id)
  end
  return ''


/* A concept as an object (v0.40). ~id is the source name, stable across
   builds, and ~string is the same name, for SAY and concatenation
   ("battle", "river-bank"); ~word is the lexicon's word for it ("bank"). */
::class Concept public
::method module_version class
  return "0.50"
::method module_lastChanged class
  return "2026-12-09"
::method module_version
  return "0.50"
::method module_lastChanged
  return "2026-12-09"
::attribute id get
::attribute cid get
::attribute store get

::method init
  expose store cid id
  use arg store, cid, id

/* the source name: the same as ~id */
::method gloss
  expose id
  return id

::method string
  expose id
  return id

/* the lexicon's word for this concept; the name if it has none */
::method word
  expose store cid id
  w = store~wordFor(cid)
  if w == '' then return id
  return w

::method makeString
  return self~string

/* the OEWN synset this concept was imported from, or '' (a hand concept) */
::method oewn
  expose store id
  return store~synsetOf(id)

/* the Interlingual Index id, or '' (v0.50): a candidate join to other
   wordnets and Wikidata, never proof of the same meaning on its own */
::method ili
  expose store id
  return store~iliOf(id)

/* in a file: {"concept":"battle","oewn":"00955670-n"} (v0.43) */
::method makeJson
  expose id
  sid = self~oewn
  q = '"'||id~changeStr('\', '\\')~changeStr('"', '\"')||'"'
  if sid == '' then return '{"concept":'q'}'
  return '{"concept":'q',"oewn":"'sid'"}'

::method parent
  expose store cid
  return store~conceptById(store~parent(cid))

::method wholeOf
  expose store cid
  return store~conceptById(store~wholeOf(cid))

/* other: a Concept, a source name, or any object that answers ~id.
   Given a class, this is Object's isA ("c~isA(.Concept)" still works). */
::method isA
  expose store cid
  use arg other
  if other == .nil then return .false
  if other~isInstanceOf(.Class) then forward class (super)
  if other~isInstanceOf(.Concept) then oc = other
  else if other~isInstanceOf(.String) then oc = store~concept(other)
  else oc = store~concept(other~id)
  if oc == .nil then return .false
  return store~isa(cid, oc~cid)

::class Lexicon public
/* v0.60: verb forms that are only participles, never a simple past
   ("the work done", "the town seen from the hill"); forms that are also a
   past (shone, struck, sunk, shrunk) are not listed. The reader does not
   read a clause led by one with no auxiliary as finite, and the realiser
   never says one as a simple past. */
::method ppOnly
  return "been done gone seen taken shown fallen hidden eaten given written spoken broken chosen driven forgotten frozen ridden risen stolen sworn torn worn known grown thrown flown drawn blown begun sung rung swum"
/* v0.77: -ing words that say what something is like, not what it is
   doing, when nothing follows them: "was missing", "was boring" */
::method ingStates
  return "missing boring exciting interesting amusing charming willing unwilling loving caring annoying surprising confusing tiring lacking outstanding living promising demanding relaxing shocking frightening disappointing embarrassing satisfying inviting"
/* v0.70: comparatives in a comparison by a difference ("eight pounds
   lighter than Jim"), by which way the difference runs. Lists here, not
   lexicon lines: a hand lexicon line takes the word from the WordNet
   import, and "lower" and "more" are other words too. */
::method cmpMore
  return "more taller older heavier longer farther further bigger larger higher faster wider deeper"
/* v0.74: the adjectives of a measure, "12 years old", "five metres long" */
::method pastIsBase
  return "cost"
::method measureAdj
  return "old long tall high wide deep thick late early"
::method cmpFewer
  return "less fewer lighter shorter younger smaller lower slower narrower"

/* v0.68: participles that are the base form, for the passive "was run" */
::method ppBase
  return "run come become overcome put cut hit set let shut hurt read cast cost split spread"
/* Boston Crab version and date this class last changed */
::method module_version class
  return "0.121"
::method module_lastChanged class
  return "2027-01-02"
::method module_version
  return "0.121"
::method module_lastChanged
  return "2027-01-02"
::attribute entries unguarded
::attribute maxLen unguarded
::attribute phrasal unguarded
::attribute reverse unguarded
::attribute nameConcept unguarded
::attribute clockConcept unguarded
::attribute genderClass unguarded
::attribute placeConcept unguarded
::attribute buildingConcept unguarded
::attribute slotConcepts unguarded
::attribute obs unguarded
::attribute cs unguarded

::method init
  expose entries maxLen phrasal reverse nameConcept clockConcept genderClass placeConcept buildingConcept slotConcepts obs cs numVal noForm own
  noForm = .nil
  own = .nil
  use arg file
  obs = .nil
  cs = .nil
  numVal = .nil
  entries = .StringTable~new
  phrasal = .StringTable~new
  reverse = .StringTable~new
  maxLen = 1
  nameConcept = ''
  genderClass = .StringTable~new
  placeConcept = ''
  buildingConcept = ''
  slotConcepts = ''
  text = vocabText(file)
  held = .VocabHeld~held('lexicon', text)
  if held \== .nil then do
    entries         = held['entries']~copy
    phrasal         = held['phrasal']~copy
    reverse         = held['reverse']~copy
    genderClass     = held['genderClass']~copy
    maxLen          = held['maxLen']
    nameConcept     = held['nameConcept']
    clockConcept    = held['clockConcept']
    placeConcept    = held['placeConcept']
    buildingConcept = held['buildingConcept']
    slotConcepts    = held['slotConcepts']
    return
  end
  /* the same features are the same table: nothing changes one once made,
     a changed word is a copy (v0.79) */
  featsOf = .StringTable~new
  do ln over text~makeArray
    if ln~strip == '' then iterate
    parse var ln label '|' pos '|' cid '|' feats
    e = .Directory~new
    e['LABEL'] = label
    e['POS'] = pos
    if cid == '-' then cid = ''
    e['CONCEPT'] = cid
    f = featsOf[feats]
    if f == .nil then do
      f = .StringTable~new
      featsOf[feats] = f
      do while feats \== ''
        parse var feats kv ';' feats
        parse var kv k '=' v
        if k~strip \== '' then f[k~strip] = v~strip
      end
    end
    e['FEATS'] = f
    if pos == 'name' then do
      nameConcept = cid
      iterate
    end
    if pos == 'clock' then do
      clockConcept = cid
      iterate
    end
    if pos == 'placeclass' then placeConcept = cid
    if pos == 'slotclass' then slotConcepts = (slotConcepts cid)~strip
    if pos == 'buildingclass' then buildingConcept = cid
    if pos == 'genderclass' then do
      if genderClass~hasIndex(f['gender']) then genderClass[f['gender']] = genderClass[f['gender']] cid
      else genderClass[f['gender']] = cid
      iterate
    end
    if pos == 'sayverb' then do      /* said, never read (v0.83) */
      if \reverse~hasIndex('V/'cid'/'f['form']) then do
        e['POS'] = 'verb'
        call addReverse reverse, e
      end
      iterate
    end
    if pos == 'phrasal' then do
      phrasal[label] = e
      parse var label vid '+' word
      if word~left(5) \== '*undo' & word~left(6) \== '*needs' then reverse['PH/'||cid] = e      /* another deed, not another name (v0.119) */
      iterate
    end
    if \entries~hasIndex(label) then entries[label] = .Array~new
    entries[label]~append(e)
    if words(label) > maxLen then maxLen = words(label)
    /* a Ukrainian word (lang=uk) reads into the concept; the realiser
       still says it in English */
    /* nosay=yes: read the word, never say it ("topmost": say "top", v0.36) */
    if \f~hasIndex('lang') then if \f~hasIndex('nosay') then call addReverse reverse, e
  end
  /* v0.74: a verb whose past is its base form ("the pizza cost ten
     dollars"). The WordNet import brings the base form only, and a hand
     lexicon line would take the whole word, noun and all, from the import. */
  do pbLabel over self~pastIsBase~subWords
    if \entries~hasIndex(pbLabel) then iterate
    pbHas = .false
    pbAdd = .Array~new
    do pbE over entries[pbLabel]
      if pbE['POS'] \== 'verb' then iterate
      if pbE['FEATS']['form'] == 'past' then pbHas = .true
      if pbE['FEATS']['form'] == 'base' then pbAdd~append(pbE)
    end
    if pbHas then iterate
    do pbE over pbAdd
      pbNew = .Directory~new
      pbNew['LABEL'] = pbLabel
      pbNew['POS'] = 'verb'
      pbNew['CONCEPT'] = pbE['CONCEPT']
      pbF = pbE['FEATS']~copy
      pbF['form'] = 'past'
      pbNew['FEATS'] = pbF
      entries[pbLabel]~append(pbNew)
      call addReverse reverse, pbNew
    end
  end
  held = .Directory~new
  held['entries']         = entries~copy
  held['phrasal']         = phrasal~copy
  held['reverse']         = reverse~copy
  held['genderClass']     = genderClass~copy
  held['maxLen']          = maxLen
  held['nameConcept']     = nameConcept
  held['clockConcept']    = clockConcept
  held['placeConcept']    = placeConcept
  held['buildingConcept'] = buildingConcept
  held['slotConcepts']    = slotConcepts
  .VocabHeld~hold('lexicon', text, held)
  return

addReverse: procedure
  use arg reverse, e
  pos = e['POS']
  cid = e['CONCEPT']
  f = e['FEATS']
  key = ''
  select
    /* v0.63: a degree word ("very"), said before an adjective */
    when pos == 'intens' then key = 'I/'||cid
    when pos == 'noun' then do
      num = 'sg'
      if f~hasIndex('num') then num = f['num']
      key = 'N/'||cid||'/'||num
    end
    when pos == 'verb' then do
      key = 'V/'||cid||'/'||f['form']
      if f['num'] == 'pl' then key = key'/pl'
      if f['pp'] == 'yes' then key = key'/pp'
    end
    when pos == 'adj' then key = 'A/'||cid
    when pos == 'prep' then key = 'P/'||f['role']||'/'||cid
    when pos == 'part' then key = 'T/'||cid
    when pos == 'wh' then key = 'WH/'||f['ask']
    when pos == 'aux' then do
      key = 'AUX/'||f['tense']
      if f['perfect'] == 'yes' then key = key'/perf'
    end
    otherwise key = pos~upper||'/'||cid
  end
  if key \== '' then if \reverse~hasIndex(key) then reverse[key] = e['LABEL']
  return

/* a whole number written in digits is a number word (v0.55): "12", and
   "3,000", which the tokeniser keeps whole. The first time one is met it
   gets an entry like a number word's: the concept of the word with that
   value ("3" is three), or else its own concept under number. */
::method numeral
  expose entries reverse cs numVal
  use arg label
  digits = label~changeStr(',', '')
  if cs == .nil then return .false
  if \cs~isNumeral(digits) then return .false
  if numVal == .nil then do
    numVal = .StringTable~new
    do lab over entries~allIndexes
      do e over entries[lab]
        if e['POS'] \== 'num' then iterate
        v = e['FEATS']['val']
        if v \== .nil then if \numVal~hasIndex(v) then numVal[v] = e['CONCEPT']
      end
    end
  end
  cid = numVal[digits]
  if cid == .nil then do
    c = cs~concept(digits)
    if c == .nil then return .false
    cid = c~cid
    numVal[digits] = cid
  end
  e = .Directory~new
  e['LABEL'] = label
  e['POS'] = 'num'
  e['CONCEPT'] = cid
  f = .StringTable~new
  f['val'] = digits
  e['FEATS'] = f
  entries[label] = .Array~of(e)
  if \reverse~hasIndex('NUM/'cid) then reverse['NUM/'cid] = label
  return .true

/* v0.79: a regular form of a word the lexicon holds: "kills", "killed",
   "killing" of "kill", "wobblers" of "wobbler". It gets an entry the first
   time it is met, as a number in digits does. An irregular past is not made
   up here: it is in the lexicon or it is not known. */
::method namesOnly
  expose noForm entries
  use arg caps, low
  if noForm == .nil then noForm = .StringTable~new
  do w over caps~allIndexes
    if \low~hasIndex(w) then if \entries~hasIndex(w) then noForm[w] = 1
  end

::method inflected
  expose entries reverse noForm
  use arg w
  if noForm == .nil then noForm = .StringTable~new
  if noForm~hasIndex(w) then return
  noForm[w] = 1
  n = w~length
  got = .Array~new
  if w~right(1) == 's' then if wordpos(w~right(2), 'ss us is') = 0 then do
    call takeForm w~left(n - 1), 'noun', 'num', 'pl'
    call takeForm w~left(n - 1), 'verb', 'form', 'pres3'
    if got~items = 0 then if w~right(2) == 'es' then do
      call takeForm w~left(n - 2), 'noun', 'num', 'pl'
      call takeForm w~left(n - 2), 'verb', 'form', 'pres3'
    end
    if got~items = 0 then if w~right(3) == 'ies' then do
      call takeForm w~left(n - 3)'y', 'noun', 'num', 'pl'
      call takeForm w~left(n - 3)'y', 'verb', 'form', 'pres3'
    end
  end
  if w~right(2) == 'ed' then do b over self~bases(w~left(n - 2)) while got~items = 0
    call takeForm b, 'verb', 'form', 'past'
  end
  if w~right(3) == 'ing' then if n > 5 then do b over self~bases(w~left(n - 3)) while got~items = 0
    call takeForm b, 'verb', 'form', 'ing'
  end
  if got~items = 0 then return
  entries[w] = got
  return

takeForm:
  use arg tfB, tfPos, tfKey, tfVal
  if \entries~hasIndex(tfB) then return
  do tfE over entries[tfB]
    if tfE['POS'] \== tfPos then iterate
    if tfPos == 'verb' then if tfE['FEATS']['form'] \== 'base' then iterate
    if tfPos == 'noun' then if tfE['FEATS']~hasIndex('num') | tfE['FEATS']~hasIndex('nosay') then iterate
    tfN = .Directory~new
    tfN['LABEL'] = w
    tfN['POS'] = tfPos
    tfN['CONCEPT'] = tfE['CONCEPT']
    tfF = tfE['FEATS']~copy
    tfF[tfKey] = tfVal
    tfN['FEATS'] = tfF
    got~append(tfN)
    if tfPos == 'verb' then tfK = 'V/'tfE['CONCEPT']'/'tfVal
    else tfK = 'N/'tfE['CONCEPT']'/pl'
    if \reverse~hasIndex(tfK) then reverse[tfK] = w
  end
  return

/* what an ending may have been put on: "stopp" stop, "bak" bake, "carri"
   carry; the longest match with a verb of the lexicon wins */
::method bases
  use arg st
  out = .Array~of(st, st'e')
  if st~length > 2 then if st~right(1) == st~substr(st~length - 1, 1) then out~append(st~left(st~length - 1))
  if st~right(1) == 'i' then out~append(st~left(st~length - 1)'y')
  return out

/* v0.71: number words in a row are one number: "ten thousand", "twenty
   five", "two hundred and fifty", "3 hundred". The phrase gets an entry of
   its own, as a numeral does, the first time it is met. "one two" and
   "twenty thirty" are not numbers. */
::method compound
  expose entries maxLen reverse cs
  use arg toks, i
  if i >= toks~items | cs == .nil then return
  /* "a hundred pounds" (v0.117): one hundred. They had cost a pounds */
  one = .false
  if wordpos(toks[i], 'a an') > 0 then one = wordpos(toks[i + 1], 'hundred thousand') > 0
  if \one then if self~wordNum(toks[i]) == '' then return
  total = 0      /* the thousands, once said */
  part = 0       /* what is under the next thousand */
  room = 1000    /* the next word must be under this */
  last = 0
  k = i
  do while k <= toks~items
    w = toks[k]
    if w == 'and' then do
      /* only after hundred or thousand, and before a smaller number */
      if k = i | k = toks~items then leave
      if wordpos(toks[k - 1], 'hundred thousand') = 0 then leave
      v = self~wordNum(toks[k + 1])
      if v == '' then leave
      if v >= 100 | v >= room then leave
      k = k + 1
      iterate
    end
    v = self~wordNum(w)
    if one then if k = i then v = 1
    if v == '' then leave
    select
      when v = 1000 then do
        if part = 0 | total > 0 then leave
        total = part * 1000
        part = 0
        room = 1000
      end
      when v = 100 then do
        if part = 0 | part > 99 then leave
        part = part * 100
        room = 100
      end
      when k = i then do
        part = v
        room = 1
        if v >= 20 then if v < 100 then if v // 10 = 0 then if \datatype(w, 'W') then room = 10
      end
      when v < room & \datatype(w, 'W') then do
        part = part + v
        room = 1
        if v >= 20 then room = 10
      end
      otherwise leave
    end
    last = k
    k = k + 1
  end
  len = last - i + 1
  if len < 2 then return
  label = toks~section(i, len)~makeString('L', ' ')
  if entries~hasIndex(label) then return
  value = total + part
  c = cs~concept(value)
  if c == .nil then return
  e = .Directory~new
  e['LABEL'] = label
  e['POS'] = 'num'
  e['CONCEPT'] = c~cid
  f = .StringTable~new
  f['val'] = value
  e['FEATS'] = f
  entries[label] = .Array~of(e)
  if len > maxLen then maxLen = len
  if \reverse~hasIndex('NUM/'c~cid) then reverse['NUM/'c~cid] = label

/* the value of one number word or whole number in digits, or '' */
::method wordNum
  expose entries
  use arg w
  if datatype(w, 'W') then if verify(w, '0123456789') = 0 then return w + 0
  if \entries~hasIndex(w) then return ''
  do e over entries[w]
    if e['POS'] == 'num' then if datatype(e['FEATS']['val'], 'W') then return e['FEATS']['val']
  end
  return ''

/* all lexicon entries starting at token i, longest first */
::method candidates
  expose entries maxLen obs
  use arg toks, i
  found = .Array~new
  self~compound(toks, i)
  do len = maxLen to 1 by -1
    if i + len - 1 > toks~items then iterate
    label = ''
    tags = ''
    do k = 0 to len - 1
      parse value self~untag(toks[i + k]) with wd tg
      label = label wd
      if tg \== '' then tags = tags tg
    end
    label = label~strip
    if len = 1 then if \entries~hasIndex(label) then do
      if datatype(label~left(1), 'W') then self~numeral(label)
      else if label~length > 3 then if datatype(label, 'L') then self~inflected(label)
    end
    if \entries~hasIndex(label) then iterate
    here = .Array~new
    do e over entries[label]
      ce = e
      if tags \== '' then ce = self~allowed(e, tags)
      if ce == .nil then iterate
      c = .Directory~new
      c['E'] = ce
      c['LEN'] = len
      c['PROB'] = self~probOf(ce, tags)
      /* a likelier sense goes first among entries of the same length */
      at = here~items + 1
      do while at > 1
        if here[at - 1]['PROB'] >= c['PROB'] then leave
        at = at - 1
      end
      if at = 1 then here~insert(c, .nil)
      else here~insert(c, at - 1)
    end
    do c over here
      found~append(c)
    end
  end
  return found

/* ---- observations (v0.40) -----------------------------------------
   A token another program has observed carries a tag: the word, then
   qobs<n>q (engagementqobs3q). obs[tag] holds what it chose: ALLOW, the
   compiled ids it allows; PROB, a probability per id; MATCHED, set when
   an entry agreed. */

/* "engagementqobs3q" -> "engagement qobs3q"; an untagged token -> "word" */
::method untag
  use arg tok
  p = tok~pos('qobs')
  if p <= 1 then return tok
  if tok~right(1) \== 'q' then return tok
  return tok~left(p - 1) tok~substr(p)

/* the token without its tag */
::method bare
  use arg tok
  parse value self~untag(tok) with wd .
  return wd

/* entry e if every tag allows it; a copy carrying the chosen concept when
   the chosen one is narrower (tf:skirmish chosen, engagement in the
   lexicon); .nil if some tag allows none of it */
::method allowed
  expose obs cs
  use arg e, tags
  out = e
  do tg over tags~subWords
    if obs == .nil then return .nil
    if \obs~hasIndex(tg) then iterate
    d = obs[tg]
    ok = .false
    do a over d['ALLOW']
      if cs~isa(e['CONCEPT'], a) then do
        ok = .true
        leave
      end
      if cs~isa(a, e['CONCEPT']) then do
        out = e~copy
        out['CONCEPT'] = a
        ok = .true
        leave
      end
    end
    if \ok then return .nil
    d['MATCHED'] = 1
  end
  return out

/* the probability an observation gave the entry's sense; 0 if none */
::method probOf
  expose obs cs
  use arg e, tags
  if tags == '' then return 0
  best = 0
  do tg over tags~subWords
    if obs == .nil then leave
    if \obs~hasIndex(tg) then iterate
    d = obs[tg]
    do a over d['ALLOW']
      if \cs~isa(e['CONCEPT'], a) then if e['CONCEPT'] \== a then iterate
      pr = d['PROB'][a]
      if pr == .nil then pr = 0
      if pr > best then best = pr
    end
  end
  return best

/* first (longest) entry at token i whose part of speech is in posList */
::method find
  use arg toks, i, posList
  if i > toks~items then return .nil
  do c over self~candidates(toks, i)
    if wordpos(c['E']['POS'], posList) > 0 then return c
  end
  return .nil

::method known
  expose entries
  use arg tok
  return entries~hasIndex(self~bare(tok))

/* v0.71: a noun met in a text, for this Lexicon only */
::method addNoun
  expose entries reverse
  use arg label, cid, num
  e = .Directory~new
  e['LABEL'] = label
  e['POS'] = 'noun'
  e['CONCEPT'] = cid
  f = .StringTable~new
  if num == 'pl' then f['num'] = 'pl'
  e['FEATS'] = f
  if \entries~hasIndex(label) then entries[label] = .Array~new
  /* its own list: the one held is every reader's (v0.79) */
  entries[label] = entries[label]~copy~~append(e)
  if \reverse~hasIndex('N/'cid'/'num) then reverse['N/'cid'/'num] = label

::method phrasalFor
  expose phrasal
  use arg verbId, word
  key = verbId||'+'||word
  if phrasal~hasIndex(key) then return phrasal[key]
  return .nil

/* v0.79: say a thing with the word the text used. A concept has one label in
   the lexicon and many words, so "movie" was said back as "film", "the
   government" as "the authorities", "hesitate" as "waffle". */
::method ownWords
  expose own entries reverse
  use arg reader, text
  own = .StringTable~new
  second = .StringTable~new        /* words the lexicon would not say itself */
  have = .StringTable~new
  do ln over text
    if ln~strip~left(1) == '#' then iterate
    toks = reader~tokens(ln)
    do i = 1 to toks~items
      w = toks[i]
      have[w] = 1
      if \entries~hasIndex(w) then call_ = self~candidates(.Array~of(w), 1)
      if \entries~hasIndex(w) then iterate
      do e over entries[w]
        f = e['FEATS']
        if f~hasIndex('lang') then iterate
        c = e['CONCEPT']
        select
          when e['POS'] == 'noun' then do
            key = 'N/'c'/sg'
            if f~hasIndex('num') then key = 'N/'c'/'f['num']
          end
          when e['POS'] == 'verb' then do
            if f~hasIndex('cop') then iterate
            key = 'V/'c'/'f['form']
            if f['pp'] == 'yes' then key = key'/pp'
          end
          when e['POS'] == 'adj' then key = 'A/'c
          when e['POS'] == 'num' then key = 'NUM/'c
          otherwise iterate
        end
        if f~hasIndex('nosay') then do
          if \second~hasIndex(key) then second[key] = w
        end
        else if \own~hasIndex(key) then own[key] = w
        /* '"Fire!" Kim cried' is a shout, said with her word (v0.90) */
        if e['POS'] == 'verb' then if entries~hasIndex('*weep') then if entries~hasIndex('yelled') then if c == entries['*weep'][1]['CONCEPT'] then do
          key = 'V/'entries['yelled'][1]['CONCEPT']'/'f['form']
          if \own~hasIndex(key) then own[key] = w
        end
      end
    end
  end
  do key over second~allIndexes
    if \own~hasIndex(key) then own[key] = second[key]
  end
  /* the lexicon's own word is kept where the text uses it too: "tree" in a
     text with a tree and an oak */
  do key over own~allIndexes
    if \reverse~hasIndex(key) then iterate
    here = .true
    do x over reverse[key]~subWords
      if \have~hasIndex(x) then here = .false
    end
    if here then own~remove(key)
  end

::method label
  expose reverse own
  use arg key
  if own \== .nil then if own~hasIndex(key) then return own[key]
  if reverse~hasIndex(key) then return reverse[key]
  return ''


::class Entity public
/* Boston Crab version and date this class last changed */
::method module_version class
  return "0.82"
::method module_lastChanged class
  return "2026-12-25"
::method module_version
  return "0.82"
::method module_lastChanged
  return "2026-12-25"
::attribute id unguarded
::attribute concept unguarded
::attribute name unguarded
::attribute attrs unguarded
::attribute loc unguarded
::attribute holder unguarded
::attribute home unguarded
::attribute owner unguarded
::attribute partOf unguarded
::attribute amount unguarded
::attribute plural unguarded
::attribute intro unguarded
::attribute introAttrs unguarded
::attribute gender unguarded
::attribute scenes unguarded
::attribute members unguarded
::attribute status unguarded
::attribute locHist unguarded
::attribute ordinal unguarded
::attribute ordval unguarded
::attribute stale unguarded
::attribute relation unguarded
::attribute locInfer unguarded
::attribute relOf unguarded
::attribute hypo unguarded
/* v0.73: "the remaining acorns", "half of the acorns", "two of the acorns" */
::attribute remaining unguarded
::attribute restOf unguarded     /* "the rest" (v0.78) */
::attribute kindFrom unguarded   /* "18 more": of the kind of this (v0.78) */
::attribute person unguarded     /* writer, reader, we: "I", "you", "we" in a text (v0.79) */
::attribute choice unguarded     /* one of its members, which is not said (v0.82) */
::attribute unnamed unguarded    /* he, she, it, they: nobody the text has named (v0.81) */
::attribute demo unguarded       /* this, that, these, those: pointed at (v0.80) */
::attribute fullName unguarded   /* "jeff sherrar"; name is "jeff" (v0.79) */
::attribute saidLeft unguarded   /* "had four stones left" (v0.77) */
::attribute share unguarded
::attribute shareWords unguarded
::attribute ofWhole unguarded

::method init
  expose id concept name attrs loc holder home owner partOf amount plural intro introAttrs gender scenes members status locHist ordinal ordval stale relation relOf locInfer
  use arg id, concept
  intro = 'def'
  introAttrs = ''
  self~hypo = 0
  self~remaining = 0
  self~saidLeft = 0
  self~fullName = ''
  self~demo = ''
  self~unnamed = ''
  self~choice = 0
  self~person = ''
  self~restOf = 0
  self~kindFrom = ''
  self~share = ''
  self~shareWords = ''
  self~ofWhole = ''
  gender = ''
  scenes = ''
  members = ''
  status = ''
  locHist = ''
  ordinal = ''
  ordval = ''
  stale = 0
  relation = ''
  relOf = ''
  locInfer = ''
  name = ''
  attrs = ''
  loc = ''
  holder = ''
  home = ''
  owner = ''
  partOf = ''
  amount = ''
  plural = .false


::class Rule public
/* Boston Crab version and date this class last changed */
::method module_version class
  return "0.27"
::method module_lastChanged class
  return "2026-12-03"
::method module_version
  return "0.27"
::method module_lastChanged
  return "2026-12-03"
::attribute event unguarded
::attribute pre unguarded
::attribute effects unguarded


::class Reader public
/* Boston Crab version and date this class last changed */
::method module_version class
  return "0.121"
::method module_lastChanged class
  return "2027-01-02"
::method module_version
  return "0.121"
::method module_lastChanged
  return "2027-01-02"
/* the folder holding the compiled vocabulary (concepts.words), found on
   REXX_PATH, or '' (v0.51): for a job that is handed only its data */
::method home class
  f = SysSearchPath('REXX_PATH', 'concepts.words')
  if f == '' then return ''
  return f~left(f~lastPos('/') - 1)
/* everything given to the Reader, in order, as text (v0.47): the lines of
   a story file, cast names, concepts observed, and each observed sentence
   with the concepts chosen for its items. With the build it fixes the
   reading, so a reading's id is a hash of the two (reading.cls). */
::attribute inputs unguarded
::attribute dataDir unguarded
/* the vocabulary's SHA-256, worked out once by reading.cls (v0.48) */
::attribute vocabFp unguarded
::attribute cs unguarded
::attribute counts unguarded
::attribute unreadAt unguarded
::attribute unreadPlaced unguarded
/* while an observed sentence is read (v0.55): every token array the
   tokeniser makes, so a part of a proposition can be traced to its item */
::attribute obsTrack unguarded
::attribute mkRole unguarded
::attribute mkProp unguarded
::attribute mkCount unguarded
::attribute lex unguarded
/* v0.71: .true takes an unknown plural noun after a number ("28 marbles")
   as a new kind, marked unknown and reported. Off by default: in an order
   or a story an unknown word stops the reading. Set it before the text. */
::attribute unknownKinds unguarded
/* what was taken so: Directories WORD, CONCEPT, LINE, NEW */
::attribute kindsTaken unguarded
/* v0.77: "It took Kim ten days to finish the book". Roles: patient, the
   span; content, what was done, with who did it as its agent. "it" is no
   thing. .nil when the parts do not read whole. */
::method itTook
  expose lex
  use arg t, n, k, p
  roles = p['ROLES']
  v = lex~find(t, 2, 'verb')
  i = 3
  who = .nil
  if self~numAt(t, 3) == '' then do
    /* "Frank 30 days": a name, though "frank" is an adjective too */
    if self~isName(t[3]) & self~numAt(t, 4) \== '' then who = self~parseNP(t~section(3, 1), 1)~~put(4, 'NEXT')
    else who = self~parseNP(t, 3)
    if who == .nil then return .nil
    if who['NEXT'] = k then who = .nil    /* "it took a day to ..." */
    else i = who['NEXT']
  end
  if i >= k then return .nil
  span = self~parseNP(t, i)
  if span == .nil then return .nil
  if span['NEXT'] \= k then return .nil
  if \span~hasIndex('CORE') then return .nil
  if span['CORE'] == .nil then return .nil
  if \self~inClass(span['CORE']['CONCEPT'], '*span') then return .nil
  inner = self~newProp('content')
  if who \== .nil then inner['SUBJ'] = who
  inner = self~parseVerbPhrase(t, k + 1, n, inner)
  if inner == .nil then return .nil
  if inner['NOTE'] \== '' then return .nil
  if inner['FORM'] \== 'base' then return .nil
  p['EVENT'] = v['E']['CONCEPT']
  p['FORM'] = v['E']['FEATS']['form']
  p['ITTOOK'] = 1
  roles['patient'] = span
  roles['content'] = inner
  return p

/* v0.77: an adverb that has no place in the reading ("soon", "already",
   "still"): the clause is read without it, and the word is kept, so whoever
   uses the reading can see that it was there */
::method passedOver
  /* v0.83: and it is said back. SLOT is where it goes: mid beside the verb,
     deg before the adjective, obj before the object, end after the object,
     or after the phrases if there are some already, last at the end; none
     for a way of starting ("however,"). HOW holds "slot words". */
  use arg p, t, i, len, slot = 'none'
  if slot == 'end' then do
    slot = 'near'
    do r over p['ROLES']~allIndexes
      if wordpos(r, 'agent holder patient recipient dir result attr kind ident degree') = 0 then slot = 'last'
    end
    /* "just before three", "right on his nose": it goes with the phrase */
    if i + len <= t~items then do
      nextPp = self~parsePP(t, i + len)
      if nextPp \== .nil then if \p['ROLES']~hasIndex(nextPp['ROLE']) then slot = 'pp_'nextPp['ROLE']
    end
  end
  /* "just not worth it" is not "not just worth it" */
  if slot == 'mid' then if p['POL'] \== '-' then slot = 'early'
  if slot \== 'none' then do
    if \p~hasIndex('HOW') then p['HOW'] = .Array~new
    p['HOW']~append(slot self~join(t, i, i + len - 1))
  end
  if \p~hasIndex('PASSED') then p['PASSED'] = .Array~new
  p['PASSED']~append(self~join(t, i, i + len - 1))
  /* "Kim sang as Tom cooked" was "sang that Tom cooked" (v0.90) */
  if t[i] == 'as' then if len = 1 then if p['NOTE'] == '' then p['NOTE'] = 'unread words: as'

/* v0.77: a word or two for when, at token i, said without a preposition:
   its length, or 0 */
::method whenAt
  expose lex
  use arg t, i
  if i > t~items then return 0
  if wordpos(t[i], 'yesterday today tomorrow tonight now initially currently') > 0 then return 1
  /* "the next day", "the following week" (v0.116): not in "missed the next
     day", "was the next day", "until the next day" */
  if t[i] == 'the' then do
    if i + 2 > t~items then return 0
    if wordpos(t[i + 1], 'next following same other') = 0 then return 0
    if i > 1 then if wordpos(t[i - 1], 'is was are were be miss missed misses spend spent spends enjoy enjoyed enjoys waste wasted hate hated love loved') > 0 then return 0
    if i > 1 then if lex~find(t, i - 1, 'prep') \== .nil then if lex~find(t, i - 1, 'part') == .nil then return 0
    if i + 3 <= t~items then if wordpos(t[i + 3], 'of as that') > 0 then return 0
    c = lex~find(t, i, 'adv')
    if c \== .nil then if c['LEN'] = 3 then return 3
    return 0
  end
  if wordpos(t[i], 'last next this that') = 0 then return 0
  c = lex~find(t, i, 'adv')
  if c == .nil then return 0
  if c['LEN'] = 2 then return 2
  return 0

/* v0.117: how many sentences were unread when the last one was read */
::attribute unreadThen unguarded
/* v0.77: a phrase put first is being tried (frontedPhrase) */
::attribute fronting
/* v0.84: the hours the text gives in words ("at six"), by minutes */
::attribute hoursSaid unguarded
/* v0.86: the question being read, or .nil */
::attribute asking unguarded
/* v0.76: inside "If Kim ate two acorns.": supposed, not told */
::attribute coming unguarded       /* a thing the text now brings in, told as "the ... that ..." */
::attribute telling unguarded      /* reading what is told, not an order or a line said */
::attribute supposing unguarded
/* v0.74: set while a clause that did not read is tried once more, with a
   noun that is also a verb taken as the verb ("the pizza costs ...") */
::attribute verbFirst unguarded
::attribute rules unguarded
::attribute ents unguarded
::attribute byName unguarded
::attribute mentions unguarded
::attribute props unguarded
::attribute order unguarded
::attribute findings unguarded
::attribute nextE unguarded
::attribute nextP unguarded
::attribute lastSpeaker unguarded
::attribute unread unguarded
::attribute roleNames unguarded
::attribute ofApart unguarded
::attribute capSeen unguarded
::attribute castNames unguarded
::attribute capMid unguarded
::attribute lastSubj unguarded
::attribute missRef unguarded
::attribute scene unguarded
::attribute prevLineSubj unguarded
::attribute lastAsk unguarded
::attribute subjHist unguarded
::attribute sceneUsed unguarded
::attribute lastOrdConcept unguarded
::attribute remainsCond unguarded
::attribute lastPatient unguarded
::attribute voice unguarded
::attribute reporter unguarded
::attribute pronBlock unguarded
::attribute prevToks unguarded      /* the words of the sentence before, when it was read whole (v0.100) */
::attribute lastWords unguarded     /* the words read in place of the sentence's own, if any */
::attribute didNot unguarded        /* "Tom did not.": the bare did is denied (v0.95) */
::attribute pronAlso unguarded      /* what else the last pronoun could be (v0.94) */
::attribute reasonDoer unguarded    /* who a "because he had ..." most likely tells of (v0.102) */
::attribute orderFrom unguarded
::attribute orderTo unguarded
::attribute orderAddr unguarded
::attribute orderKind unguarded
::attribute numNames unguarded
::attribute spelling unguarded
::attribute orders unguarded
::attribute hiding unguarded
::attribute hidingProp unguarded
::attribute voiceTier unguarded
::attribute party unguarded
::attribute lastPlace unguarded
::attribute context unguarded
::attribute salvSubj unguarded
::attribute lineNo unguarded
::attribute lineTexts unguarded

::method init
  expose cs lex rules ents byName mentions props order findings nextE nextP lastSpeaker unread roleNames capSeen lastSubj scene prevLineSubj lastAsk subjHist sceneUsed lastOrdConcept remainsCond lastPatient voice reporter pronBlock orderFrom orderTo orders hiding hidingProp voiceTier party lastPlace bearers stateOf persons
  use arg dir
  cs  = .ConceptStore~new(dir'/concepts.words')
  lex = .Lexicon~new(dir'/lexicon.words')
  /* concept objects need the words; observations need the hierarchy (v0.40) */
  cs~lex = lex
  lex~cs = cs
  /* OEWN synset ids name concepts when the import's map is at hand */
  /* beside the compiled words, or the package's wordnet folder on REXX_PATH
     (v0.43: a story folder has neither copy) */
  mapFound = ''
  do mapAt over .array~of(dir'/wn_map.words', dir'/wordnet/wn_map.words')
    if SysFileExists(mapAt) then do
      mapFound = mapAt
      leave
    end
  end
  if mapFound == '' then mapFound = SysSearchPath('REXX_PATH', 'wn_map.words')
  if mapFound \== '' then do
    cs~loadSynsetMap(mapFound)
    /* v0.50: ILI ids beside the map, when present */
    iliAt = mapFound~left(mapFound~lastPos('/'))'wn_ili.words'
    if SysFileExists(iliAt) then cs~iliFile = iliAt
  end
  self~context = .Array~new
  self~fronting = .false
  self~unknownKinds = .false
  self~kindsTaken = .Array~new
  self~verbFirst = .false
  self~supposing = .false
  self~telling = .false
  self~coming = .false
  self~salvSubj = ''
  /* which line of the source each reading came from (v0.43) */
  self~lineNo = 0
  self~lineTexts = .Array~new
  self~inputs = .Array~new
  self~dataDir = dir
  self~vocabFp = ''
  remainsCond = ''
  rules = .StringTable~new
  s = .Stream~new(dir'/rules.words')~~open('read')
  do while s~lines > 0
    ln = s~linein
    if ln~strip == '' then iterate
    parse var ln ev '|' pre '|' eff
    r = .Rule~new
    r~event = ev
    r~pre = pre
    r~effects = eff
    rules[ev] = r
    if pre == 'remains-if' then remainsCond = eff
  end
  s~close
  ents = .StringTable~new
  byName = .StringTable~new
  mentions = .Array~new
  props = .StringTable~new
  order = .Array~new
  findings = .Array~new
  bearers = .StringTable~new
  stateOf = .StringTable~new
  self~counts = .StringTable~new
  self~unreadAt = .Array~new
  self~unreadPlaced = 0
  self~obsTrack = .nil
  self~mkRole = ''
  self~mkProp = .nil
  self~mkCount = ''
  nextE = 0
  nextP = 0
  lastSpeaker = ''
  unread = .Array~new
  capSeen = .StringTable~new
  self~castNames = .StringTable~new
  self~capMid = .StringTable~new
  self~numNames = .StringTable~new
  self~spelling = .StringTable~new
  lastSubj = ''
  scene = 1
  prevLineSubj = ''
  lastAsk = ''
  subjHist = ''
  persons = .StringTable~new
  self~twoOf = .StringTable~new
  self~lastKinds = ''
  self~heldRefs = .StringTable~new
  self~hoursSaid = .StringTable~new
  self~asking = .nil
  self~placeNames = .StringTable~new
  sceneUsed = .false
  lastOrdConcept = ''
  lastPatient = ''
  self~unreadThen = 0
  voice = ''
  reporter = ''
  pronBlock = .false
  orderFrom = ''
  orderTo = ''
  orders = .Array~new
  hiding = ''
  hidingProp = ''
  voiceTier = ''
  party = ''
  lastPlace = ''
  self~ofApart = .false
  roleNames = 'agent patient recipient holder instrument at to from path time amount manner source about purpose content dir result kind attr company until before after ident occasion duration for degree than without against place worth like because instead despite since except'

/* ------------------------------------------------------------------ */
/* text handling                                                      */
/* ------------------------------------------------------------------ */
::method tokens
  use arg text
  /* a URL is one token, as written (its case and dots are part of it):
     "Fetch https://sourceforge.net/projects/oorexx/files/." */
  urls = .array~new
  if text~pos('://') > 0 | text~pos('www.') > 0 then do
    t2 = ''
    do w over text~subWords
      if w~pos('://') > 0 | w~left(4)~lower == 'www.' then do
        tail = ''
        do while w~length > 0 & verify(w~right(1), '.,;:!?)»') = 0
          tail = w~right(1) || tail
          w = w~left(w~length - 1)
        end
        urls~append(w)
        w = 'qurlq'urls~items || tail
      end
      t2 = t2 w
    end
    text = t2
  end
  text = self~titleDots(text)
  t = text~changeStr('’', "'")~changeStr('‘', "'")~lower
  /* "3,000": a comma between a digit and three digits is part of the
     number (v0.55; it was read as 3 , 000) */
  if t~pos(',') > 0 then do
    p = t~pos(',')
    do while p > 0
      if p > 1 & p + 3 <= t~length then if datatype(t~substr(p - 1, 1), 'W') then if verify(t~substr(p + 1, 3), '0123456789') = 0 then do
        nx = ' '
        if p + 4 <= t~length then nx = t~substr(p + 4, 1)
        if verify(nx, '0123456789') > 0 then t = t~left(p - 1)'qcommaq't~substr(p + 1)
      end
      p = t~pos(',', p + 1)
    end
  end
  /* Cyrillic capitals, byte by byte (lower only knows A-Z) */
  if t~pos('D0'x) > 0 | t~pos('D2'x) > 0 then t = cyrLower(t)
  /* «» mark the words of a radio message; the heading says who speaks */
  t = t~changeStr('«', ' ')~changeStr('»', ' ')
  /* "5.1": a dot between digits is part of the number */
  if t~pos('.') > 0 then do
    p = t~pos('.')
    do while p > 0
      if p > 1 & p < t~length then if datatype(t~substr(p - 1, 1), 'W') & datatype(t~substr(p + 1, 1), 'W') then t = t~left(p - 1)'qdotq't~substr(p + 1)
      p = t~pos('.', p + 1)
    end
  end
  /* "the Shared Memory Space—a shimmering pool": a dash written between
     two words is read as a comma (v0.39). A dash with spaces round it stays
     (the Ukrainian copula: "ваша зона — circular quay"), and a hyphen
     ("crystal-clear") stays in the word. */
  t = t~changeStr(' — ', ' qmdashq ')~changeStr(' – ', ' qndashq ')
  t = t~changeStr('—', ' , ')~changeStr('–', ' , ')
  t = t~changeStr('qmdashq', '—')~changeStr('qndashq', '–')
  t = t~changeStr(',', ' , ')~changeStr('.', ' . ')~changeStr('!', ' ! ')~changeStr('?', ' ? ')
  t = t~changeStr('qdotq', '.')~changeStr('qcommaq', ',')
  if t~pos("'") > 0 | t~pos(' to be ') > 0 then t = self~uncontract(t)
  /* v0.80: "has nothing to eat" has no thing to eat */
  t = t~changeStr(' nothing ', ' no thing ')~changeStr(' & ', ' and ')~changeStr(' half way ', ' halfway ')
  t = t~changeStr(' cannot ', ' can not ')      /* v0.113 */
  if t~pos(' to nobody ') = 0 then t = t~changeStr(' nobody ', ' no person ')~changeStr(' no one ', ' no person ')
  /* "a 2 year old dog" (v0.81): one word for how old; it was "a year old" */
  if t~pos(' old ') > 0 then do u over 'year month week day'~subWords
    do forever
      at = t~pos(' 'u 'old ')
      if at < 3 then leave
      nw = t~left(at - 1)~subWord(words(t~left(at - 1)))
      if \datatype(nw, 'W') then leave
      if words(t~substr(at)) < 4 then leave
      if wordpos(t~substr(at)~word(3), '. , and but') > 0 then leave
      t = t~left(at - 1 - nw~length)||nw'-'u'-old 't~substr(at + u~length + 6)
    end
  end
  t = t~changeStr(" n't ", ' not ')~changeStr(' was able to ', ' could ')~changeStr(' were able to ', ' could ')~changeStr(' is able to ', ' can ')~changeStr(' are able to ', ' can ')   /* v0.78 */
  /* v0.79: "plenty of dentists", "lots of", "a lot of": many */
  t = t~changeStr(' plenty of ', ' many ')~changeStr(' lots of ', ' many ')~changeStr(' a lot of ', ' many ')
  t = t~changeStr(' t - shirt', ' t-shirt')   /* v0.78 */
  /* "has got a car" has one; "got a car" came by it (v0.116) */
  if t~pos(' got ') > 0 then do
    t = t~changeStr(' has not got ', ' does not have ')~changeStr(' have not got ', ' do not have ')
    do w over .Array~of('a', 'an', 'the', 'no', 'some', 'two', 'three', 'four', 'five', 'six', 'ten', 'many', 'my', 'his', 'her', 'its', 'our', 'their', 'your')
      t = t~changeStr(' has got' w' ', ' has' w' ')~changeStr(' have got' w' ', ' have' w' ')
    end
  end
  t = t~changeStr('%', ' percent ')~changeStr(' per cent', ' percent')   /* v0.77 */
  t = t~changeStr('(', ' ( ')~changeStr(')', ' ) ')~changeStr(';', ' ; ')
  toks = .Array~new
  do w over t~subWords
    /* a bullet */
    if w == '*' then iterate
    /* "Alpha:" a speaker or address label (3:10 stays a time) */
    if w~length > 1 then if w~right(1) == ':' then do
      toks~append(w~left(w~length - 1))
      toks~append(':')
      iterate
    end
    /* "6:00am", "7:15pm": the time and its mark, as "3:15 pm" (v0.30) */
    if w~length > 5 then if wordpos(w~right(2)~lower, 'am pm') > 0 then if w~pos(':') > 1 then do
      parse value w~left(w~length - 2) with twH ':' twM
      if datatype(twH, 'W') then if datatype(twM, 'W') then if twM~length = 2 then do
        toks~append(w~left(w~length - 2))
        toks~append(w~right(2))
        iterate
      end
    end
    if w~length > 2 then if w~right(2) == "'s" then do
      toks~append(w~left(w~length - 2))
      toks~append("'s")
      iterate
    end
    if urls~items > 0 then if w~left(5) == 'qurlq' then if datatype(w~substr(6), 'W') then w = urls[w~substr(6)]
    /* "$30", "$2.50", "$3,000" (v0.74): the number, then its unit, as
       "30 dollars" is written. Other currency signs stay unread. */
    /* "$200 billion" (v0.79): 200 billion dollars */
    if wordpos(w, 'hundred thousand million billion trillion') > 0 then if toks~items > 1 then if toks[toks~items] == 'dollars' then if datatype(toks[toks~items - 1]~changeStr(',', ''), 'N') then do
      toks[toks~items] = w
      toks~append('dollars')
      iterate
    end
    if w~length > 1 then if w~left(1) == '$' then if datatype(w~substr(2)~changeStr(',', ''), 'N') then do
      toks~append(w~substr(2))
      if w~substr(2) = 1 then toks~append('dollar')
      else toks~append('dollars')
      iterate
    end
    /* "$ 30", the sign apart from its number (v0.76) */
    if toks~items > 0 then if toks[toks~items] == '$' then if datatype(w~changeStr(',', ''), 'N') then do
      toks[toks~items] = w
      if w = 1 then toks~append('dollar')
      else toks~append('dollars')
      iterate
    end
    /* "$ 51 dollars" (v0.78): dollars once */
    if wordpos(w, 'dollar dollars') > 0 then if toks~items > 1 then if wordpos(toks[toks~items], 'dollar dollars') > 0 then iterate
    toks~append(w)
  end
  if self~obsTrack \== .nil then self~obsTrack~append(toks)
  return toks

/* "# Statement 1 - Liam Carter": what follows is Liam's testimony.
   "# Official record - ...": what follows is a document. Other headings
   (chapters) leave the narrator as the source. */
::method heading
  expose lex
  use arg ln
  t = self~tokens(ln~changeStr('#', ' ')~changeStr('—', ' ')~changeStr('-', ' '))
  tier = ''
  do k = 1 to t~items
    c = lex~find(t, k, 'section')
    if c \== .nil then tier = c['E']['FEATS']['tier']
  end
  self~voiceTier = tier
  self~voice = ''
  self~party = ''
  self~lastPlace = ''
  /* "# Order - Raglan to Lucan": kept as an order from one to the other,
     never read into the world (an order says what should happen) */
  self~orderFrom = ''
  self~orderTo = ''
  self~orderAddr = ''
  do k = 1 to t~items
    c = lex~find(t, k, 'section')
    if c == .nil then iterate
    if c['E']['FEATS']['mode'] \== 'order' then iterate
    /* order or message: orders.words says which */
    self~orderKind = t[k]~lower
    do j = k + 1 to t~items
      if \self~isName(t[j]) then iterate
      if self~orderFrom == '' then self~orderFrom = self~nameEntity(t[j])
      else if self~orderTo == '' then if j > 1 then if t[j - 1] == 'to' then self~orderTo = self~nameEntity(t[j])
    end
    self~orderAddr = self~orderTo
    return
  end
  if tier \== 'TESTIMONY' then return
  do k = 1 to t~items
    if self~isName(t[k]) then do
      self~voice = self~nameEntity(t[k])
      self~party = self~voice
      return
    end
  end

/* a title with a dot before a capital (v0.55). The dot ends no sentence:
   "Sam walked to St. Mary." was read as "... to St." and "Mary.".
   "Dr. Reed", "Mrs. Hale": a person's title is left out and the name
   stands ("Reed"), so "Reed" later is the same person. "St. Mary",
   "Mt. Etna": the title is part of the name and only the dot goes; the
   name is then "st mary" (parseNP). A title with no dot is not touched. */
::method titleDots
  use arg text
  if text~pos('.') = 0 then return text
  ws = text~subWords
  out = ''
  do k = 1 to ws~items
    w = ws[k]
    if w~right(1) == '.' & k < ws~items then if datatype(ws[k + 1]~left(1), 'U') then do
      t = w~left(w~length - 1)
      if wordpos(t, 'Mr Mrs Ms Dr Prof Lt Col Gen Capt Sgt Maj Cdr Adm Rev') > 0 then iterate
      if wordpos(t, 'St Mt Ft') > 0 then w = t
    end
    out = out w
  end
  return out~strip

/* v0.79: "I'm", "don't", "they've", "it's": two words. "Kim's" stays an
   owner: only after a pronoun or a question word is 's short for is or has. */
::method uncontract
  use arg t
  ws = t~subWords
  out = .Array~new
  do k = 1 to ws~items
    w = ws[k]
    nx = ''
    if k < ws~items then nx = ws[k + 1]
    if wordpos(nx, 'not never always just also already only') > 0 then if k + 1 < ws~items then nx = ws[k + 2]
    select
      when w == "can't" then out~append('can not')
      when w == "won't" then out~append('will not')
      when w == "shan't" then out~append('shall not')
      when w == "let's" then out~append('let us')
      when w~length > 3 & w~right(3) == "n't" then out~append(w~left(w~length - 3) 'not')
      when w~length > 3 & w~right(3) == "'re" then out~append(w~left(w~length - 3) 'are')
      when w~length > 3 & w~right(3) == "'ve" then out~append(w~left(w~length - 3) 'have')
      when w~length > 3 & w~right(3) == "'ll" then out~append(w~left(w~length - 3) 'will')
      when w == "i'm" then out~append('i am')
      when w~right(2) == "'d" then if wordpos(w~left(w~length - 2), 'i you he she it we they who that there') > 0 then do
        /* "I'd gone", "I'd better" had; "I'd go" would */
        if wordpos(nx, 'been had better gone done seen taken given made got heard come known') > 0 | nx~right(2) == 'ed' then out~append(w~left(w~length - 2) 'had')
        else out~append(w~left(w~length - 2) 'would')
      end
      else out~append(w)
      when w~right(2) == "'s" then if wordpos(w~left(w~length - 2), 'it he she that this what there here who where how') > 0 then do
        if wordpos(nx, 'been got had') > 0 then out~append(w~left(w~length - 2) 'has')
        else out~append(w~left(w~length - 2) 'is')
      end
      else out~append(w)
      otherwise out~append(w)
    end
  end
  /* v0.79: "appears to be worse" is seems worse; "appears" alone is comes
     into view. "to be feeling" is left as it is. */
  do k = 1 to out~items - 3
    s = wordpos(out[k], 'appear appears appeared seem seems seemed')
    if s = 0 | out[k + 1] \== 'to' | out[k + 2] \== 'be' then iterate
    if out[k + 3]~strip('T', '.')~right(3) == 'ing' then iterate
    out[k] = word('seem seems seemed seem seems seemed', s)
    out[k + 1] = ''
    out[k + 2] = ''
  end
  return ' 'space(out~makeString('L', ' '))' '

/* split text into sentences, keeping the end mark as the last token */
/* v0.81: a sentence in the order it would have with nothing moved or left
   out: "Attached is my book", "Here it is", "Hope this helps", "There was
   not a dog", and one wholly in brackets */
::method plainForm
  expose lex
  use arg t
  n = t~items
  /* "every few days", "every other day" are not every day: no reading yet (v0.82) */
  do k = 1 to n - 2
    if t[k] == 'every' then if wordpos(t[k + 1], 'few other second third') > 0 | self~numAt(t, k + 1) \== '' then t = t~section(1, k - 1)~~append('every-'t[k + 1])~~appendAll(t~section(k + 2))
    n = t~items
  end
  /* "He is going to eat" is he will eat (v0.82); "was going to" is left */
  do k = 1 to n - 4
    if wordpos(t[k], 'am is are') = 0 then iterate
    g = k + 1
    if t[g] == 'not' | t[g] == 'also' | t[g] == 'just' then g = g + 1
    if t[g] \== 'going' | t[g + 1] \== 'to' then iterate
    if g + 2 >= n then leave
    vb = lex~find(t, g + 2, 'verb')
    if vb == .nil then leave
    if vb['E']['FEATS']['form'] \== 'base' then leave
    if self~isName(t[g + 2]) then leave
    t = t~section(1, k - 1)~~append('will')~~appendAll(t~section(k + 1, g - k - 1))~~appendAll(t~section(g + 2))
    n = t~items
    leave
  end
  /* "a 10 gallon box" (v0.82) is one filter; the 10 was dropped */
  do k = 2 to n - 3
    if \datatype(t[k], 'W') then iterate
    if wordpos(t[k - 1], 'a an') = 0 then iterate
    if self~numAt(t, k + 1) \== '' then iterate
    u = lex~find(t, k + 1, 'noun')
    if u == .nil then iterate
    if u['E']['FEATS']~hasIndex('num') | u['LEN'] > 1 then iterate
    if lex~find(t, k + 2, 'noun') == .nil then iterate
    t = t~section(1, k - 1)~~append(t[k]'-'t[k + 1])~~appendAll(t~section(k + 2))
    n = t~items
    leave
  end
  /* "Someone else came", "wants something else" (v0.113) */
  do k = 1 to n - 2
    if t[k + 1] \== 'else' then iterate
    w = wordpos(t[k], 'someone somebody something')
    if w = 0 then iterate
    t = t~section(1, k - 1)~~append('another')~~append(word('person person thing', w))~~appendAll(t~section(k + 2))
    n = t~items
    leave
  end
  /* "Anyone can swim", "can do anything" (v0.113) */
  if t[1] == 'anyone' | t[1] == 'anybody' then if wordpos(t[2], 'can could may might will would') > 0 then do
    t = .Array~of('any', 'person')~~appendAll(t~section(2))
    n = t~items
  end
  k = t~index('anything')
  if k \== .nil then if k > 2 then if wordpos(t[k + 1], 'else to') = 0 then if t~hasItem('can') | t~hasItem('could') then if \t~hasItem('not') then do
    t = t~section(1, k - 1)~~append('any')~~append('thing')~~appendAll(t~section(k + 1))
    n = t~items
  end
  /* "anyone" after a verb or a preposition is any person */
  do k = 2 to n - 1
    if t[k] == 'anyone' | t[k] == 'anybody' then if wordpos(t[k + 1], 'else') = 0 then do
      t = t~section(1, k - 1)~~append('any')~~append('person')~~appendAll(t~section(k + 1))
      n = t~items
      leave
    end
  end
  /* "Nobody ran", "Then nothing happens" (v0.82): no person, no thing, when
     it is who or what does it */
  do k = 1 to n - 2
    if wordpos(t[k], 'nobody nothing') = 0 then iterate
    if k > 1 then if wordpos(t[k - 1], 'then , and but that because if when') = 0 then iterate
    if wordpos(t[k + 1], 'but else to in about of') > 0 then iterate
    t = t~section(1, k - 1)~~append('no')~~append(word('person thing', wordpos(t[k], 'nobody nothing')))~~appendAll(t~section(k + 1))
    n = t~items
  end
  if n < 4 then return t
  stop = t[n]
  if t[1] == '(' then if t[n - 1] == ')' then t = t~section(2, n - 3)~~append(stop)
  if t[1] == '(' then if t[n] == ')' then t = t~section(2, n - 2)
  n = t~items
  if n < 4 then return t
  if t[1] == 'attached' then if wordpos(t[2], 'is are') > 0 then return t~section(3, n - 3)~~append(t[2])~~append('attached')~~append(t[n])
  if t[1] == 'here' then if n = 4 then if t[2] == 'it' | t[2] == 'he' | t[2] == 'she' then if t[3] == 'is' then return .Array~of(t[2], 'is', 'here', t[n])
  if t[1] == 'hope' then return .Array~of('i')~~appendAll(t)
  do k = 1 to min(4, n - 3)
    if t[k] == 'there' then if wordpos(t[k + 1], 'is was are were') > 0 then if t[k + 2] == 'not' then if wordpos(t[k + 3], 'a an any') > 0 then return t~section(1, k + 1)~~append('no')~~appendAll(t~section(k + 4))
  end
  return t

::method sentences
  expose lex
  use arg text
  out = .Array~new
  cur = .Array~new
  do w over self~tokens(text)
    cur~append(w)
    if wordpos(w, '. ! ?') > 0 then do
      /* "did not see anything": saw no thing (v0.80) */
      at = cur~index('anything')
      if at \== .nil then if cur~hasItem('not') | cur~hasItem('never') then if lex~find(cur, min(at + 1, cur~items), 'adj') == .nil then cur = cur~section(1, at - 1)~~append('no')~~append('thing')~~appendAll(cur~section(at + 1))
      /* v0.81: "..." is one stop */
      if cur~items > 1 | w \== '.' | out~items = 0 then out~append(self~plainForm(cur))
      cur = .Array~new
    end
  end
  if cur~items > 0 then out~append(cur)
  return out

::method readFile
  use arg file
  text = .Array~new
  s = .Stream~new(file)~~open('read')
  do while s~lines > 0
    text~append(s~linein)
  end
  s~close
  /* a cast list beside the story (cast.words), one name a line */
  cast = .nil
  cf = filespec('L', file)'cast.words'
  if SysFileExists(cf) then do
    cast = .Array~new
    cst = .Stream~new(cf)~~open('read')
    do while cst~lines > 0
      cast~append(cst~linein)
    end
    cst~close
  end
  self~readText(text, cast)
  return

/* a story given as data (v0.51): its lines, and its cast list or .nil.
   readFile reads both from files and comes here, so a story read from a
   file and the same story handed in as lines give the same reading and the
   same reading id. A job in an MI is handed its data and opens no files. */
::method readText
  expose capSeen lex
  use arg text, cast = .nil
  capStart = .StringTable~new
  lowSeen = .StringTable~new
  /* a name is a word written with a capital where a sentence does not start */
  do ln over text
    t = self~titleDots(ln)~changeStr('"', ' . ')~changeStr('“', ' . ')~changeStr('”', ' . ')
    t = t~changeStr('.', ' . ')~changeStr('!', ' . ')~changeStr('?', ' . ')
    start = .true
    prevCap = ''
    do w over t~subWords
      if w == '.' then do
        start = .true
        prevCap = ''
        iterate
      end
      w2 = w~strip('T', ',')~changeStr('’s', '')~changeStr("'s", '')
      /* "Wharf 3", "Gate 12": a capitalised word and a number are a name */
      /* "Wharf 3", "ooRexx 5.1": a capitalised word and a number are a name */
      if prevCap \== '' then if datatype(w2~strip('T', '.'), 'N') then if wordpos(prevCap, 'if while when after before since until because although though once then so and but or as at in on of the a an') = 0 then self~numNames[prevCap] = 1
      prevCap = ''
      isCap = w2~left(1) \== w2~left(1)~lower
      /* "ooRexx", "iPhone": a capital inside the word makes it a name */
      if \isCap then if w2~substr(2) \== w2~substr(2)~lower then if datatype(w2~left(1), 'L') then isCap = .true
      if isCap then prevCap = w2~lower
      /* how a name is written, to say it back the same way: "ooRexx", "README" */
      if isCap then if \start | w2~substr(2) \== w2~substr(2)~lower then self~spelling[w2~lower~strip('T', '.')] = w2~strip('T', '.')
      /* HUGE, BIG: emphasis, not a name; README, NATO (no such word): a name */
      if w2~length > 1 then if w2 == w2~upper then if self~lex~known(w2~lower) then isCap = .false
      if isCap then do
        if start then capStart[w2~lower] = 1
        else do
          capSeen[w2~lower] = 1
          self~capMid[w2~lower] = 1
        end
      end
      else lowSeen[w2~lower] = 1
      start = .false
    end
  end
  /* a word capitalised only where a sentence starts is a name, unless a
     cast list beside the story says who the people are (v0.34 and
     before: always a name, so "Scritch!", "Without the green match" and
     "Warmth flowed" became people, and "she" went to them). With a cast
     list, only its names are names among those words. */
  castGiven = cast \== .nil
  castT = .StringTable~new
  if castGiven then do ln over cast
    nm = ln~strip~lower
    if nm \== '' then castT[nm] = 1
  end
  do w over capStart~allIndexes
    if lowSeen~hasIndex(w) then iterate
    if castGiven then if \castT~hasIndex(w) then iterate
    capSeen[w] = 1
  end
  /* a cast list beside the story declares names outright (KLM is a name,
     though all capitals usually mean emphasis) */
  if castGiven then do ln over cast
      nm = ln~strip~lower
      if nm == '' then iterate
      self~inputs~append('cast:'nm)
      capSeen[nm] = 1
      self~capMid[nm] = 1
      self~castNames[nm] = 1
  end
  /* "Blues Point Tower" is a name: blues is no form of blue there (v0.79) */
  lex~namesOnly(self~capMid, lowSeen)
  lex~ownWords(self, text)
  /* the switch changes the reading, so it is part of the reading's id */
  if self~unknownKinds then do
    self~inputs~append('option:unknownKinds')
    self~takeKinds(text)
  end
  do ln over text
    self~inputs~append('line:'ln)
  end
  k = 0
  do while k < text~items
    k = k + 1
    ln = text[k]
    if ln~strip == '' then iterate
    /* a heading starts a new scene; text before any heading is scene 1 */
    self~lineNo = k
    self~lineTexts[k] = ln
    if ln~strip~left(1) == '#' then do
      if self~sceneUsed then self~scene = self~scene + 1
      self~sceneUsed = .false
      self~prevLineSubj = ''
      self~hiding = ''
      self~heading(ln)
      iterate
    end
    self~sceneUsed = .true
    /* "Arthur called out from the door." then a line that is only a quote */
    if ln~pos('"') = 0 then if k < text~items then if text[k + 1]~strip~left(1) == '"' then do
      ss = self~sentences(ln)
      if ss~items > 0 then if self~hasSpeechVerb(ss[ss~items]) then do
        ln = ln text[k + 1]
        k = k + 1
        self~lineTexts[self~lineNo] = ln
      end
    end
    self~readLine(ln)
    self~placeUnread
  end
  /* rules over the whole story: holdings, needs, only, time (v0.31) */
  .StoryRules~new(self)~check

/* v0.71: unknown plural nouns that follow a number, or more, fewer, less
   or many, with known adjectives between ("28 marbles", "two more red
   marbles", "as many marbles as"). A plural of a noun the lexicon has is
   that noun ("pencils", pencil); any other is a new kind directly under
   thing. The word is then known in the whole text, its singular too. */
::method takeKinds
  expose lex cs
  use arg text
  seen = .StringTable~new
  do ln over text
    do w over self~tokens(ln~changeStr('"', ' '))
      seen[w] = 1
    end
  end
  do n = 1 to text~items
    t = self~tokens(text[n]~changeStr('"', ' '))
    do i = 1 to t~items - 1
      if self~numAt(t, i) == '' then if wordpos(t[i], 'more fewer less many') = 0 then iterate
      len = 1
      if self~numAt(t, i) \== '' then len = word(self~numAt(t, i), 2)
      j = i + len
      do while j < t~items
        if wordpos(t[j], 'more fewer less') > 0 then j = j + 1
        else if lex~find(t, j, 'adj') \== .nil then if lex~find(t, j, 'noun') == .nil then j = j + 1
        else leave
        else leave
      end
      if j > t~items then iterate
      w = t[j]
      if \self~pluralShape(w) then iterate
      /* "5 costs 3 dollars": a verb, by what follows it */
      if j < t~items then if self~numAt(t, j + 1) \== '' | t[j + 1] == '$' then iterate
      sing = self~singulars(w)
      cid = ''
      do s over sing~subWords
        c = lex~find(.array~of(s), 1, 'noun')
        if c == .nil then iterate
        cid = c['E']['CONCEPT']
        leave
      end
      new = cid == ''
      if new then do
        c = cs~extend('unknown:'w, 'thing')
        if c == .nil then iterate
        cid = c~cid
        /* the singular as the text writes it, when it does */
        first = ''
        do s over sing~subWords
          if seen~hasIndex(s) then do
            first = s
            leave
          end
        end
        do s over (first sing)~subWords
          if \lex~known(s) then lex~addNoun(s, cid, 'sg')
        end
      end
      lex~addNoun(w, cid, 'pl')
      d = .Directory~new
      d['WORD'] = w
      d['CONCEPT'] = cid
      d['LINE'] = n
      d['NEW'] = new
      self~kindsTaken~append(d)
    end
  end

/* could this unknown word be a plural noun? */
::method pluralShape
  expose lex
  use arg w
  if w~length < 4 then return .false
  if \datatype(w, 'M') then return .false
  if w~right(1) \== 's' then return .false
  if wordpos(w~right(2), 'ss us is') > 0 then return .false
  if lex~known(w) then return .false
  if self~capMid~hasIndex(w) | self~castNames~hasIndex(w) then return .false
  /* s-words that are no kind of thing, and counts of counts */
  if wordpos(w, 'others ones hers theirs yours ours times always perhaps towards afterwards besides sometimes whereas does goes dozens hundreds thousands millions billions') > 0 then return .false
  return .true

/* the singulars a plural may have: "cookies" cookie or cooky */
::method singulars
  use arg w
  if w~right(3) == 'ies' then return w~left(w~length - 3)'y' w~left(w~length - 1)
  if w~right(3) == 'ves' then return w~left(w~length - 1) w~left(w~length - 3)'f' w~left(w~length - 3)'fe'
  if w~right(2) == 'es' then if wordpos(w~substr(w~length - 2, 1), 's x z h o') > 0 then return w~left(w~length - 2) w~left(w~length - 1)
  return w~left(w~length - 1)

/* where each unread sentence falls among the propositions (v0.34): a story
   rule can then tell that an unread sentence lies between two it compares.
   Called after each narrated sentence, and after each line for the rest. */
::method placeUnread
  do urK = self~unreadPlaced + 1 to self~unread~items
    urD = .Directory~new
    urD['POS'] = self~order~items
    urD['TEXT'] = self~unread[urK]
    urD['LINE'] = self~lineNo
    self~unreadAt~append(urD)
  end
  self~unreadPlaced = self~unread~items

/* ---- observations: another program's words and senses (v0.40) ------
   sentence: any ordered collection (DO ... OVER). Each item answers
   ~string, the word as written, and may answer ~concept (a Concept, a
   source name, or any object answering ~id, and ~parent if Boston does
   not know it) and ~senses (objects answering ~concept and ~probability).
   A chosen sense narrows the parse at its word; it does not replace it.
   Returns a Directory:
     PROPS   the propositions read from this sentence, each with HEADS, a
             StringTable from 'verb' and each role to an item index
     UNREAD  Directories, one for each clause not read: FROM and TO, its
             items (from v0.53 the clause, not the whole sentence);
             CAUSE_FROM and CAUSE_TO, the items of the words that stopped
             it, 0 when the reason names none; WORDS; REASON; TEXT, as
             before; EXACT, .false when the clause could not be placed
             among the items and FROM and TO are the whole sentence
     NOTES   Directories: ITEM, WORD and TEXT
   The Reader keeps its entities and propositions between calls, so a
   session is a series of calls on one Reader. */
::method readObservations
  expose cs lex
  use arg sentence
  obs = .StringTable~new
  notes = .Array~new
  items = .Array~new
  words_ = .Array~new
  text = ''
  n = 0
  /* the input as given, for the reading id (v0.47): each item's words and
     what was chosen for it, by concept name, never by compiled id */
  given = 'sentence:'
  do item over sentence
    n = n + 1
    items[n] = item
    w = item~string
    words_[n] = w
    allow = .Array~new
    prob = .StringTable~new
    chosen = .nil
    gi = w
    if item~hasMethod('CONCEPT') then chosen = item~concept
    if chosen \== .nil then do
      bc = self~bostonConcept(chosen)
      if bc == .nil then do
        notes~append(self~obsNote(n, w, 'unknown concept' self~obsId(chosen)'; the word is kept, unread'))
        allow~append('-none-')
        gi = gi'=?'self~obsId(chosen)
      end
      else do
        allow~append(bc~cid)
        prob[bc~cid] = 1
        gi = gi'='self~inputName(bc)
      end
    end
    else if item~hasMethod('SENSES') then do
      ss = item~senses
      if ss \== .nil then do sv over ss
        bc = .nil
        if sv \== .nil then if sv~hasMethod('CONCEPT') then bc = self~bostonConcept(sv~concept)
        if bc == .nil then iterate
        allow~append(bc~cid)
        pr = 0
        if sv~hasMethod('PROBABILITY') then pr = sv~probability
        if \datatype(pr, 'N') then pr = 0
        prob[bc~cid] = pr
        gi = gi'~'self~inputName(bc)'@'pr
      end
    end
    given = given || '1F'x || gi
    /* a name with a capital is a name: a capital not at the start, or an
       unknown word at the start */
    lw = w~strip~lower
    if w~left(1) \== w~left(1)~lower then if datatype(w~strip~left(1), 'M') then do
      if n > 1 | \lex~known(lw) then do
        self~capSeen[lw] = 1
        self~capMid[lw] = 1
      end
    end
    tagged = w
    if allow~items > 0 then if \self~castNames~hasIndex(lw) then do
      /* the tag goes after the last letter or digit: "engagement," */
      p = 0
      do k = w~length to 1 by -1
        if datatype(w~substr(k, 1), 'A') then do
          p = k
          leave
        end
      end
      if p > 0 then do
        tg = 'qobs'||n||'q'
        tagged = w~left(p)||tg||w~substr(p + 1)
        d = .Directory~new
        d['ALLOW'] = allow
        d['PROB'] = prob
        d['ITEM'] = n
        d['WORD'] = w
        obs[tg] = d
      end
    end
    text = text tagged
  end
  self~inputs~append(given)
  text = text~strip
  if text == '' then return self~obsResult(.Array~new, .Array~new, notes)
  /* no final punctuation: read as a statement, and said so (v0.42) */
  if verify(text~right(1), '.!?"') > 0 then do
    text = text '.'
    notes~append(self~obsNote(n + 1, '', 'no final punctuation; read as a statement ending "."'))
  end
  lex~obs = obs
  /* each observed sentence is a line of its own (v0.43) */
  self~lineNo = self~lineNo + 1
  self~lineTexts[self~lineNo] = text
  p0 = self~order~items
  u0 = self~unread~items
  self~obsTrack = .Array~new
  self~readLine(text)
  track = self~obsTrack
  self~obsTrack = .nil
  self~placeUnread
  lex~obs = .nil
  /* a sense no entry agreed with */
  do tg over obs~allIndexes
    d = obs[tg]
    if d['MATCHED'] == 1 then iterate
    if d['ALLOW'][1] == '-none-' then iterate
    if \lex~known(d['WORD']~strip~lower) then iterate
    names = ''
    do a over d['ALLOW']
      names = names cs~gloss[a]
    end
    notes~append(self~obsNote(d['ITEM'], d['WORD'], 'observation says' names~strip'; no sense of "'d['WORD']~strip~lower'" under it; the word is kept, unread'))
  end
  /* the reader's tokens of every item, in order, each knowing its item */
  tokW = .Array~new
  tokI = .Array~new
  do k = 1 to words_~items
    do tk over self~tokens(words_[k])
      tokW~append(tk)
      tokI~append(k)
    end
  end
  itemOf = self~obsItemOf(track, tokW, tokI)
  newProps = .Array~new
  do k = p0 + 1 to self~order~items
    pr = self~props[self~order[k]]
    pr['HEADS'] = self~obsHeads(pr, words_, itemOf)
    if pr~hasIndex('SPANS') then pr~remove('SPANS')
    newProps~append(pr)
  end
  /* each unread part as the items it came from (v0.53) */
  ur = .Array~new
  at = 1
  do k = u0 + 1 to self~unread~items
    d = self~obsUnread(self~unread[k], tokW, tokI, at, n)
    if d['EXACT'] then at = d['NEXT']
    d~remove('NEXT')
    ur~append(d)
  end
  return self~obsResult(newProps, ur, notes)

/* one unread entry as item indexes (v0.53). The entry is the clause the
   reader gave up on, as its tokens, and perhaps a reason in brackets; for
   "unread words: ..." and "unread copula: ..." the reason names the words
   that stopped the clause; for "unread front: ..." (v0.60) the reason
   names the part left unread, the clause after the comma having been
   read, and FROM and TO are that part. Returns a Directory:
     FROM, TO   the items of the clause, none of which was read
     CAUSE_FROM, CAUSE_TO  the items of the words that stopped it (0 if the
                reason names none)
     WORDS      the clause's words, as the reader has them
     REASON     the reason, '' if there is none
     TEXT       the entry as before
     EXACT      .true when the clause was found among the items; .false
                when not, and then FROM and TO are the whole sentence
   The search starts at item token at, so two unread clauses of one
   sentence are found in order. */
::method obsUnread
  use arg entry, tokW, tokI, at, n
  d = .Directory~new
  d['TEXT'] = entry
  body = entry
  reason = ''
  p = entry~pos('  [')
  if p > 0 then do
    body = entry~left(p - 1)~strip
    reason = entry~substr(p + 3)~strip
    if reason~right(1) == ']' then reason = reason~left(reason~length - 1)
  end
  body = body~strip
  if body~left(1) == '"' then body = body~substr(2)
  if body~right(1) == '"' then body = body~left(body~length - 1)
  body = body~strip
  d['WORDS'] = body
  d['REASON'] = reason
  d['FROM'] = 1
  d['TO'] = n
  d['CAUSE_FROM'] = 0
  d['CAUSE_TO'] = 0
  d['EXACT'] = .false
  d['NEXT'] = at
  seq = body~subWords
  q = self~obsFind(tokW, seq, at, tokW~items)
  if q = 0 then return d
  last = q + seq~items - 1
  d['FROM'] = tokI[q]
  d['TO'] = tokI[last]
  d['EXACT'] = .true
  d['NEXT'] = last + 1
  parse var reason kind ':' cause
  if kind~strip == 'unread words' | kind~strip == 'unread copula' then do
    cs_ = cause~subWords
    c = self~obsFind(tokW, cs_, q, last)
    if c > 0 then do
      d['CAUSE_FROM'] = tokI[c]
      d['CAUSE_TO'] = tokI[c + cs_~items - 1]
    end
  end
  /* v0.60: "unread front: X; the clause after the comma is read": that
     clause was read, so the unread clause is X alone, and X is its cause.
     "unread adjunct" (v0.57) keeps its published form: the whole sentence,
     no cause (Topic Follower reads it so; offered to its owner) */
  if kind~strip == 'unread front' then do
    parse var cause cause ';' .
    cs_ = cause~subWords
    c = self~obsFind(tokW, cs_, q, last)
    if c > 0 then do
      d['FROM'] = tokI[c]
      d['TO'] = tokI[c + cs_~items - 1]
      d['CAUSE_FROM'] = d['FROM']
      d['CAUSE_TO'] = d['TO']
    end
  end
  return d

/* the first token index i, from a to b, where seq starts; 0 if none */
::method obsFind
  use arg tokW, seq, a, b
  if seq~items = 0 then return 0
  do i = a to b - seq~items + 1
    ok = .true
    do j = 1 to seq~items
      if tokW[i + j - 1] \== seq[j] then do
        ok = .false
        leave
      end
    end
    if ok then return i
  end
  return 0

::method obsResult
  use arg props_, unread_, notes_
  r = .Directory~new
  r['PROPS'] = props_
  r['UNREAD'] = unread_
  r['NOTES'] = notes_
  return r

::method obsNote
  use arg item, w, text
  d = .Directory~new
  d['ITEM'] = item
  d['WORD'] = w
  d['TEXT'] = text
  return d

::method obsId
  use arg c
  if c~isInstanceOf(.String) then return c
  if c~hasMethod('ID') then return c~id
  return c~string

/* Boston's Concept for what another program chose, or .nil. A source name
   Boston knows is that concept; an unknown one with a ~parent Boston knows
   is added under that parent, for this Reader's store only. */
/* a concept as the inputs record it: its name, and for a concept coined
   in this session the parent it was coined under (v0.47) */
::method inputName
  use arg bc
  nm = bc~id
  if bc~parent \== .nil then nm = nm'<'bc~parent~id
  return nm

::method bostonConcept
  expose cs
  use arg c
  if c == .nil then return .nil
  if c~isInstanceOf(.Concept) then if c~store == cs then return c
  id = self~obsId(c)
  bc = cs~concept(id)
  if bc \== .nil then return bc
  if c~isInstanceOf(.String) then return .nil
  if \c~hasMethod('PARENT') then return .nil
  pc = c~parent
  if pc == .nil then return .nil
  pb = self~bostonConcept(pc)
  if pb == .nil then return .nil
  return cs~extend(id, pb~id)

/* the item of each token object the reader made from the observed sentence
   (v0.55). track: the token arrays the tokeniser made while the sentence
   was read; tokW, tokI: the tokens of each item and the item of each. A
   token array is placed where its words stand among the items' tokens; one
   that cannot be placed (a quote mark inside an item) is left out. An
   object seen at two items (a literal the tokeniser shares) is left out. */
::method obsItemOf
  expose lex
  use arg track, tokW, tokI
  itemOf = .IdentityTable~new
  twice = .IdentityTable~new
  at = 1
  do pass over track
    if pass~items = 0 then iterate
    seq = .Array~new
    do tk over pass
      seq~append(lex~bare(tk))
    end
    q = self~obsFind(tokW, seq, at, tokW~items)
    if q > 0 then at = q + seq~items
    else q = self~obsFind(tokW, seq, 1, tokW~items)
    if q = 0 then iterate
    do j = 1 to pass~items
      tk = pass[j]
      it = tokI[q + j - 1]
      if itemOf~hasIndex(tk) then if itemOf[tk] \== it then twice[tk] = 1
      itemOf[tk] = it
    end
  end
  do tk over twice~allIndexes
    itemOf~remove(tk)
  end
  return itemOf

/* which item each part of a proposition came from. From v0.55 a role
   whose noun phrase the parser placed (SPANS, its first and last token)
   is looked for among that phrase's items only, so two items with one
   concept ("the army attacked the army") each go to their own role; a
   phrase of one item whose word does not name the entity (a pronoun) is
   that item. The verb, and a role with no placed phrase, are matched as
   before: by the event, or by the entity's concept or name, among the
   items not yet used, first to last. An item is used once; a part with
   no matching item has no entry. */
::method obsHeads
  expose lex cs ents
  use arg pr, words_, itemOf = (.IdentityTable~new)
  heads = .StringTable~new
  used = .StringTable~new
  spans = pr['SPANS']
  if spans == .nil then spans = .Directory~new
  placed = .Array~new
  loose = .Array~new
  if pr['EVENT'] \== '' then loose~append(.array~of('verb', pr['EVENT'], '', 1, words_~items, .false))
  roles = pr['ROLES']
  do rn over roles~allIndexes~sort
    v = roles[rn]
    if \v~isInstanceOf(.String) then iterate
    /* a place: "in the box" is in@E03 */
    if v~pos('@') > 0 then parse var v . '@' v
    if \ents~hasIndex(v) then iterate
    en = ents[v]~name
    if en == .nil then en = ''
    a = 0
    b = 0
    sp = spans[rn]
    if sp \== .nil then do
      if itemOf~hasIndex(sp[1]) then a = itemOf[sp[1]]
      if itemOf~hasIndex(sp[2]) then b = itemOf[sp[2]]
    end
    if a > 0 & b >= a then placed~append(.array~of(rn, ents[v]~concept, en, a, b, .true))
    else loose~append(.array~of(rn, ents[v]~concept, en, 1, words_~items, .false))
  end
  /* placed phrases first: their items are not for the others */
  do wnt over placed
    k = self~obsMatch(wnt, words_, used)
    if k = 0 then if wnt[4] = wnt[5] then if \used~hasIndex(wnt[4]) then k = wnt[4]
    if k = 0 then iterate
    heads[wnt[1]] = k
    used[k] = 1
  end
  do wnt over placed
    do k = wnt[4] to wnt[5]
      used[k] = 1
    end
  end
  /* the verb and the rest: from the first placed phrase on, so the verb of
     a second sentence is not taken from the first ("Sam saw the dog . It
     saw the cat ."); before it only if there is none after */
  first = words_~items + 1
  do wnt over placed
    first = min(first, wnt[4])
  end
  do wnt over loose
    k = 0
    if first <= words_~items then do
      wnt[4] = first
      k = self~obsMatch(wnt, words_, used)
      wnt[4] = 1
    end
    if k = 0 then k = self~obsMatch(wnt, words_, used)
    if k = 0 then iterate
    heads[wnt[1]] = k
    used[k] = 1
  end
  return heads

/* the first unused item from wnt[4] to wnt[5] whose word is the entity's
   name (wnt[3]) or has a sense under its concept (wnt[2]); 0 if none */
::method obsMatch
  expose lex cs
  use arg wnt, words_, used
  do k = wnt[4] to wnt[5]
    if used~hasIndex(k) then iterate
    wd = words_[k]~strip~lower
    do while wd \== '' & \datatype(wd~right(1), 'A')
      wd = wd~left(wd~length - 1)
    end
    if wnt[3] \== '' then if wd == wnt[3] then return k
    if wnt[2] \== '' then do c over lex~candidates(.array~of(wd), 1)
      if c['E']['CONCEPT'] == '' then iterate
      if cs~isa(wnt[2], c['E']['CONCEPT']) then return k
    end
  end
  return 0

/* a concept another program observed in the scene, with no words: it
   counts as present when a word's sense depends on what is present
   ("bank" by a river). Returns .false if Boston does not know it. */
::method observeConcept
  use arg c
  bc = self~bostonConcept(c)
  if bc == .nil then return .false
  self~inputs~append('observe:'self~inputName(bc))
  self~context~append(bc~cid)
  return .true

/* a person's name for the session, as cast.words gives it for a story */
::method cast
  use arg name
  nm = name~strip~lower
  self~inputs~append('cast:'nm)
  self~castNames[nm] = 1
  self~capSeen[nm] = 1
  self~capMid[nm] = 1

/* the story rules over everything read so far; the findings */
::method check
  .StoryRules~new(self)~check
  return self~findings

/* one line of the story: narration, quotes and speech tags */
::method readLine
  expose lastSpeaker lex
  use arg ln
  t = ln~changeStr('“', '"')~changeStr('”', '"')
  segs = .Array~new
  inQ = .false
  do while t \== ''
    parse var t piece '"' t
    seg = .Directory~new
    seg['Q'] = inQ
    seg['TEXT'] = piece
    segs~append(seg)
    inQ = \inQ
  end
  /* find speech tags: a narrative sentence next to a quote with a speech verb */
  do k = 1 to segs~items
    seg = segs[k]
    seg['SENTS'] = .Array~new
    seg['TAG'] = .nil
    seg['INLINE'] = .Array~new
    if seg['Q'] then iterate
    sents = self~sentences(seg['TEXT'])
    do j = 1 to sents~items
      toks = sents[j]
      /* inline tag: "Sam says: ..." -- a speech tag, a colon, then the words said.
         The tag is the head, the rest is quoted speech on the same line. */
      colon = 0
      do ci = 1 to toks~items
        if toks[ci] == ':' then do
          colon = ci
          leave
        end
      end
      if colon > 1 then do
        head = toks~section(1, colon - 1)
        if self~hasSpeechVerb(head) then do
          tag = self~parseTag(head)
          if tag['SPEAKER'] \== '' then do
            content = toks~section(colon + 1)
            if content~items > 0 then do
              il = .Directory~new
              il['TAG'] = tag
              il['CONTENT'] = content
              seg['INLINE']~append(il)
              iterate
            end
          end
        end
      end
      isTag = .false
      if self~hasSpeechVerb(toks) then do
        if j = 1 then if k > 1 then isTag = .true
        if j = sents~items then if k < segs~items then isTag = .true
      end
      if isTag then seg['TAG'] = self~parseTag(toks)
      else seg['SENTS']~append(toks)
    end
  end
  /* read in order */
  lastSubject = ''
  hasQuote = .false
  do k = 1 to segs~items
    seg = segs[k]
    if \seg['Q'] then if self~orderFrom \== '' then do
      do toks over seg['SENTS']
        /* "Alpha: ..." the sender's own label */
        if toks~items >= 2 then if toks[2] == ':' then if self~isName(toks[1]) then if self~nameEntity(toks[1]) == self~orderFrom then do
          toks = toks~section(3)
          if toks~items = 0 then iterate
        end
        /* a message to all: "Bravo, ..." is to Bravo until another call
           sign, and "Усім бортам" (to all aircraft) is to all again */
        if toks~items >= 2 then if wordpos(toks[2], ', :') > 0 then if self~isName(toks[1]) then do
          ad = self~nameEntity(toks[1])
          if ad \== self~orderFrom then self~orderAddr = ad
        end
        if lex~find(toks, 1, 'addrall') \== .nil then self~orderAddr = ''
        if toks~items = 0 then iterate
        od = .Directory~new
        od['FROM'] = self~orderFrom
        od['TO'] = self~orderAddr
        od['TOKS'] = toks
        od['SECTION'] = self~scene
        od['KIND'] = self~orderKind
        self~orders~append(od)
      end
      iterate
    end
    if \seg['Q'] then if self~voice \== '' then do
      /* a witness's own words: claims by the witness, never facts */
      self~prevToks = .nil
      do toks over seg['SENTS']
        self~testify(toks)
      end
      self~speakInline(seg)
      iterate
    end
    if \seg['Q'] then do
      do toks over seg['SENTS']
        o0 = self~order~items
        u0 = self~unread~items
        self~lastWords = .nil
        p = self~narrate(toks)
        w = self~lastWords
        if w == .nil then w = toks
        if self~order~items > o0 & self~unread~items == u0 then self~prevToks = w
        else self~prevToks = .nil
        self~placeUnread
        if p \== .nil then do
          if p['ROLES']~hasIndex('agent') then lastSubject = self~speakerOf(p['ROLES']['agent'])
          else if p['ROLES']~hasIndex('holder') then lastSubject = self~speakerOf(p['ROLES']['holder'])
        end
      end
      self~speakInline(seg)
      iterate
    end
    hasQuote = .true
    if seg['TEXT']~strip == '' then iterate
    tag = .nil
    if k < segs~items then tag = segs[k + 1]['TAG']
    if tag == .nil then if k > 1 then tag = segs[k - 1]['TAG']
    speaker = ''
    sverb = ''
    source = ''
    if tag \== .nil then do
      speaker = tag['SPEAKER']
      sverb = tag['EVENT']
      source = tag['SOURCE']
    end
    /* no tag: someone named in this line's narration, else the subject of the
       line before, else the person a question was put to, else the last speaker */
    /* a tag whose speaker is not read ("cheered the other GPUs") names
       someone the reader cannot find: not the last speaker (v0.39) */
    tagged = .false
    if tag \== .nil then if tag['EVENT'] \== '' then tagged = .true
    if \tagged then do
    if speaker == '' then speaker = lastSubject
    if speaker == '' then speaker = self~prevLineSubj
    if speaker == '' then if self~lastAsk \== '' then speaker = self~lastAsk
    if speaker == '' then speaker = lastSpeaker
    end
    /* a quote inside a statement is what the witness says someone said */
    if self~voice \== '' then self~reporter = self~voice
    else self~reporter = ''
    self~speech(seg['TEXT'], speaker, sverb, source)
    self~reporter = ''
    lastSpeaker = speaker
  end
  if hasQuote then self~prevLineSubj = ''
  else self~prevLineSubj = lastSubject

/* an inline "Sam says: ..." on this segment: the words after the colon are
   speech by the tag's speaker. The reporter is the witness, if any, exactly
   as for a quoted segment. */
::method speakInline
  use arg seg
  do il over seg['INLINE']
    tag = il['TAG']
    content = il['CONTENT']
    if self~voice \== '' then self~reporter = self~voice
    else self~reporter = ''
    self~speech(self~join(content, 1, content~items), tag['SPEAKER'], tag['EVENT'], tag['SOURCE'])
    self~reporter = ''
    self~lastSpeaker = tag['SPEAKER']
  end

::method hasSpeechVerb
  expose lex
  use arg toks
  do i = 1 to toks~items
    c = lex~find(toks, i, 'verb')
    /* "laughed Gorgon" after a quote is a tag; "Pip laughed." is not (v0.39) */
    if c \== .nil then if c['E']['FEATS']~hasIndex('speech') then do
      if c['E']['FEATS']['speech'] \== 'after' then return .true
      if i = 1 then return .true
    end
  end
  return .false

/* a speech tag: [from NP ,] NP verb [particle] | verb NP */
::method parseTag
  expose lex
  use arg toks
  tag = .Directory~new
  tag['SPEAKER'] = ''
  tag['EVENT'] = ''
  tag['SOURCE'] = ''
  i = 1
  pp = self~parsePP(toks, i)
  if pp \== .nil then if pp['ROLE'] == 'source' then do
    tag['SOURCE'] = self~resolvePlace(pp, .nil, '')
    i = pp['NEXT']
  end
  do while i <= toks~items
    if toks[i] \== ',' then leave
    i = i + 1
  end
  v = lex~find(toks, i, 'verb')
  if v \== .nil then do
    np = self~parseNP(toks, i + v['LEN'])
    ev = v['E']['CONCEPT']
    i = i + v['LEN']
  end
  else do
    np = self~parseNP(toks, i)
    if np == .nil then return tag
    i = np['NEXT']
    v = lex~find(toks, i, 'verb')
    if v == .nil then return tag
    ev = v['E']['CONCEPT']
    i = i + v['LEN']
  end
  /* "I was told that Liam shouted," (v0.57): the verb found is no speech
     verb; the speaker is the noun phrase just before the speech verb, and
     if there is none, the speaker is unknown. It was "I", with "was". */
  if \v['E']['FEATS']~hasIndex('speech') then do
    np = .nil
    ev = ''
    do k = i to toks~items
      sv = lex~find(toks, k, 'verb')
      if sv == .nil then iterate
      if \sv['E']['FEATS']~hasIndex('speech') then iterate
      do j = k - 1 to 1 by -1
        cand = self~parseNP(toks, j)
        if cand == .nil then iterate
        if cand['NEXT'] == k then do
          np = cand
          leave
        end
      end
      if np \== .nil then do
        ev = sv['E']['CONCEPT']
        i = k + sv['LEN']
      end
      leave
    end
    if np == .nil then return tag
  end
  if i <= toks~items then do
    ph = lex~phrasalFor(ev, toks[i])
    if ph \== .nil then ev = ph['CONCEPT']
  end
  tag['EVENT'] = ev
  if np \== .nil then do
    tctx = .nil
    if self~voice \== '' then do
      tctx = .Directory~new
      tctx['SPEAKER'] = self~voice
      tctx['ADDRESSEE'] = ''
    end
    tag['SPEAKER'] = self~resolveRef(np, tctx, '', .nil)
  end
  return tag

/* ------------------------------------------------------------------ */
/* phrase parsing                                                     */
/* ------------------------------------------------------------------ */
::method isName
  expose lex capSeen
  use arg tok
  if self~castNames~hasIndex(tok) then return .true
  /* a URL names one document exactly */
  if tok~pos('://') > 0 then return .true
  if lex~known(tok) then return .false
  if tok == "'s" then return .false
  /* v0.76: small words of the language are never names, capital or not:
     "If Matthew gave two crackers" had a person called If, and lost Matthew */
  if wordpos(tok, 'if how why while during because although though unless whether since until than whereas despite per vs etc') > 0 then return .false
  if \capSeen~hasIndex(tok) then return .false
  /* "BSF4ooRexx", "Win32": a digit inside a name that starts with a letter */
  inTok = tok~changeStr('-', '')
  if datatype(inTok~left(1), 'M') then if datatype(inTok, 'A') then return .true
  return datatype(inTok, 'M')

/* a run of capitalised words from i: names, and ordinary nouns or
   adjectives the text always capitalises ("Opera House", "North Valley").
   A run with no ordinary word is a person (Liam Carter: LABEL liam, as
   before); a run of two or more with one is a place, named in full. */
::method nameRun
  expose lex capSeen
  use arg toks, i
  j = i
  names = 0
  words_ = 0
  nouns_ = 0
  typeC = ''
  states = ''
  stWords = ''
  head = ''
  lab = ''
  do while j <= toks~items
    t = toks[j]
    if j < toks~items then if self~numNames~hasIndex(t) then if datatype(toks[j + 1], 'N') then do
      words_ = words_ + 2
      lab = lab t toks[j + 1]
      j = j + 2
      iterate
    end
    lead = .false
    if self~isName(t) then names = names + 1
    /* an ordinary word counts only if the text capitalises it where no
       sentence starts: "Search Observatory Hill" is an order, not a place
       called "Search Observatory Hill" */
    else if self~capMid~hasIndex(t) & lex~find(toks, j, 'noun adj') \== .nil then do
      words_ = words_ + 1
      /* v0.71: the one noun in the run says what the thing is */
      tn = lex~find(toks, j, 'noun')
      /* Tom Dyer, 22 December 2026: "Old sal, needs to be treated as Sal who
         has state old. Circular quay has the same rule: Quay with state
         circular". An adjective before the head is a state of the thing, not
         its kind, even when the word is a noun too. "New" is part of a
         place's name (New York is not York). */
      ta = lex~find(toks, j, 'adj')
      if ta \== .nil then if head == '' then if t \== 'new' then if j < toks~items then if self~isName(toks[j + 1]) | lex~find(toks, j + 1, 'noun adj') \== .nil then lead = .true
      if lead then do
        states = (states ta['E']['CONCEPT'])~strip
        stWords = (stWords t)~strip
      end
      else if tn \== .nil then do
        nouns_ = nouns_ + 1
        /* v0.76: of two nouns the last says what it is, "Blues Point
           Tower", unless the name begins with its kind, "Lake Crystal" */
        if nouns_ = 1 then kindFirst = wordpos(t, 'lake mount river cape fort port pier') > 0
        if nouns_ = 1 | \kindFirst then typeC = tn['E']['CONCEPT']
      end
    end
    else leave
    lab = lab t
    if \lead then head = (head t)~strip
    j = j + 1
  end
  if j == i then return .nil
  r = .Directory~new
  r['END'] = j
  r['PLACE'] = .false
  if words_ > 0 then do
    if names + words_ < 2 then return .nil
    r['PLACE'] = .true
    r['LABEL'] = lab~strip
    if nouns_ >= 1 then if names >= 1 | states \== '' then r['TYPE'] = typeC
    if states \== '' then if head \== '' then do
      r['STATES'] = states
      r['STWORDS'] = stWords
      r['HEAD'] = head
      r['CAPS'] = .true
    end
  end
  else r['LABEL'] = toks[i]
  if names + words_ >= 2 then if words_ = 0 then r['LABEL'] = lab~strip
  return r

/* "black Jackson", and "Old Sal" at the start of a sentence: state words, no
   article, then one name. .nil when it is anything else. */
::method statedRun
  expose lex
  use arg toks, i
  j = i
  states = ''
  stWords = ''
  do while j < toks~items
    t = toks[j]
    if t == 'new' | self~isName(t) then leave
    ta = lex~find(toks, j, 'adj')
    if ta == .nil then leave
    states = (states ta['E']['CONCEPT'])~strip
    stWords = (stWords t)~strip
    j = j + 1
  end
  if states == '' then return .nil
  if \self~isName(toks[j]) then return .nil
  if j < toks~items then do
    if toks[j + 1] == "'s" then return .nil
    if self~isName(toks[j + 1]) then return .nil
    if lex~find(toks, j + 1, 'noun') \== .nil then if lex~find(toks, j + 1, 'verb') == .nil then return .nil
  end
  r = .Directory~new
  r['KIND'] = 'name'
  r['LABEL'] = stWords toks[j]
  r['HEAD'] = toks[j]
  r['STATES'] = states
  r['STWORDS'] = stWords
  r['CAPS'] = .false
  r['NEXT'] = j + 1
  return r

/* how many words a name run covers: "Walsh Bay" is two, one name */
::method runWords
  use arg toks, i, run
  return run['END'] - i

/* a noun at token i, disambiguated by the scene. When a word has more than
   one noun sense, prefer the sense that is a part of something already in
   the scene (its whole is present); otherwise the first sense that is not
   a part (the default). A river bank is a part of a body of water, so
   "bank" is a river bank when water is in the scene, and a bank-building
   when it is not. A word with one sense is returned at once, no scene check. */
::method nounSense
  expose lex cs ents
  use arg toks, i
  nouns = .Array~new
  do c over lex~candidates(toks, i)
    if c['E']['POS'] \== 'noun' then iterate
    nouns~append(c)
  end
  if nouns~items = 0 then return .nil
  if nouns~items = 1 then return nouns[1]
  /* v0.67: a sense for a scene (senses.src scene=): "platform" is the
     computer-and-operating-system platform when a system is in the scene,
     "MacOS was an operating system. The tests passed on all platforms." */
  do c over nouns
    f = c['E']['FEATS']
    if \f~hasIndex('scene') then iterate
    do id over self~recent
      if cs~isa(ents[id]~concept, f['scene']) then return c
    end
    do cx over self~context
      if cs~isa(cx, f['scene']) then return c
    end
  end
  do c over nouns
    whole = cs~wholeOf(c['E']['CONCEPT'])
    if whole == '' then iterate
    do id over self~recent
      if cs~isa(ents[id]~concept, whole) then return c
    end
    /* a concept another program observed in the scene (v0.40) */
    do cx over self~context
      if cs~isa(cx, whole) then return c
    end
  end
  /* the default: the first sense that is neither a part nor for a scene */
  do c over nouns
    if c['E']['FEATS']~hasIndex('scene') then iterate
    whole = cs~wholeOf(c['E']['CONCEPT'])
    if whole == '' then return c
    /* v0.77: a battle is part of a war, and stands on its own all the same */
    if self~inClass(whole, '*event') then return c
  end
  return nouns[1]

/* "his five acorns", "the dog's three bones" (v0.73): the number is kept
   on the reference */
::method countedCore
  expose lex
  use arg toks, i, ref
  c = lex~find(toks, i, 'num')
  if c == .nil then return .nil
  core = self~parseCore(toks, i + c['LEN'])
  if core == .nil then return .nil
  ref['COUNT'] = c['E']['FEATS']['val']
  ref['COUNTC'] = c['E']['CONCEPT']
  return core

/* A share of known things (v0.73): "half of the acorns", "half the acorns",
   "a third of his acorns", "two thirds of them". Only of things already
   picked out (the, his, them): "half an hour" is not read here. */
::method parseShare
  expose lex
  use arg toks, i
  n = toks~items
  if i >= n then return .nil
  j = i
  top = 1
  if toks[j] == 'a' then j = j + 1
  else do
    c = lex~find(toks, j, 'num')
    if c \== .nil then do
      top = c['E']['FEATS']['val']
      j = j + c['LEN']
    end
  end
  if j >= n then return .nil
  if \datatype(top, 'W') then return .nil
  if top < 1 then return .nil
  w = toks[j]
  under = 0
  if w == 'half' then under = 2
  else if w == 'percent' then do   /* v0.77: "25% of the acorns" */
    if j > i then under = 100
  end
  else if w == 'quarter' | w == 'quarters' then under = 4
  else if j > i then do
    c = lex~find(.Array~of(w), 1, 'ord')
    if c == .nil then if w~right(1) == 's' then c = lex~find(.Array~of(w~left(w~length - 1)), 1, 'ord')
    if c \== .nil then if datatype(c['E']['FEATS']['val'], 'W') then if c['E']['FEATS']['val'] > 2 then under = c['E']['FEATS']['val']
  end
  if under = 0 then return .nil
  if top >= under then return .nil
  k = j + 1
  if toks[k] == 'of' then k = k + 1
  else if w \== 'half' | j > i then return .nil
  if k > n then return .nil
  inner = self~parseNP(toks, k)
  if inner == .nil then return .nil
  if wordpos(inner['KIND'], 'def poss pron') = 0 then return .nil
  if inner['KIND'] == 'pron' then if toks[k - 1] \== 'of' then return .nil
  ref = .Directory~new
  ref['KIND'] = 'share'
  ref['SHARE'] = top under
  words = ''
  do m = i to j
    words = words toks[m]
  end
  ref['WORDS'] = words~strip
  ref['INNER'] = inner
  ref['NEXT'] = inner['NEXT']
  return ref

/* adjectives then a noun */
::method parseCore
  expose lex
  use arg toks, i, lead = .false
  first = i
  /* "clean and well run": a well has its article (v0.79) */
  if i <= toks~items then if toks[i] == 'well' then if i = 1 | lex~find(toks, max(1, i - 1), 'det poss adj num') == .nil then return .nil
  attrs = ''
  remaining = 0
  do while i <= toks~items
    if toks[i] == ',' then do
      i = i + 1
      iterate
    end
    if toks[i] == 'only' then if i > 1 then if i < toks~items then if self~wordAttr(toks, i) then do
      attrs = attrs 'W:only'      /* "my only friend" (v0.81) */
      i = i + 1
      iterate
    end
    if lex~find(toks, i, 'intens') \== .nil then do
      /* "a very good point" (v0.83): how good is kept and said */
      if i < toks~items then if lex~find(toks, i + 1, 'adj') \== .nil then attrs = attrs 'D:'toks[i]
      i = i + 1
      iterate
    end
    if lex~find(toks, i, 'qual') \== .nil then do
      remaining = 1
      i = i + 1
      iterate
    end
    /* the KLM aircraft, the Pan Am aircraft: a name before a noun says which
       one (only after an article or adjective: "Pip collect" is not a noun) */
    /* "the Circular Quay wharves": a name of one or more words is one
       attribute (N:circular_quay), so it is said as one name */
    nameMod = .false
    okMod = .false
    if i > 1 then if lex~find(toks, i - 1, 'det adj') \== .nil then okMod = .true
    if lead then if i == first then okMod = .true
    if okMod then do
      run = self~nameRun(toks, i)
      if run \== .nil then if run['END'] <= toks~items then if lex~find(toks, run['END'], 'noun adj') \== .nil then nameMod = .true
    end
    if nameMod then do
      attrs = attrs 'N:'run['LABEL']~space(1, '_')
      i = run['END']
      iterate
    end
    n = self~nounSense(toks, i)
    a = lex~find(toks, i, 'adj')
    if n \== .nil then do
      /* an adjective that is also a noun start: prefer adjective if a noun follows */
      useAdj = .false
      if a \== .nil then if lex~find(toks, i + 1, 'noun adj') \== .nil then if \self~verbHere(toks, i + 1) then useAdj = .true
      /* "the latest ooRexx release notes": an adjective before a name that
         says which one */
      if a \== .nil then if \useAdj then if i < toks~items then do
        nr2 = self~nameRun(toks, i + 1)
        if nr2 \== .nil then if nr2['END'] <= toks~items then if lex~find(toks, nr2['END'], 'noun') \== .nil then useAdj = .true
      end
      if \useAdj then if toks[i + n['LEN']] \== 'round' then if \self~homeward(toks, i, i + n['LEN']) then if \self~seenDoing(toks, i, n) then if lex~find(toks, i + n['LEN'], 'noun') \== .nil then if \self~numbered(toks, i + n['LEN']) then if \self~verbHere(toks, i + n['LEN']) then if \self~headHere(toks, i, n) then if attrs == '' | \self~doingNext(toks, i + n['LEN']) then do
        /* a noun before a noun is a modifier: fence post, pollen dust */
        attrs = attrs n['E']['CONCEPT']
        i = i + n['LEN']
        iterate
      end
      if \useAdj then do
        core = .Directory~new
        core['REMAINING'] = remaining
        core['CONCEPT'] = n['E']['CONCEPT']
        core['ATTRS'] = self~attrsSense(attrs~strip, n['E']['CONCEPT'])      /* "a long road", "a long meeting" (v0.92) */
        core['PLURAL'] = n['E']['FEATS']~hasIndex('num')
        core['MASS'] = n['E']['FEATS']~hasIndex('mass')
        core['NEXT'] = i + n['LEN']
        return core
      end
    end
    /* "my first book", "a second chance", "the revised document" (v0.81): the
       word itself is kept, W:first */
    if a == .nil then if i > 1 then if i < toks~items then if self~wordAttr(toks, i) then do
      attrs = attrs 'W:'toks[i]
      i = i + 1
      iterate
    end
    if a == .nil then return .nil
    attrs = attrs a['E']['CONCEPT']
    i = i + a['LEN']
  end
  return .nil

::method wordAttr
  expose lex
  use arg toks, i
  if toks[i]~right(4) == '-old' then return .true      /* 2-year-old */
  if toks[i]~pos('-') > 1 then if datatype(toks[i]~left(toks[i]~pos('-') - 1), 'W') then if lex~find(toks, i + 1, 'noun') \== .nil then return .true      /* 10-gallon */
  /* "the largest dog" (v0.82) */
  if i < toks~items then if toks[i]~right(3) == 'est' then if lex~find(toks, i + 1, 'noun') \== .nil then if lex~find(toks, i, 'noun adj') == .nil then do st over .Array~of(toks[i]~left(toks[i]~length - 3), toks[i]~left(toks[i]~length - 2), toks[i]~left(max(1, toks[i]~length - 4)), toks[i]~left(max(1, toks[i]~length - 4))'y')
    if lex~find(.Array~of(st), 1, 'adj') \== .nil then return .true
  end
  if lex~find(toks, i + 1, 'noun adj') == .nil then return .false
  if toks[i] == 'only' then return lex~find(toks, i - 1, 'poss') \== .nil      /* "my only friend" */
  if lex~find(toks, i, 'ord') \== .nil then return lex~find(toks, i - 1, 'poss') \== .nil | wordpos(toks[i - 1], 'a an') > 0
  if toks[i - 1] == 'only' then if i < 3 then return .false
  if toks[i - 1] == 'only' then if lex~find(toks, i - 2, 'det poss') == .nil then return .false      /* "The waves only touched ..." */
  /* "ate fried fish", "with melted butter" (v0.114) */
  if lex~find(toks, i - 1, 'det poss adj') == .nil then do
    if wordpos(toks[i - 1], 'has have had having is are was were am be been being get gets got and or to') > 0 then return .false
    if lex~find(toks, i - 1, 'verb prep num') == .nil | lex~find(toks, i - 1, 'aux modal') \== .nil then return .false
  end
  if lex~find(toks, i, 'noun adj num') \== .nil then return .false
  if lex~find(toks, i + 1, 'noun') == .nil then return .false
  /* "this was good": "was" says nothing of what good this is (v0.84) */
  if wordpos(toks[i], 'was were had did') > 0 then return .false
  do c over lex~candidates(toks, i)
    if c['E']['POS'] == 'verb' then if c['E']['FEATS']['form'] == 'past' then return .true
  end
  return .false

/* "acorn number one": number is no thing there (v0.80) */
::method numbered
  expose lex
  use arg toks, j
  if j >= toks~items then return .false
  return lex~find(toks, j, 'numword') \== .nil & lex~find(toks, j + 1, 'num') \== .nil

/* v0.76: is the noun at i the head, though a noun word follows? "nine shirts
   yesterday", "three families living here": a day word is not what the
   shirts are of, and a plural is not a modifier of an -ing word */
::method headHere
  expose lex
  use arg toks, i, n
  j = i + n['LEN']
  if j > toks~items then return .false
  if self~whenAt(toks, j) > 0 then return .true
  /* "things like bones" (v0.88) was held as bones, of the kinds thing and like */
  if toks[j] == 'like' then return .true
  if n['E']['FEATS']~hasIndex('num') then if toks[j]~length > 4 then if toks[j]~right(3) == 'ing' then return .true
  /* "the rays feel soft", "the dogs like it" (v0.81) */
  if n['E']['FEATS']~hasIndex('num') then if j < toks~items then if lex~find(toks, j + 1, 'adj det pron poss inf') \== .nil then do
    vb = .false
    do c over lex~candidates(toks, j)
      if c['E']['POS'] == 'verb' then if c['E']['FEATS']['form'] == 'base' then vb = .true
    end
    if vb then if lex~find(toks, j + 1, 'noun') == .nil then return .true
  end
  /* "trees drop seeds" (v0.88): several things, a verb that agrees, several
     things: not a seed of a drop of a tree. Only before the first verb, and
     not for a word that is always plural ("sports events", "goods trains"). */
  if n['E']['FEATS']~hasIndex('num') then if j < toks~items then if wordpos(toks[i], 'sports goods savings arms clothes news systems sales') = 0 then if lex~find(toks, j + 1, 'noun') \== .nil then if lex~find(toks, j + 1, 'noun')['E']['FEATS']~hasIndex('num') then do
    vb = .false
    do c over lex~candidates(toks, j)
      if c['E']['POS'] == 'verb' then if c['E']['FEATS']['form'] == 'base' then vb = .true
    end
    do k = 1 to i - 1
      if vb then if lex~find(toks, k, 'verb aux modal') \== .nil then vb = .false
    end
    if vb then return .true
  end
  /* "took the cat camping": a cat is no kind of camping (v0.80) */
  if toks[j]~length > 5 then if toks[j]~right(3) == 'ing' then if i > 1 then if self~livingKind(n['E']['CONCEPT']) then return .true
  return self~onlyVerb(toks, i, j, n['E']['FEATS']~hasIndex('num'))

/* v0.79: "the tests pass", "the test passes": the noun word at j is the one
   word of the sentence that can be its verb, and it agrees with the noun
   before it, so it is the verb */
::method onlyVerb
  expose lex
  use arg toks, i, j, plural
  if wordpos(toks[j], 'pass passes fail fails run runs work works stop stops start starts') = 0 then return .false   /* "the release notes" is no sentence */
  want = 'pres3'
  if plural then want = 'base'
  ok = .false
  do c over lex~candidates(toks, j)
    if c['E']['POS'] == 'verb' then if c['E']['FEATS']['form'] == want then ok = .true
  end
  if \ok then return .false
  do k = 1 to toks~items
    if k < i | k > j then if lex~find(toks, k, 'verb aux modal') \== .nil then return .false
  end
  return .true

/* "is actually quite small", "completely sad" (v0.80): past the words before
   an adjective that say how, to it, or to a word of degree before it. Each
   is noted as passed over. "too much" is not much: it is left. */
::method degrees
  expose lex
  use arg t, i, n, p
  j = i
  do while j < n
    if lex~find(t, j, 'adj') \== .nil then leave
    if lex~find(t, j, 'adv intens') == .nil then leave
    j = j + 1
  end
  if j = i then if t[j] \== 'pretty' then return i
  /* "free and pretty good": pretty is how good */
  if t[j] == 'pretty' then if j < n then if lex~find(t, j + 1, 'adj') \== .nil then if lex~find(t, j + 1, 'noun') == .nil | j + 1 = n then do
    if p \== .nil then self~passedOver(p, t, j, 1, 'deg')
    return j + 1
  end
  if wordpos(t[j], 'much many') > 0 then return i
  if lex~find(t, j, 'adj') == .nil then return i
  de = lex~find(t, j - 1, 'intens')
  if de \== .nil then if de['E']['CONCEPT'] \== '-' then if de['E']['CONCEPT'] \== '' then j = j - 1
  if p \== .nil then do m = i to j - 1
    self~passedOver(p, t, m, 1, 'deg')
  end
  return j

/* the phrases that follow a copula and what it says (v0.79): as many as
   there are. The first place not read is given back. */
::method tails
  use arg t, i, n, p
  roles = p['ROLES']
  do while i <= n
    j = self~tailItem(t, i, n, p, 'at')
    if j > i then do
      i = j
      iterate
    end
    pp = self~parsePP(t, i)
    if pp == .nil then leave
    role = pp['ROLE']
    if roles~hasIndex(role) then role = role||'2'
    if roles~hasIndex(role) then leave
    roles[role] = pp
    i = pp['NEXT']
  end
  return i

/* "the best dog in the world", "a city in Spain": where goes with the noun;
   it does not say where the subject is standing (v0.79) */
::method kindTails
  use arg t, i, n, p
  roles = p['ROLES']
  had = roles~hasIndex('at')
  i = self~tails(t, i, n, p)
  if \had then if roles~hasIndex('at') then do
    roles['place'] = roles['at']
    roles~remove('at')
  end
  return i

/* v0.84: "the best food [that] I have ever had": the clause says which food,
   and the thing itself is what is missing from it. It is held as said
   (WHICH, and GAP the role that is missing); the reader does not go on to
   say that anybody had the best food. */
::method whichTail
  expose lex
  use arg t, i, n, p, what = 'ident'
  if wordpos(p['ACT'], 'narrate content') = 0 | i > n then return .false
  if p['ROLES']~hasIndex('content') then return .false
  j = i
  if wordpos(t[i], 'that who which') > 0 then j = i + 1
  if j >= n then return .false
  if lex~find(t, j, 'pron det poss') == .nil then if \self~isName(t[j]) then return .false
  if lex~find(t, j, 'pron') \== .nil then if wordpos(t[j], 'i you he she it we they') = 0 then return .false
  sub = t~section(j, n - j + 1)~~append('the')~~append('thing')~~append('.')
  inner = self~parseClause(sub, 'content')
  if inner == .nil then return .false
  if inner['NOTE'] \== '' | inner['EVENT'] == '' then return .false
  if \inner['ROLES']~hasIndex('agent') then return .false
  if \inner['ROLES']~hasIndex('patient') then return .false
  if inner['ROLES']~hasIndex('content') then return .false
  /* the missing thing must be what was missing, and not part of a longer
     phrase the clause ends with */
  g = inner['ROLES']['patient']
  if \g~isA(.Directory) then return .false
  if g['KIND'] \== 'def' | g['NEXT'] \= sub~items then return .false
  if g['CORE']['CONCEPT'] \== lex~find(.Array~of('thing'), 1, 'noun')['E']['CONCEPT'] then return .false
  /* "the note that Kim read": he does not "read" it, so he did */
  if inner['FORM'] == 'base' then if inner['MODAL'] == '' then if \t~hasItem('does') then if \t~hasItem('do') then if inner['ROLES']['agent']~isA(.Directory) then if lex~find(t, j, 'pron') == .nil | wordpos(t[j], 'he she it') > 0 then if \inner['ROLES']['agent']~hasIndex('CORE') then inner['FORM'] = 'past'
  inner['ROLES']['patient'] = p['ROLES'][what]
  inner['GAP'] = 'patient'
  inner['WHICH'] = 1
  inner['THATCL'] = 1
  p['ROLES']['content'] = inner
  return .true

/* does a phrase single one thing out: "the best", "the only", "the kindest"? (v0.84) */
::method singlesOut
  expose lex
  use arg head
  do w over head
    if wordpos(w, 'best worst most least only first last next') > 0 then return .true
    if w~right(3) == 'est' then if lex~find(.Array~of(w), 1, 'noun adj verb') == .nil then return .true
  end
  return .false

/* is the phrase an hour, a day, a week (v0.75)? */
::method timeUnit
  expose cs
  use arg np
  if \np~hasIndex('CORE') then return .false
  if np['CORE'] == .nil then return .false
  return self~inClass(np['CORE']['CONCEPT'], '*span')

/* v0.75: what "each" shares out over, once the things are known: the one
   role that is more than one thing. "The jars had four acorns each": the
   jars; "Mara gave the dogs two acorns each": the dogs; "sold three pizzas
   for two dollars each": the pizzas. Two such roles, or none, and "each"
   is unread: nothing is guessed. */
::method eachOver
  expose ents
  use arg p
  roles = p['ROLES']
  want = p['EACHWORD']
  if want == 'last' then do
    want = 'agent holder recipient to'
    if roles~hasIndex('for') | roles~hasIndex('instrument') then want = 'patient'
  end
  hits = ''
  do r over want~subWords
    if \roles~hasIndex(r) then iterate
    v = roles[r]
    if \v~isA(.String) then iterate
    if v~pos('@') > 0 then parse var v . '@' v
    many = v~pos('KINDS:') = 1
    if ents~hasIndex(v) then many = ents[v]~plural == 1 | ents[v]~members \== ''
    if many then hits = hits v
  end
  if words(hits) = 1 then roles['each'] = hits~strip
  else if self~missRef == '' then self~missRef = 'each'
  return

/* v0.72: "at the bait shop mending nets": an -ing verb with its own noun
   after it is what someone was doing, not one more modifier of the nets.
   Asked only once the noun before it has a modifier of its own. */
::method doingNext
  expose lex
  use arg toks, i
  if i >= toks~items then return .false
  do c over lex~candidates(toks, i)
    if c['E']['POS'] == 'verb' then if c['E']['FEATS']['form'] == 'ing' then return lex~find(toks, i + c['LEN'], 'noun det adj num') \== .nil
  end
  return .false

/* a noun phrase from toks[i]; .nil if there is none. From v0.55 the
   phrase also keeps its first and last token (TOK1, TOKN: the objects,
   not copies), so readObservations can say which items it came from. */
::method parseNP
  expose lex
  use arg toks, i
  ref = self~parseNP0(toks, i)
  /* "picked the shrimp back up" (v0.118): back is no noun after one */
  if ref \== .nil then if datatype(ref['NEXT'], 'W') then if ref['NEXT'] > i + 2 then if ref['NEXT'] - 1 <= toks~items then if toks[ref['NEXT'] - 1] == 'back' then if lex~find(toks, ref['NEXT'] - 2, 'noun') \== .nil then if lex~find(toks, ref['NEXT'] - 2, 'det poss num adj') == .nil then ref = self~parseNP0(toks~section(1, ref['NEXT'] - 2), i)
  if ref == .nil then ref = self~parseShort(toks, i)
  if ref == .nil then return .nil
  /* "Kim's brother's car", "the dog's owner's car" (v0.116) */
  do while ref['KIND'] == 'poss'
    if \ref~hasIndex('OWNER') then leave
    nx = ref['NEXT']
    if nx >= toks~items then leave
    if toks[nx] \== "'s" then leave
    core = self~parseCore(toks, nx + 1)
    if core == .nil then leave
    outer = .Directory~new
    outer['KIND'] = 'poss'
    outer['OWNER'] = ref
    outer['CORE'] = core
    outer['NEXT'] = core['NEXT']
    ref = outer
  end
  /* "two glasses", "glasses of milk" are to drink from (v0.117); "her
     glasses" are to see with */
  if ref~hasIndex('CORE') then if ref['CORE'] \== .nil then if datatype(ref['NEXT'], 'W') then if ref['NEXT'] - 1 <= toks~items then if toks[ref['NEXT'] - 1] == 'glasses' then do
    of = .false
    if ref['NEXT'] <= toks~items then of = toks[ref['NEXT']] == 'of'
    if of | self~numAt(toks, i) \== '' then do
      g = lex~find(.Array~of('glass'), 1, 'noun')
      if g \== .nil then ref['CORE']['CONCEPT'] = g['E']['CONCEPT']
    end
  end
  /* "gave him the rest" (v0.118): what was left, and no sleep */
  if ref['KIND'] == 'def' then if toks[i] == 'the' then if datatype(ref['NEXT'], 'W') then if ref['NEXT'] = i + 2 then if toks[i + 1] == 'rest' then if lex~entries~hasIndex('*remainder') then ref['CORE']['CONCEPT'] = lex~entries['*remainder'][1]['CONCEPT']
  /* "sat at the back" (v0.118): the far side, and nobody's back */
  if ref['KIND'] == 'def' then if toks[i] == 'the' then if datatype(ref['NEXT'], 'W') then if ref['NEXT'] = i + 2 then if toks[i + 1] == 'back' then if lex~entries~hasIndex('*back-place') then ref['CORE']['CONCEPT'] = lex~entries['*back-place'][1]['CONCEPT']
  if ref['KIND'] == 'poss' then if i + 2 < toks~items then if toks[i] == 'the' & toks[i + 1] == 'back' & toks[i + 2] == 'of' then if ref['OWNER']~isA(.Directory) then if ref['OWNER']~hasIndex('CORE') then if ref['OWNER']['CORE'] \== .nil then if \self~livingKind(ref['OWNER']['CORE']['CONCEPT']) then if lex~entries~hasIndex('*back-place') then ref['CORE']['CONCEPT'] = lex~entries['*back-place'][1]['CONCEPT']
  /* "walked home like Tom" (v0.89): not one Tom who is home and like */
  if ref~hasIndex('NEXT') then if datatype(ref['NEXT'], 'W') then do k = i + 1 to min(ref['NEXT'], toks~items + 1) - 2
    if toks[k] == 'like' then return .nil
  end
  if ref~hasIndex('TOK1') then return ref
  if \ref~hasIndex('NEXT') then return ref
  if i > toks~items then return ref
  /* v0.77: "a dog called Rex": one dog, and its name. It was read as a dog
     and, besides, a dog called Rex. */
  if ref['KIND'] == 'indef' then if \ref~hasIndex('COUNT') | ref['COUNT'] == '' then do
    nm = ref['NEXT']
    if nm < toks~items then if wordpos(toks[nm], 'called named') > 0 then if self~isName(toks[nm + 1]) then do
      ref['APPNAME'] = toks[nm + 1]
      ref['NEXT'] = nm + 2
    end
  end
  n = ref['NEXT'] - 1
  if n < i | n > toks~items then n = i
  ref['TOK1'] = toks[i]
  ref['TOKN'] = toks[n]
  return ref

/* v0.78: a number or "some" with the noun left out, "18 more", "some got
   off", "ate three": things of the kind just counted (resolveShort). And
   "the rest". Tried only where no noun phrase reads. */
::method parseShort
  expose lex
  use arg toks, i
  if i > toks~items then return .nil
  ref = .Directory~new
  if i < toks~items then if toks[i] == 'the' & toks[i + 1] == 'rest' then do
    ref['KIND'] = 'short'
    ref['REST'] = 1
    ref['NEXT'] = i + 2
    if i + 2 <= toks~items then if toks[i + 2] == 'of' then return .nil
    return ref
  end
  nm = self~numAt(toks, i)
  if nm \== '' then do
    if \datatype(word(nm, 1), 'W') then return .nil
    ref['COUNT'] = word(nm, 1)
    nn = lex~find(toks, i, 'num')
    if nn == .nil then return .nil
    ref['COUNTC'] = nn['E']['CONCEPT']
    j = i + word(nm, 2)
  end
  else do
    if toks[i] \== 'some' then return .nil
    j = i + 1
  end
  if j <= toks~items then if toks[j] == 'more' then do
    ref['MORE'] = 1
    j = j + 1
  end
  if j <= toks~items then do
    if wordpos(toks[j], '. , ! ? ; and but while') = 0 then do
      if wordpos(toks[j], "of percent times than am pm o'clock out per or 's :") > 0 then return .nil
      if lex~find(toks, j, 'verb modal aux prep adv') == .nil then return .nil
      if lex~find(toks, j, 'num unit') \== .nil then return .nil
    end
  end
  ref['KIND'] = 'short'
  ref['NEXT'] = j
  return ref

/* v0.78: the kind left out is that of the things last counted: the nearest
   earlier clause with a counted or plural thing doing or done to. Two kinds
   there ("3 cats and 2 dogs. Two ran.") and nobody can say which: unread.
   Whoever acts must be living. */
::method doerOf
  use arg p
  do r over .Array~of('agent', 'holder')
    if p['ROLES'][r]~isA(.String) then return p['ROLES'][r]
  end
  return ''

::method resolveShort
  expose ents cs lex
  use arg ref, role, p
  say_ = 'the rest'
  if \ref~hasIndex('REST') then do
    say_ = 'some'
    if ref~hasIndex('COUNT') then say_ = ref['COUNT']
    if ref['MORE'] == 1 then say_ = say_ 'more'
  end
  someC = lex~find(.Array~of('some'), 1, 'adj')['E']['CONCEPT']
  moreC = lex~find(.Array~of('more'), 1, 'adj')['E']['CONCEPT']
  kinds = ''
  from = ''
  if p \== .nil then if wordpos(role, 'agent holder patient') > 0 then do
    if ref~hasIndex('REST') then if role == 'holder' then if p['ROLES']['kind']~isA(.String) then kinds = p['ROLES']['kind']
    ord = self~order
    steps = 0
    if kinds == '' then do k = ord~items to 1 by -1 while steps < 4
      steps = steps + 1
      q = self~props[ord[k]]
      if q == p then iterate
      /* what he had left is of what he had, not of what somebody else did;
         "five more" may follow the clause just before, whoever it is about */
      if role == 'patient' then do
        if self~doerOf(q) \== self~doerOf(p) then if \(ref['MORE'] == 1 & steps = 1) then iterate
      end
      do r over .Array~of('agent', 'holder', 'patient')
        v = q['ROLES'][r]
        if \v~isA(.String) then iterate
        if \ents~hasIndex(v) then iterate
        ids = v
        if ents[v]~members \== '' then ids = ents[v]~members
        do id over ids~subWords
          e = ents[id]
          if e~name \== '' then iterate
          if \e~plural then iterate
          if role == 'agent' then if \self~livingKind(e~concept) then iterate
          if wordpos(e~concept, kinds) = 0 then kinds = (kinds e~concept)~strip
          if from == '' then from = id
        end
      end
      if kinds \== '' then leave
    end
  end
  if words(kinds) \= 1 then do
    self~missRef = say_
    return ''
  end
  core = .Directory~new
  core['CONCEPT'] = kinds
  core['PLURAL'] = .true
  core['ATTRS'] = ''
  if ref~hasIndex('COUNT') then core['PLURAL'] = ref['COUNT'] \= 1
  /* the kind only: "3 red apples", then "2 more", may be green ones */
  if \ref~hasIndex('REST') then if \ref~hasIndex('COUNT') then core['ATTRS'] = (someC core['ATTRS'])~strip
  if ref['MORE'] == 1 then if ref~hasIndex('COUNT') then core['ATTRS'] = (moreC core['ATTRS'])~strip
  e = self~makeOf(core)
  e~intro = 'bare'
  if ref~hasIndex('COUNT') then e~intro = 'indef'
  if ref~hasIndex('REST') then e~restOf = 1
  if from \== '' then e~kindFrom = from
  if ref~hasIndex('COUNT') then self~setCount(e, ref)
  if p['LEFT'] == 1 then do
    e~remaining = 1
    e~saidLeft = 1
  end
  self~mention(e~id)
  return e~id

/* is a kind a living one? The kind is the one "who" and "she" need. */
::method unnamedFor
  use arg f
  if f['num'] \== 'sg' then return 'they'
  if f['gender'] == 'm' then return 'he'
  if f['gender'] == 'f' then return 'she'
  return 'it'

/* v0.81: has the text brought in nothing that the pronoun with features f
   could mean? What the same clause already speaks of does not count: in
   "Kim likes her" she is not Kim. When there is something, and it was not
   chosen, the sentence stays unread, as before. */
::method nobodyFor
  expose ents cs
  use arg f, p
  if self~lastKinds \== '' then if f['num'] == 'pl' then return .false
  here = ''
  if p \== .nil then do v over p['ROLES']~allItems
    if v~isA(.String) then here = here v~translate('  ', '@:')
  end
  do id over ents~allIndexes
    e = ents[id]
    if e~person \== '' | e~demo \== '' then iterate
    if e~unnamed \== '' then if e~unnamed \== self~unnamedFor(f) then iterate
    if wordpos(id, here) > 0 then iterate
    if self~placeNames~hasIndex(id) then iterate
    if f~hasIndex('gender') then do
      if e~gender \== '' then if e~gender \== f['gender'] then iterate
      if e~name \== '' then return .false
      if e~concept == '' then return .false
      if cs~isa(e~concept, f['need']) then return .false
      iterate
    end
    if f['num'] == 'sg' then if e~name \== '' then iterate
    if f['avoid'] == 'named' then if self~inClass(e~concept, '*somebody') then iterate      /* "it" is nobody (v0.84) */
    return .false
  end
  return .true

::method livingKind
  expose cs lex
  use arg c
  f = lex~find(.Array~of('she'), 1, 'pron')['E']['FEATS']
  return cs~isa(c, f['need'])

::method parseNP0
  expose lex ents
  use arg toks, i
  /* "Kim is like Tom" (v0.89): "like Tom" was a Tom who is like, and Kim was Tom */
  if i < toks~items then if toks[i] == 'like' then return .nil
  /* v0.80: the very thing another clause of the sentence spoke of */
  if i <= toks~items then if self~heldRefs~hasIndex(toks[i]) then do
    ref = .Directory~new
    ref['KIND'] = 'held'
    ref['ID'] = toks[i]~substr(5)
    ref['CONCEPT'] = ents[ref['ID']]~concept
    ref['NEXT'] = i + 1
    return ref
  end
  /* v0.78: "the rest of the acorns": the remaining acorns */
  if i + 4 <= toks~items then if toks[i] == 'the' & toks[i + 1] == 'rest' & toks[i + 2] == 'of' then do
    t2 = toks~section(1, i - 1)
    if lex~find(toks, i + 3, 'det') == .nil then if wordpos(toks[i + 3], 'her his its their my your our') = 0 then return .nil
    t2~append(toks[i + 3])
    t2~append('remaining')
    t2~appendAll(toks~section(i + 4))
    inner = self~parseNP(t2, i)
    if inner == .nil then return .nil
    if \inner~hasIndex('CORE') then return .nil
    inner['NEXT'] = inner['NEXT'] + 2
    return inner
  end
  /* v0.71: a noun and a letter the text capitalises is a labelled thing,
     "Jar A", "bucket B": a name, and that kind of thing. "a" is the
     article when a noun phrase can follow it. */
  if i < toks~items then do
    lbN = self~lex~find(toks, i, 'noun')
    if lbN \== .nil then if \lbN['E']['FEATS']~hasIndex('num') then if i + lbN['LEN'] <= toks~items then do
      lbT = toks[i + lbN['LEN']]
      lbOk = .false
      if lbT~length = 1 then if datatype(lbT, 'M') then if self~capMid~hasIndex(lbT) then lbOk = .true
      lbNx = i + lbN['LEN'] + 1
      if lbOk then if lbT == 'a' then if lbNx <= toks~items then if self~lex~find(toks, lbNx, 'noun adj num') \== .nil then lbOk = .false
      if lbOk then do
        lbR = .Directory~new
        lbR['KIND'] = 'name'
        lbR['LABEL'] = toks~section(i, lbN['LEN'])~makeString('L', ' ') lbT
        lbR['TYPE'] = lbN['E']['CONCEPT']
        lbR['NEXT'] = lbNx
        return lbR
      end
    end
  end
  if i > toks~items then return .nil
  ref = .Directory~new
  /* 3:10, 3:20 pm, about 3:20 */
  ci = i
  if lex~find(toks, ci, 'intens') \== .nil then if ci < toks~items then ci = ci + 1
  tk = toks[ci]
  if tk~pos(':') > 1 then do
    parse var tk hh ':' mm
    if datatype(hh, 'W') then if datatype(mm, 'W') then if mm~length = 2 then do
      ref['KIND'] = 'clock'
      ref['CONCEPT'] = lex~clockConcept
      ref['MIN'] = hh * 60 + mm
      ref['APPROX'] = (ci > i)
      ref['NEXT'] = ci + 1
      if ci < toks~items then if lex~find(toks, ci + 1, 'clockmark') \== .nil then ref['NEXT'] = ci + 2
      return ref
    end
  end
  tti = self~timeThatIs(toks, i)
  if tti \== .nil then return tti
  /* v0.84: "at six", "at six o'clock", "at 5 pm" */
  hn = self~numAt(toks, ci)
  if hn \== '' then if word(hn, 2) = 1 then if datatype(word(hn, 1), 'W') then if word(hn, 1) >= 1 then if word(hn, 1) <= 12 then do
    hh = word(hn, 1)
    hx = ci + 1
    hm = ''
    if hx <= toks~items then do
      if toks[hx] == "o'clock" then hm = 'oclock'
      else if lex~find(toks, hx, 'clockmark') \== .nil then hm = toks[hx]
    end
    bare = .false
    if hm == '' then if i > 1 then if toks[i - 1] == 'at' then do
      if hx > toks~items then bare = .true
      else bare = wordpos(toks[hx], '. , ! ? and but on in') > 0
    end
    /* "slept until nine", "open from nine to five" (v0.118) */
    if hm == '' then if i > 1 then if \bare then do
      if wordpos(toks[i - 1], 'until till since') > 0 then do
        if hx > toks~items then bare = .true
        else bare = wordpos(toks[hx], '. , ! ? and but on') > 0
      end
      /* "home by eight" (v0.121); "grew by eight" is how much */
      if toks[i - 1] == 'by' then if hx > toks~items - (wordpos(toks[toks~items], '. !') > 0) then do bw over .Array~of('home', 'back', 'here', 'there', 'ready', 'finish', 'finished', 'arrive', 'done', 'asleep', 'up', 'leave')
        if toks~hasItem(bw) then bare = .true
      end
      if toks[i - 1] == 'from' then if hx < toks~items then if toks[hx] == 'to' then if self~numAt(toks, hx + 1) \== '' then bare = word(self~numAt(toks, hx + 1), 1) <= 12 & hx + 1 + word(self~numAt(toks, hx + 1), 2) > toks~items - (wordpos(toks[toks~items], '. !') > 0)
      if toks[i - 1] == 'to' then if i > 3 then if toks[i - 3] == 'from' then if self~numAt(toks, i - 2) \== '' then if word(self~numAt(toks, i - 2), 1) <= 12 then if hx > toks~items - (wordpos(toks[toks~items], '. !') > 0) then bare = .true
    end
    if hm \== '' | bare then do
      ref['KIND'] = 'clock'
      ref['CONCEPT'] = lex~clockConcept
      ref['MIN'] = hh * 60
      if hm~left(1) == 'p' then if hh < 12 then ref['MIN'] = hh * 60 + 720
      if hm~left(1) == 'a' then if hh = 12 then ref['MIN'] = 0
      ref['APPROX'] = (ci > i)
      ref['NEXT'] = hx + (hm \== '')
      /* said back as it was written: "six o'clock", "5 pm" */
      self~hoursSaid[ref['MIN']] = word('one two three four five six seven eight nine ten eleven twelve', hh) "o'clock"
      if hm \== '' then if hm \== 'oclock' then self~hoursSaid[ref['MIN']] = toks[ci] hm
      return ref
    end
  end
  /* the North Valley, the Causeway Heights: a proper name with its article */
  c = lex~find(toks, i, 'det')
  if c \== .nil then if c['E']['FEATS']['kind'] == 'def' then do
    run = self~nameRun(toks, i + c['LEN'])
    /* but "the KLM aircraft" is an aircraft: the names say which */
    if run \== .nil then if lex~find(toks, run['END'], 'noun') \== .nil then run = .nil
    if run \== .nil then do
      ref['KIND'] = 'name'
      ref['LABEL'] = run['LABEL']
      if run~hasIndex('STATES') then do
        ref['STATES'] = run['STATES']
        ref['STWORDS'] = run['STWORDS']
        ref['CAPS'] = .true
        ref['HEAD'] = run['HEAD']
      end
      ref['NEXT'] = run['END']
      return ref
    end
  end
  /* v0.75: "each of the jars", "each of them": the jars, one by one */
  if i + 1 < toks~items then if toks[i] == 'each' then if toks[i + 1] == 'of' then do
    inner = self~parseNP(toks, i + 2)
    if inner == .nil then return .nil
    if wordpos(inner['KIND'], 'def poss pron') = 0 then return .nil
    if inner['KIND'] \== 'pron' then if \inner['CORE']['PLURAL'] then return .nil
    inner['EACHOF'] = 1
    return inner
  end
  /* all three of us */
  c = lex~find(toks, i, 'det')
  if c \== .nil then if c['E']['FEATS']['kind'] == 'all' then do
    j = i + c['LEN']
    nn = lex~find(toks, j, 'num')
    if nn \== .nil then j = j + nn['LEN']
    /* "light all the lanterns", "all the money" (v0.57): all, then a noun
       phrase with "the" (or this, these, his ...), is that phrase whole */
    if nn == .nil then if j <= toks~items then if toks[j] \== 'of' then if lex~find(toks, j, 'det poss') \== .nil then do
      inner = self~parseNP(toks, j)
      if inner \== .nil then if inner~hasIndex('KIND') then if wordpos(inner['KIND'], 'def poss') > 0 then do
        ref['KIND'] = 'allof'
        ref['INNER'] = inner
        ref['COUNT'] = ''
        ref['NEXT'] = inner['NEXT']
        return ref
      end
    end
    /* "All were good", "Kim liked all three" (v0.85): all of them */
    alone = j > toks~items
    if \alone then alone = wordpos(toks[j], '. , ! ? ; and but were are') > 0
    if alone then if nn == .nil then alone = i = 1 & j <= toks~items
    if alone & c['LEN'] = 1 then if toks[i] == 'all' then do
      inner = self~parseNP(.Array~of('them'), 1)
      if inner \== .nil then do
        ref['KIND'] = 'allof'
        ref['INNER'] = inner
        ref['COUNT'] = ''
        if nn \== .nil then do
          ref['COUNT'] = nn['E']['FEATS']['val']
          ref['COUNTC'] = nn['E']['CONCEPT']
        end
        ref['NEXT'] = j
        return ref
      end
    end
    if j < toks~items then if toks[j] == 'of' then do
      inner = self~parseNP(toks, j + 1)
      if inner \== .nil then do
        ref['KIND'] = 'allof'
        ref['INNER'] = inner
        if nn \== .nil then do
          ref['COUNT'] = nn['E']['FEATS']['val']
          ref['COUNTC'] = nn['E']['CONCEPT']
        end
        else ref['COUNT'] = ''
        ref['NEXT'] = inner['NEXT']
        return ref
      end
    end
  end
  c = lex~find(toks, i, 'pron')
  if c \== .nil then if lex~find(toks, i, 'poss det') \== .nil then do
    pc = self~parseCore(toks, i + 1)
    if pc == .nil then if lex~find(toks, i, 'poss') \== .nil then pc = self~countedCore(toks, i + 1, .Directory~new)
    if pc \== .nil then do
      /* "That makes complete sense": "that" with a plural after it is the
         pronoun, not "that makes" (the brands) (v0.39) */
      keepPron = .false
      if c['E']['FEATS']~hasIndex('demo') then if (c['E']['FEATS']['num'] == 'sg') == pc['PLURAL'] then keepPron = .true
      if \keepPron then c = .nil
    end
  end
  if c \== .nil then do
    ref['KIND'] = 'pron'
    ref['FEATS'] = c['E']['FEATS']
    ref['LABEL'] = c['E']['LABEL']
    ref['NEXT'] = i + c['LEN']
    return ref
  end
  c = lex~find(toks, i, 'poss')
  if c \== .nil then do
    core = self~parseCore(toks, i + c['LEN'])
    if core == .nil then core = self~countedCore(toks, i + c['LEN'], ref)
    if core == .nil then return .nil
    owner = .Directory~new
    owner['KIND'] = 'pron'
    owner['FEATS'] = c['E']['FEATS']
    /* "their", so a note can name it (v0.45: it said "The NIL object") */
    owner['LABEL'] = c['E']['LABEL']
    ref['KIND'] = 'poss'
    ref['OWNER'] = owner
    ref['CORE'] = core
    ref['NEXT'] = core['NEXT']
    /* my brother, Noah: the name is the person, the noun his relation to the speaker */
    nx = core['NEXT']
    if nx < toks~items then if toks[nx] == ',' then if self~isName(toks[nx + 1]) then do
      ref['APPNAME'] = toks[nx + 1]
      ref['NEXT'] = nx + 2
      do while ref['NEXT'] <= toks~items
        if \self~isName(toks[ref['NEXT']]) then leave
        ref['NEXT'] = ref['NEXT'] + 1
      end
    end
    return ref
  end
  c = lex~find(toks, i, 'deixis')
  /* "outside" on its own is a place (v0.86); "outside the house" is not */
  if c \== .nil then if wordpos(toks[i], 'outside inside') > 0 then if i < toks~items then if wordpos(toks[i + 1], '. , ! ? ; and but is was are were when because while') = 0 then if lex~find(toks, i + 1, 'adv prep conj') == .nil then c = .nil
  if c \== .nil then do
    ref['KIND'] = 'deixis'
    ref['CONCEPT'] = c['E']['CONCEPT']
    ref['NEXT'] = i + c['LEN']
    return ref
  end
  c = lex~find(toks, i, 'verb')
  /* v0.77: "two pages of reading homework": the kind of homework */
  if c \== .nil then if i > 1 then if toks[i - 1] == 'of' then if lex~find(toks, i, 'noun') \== .nil then if lex~find(toks, i + 1, 'noun') \== .nil then c = .nil
  if c \== .nil then if c['E']['FEATS']['form'] == 'ing' then do
    if c['E']['FEATS']~hasIndex('cop') | toks[i] == 'being' then return .nil      /* "being in a relationship" (v0.82) */
    inner = self~parseNP(toks, i + c['LEN'])
    ref['KIND'] = 'gerund'
    ref['EVENT'] = c['E']['CONCEPT']
    ref['PATIENT'] = inner
    ref['NEXT'] = i + c['LEN']
    /* "developing mailing lists": two doings is one too many (v0.83) */
    if inner \== .nil then if inner['KIND'] == 'gerund' then return .nil
    if inner \== .nil then ref['NEXT'] = inner['NEXT']
    return ref
  end
  /* "any dog would do" (v0.82): the kind, with its any; it was taken for
     whatever dogs there were */
  if i < toks~items then if toks[i] == 'any' then if toks[i + 1] \== 'of' then do
    inner = self~parseNP(toks, i + 1)
    if inner \== .nil then if inner['KIND'] == 'bare' then if inner['CORE'] \== .nil then do
      aw = 'W:any'
      if inner['CORE']['PLURAL'] then aw = 'W:any_'
      inner['CORE']['ATTRS'] = space(aw inner['CORE']['ATTRS'])
      inner['CORE']['ANY'] = 1
      return inner
    end
  end
  /* "most dogs ran" (v0.82): the kind, with its most */
  if i < toks~items then if toks[i] == 'most' then if toks[i + 1] \== 'of' then do
    inner = self~parseNP(toks, i + 1)
    if inner == .nil then return .nil
    if inner['KIND'] \== 'bare' then return .nil
    if inner['CORE'] == .nil then return .nil
    if \inner['CORE']['PLURAL'] then return .nil
    inner['CORE']['ATTRS'] = space('W:most' inner['CORE']['ATTRS'])
    return inner
  end
  /* "all types of rides" (v0.81): the all was dropped */
  if i + 3 <= toks~items then if toks[i] == 'all' then if wordpos(toks[i + 1], 'types kinds sorts manner') > 0 then if toks[i + 2] == 'of' then do
    inner = self~parseNP(toks, i + 1)
    if inner \== .nil then if inner~hasIndex('CORE') then if inner['CORE'] \== .nil then inner['CORE']['ATTRS'] = space('W:all' inner['CORE']['ATTRS'])
    return inner
  end
  /* "too many dogs", "too much bread" (v0.81) */
  if i + 2 <= toks~items then if toks[i] == 'too' then if wordpos(toks[i + 1], 'many much few little') > 0 then if lex~find(toks, i + 2, 'noun adj') \== .nil then do
    inner = self~parseNP(toks, i + 1)
    if inner \== .nil then if inner~hasIndex('CORE') then if inner['CORE'] \== .nil then inner['CORE']['ATTRS'] = space('W:too' inner['CORE']['ATTRS'])
    return inner
  end
  /* v0.76: "a total of 34 hours", "some more acorns" (more of them) */
  if i + 3 <= toks~items then if toks[i] == 'a' & toks[i + 1] == 'total' & toks[i + 2] == 'of' then if self~numAt(toks, i + 3) \== '' then do
    inner = self~parseNP(toks, i + 3)
    if inner \== .nil then inner['TOTAL'] = 1
    return inner
  end
  if i + 2 <= toks~items then if toks[i] == 'some' & toks[i + 1] == 'more' then do
    t2 = toks~section(1, i)
    do k = i + 2 to toks~items
      t2~append(toks[k])
    end
    inner = self~parseNP(t2, i)
    if inner \== .nil then inner['NEXT'] = inner['NEXT'] + 1
    return inner
  end
  /* "some of his marbles", "many of the acorns" (v0.76): part of known
     things, nobody said how many */
  if i + 2 <= toks~items then if wordpos(toks[i], 'some many most several few') > 0 then if toks[i + 1] == 'of' then do
    inner = self~parseNP(toks, i + 2)
    if inner == .nil then return .nil
    if wordpos(inner['KIND'], 'def poss pron') > 0 then do
      sr = .Directory~new
      sr['KIND'] = 'share'
      sr['SHARE'] = ''
      sr['WORDS'] = toks[i]
      sr['INNER'] = inner
      sr['NEXT'] = inner['NEXT']
      return sr
    end
  end
  /* v0.73: half of the acorns, a third of his acorns, half the acorns */
  fr = self~parseShare(toks, i)
  if fr \== .nil then return fr
  /* one of the seven remaining acorns */
  c = lex~find(toks, i, 'num')
  if c \== .nil then if i + c['LEN'] <= toks~items then if toks[i + c['LEN']] == 'of' then do
    inner = self~parseNP(toks, i + c['LEN'] + 1)
    if inner \== .nil then do
      ref['KIND'] = 'partof'
      ref['INNER'] = inner
      ref['OFC'] = c['E']['CONCEPT']
      ref['OFN'] = c['E']['FEATS']['val']
      ref['NEXT'] = inner['NEXT']
      return ref
    end
  end
  /* "the README": the before a name that is no word names that thing */
  c = lex~find(toks, i, 'det')
  if c \== .nil then if c['E']['FEATS']['kind'] == 'def' then if i + c['LEN'] <= toks~items then do
    nr = self~nameRun(toks, i + c['LEN'])
    if nr \== .nil then if \nr['PLACE'] then if lex~find(toks, nr['END'], 'noun') == .nil then if \lex~known(toks[i + c['LEN']]) then do
      ref['KIND'] = 'name'
      ref['LABEL'] = nr['LABEL']
      ref['NEXT'] = nr['END']
      return ref
    end
  end
  /* the sixth acorn / the final acorn / (near) the first */
  if c \== .nil then if c['E']['FEATS']['kind'] == 'def' then do
    o = lex~find(toks, i + c['LEN'], 'ord')
    /* "the first 50 tanks" is fifty tanks, not one: not read as an ordinal
       (v0.44; before, it stopped the reader) */
    /* v0.107: "the first two pages (of the book)": two pages, and first a
       quality of them, as the rest of is read: the words without it */
    if o \== .nil then if lex~find(toks, i + c['LEN'] + o['LEN'], 'num') \== .nil then do
      t2 = toks~section(1, i + c['LEN'] - 1)~~appendAll(toks~section(i + c['LEN'] + o['LEN']))
      inner = self~parseNP0(t2, i)
      if inner \== .nil then if inner~hasIndex('CORE') then if inner['CORE'] \== .nil then if inner~hasIndex('COUNT') then if inner['COUNT'] \== '' then if inner['CORE']['PLURAL'] then do
        inner['CORE'] = inner['CORE']~copy
        inner['CORE']['ATTRS'] = space('W:'toks[i + c['LEN']] inner['CORE']['ATTRS'])
        inner['ORDOF'] = 1
        inner['NEXT'] = inner['NEXT'] + o['LEN']
        return inner
      end
      o = .nil
    end
    /* v0.107: "the first of the apples": one of them. "the last of the
       apples" may be one or more: not read */
    if o \== .nil then if o['E']['FEATS']['val'] \== 'last' then if i + c['LEN'] + o['LEN'] < toks~items then if toks[i + c['LEN'] + o['LEN']] == 'of' then do
      inner = self~parseNP(toks, i + c['LEN'] + o['LEN'] + 1)
      if inner \== .nil then if wordpos(inner['KIND'], 'def poss') > 0 then if inner~hasIndex('CORE') then if inner['CORE'] \== .nil then if inner['CORE']['PLURAL'] then do
        ref['KIND'] = 'partof'
        ref['INNER'] = inner
        ref['OFC'] = lex~find(.Array~of('one'), 1, 'num')['E']['CONCEPT']
        ref['OFN'] = 1
        ref['ORDW'] = 'W:'toks[i + c['LEN']]
        ref['NEXT'] = inner['NEXT']
        return ref
      end
    end
    if o \== .nil then do
      ref['KIND'] = 'ord'
      ref['ORDC'] = o['E']['CONCEPT']
      ref['ORDV'] = o['E']['FEATS']['val']
      core = self~parseCore(toks, i + c['LEN'] + o['LEN'])
      ref['CORE'] = core
      ref['NEXT'] = i + c['LEN'] + o['LEN']
      if core \== .nil then ref['NEXT'] = core['NEXT']
      /* v0.106: "the first page of the book": the book's, and the ordinal
         kept as a quality, so the second page is another one */
      if core \== .nil then if ref['NEXT'] < toks~items then if toks[ref['NEXT']] == 'of' then do
        ofnp = self~parseNP(toks, ref['NEXT'] + 1)
        if ofnp \== .nil then do
          core2 = core~copy
          core2['ATTRS'] = space('W:'toks[i + c['LEN']] core2['ATTRS'])
          poss = .Directory~new
          poss['KIND'] = 'poss'
          poss['DET'] = 'def'
          poss['OWNER'] = ofnp
          poss['CORE'] = core2
          poss['NEXT'] = ofnp['NEXT']
          poss['ORDOF'] = 1
          return poss
        end
      end
      return ref
    end
  end
  c = lex~find(toks, i, 'det num')
  if c \== .nil then do
    /* all twelve acorns / the seven remaining acorns */
    cnt = ''
    cntc = ''
    j = i + c['LEN']
    if c['E']['POS'] == 'num' then do
      cnt = c['E']['FEATS']['val']
      cntc = c['E']['CONCEPT']
    end
    else do
      nn = lex~find(toks, j, 'num')
      if nn \== .nil then do
        cnt = nn['E']['FEATS']['val']
        cntc = nn['E']['CONCEPT']
        j = j + nn['LEN']
      end
    end
    core = self~parseCore(toks, j)
    /* "eight o'clock": a number that starts no noun phrase leaves it to the noun */
    if core == .nil then c = .nil
  end
  if c \== .nil then do
    ref['COUNT'] = cnt
    ref['COUNTC'] = cntc
    if c['E']['POS'] == 'num' then do
      ref['KIND'] = 'indef'
      ref['AMOUNT'] = c['E']['CONCEPT']
    end
    else ref['KIND'] = c['E']['FEATS']['kind']
    ref['OTHER'] = c['E']['FEATS']~hasIndex('other')
    ref['CORE'] = core
    ref['NEXT'] = core['NEXT']
    nx = core['NEXT']
    if nx <= toks~items then if toks[nx] == "'s" then do
      core2 = self~parseCore(toks, nx + 1)
      poss = .Directory~new
      if core2 == .nil then core2 = self~countedCore(toks, nx + 1, poss)
      if core2 \== .nil then do
        poss['KIND'] = 'poss'
        poss['OWNER'] = ref
        poss['CORE'] = core2
        poss['NEXT'] = core2['NEXT']
        return poss
      end
    end
    /* "each pack of books" was the pack (v0.80) */
    if nx <= toks~items then if toks[nx] == 'of' then if wordpos(ref['KIND'], 'every no') > 0 then return .nil      /* "no claim of theft" was the claim */
    if nx <= toks~items then if toks[nx] == 'of' then if \self~ofApart | toks[nx - 1] \== 'thing' then do
      ofnp = self~parseNP(toks, nx + 1)
      if ofnp \== .nil then do
        poss = .Directory~new
        poss['KIND'] = 'poss'
        poss['DET'] = ref['KIND']
        poss['OWNER'] = ofnp
        poss['CORE'] = core
        poss['NEXT'] = ofnp['NEXT']
        /* v0.76: "20 pieces of candy": the 20 was dropped */
        if ref~hasIndex('COUNT') then do
          poss['COUNT'] = ref['COUNT']
          poss['COUNTC'] = ref['COUNTC']
        end
        return poss
      end
    end
    return ref
  end
  /* Circular Quay, Blues Point Tower: capitalised words that are also
     ordinary words, run together, are a place's name */
  sn = self~statedRun(toks, i)
  if sn \== .nil then return sn
  run = self~nameRun(toks, i)
  /* "Search Walsh Bay wharves": a name before a noun with no article is
     still one known thing, as "the Walsh Bay wharves" is */
  if run \== .nil then if self~runWords(toks, i, run) >= 2 then if lex~find(toks, run['END'], 'noun') \== .nil then if lex~find(toks, run['END'], 'verb') == .nil then do
    core = self~parseCore(toks, i, .true)
    if core \== .nil then if core['ATTRS']~pos('N:') > 0 then do
      ref['KIND'] = 'def'
      ref['CORE'] = core
      ref['NEXT'] = core['NEXT']
      return ref
    end
  end
  if run \== .nil then if run['PLACE'] then if lex~find(toks, run['END'], 'noun') == .nil then do
    ref['KIND'] = 'name'
    ref['LABEL'] = run['LABEL']
      if run~hasIndex('STATES') then do
        ref['STATES'] = run['STATES']
        ref['STWORDS'] = run['STWORDS']
        ref['CAPS'] = .true
        ref['HEAD'] = run['HEAD']
      end
    ref['NEXT'] = run['END']
    if run~hasIndex('TYPE') then ref['TYPE'] = run['TYPE']
    return ref
  end
  /* a cast name is a name, even when it is a word too ("Scarlet", the
     colour): the cast list says so */
  core = .nil
  if \self~castNames~hasIndex(toks[i]) then core = self~parseCore(toks, i)
  if core \== .nil then do
    nx = core['NEXT']
    if nx < toks~items then if lex~find(toks, nx, 'numword') \== .nil then do
      nn = lex~find(toks, nx + 1, 'num')
      if nn \== .nil then do
        ref['KIND'] = 'ord'
        ref['ORDC'] = nn['E']['CONCEPT']
        ref['ORDV'] = nn['E']['FEATS']['val']
        ref['CORE'] = core
        ref['NEXT'] = nx + 1 + nn['LEN']
        return ref
      end
    end
    ref['KIND'] = 'bare'
    ref['CORE'] = core
    ref['NEXT'] = core['NEXT']
    /* "for ease of use" (v0.81): of use goes with ease, beside it */
    if i > 1 then if \(core['PLURAL'] & toks[i] == 'some') then if nx < toks~items then if toks[nx] == 'of' then if lex~find(toks, i - 1, 'prep') \== .nil then do
      ofnp = self~parseNP(toks, nx + 1)
      if ofnp \== .nil then do
        poss = .Directory~new
        poss['KIND'] = 'poss'
        poss['DET'] = 'bare'
        poss['OWNER'] = ofnp
        poss['CORE'] = core
        poss['NEXT'] = ofnp['NEXT']
        return poss
      end
    end
    return ref
  end
  if self~isName(toks[i]) then do
    if i < toks~items then if toks[i + 1] == "'s" then do
      core = self~parseCore(toks, i + 2)
      if core == .nil then core = self~countedCore(toks, i + 2, ref)
      if core == .nil then return .nil
      owner = .Directory~new
      owner['KIND'] = 'name'
      owner['LABEL'] = toks[i]
      ref['KIND'] = 'poss'
      ref['OWNER'] = owner
      ref['CORE'] = core
      ref['NEXT'] = core['NEXT']
      return ref
    end
    ref['KIND'] = 'name'
    ref['LABEL'] = toks[i]
    ref['NEXT'] = i + 1
    do while ref['NEXT'] <= toks~items
      if \self~isName(toks[ref['NEXT']]) then leave
      ref['NEXT'] = ref['NEXT'] + 1
    end
    /* v0.79: "Jeff Sherrar", "South Korea": known by the first word, as
       before, and the whole name is kept; it was cut to "South" */
    if ref['NEXT'] > i + 1 then ref['FULL'] = self~join(toks, i, ref['NEXT'] - 1)
    if ref['NEXT'] < toks~items then if ref['NEXT'] > i + 1 then if toks[ref['NEXT']] == "'s" then do
      core = self~parseCore(toks, ref['NEXT'] + 1)
      if core \== .nil then do
        owner = ref
        ref = .Directory~new
        ref['KIND'] = 'poss'
        ref['OWNER'] = owner
        ref['CORE'] = core
        ref['NEXT'] = core['NEXT']
        return ref
      end
    end
    /* "St Mary", "Mt Etna" (v0.55): the title is part of the name */
    if ref['NEXT'] > i + 1 then if wordpos(toks[i], 'st mt ft') > 0 then ref['LABEL'] = self~join(toks, i, ref['NEXT'] - 1)
    d = lex~find(toks, ref['NEXT'], 'det')
    if d \== .nil then if d['E']['FEATS']['kind'] == 'def' then do
      ap = self~parseCore(toks, ref['NEXT'] + 1)
      if ap \== .nil then do
        ref['APPOS'] = ap['CONCEPT']
        ref['APPOSAT'] = ref['NEXT']
        ref['NEXT'] = ap['NEXT']
      end
    end
    return ref
  end
  core = self~parseCore(toks, i)
  if core == .nil then return .nil
  ref['KIND'] = 'bare'
  ref['CORE'] = core
  ref['NEXT'] = core['NEXT']
  return ref

/* the concept a ref names, if the parse tells us */
::method refConcept
  use arg ref
  if ref == .nil then return ''
  /* "(near) the first": an ordinal with no noun has no core (v0.44: it
     stopped the reader on "the first 50 tanks") */
  if ref~hasIndex('CORE') then if ref['CORE'] \== .nil then return ref['CORE']['CONCEPT']
  if ref~hasIndex('CONCEPT') then return ref['CONCEPT']
  if ref['KIND'] == 'gerund' then return ref['EVENT']
  if ref['KIND'] == 'name' then return self~lex~nameConcept
  if ref['KIND'] == 'pron' then do
    f = ref['FEATS']
    if f~hasIndex('need') then return f['need']
    if wordpos(f['ref'], 'speaker addressee we') > 0 then return self~lex~nameConcept
  end
  return ''

/* v0.65: a verb with a sense for one kind of subject (senses.src, subj=):
   "the tests passed" is passing a test, since tests are an abstraction;
   "the dog passed" keeps the first sense, going past. v is the first verb
   entry at i; another entry of the same length is chosen when its subj
   need is met by the subject. */
::method verbSense
  expose lex cs
  use arg t, i, v, subj
  if subj == .nil then return v
  sc = ''
  do c over lex~candidates(t, i)
    if c['E']['POS'] \== 'verb' then iterate
    if c['LEN'] \= v['LEN'] then iterate
    f = c['E']['FEATS']
    if \f~hasIndex('subj') then iterate
    if sc == '' then sc = self~refConcept(subj)
    if sc == '' then return v
    if cs~isa(sc, f['subj']) then return c
  end
  return v

/* preposition + NP; picks the reading whose need the NP meets */
::method parsePP
  expose lex cs
  use arg toks, i
  if i > toks~items then return .nil
  /* "must finish by Monday", "home by eight" (v0.121): not later than */
  if toks[i] == 'by' then if i < toks~items then do
    byNp = self~parseNP(toks, i + 1)
    if byNp \== .nil then if datatype(byNp['NEXT'], 'W') then if byNp['KIND'] == 'clock' | (byNp['NEXT'] = i + 2 & wordpos(toks[i + 1], 'monday tuesday wednesday thursday friday saturday sunday january february april june july august september october november december christmas easter noon midnight') > 0) then do c over lex~candidates(toks, i)
      if c['E']['POS'] \== 'prep' | c['E']['FEATS']['role'] \== 'time' then iterate
      pp = .Directory~new
      pp['ROLE'] = 'time'
      pp['REL'] = c['E']['CONCEPT']
      pp['WORD'] = 'by'
      pp['NP'] = byNp
      pp['NEXT'] = byNp['NEXT']
      return pp
    end
  end
  /* "surprised by the news" is not near it (v0.79) */
  /* "available by phone" (v0.82) is how, not near a phone */
  if toks[i] == 'by' then if i < toks~items then do
    byNp = self~parseNP(toks, i + 1)
    if byNp \== .nil then if byNp['KIND'] == 'bare' then do
      /* "came by car", "goes by bus" (v0.112) */
      if \byNp['CORE']['PLURAL'] then if self~inClass(byNp['CORE']['CONCEPT'], '*ride') then do c over lex~candidates(toks, i)
        if c['E']['POS'] \== 'prep' | c['E']['FEATS']['role'] \== 'instrument' then iterate
        pp = .Directory~new
        pp['ROLE'] = 'instrument'
        pp['REL'] = c['E']['CONCEPT']
        pp['WORD'] = 'by'
        byNp['KIND'] = 'indef'
        pp['NP'] = byNp
        pp['NEXT'] = byNp['NEXT']
        return pp
      end
      return .nil
    end
  end
  if toks[i] == 'by' then if i > 1 then if wordpos(toks[i - 1], 'surprised amazed impressed pleased bored annoyed upset shocked disappointed confused scared frightened delighted excited disgusted offended moved') > 0 then return .nil
  if toks[i] == 'about' then if self~numAt(toks, i + 1) \== '' then return .nil   /* nearly (v0.79) */
  cands = lex~candidates(toks, i)
  do c over cands
    e = c['E']
    if e['POS'] \== 'prep' then iterate
    np = .nil
    f = e['FEATS']
    if wordpos(toks[i], 'in on until before after during since') > 0 then if c['LEN'] = 1 then np = self~dateAt(toks, i + 1)      /* v0.89 */
    /* "from 1990 to 1999", "from May to June" (v0.114) */
    if wordpos(toks[i], 'from to') > 0 then if c['LEN'] = 1 then if toks~hasItem('from') then np = self~dateAt(toks, i + 1)
    if np \== .nil then do
      pp = .Directory~new
      pp['ROLE'] = f['role']
      if wordpos(toks[i], 'in on') > 0 then pp['ROLE'] = 'time'
      pp['REL'] = e['CONCEPT']
      pp['WORD'] = e['LABEL']
      pp['NP'] = np
      pp['NEXT'] = np['NEXT']
      return pp
    end
    np = self~parseNP(toks, i + c['LEN'])
    /* "in 1943", "in one bite": no noun left out after a preposition (v0.78) */
    if np \== .nil then if np['KIND'] == 'short' then np = .nil
    if np == .nil then iterate
    if f~hasIndex('need') then do
      if \cs~isa(self~refConcept(np), f['need']) then iterate
    end
    /* "with the brass key, the iron key, and the driftwood key" (v0.37):
       a list of things is one group. The list must end the phrase: "and"
       followed by a verb starts a new clause, not another item. */
    lsRefs = .array~of(np)
    lsJ = np['NEXT']
    lsName = .false
    lsClosed = .false
    lsOr = .false
    do forever
      lsK = lsJ
      if lsK <= toks~items then if toks[lsK] == ',' then lsK = lsK + 1
      lsAnd = .false
      if lsK <= toks~items then if toks[lsK] == 'and' then do
        lsK = lsK + 1
        lsAnd = .true
      end
      else if lsK <= toks~items then if toks[lsK] == 'or' then if self~telling then do
        lsK = lsK + 1
        lsAnd = .true
        lsOr = .true
      end
      if lsK = lsJ then leave
      /* v0.65: the preposition said again, "on Linux and on macOS" */
      if lsAnd then if c['LEN'] = 1 then if lsK < toks~items then if toks[lsK] == toks[i] then lsK = lsK + 1
      /* each further item starts with a determiner ("the iron key"), so
         "in the grass and let the sunlight..." is not a list; v0.65: or a
         name, "on macOS and Linux" (a verb after the list still ends it) */
      if lsK > toks~items then leave
      /* v0.77: or with a number, "calls for 12 cups of sugar and 14 cups of
         flour", when the list began with one */
      lsNum = .false
      if self~numAt(toks, i + c['LEN']) \== '' then lsNum = self~numAt(toks, lsK) \== ''
      if lsNum then lsName = .true
      else if lex~find(toks, lsK, 'det') == .nil then do
        /* "with poverty and despair", at the end of it all (v0.80) */
        lsBare = .false
        if lsAnd then if np['KIND'] == 'bare' then do
          lsN = lex~find(toks, lsK, 'noun')
          if lsN \== .nil then if lsK + lsN['LEN'] > toks~items then lsBare = .true
          else if toks[lsK + lsN['LEN']] == '.' then lsBare = .true
        end
        if \lsBare then if \self~isName(toks[lsK]) then leave
        lsName = .true
      end
      lsNp = self~parseNP(toks, lsK)
      if lsNp \== .nil then if lsNp['KIND'] == 'short' | lsNp['KIND'] == 'no' then lsNp = .nil
      if lsNp == .nil then leave
      lsRefs~append(lsNp)
      lsJ = lsNp['NEXT']
      if lsAnd then do
        lsClosed = .true
        leave
      end
    end
    /* a name joins a list only when "and" closes it: "with my girlfriend,
       Emma" is one person, said twice (v0.65) */
    if lsName then if \lsClosed then do
      lsRefs = .array~of(np)
      lsJ = np['NEXT']
    end
    if lsRefs~items > 1 then do
      lsOk = .true
      if self~ofFirst(toks, lsRefs[1], i + c['LEN']) then lsOk = .false
      if lsJ <= toks~items then if lex~find(toks, lsJ, 'verb aux modal') \== .nil then lsOk = .false
      if lsOk then do
        g = .Directory~new
        g['KIND'] = 'group'
        g['REFS'] = lsRefs
        if lsOr then g['OR'] = 1
        g['NEXT'] = lsJ
        np = g
      end
    end
    pp = .Directory~new
    pp['ROLE'] = f['role']
    pp['REL'] = e['CONCEPT']
    pp['WORD'] = e['LABEL']
    pp['NP'] = np
    pp['NEXT'] = np['NEXT']
    return pp
  end
  return .nil

/* "the corner of Bell and Hope" (v0.82): of the two names, not a corner
   and a name. FROM is where the phrase begins, 0 when it is not known. */
::method ofFirst
  use arg toks, np, from
  if \np~hasIndex('KIND') then return .false
  if np['KIND'] \== 'poss' then return .false
  e = np['NEXT']
  if e + 1 > toks~items then return .false
  if wordpos(toks[e], 'and or ,') = 0 then return .false
  if \self~isName(toks[e + 1]) then return .false
  if \self~isName(toks[e - 1]) then return .false
  do m = e - 2 to max(1, e - 5) by -1
    if toks[m] == 'of' then return .true
  end
  return .false

/* "took the key and the jar", "saw Liam, Mara and Sam", "had 3 keys and 2
   jars" (v0.55): the things after a verb, joined by commas and one "and",
   are one group, as after a preposition (v0.37). Each further thing starts
   with a determiner, a number or a name. The list must end with "and" and
   a thing, and no verb may follow it: "saw the dog and the cat ran" is two
   clauses, not a list. Returns the group, or np as it was. Until v0.54
   such a sentence was unread from the "and". */
::method objectList
  expose lex
  use arg toks, np, n
  if np~hasIndex('KIND') then if wordpos(np['KIND'], 'clock no') > 0 then return np
  refs = .array~of(np)
  j = np['NEXT']
  closed = .false
  isOr = .false
  do forever
    k = j
    if k <= n then if toks[k] == ',' then k = k + 1
    isAnd = .false
    if k <= n then if toks[k] == 'and' then do
      k = k + 1
      isAnd = .true
    end
    /* "tea or milk" (v0.82): one of them; which is not said */
    else if k <= n then if toks[k] == 'or' then if self~telling then do
      k = k + 1
      isAnd = .true
      isOr = .true
    end
    /* v0.78: "99 bananas 9 eggs and 27 marbles": the comma left out, each
       item with its number, and an "and" before the last */
    if k = j then if k < n then if np~hasIndex('COUNT') then if self~numAt(toks, k) \== '' then if lex~find(toks, k - 1, 'noun') \== .nil then do m = k + 2 to n - 1
      if toks[m] == 'and' then if self~numAt(toks, m + 1) \== '' then k = -k
      if k < 0 then leave
    end
    if k < 0 then k = -k
    else if k = j then leave
    if k > n then leave
    /* v0.60: a bare noun list, "bread and milk", "salt, pepper and oil":
       when the first item is bare, the next may be a bare noun too */
    bareOk = .false
    if np~hasIndex('KIND') then if np['KIND'] == 'bare' then if lex~find(toks, k, 'noun') \== .nil then bareOk = .true
    if \bareOk then if lex~find(toks, k, 'det num') == .nil then if toks[k] \== 'some' then if \self~isName(toks[k]) then leave
    nx = self~parseNP(toks, k)
    if nx == .nil then leave
    if nx~hasIndex('KIND') then if nx['KIND'] == 'no' then leave      /* "wrote to them and nothing" (v0.83) */
    if nx['NEXT'] - 1 > n then leave
    if bareOk then if lex~find(toks, k, 'det num') == .nil then if \self~isName(toks[k]) then do
      if \nx~hasIndex('KIND') then leave
      if nx['KIND'] \== 'bare' then leave
    end
    refs~append(nx)
    j = nx['NEXT']
    if isAnd then do
      closed = .true
      leave
    end
  end
  if \closed then return np
  if j <= n then if lex~find(toks, j, 'verb aux modal') \== .nil then return np
  if np~hasIndex('NEXT') then if self~ofFirst(toks, np, 0) then return np
  g = .Directory~new
  g['KIND'] = 'group'
  g['REFS'] = refs
  g['NEXT'] = j
  if isOr then g['OR'] = 1
  if np~hasIndex('TOK1') then g['TOK1'] = np['TOK1']
  if refs[refs~items]~hasIndex('TOKN') then g['TOKN'] = refs[refs~items]['TOKN']
  return g

/* is a concept in a lexicon class (*ditrans, *partnoun ...)? */
::method inClass
  expose lex cs
  use arg icC, icK
  if \lex~entries~hasIndex(icK) then return .false
  do icE over lex~entries[icK]
    /* only=yes: this one, not its kinds: "feels soft", never "loves soft" (v0.81) */
    if icE['FEATS']~hasIndex('only') then do
      if icC == icE['CONCEPT'] then return .true
      iterate
    end
    if cs~isa(icC, icE['CONCEPT']) then return .true
  end
  return .false

/* ------------------------------------------------------------------ */
/* clause parsing                                                     */
/* ------------------------------------------------------------------ */
::method newProp
  expose nextP
  use arg act
  p = .Directory~new
  p['ACT'] = act
  p['EVENT'] = ''
  p['ROLES'] = .StringTable~new
  p['POL'] = '+'
  p['MODAL'] = ''
  p['ASPECT'] = ''
  p['NOTE'] = ''
  return p

/* parse one clause into a prop with unresolved refs; .nil if unread.
   v0.74: a clause that does not read at all is tried once more with a noun
   that is also a verb taken as the verb: "the acorn fell" ("fell" is a hide
   too), "the pizza costs ten dollars" (costs). A clause that read before
   reads as it did. */
::method parseClause
  expose lex
  use arg toks, act
  /* "the way natural things like leaves break down" (v0.88) is how they do,
     and says nothing by itself */
  if toks~items > 4 then if toks[1] == 'the' then if toks[2] == 'way' then if toks[3] \== 'home' then if lex~find(toks, 3, 'verb aux modal') == .nil | self~isName(toks[3]) then if self~isName(toks[3]) | lex~find(toks, 3, 'det pron poss adj noun') \== .nil then return .nil
  if act == 'narrate' then self~telling = .true
  else if act \== 'content' then self~telling = .false
  /* v0.111: some clauses are read in other words, with what those words lose
     kept beside them */
  w = self~otherWords(toks, act)
  if w \== .nil then do
    p = self~parseClause(w['TOKS'], act)
    if p \== .nil then if p['NOTE'] == '' then if self~keepLost(p, w, toks) then return p
  end
  p = self~parseClause1(toks, act)
  if p \== .nil then return p
  if self~verbFirst then return .nil
  self~verbFirst = .true
  p = self~parseClause1(toks, act)
  self~verbFirst = .false
  if p == .nil then if act == 'narrate' then if \self~fronting then p = self~frontedPhrase(toks)
  return p

/* v0.111: the clause in words that are read, or .nil:
   "The book is Kim's", "This is mine"     Kim owns the book, I own this
   "Kim had to leave"                      Kim must leave (HAVETO: had)
   "old enough to vote"                    old to vote (enough: passed over)
   "Neither Kim nor Tom left"              Kim and Tom left (NEG)
   "There is a shop here"                  There is a shop (HERE)
   "There used to be a shop"               There was a shop (USEDTO)
   "None of the boys left"                 The boys left (NEG)
   "Either Kim or Tom left"                Kim or Tom left
   "They love each other"                  They love themselves (EACH) */
::method otherWords
  expose lex
  use arg toks, act
  if act == 'ask' then return .nil
  n = toks~items
  tail = .Array~new
  if n > 0 then if wordpos(toks[n], '. !') > 0 then do
    tail~append(toks[n])
    n = n - 1
  end
  if n < 3 then return .nil
  w = .Directory~new
  t = toks~section(1, n)
  if t[1] == 'neither' then do
    k = t~index('nor')
    if k == .nil then return .nil
    if k < 3 | k > n - 2 then return .nil
    t[k] = 'and'
    w['TOKS'] = t~section(2)~~appendAll(tail)
    w['NEG'] = 1
    w['OTHER'] = 'neither nor'
    return w
  end
  if t[1] == 'either' then do
    k = t~index('or')
    if k == .nil then return .nil
    if k < 3 | k > n - 2 then return .nil
    w['TOKS'] = t~section(2)~~appendAll(tail)
    w['OTHER'] = 'either'
    return w
  end
  if t[1] == 'none' then if t[2] == 'of' then if n > 3 then do
    k = wordpos(t[3], 'them us you')
    if k > 0 then w['TOKS'] = .Array~of(word('they we you', k))~~appendAll(t~section(4))~~appendAll(tail)
    else do
      if wordpos(t[3], 'the these those my your his her its our their') = 0 then return .nil
      w['TOKS'] = t~section(3)~~appendAll(tail)
    end
    w['NEG'] = 1
    return w
  end
  /* "Kim ate none of the cakes": did not eat the cakes, any of them */
  k = t~index('none')
  if k \== .nil then if k > 2 then if k < n - 2 then if t[k + 1] == 'of' then do
    if wordpos(t[k + 2], 'the these those my your his her its our their') = 0 then return .nil
    w['TOKS'] = t~section(1, k - 1)~~appendAll(t~section(k + 2))~~appendAll(tail)
    w['NEG'] = 1
    w['OTHER'] = 'none'
    return w
  end
  if t[n - 1] == 'each' & t[n] == 'other' | t[n - 1] == 'one' & t[n] == 'another' then do
    many = wordpos(t[1], 'they we you') > 0
    if \many then do
      np = self~parseNP(t, 1)
      if np == .nil then return .nil
      if t[np['NEXT']] == 'and' then many = .true
      do k = 1 to np['NEXT'] - 1 while \many
        c = lex~find(t, k, 'noun')
        if t[k] == 'and' then many = .true
        else if c \== .nil then many = c['E']['FEATS']['num'] == 'pl'
      end
    end
    if \many then return .nil
    w['TOKS'] = t~section(1, n - 2)~~append('themselves')~~appendAll(tail)
    w['EACH'] = t[n - 1] t[n]
    return w
  end
  /* "It was Kim who broke the window", "It was Tom that Kim saw" */
  if t[1] == 'it' then if wordpos(t[2], 'is was') > 0 then do
    np = self~parseNP(t, 3)
    if np \== .nil then if wordpos(np['KIND'], 'name def poss') > 0 then do
      k = np['NEXT']
      if k < n then if wordpos(t[k], 'who that') > 0 then do
        /* "It is the only note that Tom has" says what it is */
        if np['KIND'] \== 'name' then do
          if np['CORE'] == .nil then return .nil
          if np['CORE']['ATTRS'] \== '' then return .nil
          if lex~find(t, k + 1, 'verb aux modal') == .nil then return .nil
        end
        w['OTHER'] = 'it who that'
        if lex~find(t, k + 1, 'verb aux modal') \== .nil then w['TOKS'] = t~section(3, k - 3)~~appendAll(t~section(k + 1))~~appendAll(tail)
        else if lex~find(t, n, 'verb') \== .nil then w['TOKS'] = t~section(k + 1)~~appendAll(t~section(3, k - 3))~~appendAll(tail)
        else return .nil
        return w
      end
    end
    return .nil
  end
  /* "To drive is easy": it is easy to drive */
  if t[1] == 'to' then do
    k = t~index('is')
    if k == .nil then k = t~index('was')
    if k == .nil then return .nil
    if k < 3 | k \= n - 1 then return .nil
    if lex~find(t, n, 'adj') == .nil | lex~find(t, 2, 'verb') == .nil then return .nil
    w['ITEXPL'] = 1
    w['TOKS'] = .Array~of('it', t[k], t[n])~~appendAll(t~section(1, k - 1))~~appendAll(tail)
    return w
  end
  /* "Once a week Kim visits Tom": visits Tom once a week (v0.114) */
  if wordpos(t[1], 'once twice') > 0 then if n > 5 then if wordpos(t[2], 'a every each') > 0 then if lex~find(t, 3, 'noun') \== .nil then do
    k = 4
    if t[4] == ',' then k = 5
    w['TOKS'] = t~section(k)~~appendAll(t~section(1, 3))~~appendAll(tail)
    return w
  end
  /* "no longer works here", "does not work here any more" (v0.114) */
  k = t~index('longer')
  if k \== .nil then if k > 2 then if k < n then if t[k - 1] == 'no' then do
    w['TOKS'] = t~section(1, k - 2)~~appendAll(t~section(k + 1))~~appendAll(tail)
    w['NEG'] = 1
    w['OTHER'] = 'no longer'
    w['ANYMORE'] = 1
    return w
  end
  k = 0
  if t[n] == 'anymore' then k = n - 1
  else if t[n - 1] == 'any' then if wordpos(t[n], 'more longer') > 0 then k = n - 2
  if k > 2 then if t~hasItem('not') | t~hasItem('never') then do
    w['TOKS'] = t~section(1, k)~~appendAll(tail)
    w['OTHER'] = 'any more longer anymore'
    w['ANYMORE'] = 1
    return w
  end
  /* "went on reading" is kept reading (v0.119) */
  do k = 2 to n - 2
    if wordpos(t[k], 'went goes go') = 0 | t[k + 1] \== 'on' | t[k + 2]~right(3) \== 'ing' then iterate
    if lex~find(t, k + 2, 'verb') == .nil then iterate
    v = word('kept keeps keep', wordpos(t[k], 'went goes go'))
    w['TOKS'] = t~section(1, k - 1)~~append(v)~~appendAll(t~section(k + 2))~~appendAll(tail)
    w['SAYAS'] = .Array~of(v, t[k] 'on')
    w['OTHER'] = t[k] 'on'
    return w
  end
  /* "Kim works as a cook" is a cook (v0.119) */
  do k = 2 to n - 3
    if t[k + 1] \== 'as' | wordpos(t[k], 'works worked work') = 0 | wordpos(t[k + 2], 'a an') = 0 then iterate
    if k > 2 then if lex~find(t, k - 1, 'modal aux') \== .nil | t[k - 1] == 'to' then leave
    if self~parseNP(t, k + 2) == .nil then leave
    be = word('is was are', wordpos(t[k], 'works worked work'))
    if t[1] == 'i' then if be == 'are' then be = 'am'
    if wordpos(t[1], 'you we they') > 0 then if be == 'was' then be = 'were'
    w['TOKS'] = t~section(1, k - 1)~~append(be)~~appendAll(t~section(k + 2))~~appendAll(tail)
    w['SAYAS'] = .Array~of(be t[k + 2], t[k] 'as' t[k + 2])
    w['OTHER'] = t[k] 'as'
    return w
  end
  /* "put the kettle on" is turned it on (v0.119); a coat is another matter */
  if t[n] == 'on' then do k = 2 to n - 3
    if wordpos(t[k], 'put puts') = 0 | wordpos(t[k + 1], 'the a his her my your their our') = 0 then iterate
    if wordpos(t[n - 1], 'kettle radio light lights lamp heating television tv oven telly heater fan computer') = 0 then leave
    v = 'turned'
    if t[k] == 'puts' then v = 'turns'
    else if k > 2 then if t[k - 1] == 'to' | lex~find(t, k - 1, 'modal aux') \== .nil then v = 'turn'
    w['TOKS'] = t~section(1, k - 1)~~append(v)~~appendAll(t~section(k + 1))~~appendAll(tail)
    w['SAYAS'] = .Array~of(v, t[k])
    w['OTHER'] = 'put'
    return w
  end
  /* "They look the same": the same as each other (v0.121) */
  if n > 3 then if t[n] == 'same' then if t[n - 1] == 'the' then if wordpos(t[n - 2], 'look looks looked sound sounds sounded taste tastes tasted smell smells smelled feel feels felt seem seems seemed') > 0 then do
    w['TOKS'] = t~section(1, n - 2)~~append('identical')~~appendAll(tail)
    w['SAYAS'] = .Array~of('identical', 'the same')
    w['OTHER'] = 'the same'
    return w
  end
  /* "They ate it all": all of it (v0.118) */
  if n > 3 then if t[n] == 'all' then if wordpos(t[n - 1], 'it them us you') > 0 then if lex~find(t, n - 2, 'verb') \== .nil then do
    w['TOKS'] = t~section(1, n - 2)~~append('all')~~append('of')~~append(t[n - 1])~~appendAll(tail)
    w['OTHER'] = 'all'
    return w
  end
  /* "Kim was seen leaving the house": someone saw her leave it (v0.116) */
  do k = 2 to n - 2
    if wordpos(t[k], 'seen heard') = 0 then iterate
    if wordpos(t[k - 1], 'was were') = 0 then iterate
    if t[k + 1]~right(3) \== 'ing' then iterate
    if k < 3 then iterate
    np = self~parseNP(t, 1)
    if np == .nil then return .nil
    if np['NEXT'] \= k - 1 then return .nil
    who = t~section(1, k - 2)
    if who~items = 1 then if wordpos(who[1], 'he she they i we') > 0 then who = .Array~of(word('him her them me us', wordpos(who[1], 'he she they i we')))
    w['TOKS'] = .Array~of('someone', word('saw heard', wordpos(t[k], 'seen heard')))~~appendAll(who)~~appendAll(t~section(k + 1))~~appendAll(tail)
    w['OTHER'] = t[k - 1] t[k]
    return w
  end
  /* "spent two hours reading the book": read the book for two hours (v0.116) */
  k = t~index('spent')
  if k \== .nil then if k > 1 then if k < n - 2 then do
    len = 1
    if wordpos(t[k + 1], 'a an the all') = 0 then do
      len = self~numAt(t, k + 1)
      if len == '' then return .nil
      len = word(len, 2)
    end
    u = k + 1 + len
    if u >= n then return .nil
    if wordpos(t[u], 'second seconds minute minutes hour hours day days week weeks month months year years morning afternoon evening') = 0 then return .nil
    if t[u + 1]~right(3) \== 'ing' then return .nil
    past = ''
    do c over lex~candidates(t, u + 1)
      if c['E']['POS'] == 'verb' then if c['E']['FEATS']['form'] == 'ing' then past = lex~label('V/'c['E']['CONCEPT']'/past')
    end
    if past == '' | past~words > 1 then return .nil
    w['TOKS'] = t~section(1, k - 1)~~append(past)~~appendAll(t~section(u + 2))~~append('for')~~appendAll(t~section(k + 1, u - k))~~appendAll(tail)
    w['OTHER'] = 'spent' t[u + 1]
    return w
  end
  /* "the oldest of the boys" is the oldest boy (v0.116), "the last of the
     cakes" the last cake (v0.114) */
  do k = 1 to n - 4
    if t[k] \== 'the' then iterate
    if t[k + 2] \== 'of' | t[k + 3] \== 'the' then iterate
    if t[k + 1] \== 'last' then if wordpos(t[k + 1], 'best worst') = 0 then if t[k + 1]~right(3) \== 'est' | lex~find(t, k + 1, 'noun') \== .nil then iterate      /* not "the rest of the cakes" */
    c = lex~find(t, k + 4, 'noun')
    if c == .nil then iterate
    one = lex~label('N/'c['E']['CONCEPT']'/sg')
    if c['E']['FEATS']['num'] \== 'pl' | one == '' then iterate
    w['TOKS'] = t~section(1, k + 1)~~append(one)~~appendAll(t~section(k + 4 + c['LEN']))~~appendAll(tail)
    w['OTHER'] = 'of' t[k + 4]
    return w
  end
  /* "has a red car and a blue one": a blue car, by the noun of this same
     sentence (v0.114) */
  if t[n] == 'one' then if n > 5 then if lex~find(t, n - 1, 'adj') \== .nil then if wordpos(t[n - 2], 'a an the') > 0 then do k = n - 3 to 2 by -1
    c = lex~find(t, k, 'noun')
    if c == .nil then iterate
    if c['E']['FEATS']['num'] == 'pl' then iterate
    if lex~find(t, k, 'verb') \== .nil then if lex~find(t, k - 1, 'det adj poss') == .nil then iterate
    w['TOKS'] = t~section(1, n - 1)~~append(t[k])~~appendAll(tail)
    w['OTHER'] = 'one'
    return w
  end
  /* "Everyone except Kim left": everyone left, except Kim (v0.116) */
  if t[1] == 'apart' & t[2] == 'from' | t[1] == 'except' & t[2] == 'for' then do
    np = self~parseNP(t, 3)
    if np == .nil then return .nil
    k = np['NEXT']
    if k >= n then return .nil
    if t[k] \== ',' then return .nil
    w['TOKS'] = t~section(k + 1)~~append('apart')~~append('from')~~appendAll(t~section(3, k - 3))~~appendAll(tail)
    return w
  end
  k = t~index('except')
  if k == .nil then if n > 3 then if wordpos(t[1], 'every all') > 0 then if t[3] == 'but' then k = 3
  if k \== .nil then if k > 1 then if k < n - 1 then do
    m = k + 1
    if t[m] == 'for' then m = m + 1
    np = self~parseNP(t, m)
    if np == .nil then return .nil
    if np['NEXT'] > n then return .nil
    if lex~find(t, np['NEXT'], 'verb aux modal') == .nil then return .nil
    w['OTHER'] = 'but'
    w['TOKS'] = t~section(1, k - 1)~~appendAll(t~section(np['NEXT']))~~append('except')~~appendAll(t~section(m, np['NEXT'] - m))~~appendAll(tail)
    return w
  end
  if t[1] == 'the' then if t[2] == 'others' then do
    w['TOKS'] = .Array~of('the', 'rest')~~appendAll(t~section(3))~~appendAll(tail)
    w['OTHER'] = 'others'
    return w
  end
  /* "What Kim wants is a car" */
  if t[1] == 'what' then do
    k = t~index('is')
    if k == .nil then k = t~index('was')
    if k == .nil then return .nil
    if k < 4 | k > n - 2 then return .nil
    if lex~find(t, k - 1, 'verb') == .nil then return .nil
    np = self~parseNP(t, 2)
    if np == .nil then return .nil
    if np['NEXT'] \= k - 1 then return .nil
    np = self~parseNP(t, k + 1)
    if np == .nil then return .nil
    if np['NEXT'] <= n then return .nil
    if lex~find(t, k + 1, 'det poss num') == .nil then if \self~isName(t[k + 1]) then return .nil
    w['OTHER'] = 'what is was'
    w['TOKS'] = t~section(2, k - 2)~~appendAll(t~section(k + 1))~~appendAll(tail)
    return w
  end
  /* "a friend of mine": one of my friends; "is a friend of Tom's" */
  k = t~index('of')
  if k \== .nil then if k > 2 then if wordpos(t[k - 2], 'a an') > 0 then do
    whs = wordpos(t[min(k + 1, n)], 'mine yours hers ours theirs')
    len = 2
    if whs = 0 then if k + 2 <= n then if self~isName(t[k + 1]) then if t[k + 2] == "'s" then do
      len = 3
      if k + 3 <= n then if lex~find(t, k + 3, 'verb aux modal prep') == .nil then len = 0
    end
    if whs > 0 | len = 3 then do
      c = lex~find(t, k - 1, 'noun')
      if c == .nil then return .nil
      many = lex~label('N/'c['E']['CONCEPT']'/pl')
      if many == '' then return .nil
      if len = 3 then my = .Array~of(t[k + 1], "'s")
      else my = .Array~of(word('my your her our their', whs))
      isIt = .false
      if k > 3 then isIt = wordpos(t[k - 3], 'is was am are were') > 0
      if isIt then do
        if whs > 0 then obj = word('me you her us them', whs)
        else obj = t[k + 1]
        w['TOKS'] = t~section(1, k)~~append(obj)~~appendAll(t~section(k + len))~~appendAll(tail)
        if whs > 0 then w['SAYAS'] = .Array~of('of' obj, 'of' t[k + 1])
      end
      else w['TOKS'] = t~section(1, k - 3)~~append('one')~~append('of')~~appendAll(my)~~append(many)~~appendAll(t~section(k + len))~~appendAll(tail)
      if \isIt then if whs > 0 then w['SAYAS'] = .Array~of('one of' my[1] many, t[k - 2] t[k - 1] 'of' t[k + 1])
      w['OTHER'] = "a an 's" t[k + 1] t[k - 1]
      return w
    end
  end
  /* "ran as fast as he could", "as fast as possible": passed over */
  m = n
  if t[n] == 'possible' then m = n - 1
  else if wordpos(t[n], 'could can') > 0 then m = n - 2
  if m < n then if m > 4 then if t[m] == 'as' then if t[m - 2] == 'as' then if lex~find(t, m - 1, 'adv adj') \== .nil then do
    w['TOKS'] = t~section(1, m - 3)~~appendAll(tail)
    w['TAILAT'] = m - 2
    return w
  end
  /* "Kim only opened the door" (v0.114) */
  k = t~index('only')
  if k \== .nil then if k > 1 then if k < n then if lex~find(t, k - 1, 'det poss verb aux modal prep neg') == .nil | lex~find(t, k - 1, 'noun') \== .nil then do
    past = .false
    do c over lex~candidates(t, k + 1)
      if c['E']['POS'] == 'verb' then if wordpos(c['E']['FEATS']['form'], 'past pres3') > 0 then past = .true
    end
    num = .false
    if k + 2 <= n then num = self~numAt(t, k + 2) \== ''
    if past & \num then do
      w['TOKS'] = t~section(1, k - 1)~~appendAll(t~section(k + 1))~~appendAll(tail)
      w['ONLYMID'] = 1
      return w
    end
  end
  /* "Kim only ate one cake": ate only one */
  k = t~index('only')
  if k \== .nil then if k > 1 then if k < n - 2 then if lex~find(t, k + 1, 'verb') \== .nil then if self~numAt(t, k + 2) \== '' then do
    w['TOKS'] = t~section(1, k - 1)~~append(t[k + 1])~~append('only')~~appendAll(t~section(k + 2))~~appendAll(tail)
    return w
  end
  if t[1] == 'there' then do
    if t[n] == 'here' then do
      w['TOKS'] = t~section(1, n - 1)~~appendAll(tail)
      w['HERE'] = 1
      return w
    end
    if n > 4 then if t[2] == 'used' & t[3] == 'to' & t[4] == 'be' then do
      w['TOKS'] = .Array~of('there', 'was')~~appendAll(t~section(5))~~appendAll(tail)
      w['USEDTO'] = 1
      return w
    end
    return .nil
  end
  /* whose it is: only as the whole of what is said of it */
  who = .nil
  m = 0
  select
    when t[n] == "'s" then if self~isName(t[n - 1]) then do
      who = .Array~of(t[n - 1])
      m = n - 2
    end
    when t[n] == 'mine' then who = .Array~of('i')
    when t[n] == 'yours' then who = .Array~of('you')
    when t[n] == 'hers' then who = .Array~of('she')
    when t[n] == 'ours' then who = .Array~of('we')
    when t[n] == 'theirs' then who = .Array~of('they')
    otherwise nop
  end
  if who \== .nil then do
    if m = 0 then m = n - 1
    no = .false
    if m > 1 then if t[m] == 'not' then do
      no = .true
      m = m - 1
    end
    if m < 2 then return .nil
    if wordpos(t[m], 'is are was were') = 0 then return .nil
    past = wordpos(t[m], 'was were') > 0
    thing = t~section(1, m - 1)
    np = self~parseNP(thing, 1)
    if np == .nil then return .nil
    if np['NEXT'] <= thing~items then return .nil
    if thing~items = 1 then if wordpos(thing[1], 'he she i you we who what') > 0 then return .nil
    if thing~items = 1 then if thing[1] == 'they' then thing = .Array~of('them')
    one = wordpos(who[1], 'i you we they') = 0
    select
      when no & past then v = .Array~of('did', 'not', 'own')
      when no & one then v = .Array~of('does', 'not', 'own')
      when no then v = .Array~of('do', 'not', 'own')
      when past then v = .Array~of('owned')
      when one then v = .Array~of('owns')
      otherwise v = .Array~of('own')
    end
    w['OTHER'] = t[n]
    w['TOKS'] = who~copy~~appendAll(v)~~appendAll(thing)~~appendAll(tail)
    return w
  end
  /* "was about to leave", "was going to leave": not told to have left */
  do k = 2 to n - 3
    if wordpos(t[k], 'is was are were am') > 0 then if wordpos(t[k + 1], 'about going') > 0 then if t[k + 2] == 'to' then do
      if t[k + 1] == 'going' then if wordpos(t[k], 'was were') = 0 then return .nil
      np = self~parseNP(t, 1)
      if np == .nil then return .nil
      if np['NEXT'] \= k then return .nil
      v = .nil
      do c over lex~candidates(t, k + 3)
        if c['E']['POS'] == 'verb' then if c['E']['FEATS']['form'] == 'base' then v = c
      end
      if v == .nil then return .nil
      w['TOKS'] = t~section(1, k - 1)~~append('will')~~appendAll(t~section(k + 3))~~appendAll(tail)
      w['HAVETO'] = t[k] t[k + 1]
      return w
    end
  end
  /* "asked Tom not to leave", "told them not to run" (v0.113) */
  do k = 3 to n - 2
    if t[k] \== 'not' | t[k + 1] \== 'to' then iterate
    if wordpos(t[k - 1], 'is are was were am be') > 0 then iterate
    if lex~find(t, k + 2, 'verb') == .nil then iterate
    w['TOKS'] = t~section(1, k - 1)~~appendAll(t~section(k + 1))~~appendAll(tail)
    w['INNERNEG'] = 1
    return w
  end
  /* had to, has to, have to, said of somebody: not "does not have to",
     which is no duty, and not a have with a thing of its own */
  do k = 2 to n - 2
    if wordpos(t[k], 'had has have') > 0 then if t[k + 1] == 'to' then do
      if t[k] == 'have' then do j = 1 to k - 1
        if lex~find(t, j, 'aux modal neg') \== .nil then return .nil
      end
      np = self~parseNP(t, 1)
      if np == .nil then return .nil
      if np['NEXT'] \= k then return .nil
      v = .nil
      do c over lex~candidates(t, k + 2)
        if c['E']['POS'] == 'verb' then if c['E']['FEATS']['form'] == 'base' then v = c
      end
      if v == .nil then return .nil
      w['TOKS'] = t~section(1, k - 1)~~append('must')~~appendAll(t~section(k + 2))~~appendAll(tail)
      w['HAVETO'] = t[k]
      return w
    end
    if t[k] == 'enough' then if t[k + 1] == 'to' then if k > 2 then if lex~find(t, k - 1, 'adj') \== .nil then do
      w['TOKS'] = t~section(1, k - 1)~~appendAll(t~section(k + 1))~~appendAll(tail)
      w['ENOUGH'] = k
      return w
    end
  end
  return .nil

/* what the other words lost; .false when it has no place in what was read */
::method keepLost
  use arg p, w, toks
  if w~hasIndex('NEG') then do
    if p['POL'] == '-' then return .false
    p['POL'] = '-'
  end
  if w~hasIndex('INNERNEG') then do
    in = .nil
    do r over .Array~of('content', 'purpose')
      if p['ROLES']~hasIndex(r) then if p['ROLES'][r]~isA(.Directory) then if p['ROLES'][r]~hasIndex('INF') then in = p['ROLES'][r]
    end
    if in == .nil then return .false
    if in['POL'] == '-' then return .false
    in['POL'] = '-'
  end
  if w~hasIndex('ITEXPL') then p['ITEXPL'] = 1
  if w~hasIndex('SAYAS') then p['SAYAS'] = w['SAYAS']
  if w~hasIndex('TAILAT') then self~passedOver(p, toks, w['TAILAT'], toks~last - w['TAILAT'] + (wordpos(toks[toks~items], '. !') = 0), 'last')
  if w~hasIndex('EACH') then p['EACH'] = w['EACH']
  if w~hasIndex('OTHER') then p['OTHERWORDS'] = w['OTHER']
  if w~hasIndex('USEDTO') then p['USEDTO'] = 1
  if w~hasIndex('HAVETO') then p['HAVETO'] = w['HAVETO']
  if w~hasIndex('ONLYMID') then self~passedOver(p, .Array~of('only'), 1, 1, 'mid')
  if w~hasIndex('ANYMORE') then self~passedOver(p, .Array~of('any', 'more'), 1, 2, 'last')
  if w~hasIndex('ENOUGH') then self~passedOver(p, toks, w['ENOUGH'], 1, 'behind')
  if w~hasIndex('HERE') then do
    if p['ROLES']~hasIndex('at') then return .false
    p['ROLES']['at'] = self~hereRole(toks, toks~index('here'))
  end
  return .true

/* v0.111: "has lived here for ten years", "has been ill since Monday": and it
   is still so. "has just left" is told as past, as before */
::method stillSo
  use arg p
  if \p~hasIndex('PERFNOW') | p['HASPERF'] \== 1 | p['MODAL'] \== '' then return .false
  return p['ROLES']~hasIndex('since') | p['ROLES']~hasIndex('duration')

/* v0.114: a deed after a preposition with nobody said to do it. It is the
   one who is tired of it, good at it, or leaves without it; for thanks,
   blame and keeping from it, the one thanked, blamed or kept. Nobody where
   the text leaves it open ("talked about leaving", "is against smoking") */
::method doerOfDeed
  use arg p, role, d
  r = p['ROLES']
  if d['ROLES']~hasIndex('agent') | d['ROLES']~hasIndex('holder') then return
  who = ''
  if r~hasIndex('holder') then do
    if wordpos(role, 'at for about source with') > 0 then if r~hasIndex('attr') then who = r['holder']
  end
  else if r~hasIndex('patient') & wordpos(role, 'for source') > 0 then do
    if role \== 'for' | self~inClass(p['EVENT'], '*for-his-deed') then who = r['patient']
  end
  else if r~hasIndex('agent') then if wordpos(role, 'without at source') > 0 then who = r['agent']
  if \who~isA(.String) then return
  if who == '' then return
  dc = self~thingKind(who)
  if dc == '' then return
  if dc \== self~lex~nameConcept then if \self~livingKind(dc) then return
  d['ROLES']['agent'] = who

/* v0.115: "found her way home", "took the boy home": home is where to, and
   no kind of way or boy. "a nursing home" is one */
::method homeward
  use arg toks, i, j
  if j > toks~items then return .false
  if toks[j] \== 'home' then return .false
  if toks[i] == 'way' then do      /* "found her way home"; "The way home was long" */
    do k = 2 to i - 1
      if self~lex~find(toks, k, 'verb') \== .nil then return .true
    end
    return .false
  end
  do k = i - 1 to max(1, i - 4) by -1
    if wordpos(toks[k], 'take takes took bring brings brought drive drives drove carry carries carried send sends sent walk walks walked see saw follow followed get got') > 0 then return wordpos(toks[i], 'care nursing holiday rest') = 0
  end
  return .false

/* here or there at token i, as where something is or is done */
::method hereRole
  use arg t, i
  d = .Directory~new
  d['ROLE'] = 'at'
  d['NEXT'] = i + 1
  d['REL'] = ''
  d['NP'] = self~parseNP(t, i)
  return d

/* v0.77: "In a school there are 34 girls", "At the zoo, a cage had 93
   snakes", "On Monday Fred had 47 dollars", "Last week Fred had ...": where
   or when, said first. Tried only when the clause does not read. The phrase
   is the shortest one after which the rest opens as a clause and reads
   whole; it takes the role it would have at the end. .nil when there is
   none. */
::method frontedPhrase
  expose lex lastSubj cs
  use arg toks
  n = toks~items
  if n < 5 then return .nil
  isPrep = lex~find(toks, 1, 'prep') \== .nil
  isSpan = wordpos(toks[1], 'last next this that one') > 0 | self~whenAt(toks, 1) = 3
  if \isPrep then if \isSpan then return .nil
  keepSubj = lastSubj
  keepPat = self~lastPatient
  keepM = self~mentions~items
  self~fronting = .true
  out = .nil
  do j = 2 to n - 3
    if wordpos(toks[j], ', ;') > 0 then leave
    k = j + 1
    if toks[k] == ',' then k = k + 1
    b = toks~section(k)
    if \self~opensClause(b) then if lex~find(b, 1, 'expl num') == .nil then iterate
    a = toks~section(1, j)
    if isPrep then f = self~parsePP(a, 1)
    else f = self~parseNP(a, 1)
    if f == .nil then iterate
    if f['NEXT'] \= j + 1 then iterate
    if isPrep then role = f['ROLE']
    else do
      if \cs~isa(self~refConcept(f), lex~clockConcept) then if \self~inClass(self~refConcept(f), '*span') then iterate
      role = 'time'
    end
    if wordpos(role, 'at time for') = 0 then iterate
    q = self~parseClause(b, 'narrate')
    if q == .nil then iterate
    if q['NOTE'] \== '' then iterate
    if q['ROLES']~hasIndex(role) then do
      if role \== 'at' then iterate
      role = 'at2'
      if q['ROLES']~hasIndex(role) then iterate
    end
    f['FRONT'] = 1
    q['ROLES'][role] = f
    out = q
    leave
  end
  self~fronting = .false
  if out == .nil then do
    lastSubj = keepSubj
    self~lastPatient = keepPat
    self~dropMentions(keepM)
  end
  return out

/* in the second try: is the word after a noun its verb, not its head?
   A past form always ("fell"); a present form that is a plural noun too
   ("costs", "notes") only with words after it, so "The release notes."
   stays a heading. Only while no verb has been met in the clause. */
::method verbHere
  expose lex
  use arg toks, j
  if \self~verbFirst then return .false
  if j > toks~items then return .false
  if toks[j]~right(3) == 'ing' then return .false
  /* only in the subject: once a verb has been met, a noun after a noun is
     its head as before ("lit the main stove": stove is not "staved") */
  do k = 1 to j - 1
    /* "the leaves fell", "the walks ended" (v0.84): after "the" they are things */
    thing = .false
    if k = j - 1 then if lex~find(toks, k, 'noun') \== .nil then do
      if k = 1 then thing = .true
      else thing = lex~find(toks, k - 1, 'det poss adj num') \== .nil
    end
    do c over lex~candidates(toks, k)
      if thing then if c['E']['FEATS']['form'] == 'pres3' then iterate
      if c['E']['POS'] == 'verb' then if wordpos(c['E']['FEATS']['form'], 'past pres3') > 0 then return .false
      if wordpos(c['E']['POS'], 'aux modal') > 0 then return .false
    end
  end
  do c over lex~candidates(toks, j)
    if c['E']['POS'] \== 'verb' then iterate
    f = c['E']['FEATS']['form']
    if f == 'past' then return .true
    if f == 'pres3' then if j + c['LEN'] <= toks~items then if wordpos(toks[j + c['LEN']], '. , ! ? ; and') = 0 then return .true
    if self~selfDoing(toks, j, c) then return .true
  end
  return .false

/* v0.111: "The dog barks.", "The phone rings.", "Dogs bark.": a last word
   that is a noun too is the verb when what stands before it can do it. An
   animal or a person can, unless the noun is a thing of its own ("the dog
   tags", "the chicken wings"); of other things only what they do of
   themselves (class *ends-doing), and not a stuff ("the gold rings", "the
   tea leaves"). "The release notes." stays a heading */
::method selfDoing
  expose lex
  use arg toks, j, c
  if j < 2 then return .false
  f = c['E']['FEATS']['form']
  if wordpos(f, 'pres3 base') = 0 then return .false
  h = lex~find(toks, j - 1, 'noun')
  if h == .nil then return .false
  many = h['E']['FEATS']['num'] == 'pl'
  if many then if f \== 'base' then return .false
  if \many then if f \== 'pres3' then return .false
  if wordpos(toks[j - 1], 'sports arms goods clothes savings news') > 0 then return .false
  hc = h['E']['CONCEPT']
  nn = lex~find(toks, j, 'noun')
  if self~inClass(hc, '*body') then do
    if many | nn == .nil then return .true
    return \self~inClass(nn['E']['CONCEPT'], '*own-thing')
  end
  if self~inClass(hc, '*a-stuff') then return .false
  return self~inClass(c['E']['CONCEPT'], '*ends-doing')

/* "is 12 years old", "was five metres long", "was ten dollars" (v0.74):
   a measure of the subject. Roles: amount (the number), counted (the
   unit), measure (the adjective, when one is said). The subject is not
   called old. Without an adjective the noun must be a unit. */
::method measure
  expose lex cs
  use arg t, i, n, p
  nm = self~numAt(t, i)
  if nm == '' then if i < n then if wordpos(t[i], 'a an') > 0 then if wordpos(t[i + 1], 'second minute hour day week month year mile metre kilometre') > 0 then if t~hasItem('late') | t~hasItem('early') | t~hasItem('away') | t~hasItem('from') then nm = '1 1'      /* "an hour late" (v0.121) */
  if nm == '' then return .false
  k = i + word(nm, 2)
  if k > n then return .false
  last = n
  adj = ''
  /* "is five minutes away", "is two miles from the house" (v0.121) */
  far = .nil
  do q = k + 1 to n
    if t[q] \== 'away' & t[q] \== 'from' then iterate
    f = q + (t[q] == 'away')
    if f <= n then do
      if t[f] \== 'from' then return .false
      far = self~parsePP(t, f)
      if far == .nil then return .false
      if far['NEXT'] <= n then return .false
    end
    adj = lex~find(.Array~of('far'), 1, 'adj')['E']['CONCEPT']
    last = q - 1
    if t[q] == 'away' then p['SAYAS'] = .Array~of('far', 'away')
    else p['SAYAS'] = .Array~of('far from', 'from')
    leave
  end
  if adj == '' then if last > k then if wordpos(t[last], lex~measureAdj) > 0 then do
    a = lex~find(t, last, 'adj')
    if a == .nil then return .false
    adj = a['E']['CONCEPT']
    last = last - 1
  end
  counted = self~kindOf(t, k, last)
  if counted == .nil then return .false
  if counted == '' then return .false
  if adj == '' then do
    if \self~inClass(counted~substr(7), '*measure') then return .false
  end
  roles = p['ROLES']
  roles['amount'] = word(nm, 1)
  roles['counted'] = counted
  if adj \== '' then roles['measure'] = adj
  if far \== .nil then roles[far['ROLE']] = far
  return .true

::method parseClause1
  expose lex cs
  use arg toks, act
  n = toks~items
  do while n > 0
    if wordpos(toks[n], '. ! ? ,') = 0 then leave
    n = n - 1
  end
  if n = 0 then return .nil
  t = toks~section(1, n)
  /* "this shrimp is for Tuesday when Barnaby was hungry" (v0.31): the clause
     after "when" happened at the time named just before "when". It is read
     with that time; the words before the time are noted as unread. */
  whW = 0
  do whK = 2 to n - 1
    if t[whK] == 'when' then do
      whW = whK
      leave
    end
  end
  if whW > 0 then do
    whSub = self~parseClause(t~section(whW + 1, n - whW), act)
    whTime = .nil
    if whSub \== .nil then do whK = whW - 1 to 1 by -1
      whNp = self~parseNP(t, whK)
      if whNp == .nil then iterate
      /* "for Wednesday, when ...": a comma may stand between (v0.33) */
      if whNp['NEXT'] \= whW then if \(whNp['NEXT'] = whW - 1 & t[whW - 1] == ',') then iterate
      if whNp['KIND'] == 'clock' then whTime = whNp
      else if cs~isa(self~refConcept(whNp), lex~clockConcept) then whTime = whNp
      leave
    end
    if whTime \== .nil then do
      whSub['ROLES']['time'] = whTime
      /* in speech a NOTE drops the whole claim, so the part before the time
         is kept apart: listed as unread, and the claim is still stored */
      whMiss = 'unread words:' self~join(t, 1, whK - 1)
      /* the clause after "when" may leave words of its own unread too */
      if whSub['NOTE'] \== '' then do
        whMiss = whMiss '...' whSub['NOTE']~changeStr('unread words:', '')~strip
        whSub['NOTE'] = ''
      end
      if act == 'tell' then whSub['SKIPPED'] = whMiss
      else whSub['NOTE'] = whMiss
      return whSub
    end
  end
  p = self~newProp(act)
  roles = p['ROLES']
  /* v0.75: "The jars had four acorns each": over what is settled when the
     things are known (eachOver) */
  /* v0.76: "baked 40 cookies yesterday": when, not dropped, and not the
     thing eaten in "Kim ate yesterday" */
  /* v0.77: also "last week", "this morning", "now", "initially"; and said
     first ("Yesterday Kim ate an acorn", where it was dropped), or after
     be ("There are now 13 roses") */
  wAt = 0
  wLen = 0
  if n > 2 then do
    if lex~find(t, n - 1, 'prep') == .nil then wLen = self~whenAt(t, n)
    if wLen > 0 then wAt = n
    else do
      if n > 3 then if self~whenAt(t, n - 1) = 2 then if lex~find(t, n - 2, 'prep') == .nil then wLen = 2
      if wLen > 0 then wAt = n - 1
    end
    if wAt = 0 then if n > 4 then if self~whenAt(t, n - 2) = 3 then do
      wLen = 3
      wAt = n - 2
    end
    if wAt = 0 then if t[1] \== 'now' then do
      wLen = self~whenAt(t, 1)
      if wLen > 0 then if wLen + 2 <= n then do
        /* "Today was warm": the subject, not when */
        if t[wLen + 1] == ',' then wAt = 1
        else if lex~find(t, wLen + 1, 'verb aux modal prep') == .nil then wAt = 1
      end
    end
    if wAt = 0 then do m = 3 to n - 1
      if t[m] == 'now' then if wordpos(t[m - 1], 'is are was were') > 0 then do
        wAt = m
        wLen = 1
        leave
      end
    end
  end
  if wAt > 0 then do
    dw = lex~find(t, wAt, 'adv')
    if dw \== .nil then if dw['LEN'] = wLen then do
      p['WHEN'] = dw['E']['CONCEPT']
      p['WHENWORD'] = self~join(t, wAt, wAt + wLen - 1)
      t2 = .Array~new
      do m = 1 to n
        if m < wAt | m >= wAt + wLen then t2~append(t[m])
      end
      if t2~items > 0 then if t2[1] == ',' then t2 = t2~section(2)
      t = t2
      n = t~items
    end
  end
  /* v0.77: "he had ten crackers left", "there are 38 blocks left": the ten
     remaining crackers */
  if n > 3 then if t[n] == 'left' then do m = 2 to n - 2
    if wordpos(t[m], 'has had have are were is was') = 0 then iterate
    if m = n - 1 then return .nil
    /* "he had 14 left" (v0.78): the noun left out too */
    if self~numAt(t, m + 1) \== '' then if m + word(self~numAt(t, m + 1), 2) = n - 1 then do
      n = n - 1
      t = t~section(1, n)
      p['LEFT'] = 1
      leave
    end
    if lex~find(t, n - 1, 'noun') == .nil then leave
    /* v0.109: "there were no cakes left", "Kim has no money left" */
    if t[m + 1] == 'no' then do
      self~passedOver(p, t, n, 1, 'end')
      n = n - 1
      t = t~section(1, n)
      leave
    end
    if lex~find(t, m + 1, 'num') == .nil then if \datatype(t[m + 1], 'N') then leave
    q2 = lex~find(t, m + 1, 'num')
    m2 = m + 2
    if q2 \== .nil then m2 = m + 1 + q2['LEN']
    if m2 > n - 1 then leave
    t2 = t~section(1, m2 - 1)~~append('remaining')
    t2~appendAll(t~section(m2, n - m2))
    t = t2
    n = t~items
    p['LEFT'] = 1
    leave
  end
  /* v0.78: "bought only bacon", "ate only two acorns": the word is kept
     (passedOver); it was dropped, or the clause was unread */
  if n > 3 then if t[n - 1] == 'very' then if lex~find(t, n - 2, 'verb') \== .nil then if \lex~find(t, n - 2, 'verb')['E']['FEATS']~hasIndex('cop') then do
    self~passedOver(p, t, n - 1, 1, 'res')      /* "stood very still" */
    t = t~section(1, n - 2)~~append(t[n])
    n = t~items
  end
  do m = 3 to n - 1
    if wordpos(t[m], 'only just nearly almost exactly about') = 0 then iterate
    if lex~find(t, m - 1, 'verb prep') == .nil then iterate
    if self~numAt(t, m + 1) == '' then if t[m] \== 'only' then iterate
    if lex~find(t, m + 1, 'num noun det adj prep') == .nil then if self~numAt(t, m + 1) == '' then iterate
    self~passedOver(p, t, m, 1, word('none obj', 1 + (lex~find(t, m - 1, 'verb') \== .nil & lex~find(t, m - 1, 'prep') == .nil)))
    t = t~section(1, m - 1)~~appendAll(t~section(m + 1))
    n = t~items
    leave
  end
  /* v0.78: "Each pot has 40 flowers in it": "in it" says nothing more */
  if n > 5 then if wordpos(t[1], 'each every') > 0 then if t[n] == 'it' & wordpos(t[n - 1], 'in on') > 0 then do m = 3 to n - 3
    if wordpos(t[m], 'has had have') = 0 then iterate
    self~passedOver(p, t, n - 1, 2)
    n = n - 2
    t = t~section(1, n)
    leave
  end
  /* v0.84: "slept all day": the whole day, one of them. "All day long" is
     no more than that, and "long" is no verb there. */
  if n > 4 then if t[n] == 'long' then if wordpos(t[n - 2], 'all whole') > 0 then if self~timeAt(t, n - 2) then do
    self~passedOver(p, t, n, 1, 'last')
    n = n - 1
    t = t~section(1, n)
  end
  /* v0.76: "in total", "in all", "altogether", "combined" */
  if n > 3 then if t[n - 1] == 'in' & wordpos(t[n], 'total all') > 0 then do
    p['TOTAL'] = 1
    n = n - 2
    t = t~section(1, n)
  end
  if n > 2 then if wordpos(t[n], 'altogether combined') > 0 then do
    p['TOTAL'] = 1
    n = n - 1
    t = t~section(1, n)
  end
  /* "It took Kim ten days to finish the book": it is not a thing (v0.76) */
  /* "It rained" is the weather, not the cat last spoken of (v0.79) */
  if n > 1 then if t[1] == 'it' then do k = 2 to min(n, 5)
    /* v0.84: and the weather is what "it" is then: "It rained", "unless it
       rains". "It has snow on it" is no weather: the word is the verb. */
    wv = lex~find(t, k, 'verb')
    if wv \== .nil then if self~inClass(wv['E']['CONCEPT'], '*weather') then do
      /* "cats and dogs": a saying, and nobody's cats */
      if k < n then if lex~find(t, k + 1, 'noun det num adj') \== .nil then if lex~find(t, k + 1, 'adv prep') == .nil then if \self~timeAt(t, k + 1) then do
        p['NOTE'] = 'unread words: it, the weather'
        return p
      end
      if wv['E']['FEATS']['form'] == 'base' then if lex~find(t, k - 1, 'aux modal neg adv') == .nil then if t[k - 1] \== 'to' then leave
      if wv['E']['FEATS']['form'] == 'base' then if wordpos(t[k - 1], 'is was be been has had') > 0 then leave
      p['WEATHER'] = 1
      leave
    end
    if lex~find(t, k, 'aux modal neg adv') == .nil then if wordpos(t[k], 'is was be been has had did does to started starts began begins stopped stops seems seemed going') = 0 then leave
  end
  if n > 4 then if t[1] == 'it' then if wordpos(t[2], 'took takes take') > 0 then do k = 4 to n - 1
    if t[k] == 'to' then if lex~find(t, k + 1, 'verb') \== .nil then return self~itTook(t, n, k, p)
  end
  if n > 2 then if t[n] == 'each' then do
    p['EACHWORD'] = 'last'
    n = n - 1
    t = t~section(1, n)
  end
  /* v0.79: "is being run by the head of a firm": the passive, under way */
  do m = 2 to n - 1
    if t[m] == 'being' then if wordpos(t[m - 1], 'is are was were not') > 0 then if lex~find(t, m + 1, 'verb') \== .nil then if t[m + 1]~right(3) \== 'ing' then do
      self~passedOver(p, t, m, 1)
      t = t~section(1, m - 1)~~appendAll(t~section(m + 1))
      n = t~items
      leave
    end
  end
  /* v0.77: "had been running": was running */
  do m = 2 to n - 2
    if t[m + 1] == 'been' then if wordpos(t[m], 'has have had') > 0 then if t[m + 2]~right(3) == 'ing' then do
      t2 = t~section(1, m - 1)
      /* "must have been sleeping", "could not have been" (v0.87) */
      may = .false
      if t[m] == 'have' then do mk = max(2, m - 2) to m - 1
        if lex~find(t, mk, 'modal') \== .nil then may = .true
      end
      if may then p['HASPERF'] = 1
      if \may then if t[m] \== 'had' then do      /* v0.111, stillSo */
        p['HASPERF'] = 1
        p['PERFNOW'] = 1
      end
      t2~append(word('was be', 1 + may))
      t2~appendAll(t~section(m + 2))
      t = t2
      n = t~items
      leave
    end
  end
  i = 1
  /* fixed formulas and sounds */
  c = lex~find(t, i, 'formula')
  if c \== .nil then if c['E']['FEATS']['act'] == 'exclaim' then if c['LEN'] \= n then c = .nil
  if c \== .nil then do
    p['ACT'] = c['E']['FEATS']['act']
    p['EVENT'] = c['E']['CONCEPT']
    if i + c['LEN'] <= n then do
      d = self~parseNP(t, i + c['LEN'])
      if d \== .nil then roles['time'] = d
    end
    return p
  end
  c = lex~find(t, i, 'sound')
  if c \== .nil then if c['LEN'] = n then do
    p['ACT'] = 'sound'
    p['EVENT'] = c['E']['CONCEPT']
    return p
  end
  /* leading adverbials */
  do forever
    if i > n then leave
    if t[i] == ',' then do
      i = i + 1
      iterate
    end
    if lex~find(t, i, 'conj intens') \== .nil then do
      /* "Only the brass key opened the door": the subject is the only one
         that does it (v0.31, rule only-is-exclusive in story_rules.cls) */
      if t[i] == 'only' then p['ONLY'] = 1
      else if lex~find(t, i, 'conj') == .nil then self~passedOver(p, t, i, 1, self~openSlot(t, i))
      i = i + 1
      iterate
    end
    if t[i] == 'most' | t[i] == 'any' then if self~parseNP(t, i) \== .nil then leave
    if self~timeThatIs(t, i) \== .nil then leave      /* "This morning was hot" (v0.84) */
    if t[i] == 'most' then return .nil      /* "most other dogs" is not "other dogs" (v0.81) */
    c = lex~find(t, i, 'adv')
    /* v0.73: "Half the acorns were green": the share, not the adverb */
    if c \== .nil then if self~parseShare(t, i) \== .nil then c = .nil
    /* "Clear rainwater filled the bowl" (v0.83): what the water is */
    if c \== .nil then if i < n then if lex~find(t, i, 'adj') \== .nil then if lex~find(t, i + 1, 'noun') \== .nil then if self~parseNP(t, i) \== .nil then leave
    /* "after the robbery" is a PP, not the adverb "after" */
    if c \== .nil then if lex~find(t, i, 'prep') \== .nil then if self~parsePP(t, i) \== .nil then c = .nil
    if c \== .nil then do
      if c['E']['FEATS']~hasIndex('time') then roles['time'] = c['E']['CONCEPT']
      else self~passedOver(p, t, i, c['LEN'], self~openSlot(t, i))
      i = i + c['LEN']
      iterate
    end
    c = lex~find(t, i, 'det')
    if c \== .nil then if c['E']['FEATS']['kind'] == 'every' then do
      np = self~parseNP(t, i)
      /* v0.75: "Each jar had four acorns": before the verb it is the
         subject, not a time as "Every day, Kim ran" */
      if np \== .nil then if np['KIND'] \== 'every' then np = .nil
      /* "Every thing here is good": every thing is not when (v0.79) */
      if np \== .nil then if lex~find(t, np['NEXT'], 'deixis') \== .nil then np = .nil
      if np \== .nil then if lex~find(t, np['NEXT'], 'verb aux modal neg') \== .nil then np = .nil
      if np \== .nil then do
        roles['time'] = np
        i = np['NEXT']
        iterate
      end
    end
    pp = self~parsePP(t, i)
    if pp \== .nil then if wordpos(pp['ROLE'], 'time source after before') > 0 then do
      if roles~hasIndex(pp['ROLE']) then roles['time2'] = pp
      else roles[pp['ROLE']] = pp
      i = pp['NEXT']
      iterate
    end
    leave
  end
  /* there was / were (no) NP [PP] */
  c = lex~find(t, i, 'expl')
  if c \== .nil then do
    v = lex~find(t, i + 1, 'verb')
    if v \== .nil then if v['E']['FEATS']~hasIndex('cop') then do
      j = i + 1 + v['LEN']
      do while lex~find(t, j, 'intens') \== .nil | (j < n & wordpos(t[j], 'still also already always now currently usually often never') > 0)
        if t[j] == 'never' then return .nil
        self~passedOver(p, t, j, 1, 'mid')      /* "there is still a dog" (v0.83) */
        j = j + 1
      end
      /* v0.77: "there are 142 more boys than girls" */
      if self~comparison(t, j, n, p, .false) then do
        if p['ROLES']~hasIndex('compare') then do
          p['EVENT'] = v['E']['CONCEPT']
          p['FORM'] = v['E']['FEATS']['form']
          p['EXIST'] = 1
          return p
        end
        return .nil
      end
      notMany = .false      /* "there is not enough milk" (v0.112) */
      if j + 1 < n then if t[j] == 'not' then notMany = wordpos(t[j + 1], 'enough much many') > 0
      if notMany then j = j + 1
      np = self~parseNP(t, j)
      if np == .nil then return .nil
      p['EVENT'] = v['E']['CONCEPT']
      p['FORM'] = v['E']['FEATS']['form']
      p['EXIST'] = 1
      if np['KIND'] == 'no' | notMany then p['POL'] = '-'
      else do
        /* "some baskets of peaches" (v0.76): the peaches are what is in
           them, not where they are */
        if np['NEXT'] < n then if t[np['NEXT']] == 'of' then if np~hasIndex('CORE') then if np['CORE'] \== .nil then do
          ofn = self~parseNP(t, np['NEXT'] + 1)
          if ofn \== .nil then do
            np2 = .Directory~new
            np2['KIND'] = 'poss'
            np2['DET'] = 'bare'
            np2['OWNER'] = ofn
            np2['CORE'] = np['CORE']
            np2['NEXT'] = ofn['NEXT']
            if np~hasIndex('COUNT') then do
              np2['COUNT'] = np['COUNT']
              np2['COUNTC'] = np['COUNTC']
            end
            np = np2
          end
        end
        np = self~objectList(t, np, n)  /* "roses and orchids" (v0.76) */
      end
      roles['holder'] = np
      j = np['NEXT']
      if j <= n then if t[j] == 'altogether' then do
        p['TOTAL'] = 1
        j = j + 1
      end
      /* v0.112: "There is a cake to eat": for eating; "a book to read" was a
         book at a read */
      if j < n then if t[j] == 'to' then do
        vb = .false
        do c over lex~candidates(t, j + 1)
          if c['E']['POS'] == 'verb' then if c['E']['FEATS']['form'] == 'base' then vb = .true
        end
        if vb then do
          inner = self~newProp('content')
          inner['INF'] = 1
          inner = self~parseVerbPhrase(t, j + 1, n, inner)
          if inner == .nil then p['NOTE'] = 'unread words:' self~join(t, j, n)
          else if inner['NOTE'] \== '' then p['NOTE'] = inner['NOTE']
          else roles['purpose'] = inner
          return p
        end
      end
      pp = self~parsePP(t, j)
      if pp \== .nil then do
        /* "changes to the list", "a letter for Kim": not where it is (v0.90) */
        if wordpos(pp['ROLE'], 'to for about from without') > 0 then roles[pp['ROLE']] = pp
        else roles['at'] = pp
        j = pp['NEXT']
      end
      if j <= n then p['NOTE'] = 'unread words:' self~join(t, j, n)
      return p
    end
  end
  /* inside the log was a huge pile of nuts */
  pp = self~parsePP(t, i)
  if pp \== .nil then do
    v = lex~find(t, pp['NEXT'], 'verb')
    if v \== .nil then if v['E']['FEATS']~hasIndex('cop') then do
      np = self~parseNP(t, pp['NEXT'] + v['LEN'])
      if np \== .nil then do
        p['EVENT'] = v['E']['CONCEPT']
        p['FORM'] = v['E']['FEATS']['form']
        roles['holder'] = np
        roles['at'] = pp
        if np['NEXT'] <= n then p['NOTE'] = 'unread words:' self~join(t, np['NEXT'], n)
        return p
      end
    end
  end
  /* why ... */
  c = lex~find(t, i, 'wh')
  if c \== .nil then do
    p['ACT'] = 'ask'
    p['ASKS'] = c['E']['FEATS']['ask']
    i = i + c['LEN']
    a = lex~find(t, i, 'aux')
    if a \== .nil then do
      p['AUXT'] = a['E']['FEATS']['tense']
      if a['E']['FEATS']['perfect'] == 'yes' then p['PERF'] = 1
      i = i + a['LEN']
    end
  end
  /* to + verb: a purpose fragment */
  c = lex~find(t, i, 'inf')
  if c \== .nil then do
    v = lex~find(t, i + 1, 'verb')
    if v \== .nil then do
      p['FRAG'] = 'purpose'
      return self~parseVerbPhrase(t, i + 1, n, p)
    end
  end
  /* here + copula + NP */
  c = lex~find(t, i, 'deixis')
  if c \== .nil then do
    v = lex~find(t, i + c['LEN'], 'verb')
    if v \== .nil then if v['E']['FEATS']~hasIndex('cop') then do
      np = self~parseNP(t, i + c['LEN'] + v['LEN'])
      if np \== .nil then do
        p['EVENT'] = v['E']['CONCEPT']
        roles['holder'] = np
        p['FORM'] = v['E']['FEATS']['form']     /* v0.79: "here is" is now */
        d = .Directory~new
        d['ROLE'] = 'at'
        d['NEXT'] = np['NEXT'] + 1      /* said after the thing (v0.87) */
        d['REL'] = ''
        d['NP'] = self~parseNP(t, i)
        roles['at'] = d
        i = np['NEXT']
        if i < n then if t[i] == 'with' then i = self~kindTails(t, i, n, p)      /* "steps to success" are not here to success */
        if i <= n then p['NOTE'] = 'unread words:' self~join(t, i, n)      /* v0.82 */
        return p
      end
    end
  end
  /* subject, or none (an order) */
  v = lex~find(t, i, 'verb')
  if v \== .nil then if v['E']['FEATS']['form'] == 'ing' then v = .nil
  if v \== .nil then if p['ACT'] == 'narrate' then do
    np0 = self~parseNP(t, i)
    if np0 \== .nil then if lex~find(t, np0['NEXT'], 'verb aux modal aspect neg') \== .nil then v = .nil
  end
  subj = .nil
  if v == .nil then do
    subj = self~parseNP(t, i)
    if subj == .nil then return .nil
    i = subj['NEXT']
  end
  else if p['ACT'] \== 'ask' then do
    if p['ACT'] == 'narrate' then return .nil
    p['ACT'] = 'order'
    subj = self~parseNP(self~tokens('you'), 1)
  end
  /* Pip and Barnaby ran: one group as subject. v0.60: and a list,
     "Tom, Mara and Leo were friends": ", X" items, then "and Y", then
     the verb; anything else leaves the subject as it was */
  if subj \== .nil then if i <= n then if wordpos(t[i], ', and or') > 0 then do
    sgOr = .false
    sgRefs = .array~of(subj)
    sgJ = i
    sgDone = .false
    do forever
      if sgJ > n then leave
      if t[sgJ] == ',' then sgK = sgJ + 1
      else sgK = sgJ
      sgAnd = .false
      if sgK <= n then if t[sgK] == 'and' then do
        sgK = sgK + 1
        sgAnd = .true
      end
      /* "Kim or Tom ran" (v0.82) */
      else if sgK <= n then if t[sgK] == 'or' then if self~telling then do
        sgK = sgK + 1
        sgAnd = .true
        sgOr = .true
      end
      if sgK = sgJ | sgK > n then leave
      sgNp = self~parseNP(t, sgK)
      if sgNp == .nil then leave
      sgRefs~append(sgNp)
      sgJ = sgNp['NEXT']
      if sgAnd then do
        sgDone = .true
        leave
      end
    end
    sgV = sgJ
    if sgDone then if sgJ < n then if t[sgJ] == 'each' then sgV = sgJ + 1
    if sgDone then if lex~find(t, sgV, 'verb aux modal') \== .nil then do
      g = .Directory~new
      g['KIND'] = 'group'
      g['REFS'] = sgRefs
      if sgOr then g['OR'] = 1
      g['NEXT'] = sgJ
      subj = g
      i = sgJ
    end
  end
  /* "Your trip to Paris was good" (v0.87): the to is the trip's */
  if subj \== .nil then if i < n then if t[i] == 'to' then if subj~hasIndex('CORE') then do
    pp = self~parsePP(t, i)
    if pp \== .nil then if pp['ROLE'] == 'to' then if pp['NEXT'] <= n then if lex~find(t, pp['NEXT'], 'verb aux modal') \== .nil then do
      p['SUBJTO'] = 1
      roles['to'] = pp
      i = pp['NEXT']
    end
  end
  /* "No dog ran" (v0.82): it was told as "a dog ran". The no is the
     sentence's; "no dog did not run" is left unread. */
  if subj \== .nil then if subj['KIND'] == 'no' then do
    if t~hasItem('not') | t~hasItem('never') then return .nil
    if \subj~hasIndex('CORE') then return .nil
    if subj['CORE'] == .nil then return .nil
    p['NOSUBJ'] = 1
    p['POL'] = '-'
  end
  /* aux / modal / aspect / not */
  do forever
    if i > n then leave
    c = lex~find(t, i, 'aux modal aspect neg')
    /* I also heard: an adverb between subject and verb */
    if c == .nil then do
      c = lex~find(t, i, 'adv')
      if c == .nil then leave
      if c['E']['FEATS']~hasIndex('dir') then leave
      if lex~find(t, i + c['LEN'], 'verb aux neg') == .nil then leave
      /* v0.77: "now weighed", "currently weighs": when, kept */
      if \p~hasIndex('WHEN') then if self~whenAt(t, i) = 1 then do
        p['WHEN'] = c['E']['CONCEPT']
        p['WHENWORD'] = t[i]
      end
      else self~passedOver(p, t, i, c['LEN'], 'mid')
      i = i + c['LEN']
      iterate
    end
    /* "do" is also a verb: an aux only if a verb or subject follows */
    if c['E']['POS'] == 'aux' then do
      /* "has already eaten" (v0.82) */
      if lex~find(t, i + c['LEN'], 'verb neg pron') == .nil then if lex~find(t, i + c['LEN'], 'adv') == .nil | lex~find(t, i + c['LEN'], 'noun adj det num') \== .nil | lex~find(t, i + c['LEN'] + 1, 'verb') == .nil then leave
      /* "Kim did it": after the subject a pronoun is what was done (v0.78) */
      if i > 1 then if wordpos(t[i], 'did do does') > 0 then if lex~find(t, i + c['LEN'], 'verb neg') == .nil then leave
      /* "has something" (v0.112) */
      if i > 1 then if wordpos(t[i], 'has have had') > 0 then if i < n then if wordpos(t[i + 1], 'something someone somebody anything anyone anybody') > 0 then leave
    end
    select
      when c['E']['POS'] == 'modal' then do
        p['MODAL'] = c['E']['CONCEPT']
        if t[i] == 'could' then p['COULD'] = 1      /* said back "can" until v0.85 */
      end
      when c['E']['POS'] == 'aspect' then p['ASPECT'] = c['E']['CONCEPT']
      when c['E']['POS'] == 'neg' then do
        p['POL'] = '-'
        /* "had never carried": not at any time (v0.36, rule NEVER) */
        if t[i] == 'never' then p['NEVER'] = 1
      end
      when c['E']['FEATS']['perfect'] == 'yes' then do
        p['HASPERF'] = 1
        if wordpos(t[i], 'has have') > 0 then p['PERFNOW'] = 1      /* v0.111, stillSo */
      end
      otherwise nop
    end
    i = i + c['LEN']
  end
  /* v0.108: "Kim used to live in London": lived there, and no longer. It was
     read as using something. Nothing is changed by it (see apply) */
  usedTo = .false
  if i + 2 <= n then if t[i] == 'used' & t[i + 1] == 'to' then if p['HASPERF'] \== 1 then if p['MODAL'] == '' then do c over lex~candidates(t, i + 2)
    if c['E']['POS'] == 'verb' then if c['E']['FEATS']['form'] == 'base' then usedTo = .true
  end
  if usedTo then do
    t = t~section(1, i - 1)~~appendAll(t~section(i + 2))
    n = n - 2
    if t[i] == 'be' then t[i] = 'was'
    p['USEDTO'] = 1
  end
  /* "I have plants" (v0.80): have goes with a past form, or is the verb */
  if p['HASPERF'] == 1 then if i > 1 then if i <= n then if wordpos(t[i - 1], 'have has had') > 0 then do
    /* "have limited options" (v0.82): have them, or did limit them? */
    if i < n then if lex~find(t, i, 'adj') \== .nil then if lex~find(t, i + 1, 'noun') \== .nil then do c over lex~candidates(t, i)
      if c['E']['POS'] == 'verb' then if c['E']['FEATS']['form'] == 'past' then return .nil
    end
    v = .false
    do c over lex~candidates(t, i)
      if c['E']['POS'] == 'verb' then if c['E']['FEATS']['form'] == 'past' | wordpos(t[i], lex~ppBase) > 0 then v = .true
    end
    /* "had long ears" (v0.82): to long is a verb too */
    if \v then if lex~find(t, i, 'verb') \== .nil then if lex~find(t, i, 'noun adj') \== .nil then do
      p~remove('HASPERF')
      i = i - 1
    end
    else if \v then if lex~find(t, i, 'verb') \== .nil then if lex~find(t, i, 'adj adv neg') == .nil then return .nil      /* "has ties" is not "tied" (v0.81) */
  end
  /* why do YOU push: the subject comes after the aux */
  if subj == .nil then do
    subj = self~parseNP(t, i)
    if subj == .nil then return .nil
    i = subj['NEXT']
  end
  /* we all, they all */
  if i <= n then do
    c = lex~find(t, i, 'det')
    if c \== .nil then if c['E']['FEATS']['kind'] == 'all' then if lex~find(t, i + c['LEN'], 'verb aux modal neg') \== .nil then i = i + c['LEN']
  end
  /* v0.75: "Tom and Pip each had five acorns" */
  if i < n then if t[i] == 'each' then if lex~find(t, i + 1, 'verb aux modal') \== .nil then do
    p['EACHWORD'] = 'agent holder'
    i = i + 1
  end
  p['SUBJ'] = subj
  /* "The cake coming soon" (v0.82): it has not come */
  if p['ACT'] == 'narrate' then if i <= n then if t[i]~right(3) == 'ing' then do
    vi = lex~find(t, i, 'verb')
    if vi \== .nil then if vi['E']['FEATS']['form'] == 'ing' then return .nil
  end
  q = self~parseVerbPhrase(t, i, n, p)
  if usedTo then if q \== .nil then q['FORM'] = 'past'
  return q

/* verb [particle] [object] [particle] [verb] [PP...] , or copula forms */
::method parseVerbPhrase
  expose lex cs
  use arg t, i, n, p
  roles = p['ROLES']
  /* "Kim has been to Paris" (v0.88): went there, once or more; nobody says
     that she is there now, so she is not put there (see apply) */
  if p['HASPERF'] == 1 then if t[i] == 'been' then if i + 1 < n then if t[i + 1] == 'to' then if self~parsePP(t, i + 1) \== .nil then do
    t = t~section(1, t~items)
    t[i] = 'gone'
    hv = 'have'
    do k = i - 1 to 1 by -1
      if wordpos(t[k], 'have has had') = 0 then iterate
      hv = t[k]
      leave
    end
    p['BEENTO'] = hv
  end
  v = lex~find(t, i, 'verb')
  if v == .nil then return .nil
  subj = .nil
  if p~hasIndex('SUBJ') then subj = p['SUBJ']
  v = self~verbSense(t, i, v, subj)
  p['EVENT'] = v['E']['CONCEPT']
  p['FORM'] = v['E']['FEATS']['form']
  do k = 1 to i - 1
    if t[k] == 'did' then p['DID'] = 1
  end
  i = i + v['LEN']
  vEnd = i
  if v['E']['FEATS']~hasIndex('cop') then return self~parseCopula(t, i, n, p, subj)
  /* v0.99: "Kim got caught", "The car got stolen": got and a participle that
     is not also an adjective is the passive, said with got */
  if i <= n then if t[i - 1] == 'got' then if subj \== .nil then do
    pv = self~passiveVerb(t, i, n)
    if pv \== .nil then if lex~find(t, i, 'adj') == .nil then do
      j = i + pv['LEN']
      clear = j > n
      if \clear then clear = t[j] == 'by' | lex~find(t, j, 'adv') \== .nil
      if clear then do
        keepEvent = p['EVENT']
        q = self~parseCopula(t, i, n, p, subj)
        if q~hasIndex('PASSIVE') then do
          q['GOT'] = 1
          return q
        end
        p['EVENT'] = keepEvent
        roles~remove('holder')
      end
    end
  end
  /* "what it will look like in 5 years" (v0.89): what it is like stands in front */
  if i <= n then if t[i] == 'like' then if p['ACT'] == 'content' then do
    alone = i = n
    if \alone then alone = self~parsePP(t, i + 1) \== .nil
    if alone then do
      self~passedOver(p, t, i, 1, 'end')
      i = i + 1
    end
  end
  /* "sings like Tom", "looks like Mara" (v0.89) */
  if i <= n then if t[i] == 'like' then do
    if subj \== .nil then roles['agent'] = subj
    return self~likeRest(t, i, n, p)
  end
  /* v0.62: a linking verb and an adjective that stands alone (not before
     a noun): "Barnaby looked surprised", "Tom became angry". */
  if i <= n then if self~inClass(v['E']['CONCEPT'], '*linking') then do
    if self~pastDegree(t, i, n, .Directory~new~~put('', 'NOTE')) \= i then return self~parseCopula(t, i, n, p, subj)
    la = lex~find(t, i, 'adj')
    /* a word that can also be a particle or a preposition is the verb's
       direction: "Mara looked back at the bank", not "looked like a back" */
    if la \== .nil then if lex~find(t, i, 'part prep') \== .nil then la = .nil
    if la \== .nil then do
      laNext = i + la['LEN']
      standsAlone = .true
      if laNext <= n then if lex~find(t, laNext, 'noun') \== .nil then standsAlone = .false
      if standsAlone then return self~parseCopula(t, i, n, p, subj)
    end
    else if self~erBase(t, i, n) \== '' then return self~parseCopula(t, i, n, p, subj)
    if i < n then if self~erBase(t, i, n) \== '' then if t[i + 1] == 'than' then return self~parseCopula(t, i, n, p, subj)
  end
  if subj \== .nil then roles['agent'] = subj
  ph = .nil
  i = self~particle(t, i, n, p)
  i = self~particle(t, i, n, p)
  if i <= n then if t[i] == 'like' then do      /* "walked home like Tom" (v0.89) */
    return self~likeRest(t, i, n, p)
  end
  /* "told Tom the door was open", "told Tom Mara left" (v0.91): Tom was taken
     to be the door, and open, or a Tom Mara */
  if i + 1 < n then if self~inClass(v['E']['CONCEPT'], '*tells') then if self~isName(t[i]) then do
    tn = 0
    if self~isName(t[i + 1]) then tn = i + 2
    else if lex~find(t, i + 1, 'det') \== .nil then do
      tnp = self~parseNP(t, i + 1)
      if tnp \== .nil then tn = tnp['NEXT']
    end
    if tn > 0 then if tn <= n then if lex~find(t, tn, 'verb aux modal') \== .nil then do
      t = t~section(1, t~items)
      t~insert('that', i)
      n = n + 1
    end
  end
  /* heard that S / told the police that S / told me S */
  if self~complement(t, i, n, p, v['E']['FEATS']) then return p
  /* v0.70: "has two more acorns than Pip", "has twice as many acorns as Pip" */
  if self~comparison(t, i, n, p, .false) then return p
  obj = .nil
  toHome = .false      /* "went home" is where to (v0.115); home was what was gone */
  if i <= n then if t[i] == 'home' then toHome = self~inClass(v['E']['CONCEPT'], '*travels') | self~inClass(v['E']['CONCEPT'], '*stays-at')
  /* "It hurt a lot", "laughed a lot" (v0.117): how much, and no lot there
     was. "Kim ate a lot" keeps it: that is what was eaten */
  /* "called her back" (v0.118): her, and back; "hurt her back" is hers */
  lotOf = .false
  if i + 1 = n then if t[i] == 'a' & t[n] == 'lot' then lotOf = wordpos(t[vEnd - 1], self~lotsTaken) = 0
  herBack = .false
  if i < n then if t[i] == 'her' & t[i + 1] == 'back' then herBack = wordpos(t[vEnd - 1], 'hurt hurts hurting break breaks broke broken injured injure scratched scratch rubbed rub washed wash strained strain straightened straighten turned turn arched arch stretched stretch scrubbed scrub patted pat') = 0
  if herBack then do
    herC = lex~find(t, i, 'pron')
    obj = .Directory~new
    obj['KIND'] = 'pron'
    obj['FEATS'] = herC['E']['FEATS']
    obj['LABEL'] = herC['E']['LABEL']
    obj['NEXT'] = i + herC['LEN']
  end
  else if i <= n then if t[i] \== 'here' & \toHome & \lotOf then if lex~find(t, i, 'prep') == .nil then obj = self~parseNP(t, i)
  /* "knows that dogs like bread" (v0.83): never "knows that dog" */
  if obj \== .nil then if i < n then if t[i] == 'that' then if lex~find(t, i + 1, 'noun') \== .nil then if lex~find(t, i + 1, 'noun')['E']['FEATS']~hasIndex('num') then obj = .nil
  if obj == .nil then if i <= n then do
    /* a word that is both preposition and particle with an NP after it is a PP */
    obj = .nil
  end
  /* v0.108: "kept Tom waiting", "saw the boy fighting": someone, and what
     they are at; not a waiting or a fighting of theirs */
  if obj \== .nil then if self~inClass(v['E']['CONCEPT'], '*seen-at') then if datatype(obj['NEXT'], 'W') then do
    k = obj['NEXT'] - 1
    if k > i & k <= n then if t[k]~right(3) == 'ing' then if lex~find(t, k, 'verb') \== .nil then do
      o2 = self~parseNP(t~section(1, k - 1), i)
      if o2 \== .nil then if o2['NEXT'] = k then do
        alive = o2['KIND'] == 'name'
        if \alive then if o2~hasIndex('CORE') then if o2['CORE'] \== .nil then alive = self~livingKind(o2['CORE']['CONCEPT'])
        if alive then obj = o2
      end
    end
  end
  if obj \== .nil then do
    roles['patient'] = obj
    /* "Barnaby had no shrimp": did not have one (v0.30; was read as had).
       "no brass key" cannot keep brass ("no" refers to a kind, not a
       thing), so it is left unread rather than read as "no key" */
    if obj['KIND'] == 'no' then do
      p['POL'] = '-'
      /* "had no brass key": with its attribute it names the brass key, so it
         is read as "did not have the brass key" (v0.31). If the story has
         none, "the" finds no referent and says so. */
      if obj['CORE']~hasIndex('ATTRS') then if obj['CORE']['ATTRS'] \== '' then obj['KIND'] = 'def'
    end
    /* "took the key and the jar" (v0.55): the things after the verb as one group */
    obj = self~objectList(t, obj, n)
    roles['patient'] = obj
    /* v0.61: "Tom ran three hours": after a movement verb, a span of time
       is how long, not what was run. Only movement verbs: "spent three
       hours" and "the trip took three hours" keep the span as the object. */
    /* v0.108: and after work, sleep, wait ...; "all night" and "every day"
       after any verb that is not done to a time ("spent all day") */
    spOk = self~inClass(v['E']['CONCEPT'], '*move') | self~inClass(v['E']['CONCEPT'], '*lasting')
    if \spOk then if t[i] == 'all' | t[i] == 'every' then spOk = \self~inClass(v['E']['CONCEPT'], '*spends')
    if obj~hasIndex('CORE') then if obj['CORE'] \== .nil then if obj['KIND'] \== 'def' then if spOk then do
      spC = obj['CORE']['CONCEPT']
      isSpan = self~inClass(spC, '*span')
      /* "works every Tuesday" had worked Tuesdays (v0.119) */
      if \isSpan then if obj['KIND'] == 'every' then if datatype(obj['NEXT'], 'W') then isSpan = wordpos(t[obj['NEXT'] - 1], 'monday tuesday wednesday thursday friday saturday sunday morning afternoon evening night weekend spring summer autumn winter') > 0
      if isSpan then if obj['KIND'] == 'every' then do
        /* v0.75: "Kim ran every day" is when, not how long */
        roles~remove('patient')
        roles['time'] = obj
        isSpan = .false
      end
      /* "lives five minutes from the school" is how far, not how long (v0.121) */
      if isSpan then if obj['KIND'] \== 'every' then if datatype(obj['NEXT'], 'W') then if obj['NEXT'] < n then if t[obj['NEXT']] == 'from' then do
        p['NOTE'] = 'unread words:' self~join(t, i, n)
        return p
      end
      if isSpan then do
        sp = .Directory~new
        sp['ROLE'] = 'duration'
        sp['REL'] = lex~find(.Array~of('for'), 1, 'prep')['E']['CONCEPT']
        sp['WORD'] = 'for'
        sp['NP'] = obj
        sp['NEXT'] = obj['NEXT']
        roles~remove('patient')
        roles['duration'] = sp
      end
    end
    /* "Mara gave Liam the lantern" (v0.55): after a *ditrans verb, a name
       and "the" noun are the name and a second object, unless the noun
       says what the named one is ("gave Barnaby the crab a shrimp"). It
       was read as "gave Liam", the lantern dropped without a note. */
    if obj['KIND'] == 'name' then if obj~hasIndex('APPOSAT') then if self~inClass(v['E']['CONCEPT'], '*ditrans') then if \cs~isa(obj['APPOS'], lex~nameConcept) then do
      obj~remove('APPOS')
      obj['NEXT'] = obj['APPOSAT']
      obj['TOKN'] = t[obj['NEXT'] - 1]
    end
    /* v0.73: "Pip gave her five acorns" gives five acorns to her; "gave her
       five acorns to Mara" gives her acorns away */
    /* "He sent her flowers" (v0.119): to her; where he is the one who sends,
       her own flowers would be sent to somebody */
    herFl = .false
    if obj['KIND'] == 'poss' then if t[i] == 'her' then if i + 1 = n then if wordpos(t[vEnd - 1], 'send sends sent give gives gave bring brings brought buy buys bought offer offers offered') > 0 then if wordpos(t[1], 'he i they we you') > 0 | .Reader~namesOfMen~wordpos(t[1]) > 0 then herFl = lex~find(t, n, 'noun') \== .nil
    if obj['KIND'] == 'poss' then if herFl | obj~hasIndex('COUNT') | (t[i] == 'her' & i < n & wordpos(t[min(i + 1, n)], 'some any') > 0) then if self~inClass(v['E']['CONCEPT'], '*ditrans') then do
      herC = lex~find(t, i, 'pron')
      toSeen = .false
      do hk = obj['NEXT'] to n
        if t[hk] == 'to' then toSeen = .true
      end
      if herC \== .nil then if \toSeen then do
        obj = .Directory~new
        obj['KIND'] = 'pron'
        obj['FEATS'] = herC['E']['FEATS']
        obj['LABEL'] = herC['E']['LABEL']
        obj['NEXT'] = i + herC['LEN']
        roles['patient'] = obj
      end
    end
    i = obj['NEXT']
    /* "Sal gave Barnaby a shrimp" (v0.37): a verb of the *ditrans class
       with a second object, which starts with a determiner, gives that
       object to the first */
    /* v0.73: or with a number or a share: "gave Pip two acorns" */
    dtStart = .false
    if i <= n then if lex~find(t, i, 'det num') \== .nil | t[i] == 'some' then dtStart = .true
    else dtStart = self~parseShare(t, i) \== .nil
    /* "brought him books and fruit" (v0.117): more than one, or a list */
    if \dtStart then if i <= n then if wordpos(obj['KIND'], 'pron name') > 0 then if self~inClass(v['E']['CONCEPT'], '*ditrans') then do
      bc = lex~find(t, i, 'noun')
      /* "offered her his umbrella" */
      if lex~find(t, i, 'poss') \== .nil then if wordpos(t[vEnd - 1], 'make makes made making find finds found') = 0 then dtStart = .true
      if \dtStart then if bc \== .nil then do
        nx = i + bc['LEN']
        dtStart = bc['E']['FEATS']['num'] == 'pl'
        if \dtStart then if nx < n then dtStart = t[nx] == 'and' & lex~find(t, nx + 1, 'noun') \== .nil
        /* "gave it water" (v0.119) */
        if \dtStart then if nx > n then if obj['KIND'] == 'pron' then dtStart = wordpos(t[vEnd - 1], 'give gives gave given giving feed feeds fed bring brings brought send sends sent buy buys bought offer offers offered') > 0
      end
    end
    if dtStart then if t[i] == 'that' then if self~inClass(v['E']['CONCEPT'], '*tells') then dtStart = .false      /* "told Tom that the dog left" */
    /* v0.97: for the verbs added in v0.97 the first object is alive or named */
    if dtStart then if obj~hasIndex('CORE') then if obj['CORE']~hasIndex('CONCEPT') then if self~inClass(v['E']['CONCEPT'], '*ditrans-living') then if \self~livingKind(obj['CORE']['CONCEPT']) then dtStart = .false
    if dtStart then if self~inClass(v['E']['CONCEPT'], '*ditrans') then do
      dtNp = self~parseNP(t, i)
      /* v0.75: "paid five dollars an hour": a rate, not a second object */
      if dtNp \== .nil then if self~timeUnit(dtNp) then dtNp = .nil
      /* "feeds them every morning" had fed them mornings (v0.118) */
      if dtNp \== .nil then if wordpos(t[i], 'every each') > 0 then if i < n then if wordpos(t[i + 1], 'day morning afternoon evening night week weekend month year spring summer autumn winter time hour monday tuesday wednesday thursday friday saturday sunday') > 0 then dtNp = .nil
      if dtNp \== .nil then dtNp = self~objectList(t, dtNp, n)
      if dtNp \== .nil then do
        roles['recipient'] = obj
        roles['patient'] = dtNp
        i = dtNp['NEXT']
      end
    end
    /* "It takes him an hour" (v0.117) */
    if dtStart = .false then nop
    else if wordpos(t[vEnd - 1], 'take takes took taken') > 0 then if \roles~hasIndex('recipient') then do
      dtNp = self~parseNP(t, i)
      if dtNp \== .nil then if self~timeUnit(dtNp) then if obj['KIND'] == 'name' | obj['KIND'] == 'pron' | obj['KIND'] == 'poss' then do
        roles['recipient'] = obj
        roles['patient'] = dtNp
        p['TAKESTIME'] = 1
        i = dtNp['NEXT']
      end
    end
    if self~complement(t, i, n, p, v['E']['FEATS']) then do
      /* told the police that S: the object is who was told */
      roles['recipient'] = roles['patient']
      roles~remove('patient')
      return p
    end
  end
  i = self~particle(t, i, n, p)
  /* looked left / looked right */
  if i = n then do
    c = lex~find(t, i, 'adv')
    if c \== .nil then if c['E']['FEATS']~hasIndex('dir') then do
      roles['dir'] = c['E']['CONCEPT']
      i = i + 1
    end
  end
  /* serial verb (come eat), or an event as object (watched Pip hide it) */
  if i <= n then do
    v2 = lex~find(t, i, 'verb')
    /* v0.97: "Kim got tired", "Kim got lost": after a verb that can mean
       become (a `*res` line), a word that is an adjective too is the
       result, not a second verb */
    if v2 \== .nil then if obj == .nil then if lex~phrasalFor(v['E']['CONCEPT'], '*res') \== .nil then if lex~find(t, i, 'adj') \== .nil then v2 = .nil
    if t[i] == 'round' then v2 = .nil      /* "walked round the lake", "turned round" (v0.111) */
    /* v0.107: "kept the door open", "left the door open" */
    if v2 \== .nil then if obj \== .nil then if v2['E']['FEATS']['form'] \== 'ing' then if self~inClass(v['E']['CONCEPT'], '*makes-so') then if lex~find(t, i, 'adj') \== .nil then v2 = .nil
    /* "a behavior called caching": not that the behavior called (v0.77) */
    if obj \== .nil then if wordpos(t[i], 'called named') > 0 then v2 = .nil
    /* "ate nuts like acorns": the nuts like nothing (v0.88) */
    if obj \== .nil then if t[i] == 'like' then v2 = .nil
    if t[i] == 'home' then v2 = .nil      /* "walked home like Tom": he does not home (v0.89) */
    /* can prove I was at the supermarket: the rest is the inner copula's */
    /* "the parts department blows, service is worse": two sentences (v0.81) */
    if v2 \== .nil then if obj \== .nil then if v2['E']['FEATS']~hasIndex('cop') then if t[vEnd] == ',' then do
      p['NOTE'] = 'unread words:' self~join(t, vEnd, n)
      return p
    end
    if v2 \== .nil then if obj \== .nil then if v2['E']['FEATS']~hasIndex('cop') then do
      inner = self~newProp('content')
      inner['EVENT'] = v2['E']['CONCEPT']
      inner['FORM'] = v2['E']['FEATS']['form']
      inner = self~parseCopula(t, i + v2['LEN'], n, inner, obj)
      roles['content'] = inner
      roles~remove('patient')
      if inner['NOTE'] \== '' then p['NOTE'] = inner['NOTE']
      return p
    end
    /* v0.60: a serial verb with no object is a movement verb and a base
       verb ("come eat", "go see"); "took command of a large submarine"
       is not "took, to command" */
    if v2 \== .nil then if obj == .nil then do
      serialOk = (v2['E']['FEATS']['form'] == 'base')
      if serialOk then serialOk = self~inClass(v['E']['CONCEPT'], '*move')
      if \serialOk then do
        p['NOTE'] = 'unread words:' self~join(t, i, n)
        return p
      end
    end
    /* v0.76: "scored 21 points playing some games": the points do not play.
       An -ing word after a number of things is what they do only when they
       are seen doing it ("saw three birds singing") */
    if v2 \== .nil then if obj \== .nil then if v2['E']['FEATS']['form'] == 'ing' then if obj~hasIndex('COUNT') then if datatype(obj['COUNT'], 'N') then if \self~inClass(v['E']['CONCEPT'], '*see') then do
      p['NOTE'] = 'unread words:' self~join(t, i, n)
      return p
    end
    /* "the buzzing of a bee visiting a flower": the bee visits, not the
       buzzing (v0.80) */
    if v2 \== .nil then if obj \== .nil then if t[i]~right(3) == 'ing' then if obj['KIND'] == 'poss' then if obj~hasIndex('DET') then do
      p['NOTE'] = 'unread words:' self~join(t, i, n)
      return p
    end
    /* "keep you posted", "have the test done", "insists the dog has a bone":
       only a bare or an -ing verb is what the object does (v0.80) */
    if v2 \== .nil then if obj \== .nil then if t[i]~right(3) \== 'ing' then do
      bare = .false
      do c over lex~candidates(t, i)
        if c['E']['POS'] == 'verb' then if c['E']['FEATS']['form'] == 'base' then bare = .true
      end
      if \bare then do
        p['NOTE'] = 'unread words:' self~join(t, i, n)
        return p
      end
    end
    if v2 \== .nil then do
      inner = self~newProp('content')
      inner['EVENT'] = v2['E']['CONCEPT']
      inner['FORM'] = v2['E']['FEATS']['form']
      if t[i]~right(3) == 'ing' then inner['FORM'] = 'ing'
      i = i + v2['LEN']
      if obj == .nil then roles['purpose'] = inner
      else do
        inner['ROLES']['agent'] = obj
        o2 = self~parseNP(t, i)
        if o2 \== .nil then do
          inner['ROLES']['patient'] = o2
          if o2['KIND'] == 'no' then inner['POL'] = '-'
          i = o2['NEXT']
        end
        roles['content'] = inner
      end
    end
  end
  /* adjective result: keep the yard clean (but "outside the bank" is a PP) */
  if i <= n then if wordpos(t[i], 'like round next in home much') = 0 then if self~parsePP(t, i) == .nil then do
    a = lex~find(t, i, 'adj')
    if a \== .nil then do
      roles['result'] = a['E']['CONCEPT']
      i = i + a['LEN']
    end
  end
  /* prepositional phrases */
  do forever
    if i > n then leave
    /* after a thing it is open who is like it: "ate nuts like acorns" */
    if t[i] == 'like' then do
      if roles~hasIndex('patient') then leave
      j = self~likePhrase(t, i, n, p)
      if j = i then leave
      i = j
      iterate
    end
    /* v0.111: "slept here", "put the book here": where; here was what was
       slept, and after an object it was unread */
    if t[i] == 'here' then if \roles~hasIndex('at') then do
      roles['at'] = self~hereRole(t, i)
      i = i + 1
      iterate
    end
    if t[i] == 'home' then if \roles~hasIndex('at') then if self~inClass(p['EVENT'], '*stays-at') then do
      pp = self~parsePP(.Array~of('at', 'home'), 1)
      if pp \== .nil then do
        roles['at'] = pp
        i = i + 1
        iterate
      end
    end
    if t[i] == 'home' then if \roles~hasIndex('to') then if roles~hasIndex('patient') | roles~hasIndex('dir') | self~inClass(p['EVENT'], '*travels') then do
      /* "walked home to Pier 4", "home back to": the pier is where to */
      if i < n then if t[i + 1] == 'to' | (t[i + 1] == 'back' & i + 1 < n) then do
        hd = lex~find(t, i, 'part')['E']['CONCEPT']
        if roles~hasIndex('dir') then roles['dir'] = roles['dir'] hd
        else roles['dir'] = hd
        i = i + 1
        if t[i] == 'back' then do
          roles['dir'] = roles['dir'] lex~find(t, i, 'part')['E']['CONCEPT']
          i = i + 1
        end
        iterate
      end
      pp = self~parsePP(.Array~of('to', 'home'), 1)
      if pp \== .nil then do
        roles['to'] = pp
        i = i + 1
        iterate
      end
    end
    /* v0.110: "fell in love (with Tom)": a verb and two words (two=yes) */
    if i < n then do
      ph = lex~phrasalFor(p['EVENT'], t[i] t[i + 1])
      if ph \== .nil then if ph['FEATS']~hasIndex('two') then do
        if ph['FEATS']~hasIndex('obj') then do      /* "looked forward to the party" (v0.114) */
          np = self~parseNP(t, i + 2)
          if np == .nil | roles~hasIndex('patient') then leave
          roles['patient'] = np
          p['EVENT'] = ph['CONCEPT']
          i = np['NEXT']
          iterate
        end
        p['EVENT'] = ph['CONCEPT']
        i = i + 2
        iterate
      end
    end
    /* v0.108: "left the door open all night", "played chess all day" */
    if i < n then if t[i] == 'all' then if \roles~hasIndex('duration') then do
      sp = self~parseNP(t, i)
      if sp \== .nil then if sp~hasIndex('CORE') then if sp['CORE'] \== .nil then if \sp['CORE']['PLURAL'] then if self~inClass(sp['CORE']['CONCEPT'], '*span') then do
        roles['duration'] = self~spanRole(sp)
        i = sp['NEXT']
        iterate
      end
    end
    /* a preposition with an object beats an adverb reading of the same word */
    j = self~tailItem(t, i, n, p, 'to')
    if j > i then do
      i = j
      iterate
    end
    /* "walks to work", "rode a bike to work": the place (v0.115); it was for
       working */
    if i < n then if t[i] == 'to' then if t[i + 1] == 'work' then if \roles~hasIndex('to') then if self~inClass(p['EVENT'], '*travels') then do
      atEnd = i + 1 = n
      if \atEnd then atEnd = lex~find(t, i + 2, 'prep adv') \== .nil | self~whenAt(t, i + 2) > 0
      if atEnd then do
        pp = self~parsePP(.Array~of('to', 'school'), 1)
        pp['NP']['CORE']['CONCEPT'] = lex~find(.Array~of('workplace'), 1, 'noun')['E']['CONCEPT']
        roles['to'] = pp
        i = i + 2
        iterate
      end
    end
    c = lex~find(t, i, 'inf')
    if c \== .nil then do
      v3 = lex~find(t, i + 1, 'verb')
      if roles~hasIndex('purpose') then v3 = .nil   /* a second one is not read over the first (v0.77) */
      /* "wants to be seen", "needs to be happy" (v0.83): all that follows */
      if v3 \== .nil then if t[i + 1] == 'be' then if p['ACT'] == 'narrate' | p['ACT'] == 'content' then do
        if i + 1 >= n then leave
        if i > 1 then if wordpos(t[i - 1], 'appear appears appeared') > 0 then leave      /* it seems so; it does not come into view */
        inner = self~newProp('content')
        inner['INF'] = 1
        inner = self~parseVerbPhrase(t, i + 1, n, inner)
        if inner == .nil then leave
        if inner['NOTE'] \== '' then leave
        /* "told Tom to be quiet" (v0.113) */
        if roles~hasIndex('patient') then if inner~hasIndex('PASSIVE') | \self~inClass(p['EVENT'], '*has-do') then leave
        if \inner~hasIndex('PASSIVE') then inner['INFBE'] = 1
        roles['purpose'] = inner
        i = n + 1
        leave
      end
      /* "wants to know who did it", "to find out where Tom is" (v0.88): all
         that follows, or nothing */
      if v3 \== .nil then if \roles~hasIndex('patient') then if \roles~hasIndex('content') then do
        whAt = 0
        do k = i + 1 + v3['LEN'] to min(i + 2 + v3['LEN'], n - 1)
          if whAt = 0 then if wordpos(t[k], 'who whom whose what which where when why how') > 0 then whAt = k
        end
        if whAt > 0 then do
          inner = self~newProp('content')
          inner['INF'] = 1
          inner = self~parseVerbPhrase(t, i + 1, n, inner)
          if inner == .nil then leave
          if inner['NOTE'] \== '' then leave
          if \inner['ROLES']~hasIndex('content') then leave
          roles['purpose'] = inner
          i = n + 1
          leave
        end
      end
      /* v0.108: "wanted to sit down", "to pick up the book", "to put her coat
         on": a verb of two words is read as it is in a sentence of its own.
         It was unread, or "up the book" was where */
      if v3 \== .nil then if t[i + 1]~right(3) \== 'ing' then do
        k = i + 1 + v3['LEN']
        two = .false
        if k <= n then two = lex~find(t, k, 'part') \== .nil | t[k] == 'on' | t[k] == 'home'
        if \two then if k <= n then do
          o3 = self~parseNP(t, k)
          if o3 \== .nil then if o3['NEXT'] <= n then two = lex~find(t, o3['NEXT'], 'part') \== .nil | (t[o3['NEXT']] == 'on' & o3['NEXT'] = n)
        end
        if two then do
          inner = self~newProp('content')
          inner['INF'] = 1
          inner = self~parseVerbPhrase(t, i + 1, n, inner)
          if inner \== .nil then if inner['NOTE'] == '' then do
            roles['purpose'] = inner
            i = n + 1
            leave
          end
        end
      end
      if v3 \== .nil then do
        inner = self~newProp('content')
        inner['EVENT'] = v3['E']['CONCEPT']
        inner['INF'] = 1
        if t[i + 1]~right(3) == 'ing' then if t[i + 1] \== lex~label('V/'v3['E']['CONCEPT']'/base') then inner['TOING'] = 1      /* "look forward to seeing" (v0.81) */
        i = i + 1 + v3['LEN']
        o3 = self~parseNP(t, i)
        if o3 \== .nil then o3 = self~objectList(t, o3, n)   /* v0.77 */
        if o3 \== .nil then do
          inner['ROLES']['patient'] = o3
          i = o3['NEXT']
          /* "wants to take a cruise around the world" (v0.82): the cruise is;
             the wanting is not. Only where the first verb has no object. */
          if p['ACT'] == 'narrate' then if \roles~hasIndex('patient') then do while i <= n
            if t[i] == 'to' then if lex~find(t, i + 1, 'verb') \== .nil then leave
            ip = self~parsePP(t, i)
            if ip == .nil then leave
            if inner['ROLES']~hasIndex(ip['ROLE']) then leave
            inner['ROLES'][ip['ROLE']] = ip
            i = ip['NEXT']
          end
        end
        /* v0.79: "a chance to talk to Paul": to Paul goes with talk, the verb
           beside it; it was said "a chance to Paul to talk" */
        else if wordpos(t[i], 'to with about for at from') > 0 then do
          if t[i] \== 'to' | lex~find(t, i + 1, 'verb') == .nil then do
            ip = self~parsePP(t, i)
            if ip \== .nil then do
              inner['ROLES'][ip['ROLE']] = ip
              i = ip['NEXT']
            end
          end
        end
        roles['purpose'] = inner
        iterate
      end
    end
    /* "to buy pens" after "to buy books" is not a place called buy (v0.77) */
    if t[i] == 'to' then if roles~hasIndex('purpose') then if lex~find(t, i + 1, 'verb') \== .nil then leave
    pp = self~parsePP(t, i)
    if pp == .nil then leave
    i = pp['NEXT']
    ph = lex~phrasalFor(p['EVENT'], pp['WORD'])
    /* "took the hat off the table" is not to take off (v0.90) */
    if ph \== .nil then if roles~hasIndex('patient') then if ph['FEATS']['pp'] \== 'keep' then ph = .nil
    if ph \== .nil then if \self~phrasalFits(ph, pp['NP']) then ph = .nil
    if ph \== .nil then if ph['FEATS']~hasIndex('end') then ph = .nil      /* "went on the road" is not "went on" */
    if ph \== .nil then do
      p['EVENT'] = ph['CONCEPT']
      if ph['FEATS']['pp'] == 'patient' then do
        roles['patient'] = pp['NP']
        iterate
      end
    end
    role = pp['ROLE']
    if roles~hasIndex(role) then role = role||'2'
    roles[role] = pp
    if roles~hasIndex('purpose') then do      /* said after it, as it was written (v0.82) */
      if \p~hasIndex('LATE') then p['LATE'] = ''
      p['LATE'] = p['LATE'] role
    end
  end
  /* v0.85: "ate the best cake she had ever tasted" */
  if i <= n then if roles~hasIndex('patient') then if roles['patient']~isA(.Directory) then if roles['patient']['NEXT'] == i then do
    h = i - 1
    do while h > 1
      if wordpos(t[h], 'the my your his her its our their') > 0 then leave
      h = h - 1
    end
    if self~singlesOut(t~section(h, i - h)) then if self~whichTail(t, i, n, p, 'patient') then return p
  end
  /* v0.108: "put her coat on": the word after what it is done to */
  if i = n then if roles~hasIndex('patient') then if \roles~hasIndex('result') then do
    ph = lex~phrasalFor(p['EVENT'], t[n])
    if ph \== .nil then if ph['FEATS']['pp'] == 'patient' then if ph['FEATS']~hasIndex('on') then if self~phrasalFits(ph, roles['patient']) then do
      p['EVENT'] = ph['CONCEPT']
      i = n + 1
    end
  end
  /* "gave in", "carried on" (v0.91): in and on with nothing after them */
  if i = n then if \roles~hasIndex('patient') then do
    ph = lex~phrasalFor(p['EVENT'], t[n])
    if ph \== .nil then if ph['FEATS']~hasIndex('end') then do
      p['EVENT'] = ph['CONCEPT']
      i = n + 1
    end
  end
  /* "grew tomatoes" is not "grew tired" (v0.91): another concept with a
     thing it is done to */
  if roles~hasIndex('patient') then if \roles~hasIndex('attr') then if \roles~hasIndex('kind') then if \roles~hasIndex('result') then do
    ph = lex~phrasalFor(p['EVENT'], '*with')
    if ph \== .nil then p['EVENT'] = ph['CONCEPT']
  end
  else if i > n then if \roles~hasIndex('attr') then if \roles~hasIndex('kind') then if \roles~hasIndex('result') then if \roles~hasIndex('patient') then do
    ph = lex~phrasalFor(p['EVENT'], '*alone')      /* "the tree grew" */
    if ph \== .nil then p['EVENT'] = ph['CONCEPT']
  end
  if i <= n then do
    p['NOTE'] = 'unread words:' self~join(t, i, n)
  end
  return p

/* does what stands with a phrasal verb suit it (v0.91)? on=CLASS: "looked up
   the word", not "looked up the hill"; "ran into Tom", not "into the house".
   bare=yes: "ran out of milk", not "out of the house". */
::method phrasalFits
  use arg ph, np
  if \np~isA(.Directory) then return \ph['FEATS']~hasIndex('on')
  if ph['FEATS']~hasIndex('bare') then return np['KIND'] == 'bare'
  if \ph['FEATS']~hasIndex('on') then return .true
  if wordpos(np['KIND'], 'name pron') > 0 then return ph['FEATS']['on'] == '*someone'
  if \np~hasIndex('CORE') then return .false
  if \np['CORE']~isA(.Directory) then return .false
  return self~inClass(np['CORE']['CONCEPT'], ph['FEATS']['on'])

/* "like Tom", "like a dog" (v0.89): what somebody is or does something as.
   Where it ends, or I when it is not read. "feels like a pizza" can be a wish,
   and is not. A dog that is only like is not in the world (see makeOf). */
::method likeRest      /* and what can follow it: where and when */
  use arg t, i, n, p
  i = self~likePhrase(t, i, n, p)
  do while i <= n
    if t[i] == 'like' then leave
    pp = self~parsePP(t, i)
    if pp == .nil then leave
    if p['ROLES']~hasIndex(pp['ROLE']) then leave
    p['ROLES'][pp['ROLE']] = pp
    i = pp['NEXT']
  end
  if i <= n then p['NOTE'] = 'unread words:' self~join(t, i, n)
  return p
::method likePhrase
  use arg t, i, n, p
  if i >= n then return i
  if p['ROLES']~hasIndex('like') then return i
  if self~inClass(p['EVENT'], '*feels') then return i
  np = self~parseNP(t, i + 1)
  if np == .nil then return i
  if wordpos(np['KIND'], 'short no every') > 0 then return i
  if np~hasIndex('LABEL') then if wordpos(np['LABEL'], 'this that it') > 0 then return i
  np = self~objectList(t, np, n)
  pp = .Directory~new
  pp['ROLE'] = 'like'
  pp['REL'] = self~lex~find(.Array~of('*likerel'), 1, 'likerelation')['E']['CONCEPT']      /* v0.90: from the lexicon; v0.89 had its name written here */
  pp['WORD'] = 'like'
  pp['NP'] = np
  pp['NEXT'] = np['NEXT']
  p['ROLES']['like'] = pp
  return np['NEXT']

/* a year, a month, or a day of a month at token i (v0.89): "1950", "May 1950",
   "May 5, 1950", "5 May", as a time with a name; .nil when it is none. A number
   before a noun is not a year: "in 2000 words". */
::method dateAt
  expose lex
  use arg toks, i
  months = 'january february march april may june july august september october november december'
  n = toks~items
  j = i
  kind = ''
  lab = ''
  if j > n then return .nil
  if j < n then if self~dayNumber(toks[j]) then if wordpos(toks[j + 1], months) > 0 then do      /* "5 May" */
    lab = toks[j] toks[j + 1]
    kind = 'a-day'
    j = j + 2
  end
  /* v0.114: "left in May." at the end was no month */
  if kind == '' then if wordpos(toks[j], months) > 0 then do
    lab = toks[j]
    kind = 'a-month'
    j = j + 1
    if j <= n then if self~dayNumber(toks[j]) then do
      lab = lab toks[j]
      kind = 'a-day'
      j = j + 1
    end
  end
  if j <= n then do
    k = j
    if kind == 'a-day' then if toks[k] == ',' then if k < n then k = k + 1
    y = toks[k]
    if y~length = 4 then if datatype(y, 'W') then if verify(y, '0123456789') = 0 then if y >= 1000 & y <= 2100 then do
      if kind == 'a-day' then if datatype(lab~word(2), 'W') then lab = lab','
      lab = (lab y)~strip
      if kind == '' then kind = 'a-year'
      j = k + 1
    end
  end
  if kind == '' then return .nil
  if j <= n then if \self~isName(toks[j]) then if lex~find(toks, j, 'verb aux modal') == .nil then if lex~find(toks, j, 'noun adj num') \== .nil then return .nil
  r = .Directory~new
  r['KIND'] = 'name'
  r['LABEL'] = lab
  r['TYPE'] = kind
  r['DATE'] = 1
  r['NEXT'] = j
  return r
::method dayNumber
  use arg w
  if w~length > 2 then return .false
  if verify(w, '0123456789') > 0 then return .false
  return w >= 1 & w <= 31

/* a reported clause after a verb of saying or hearing: "that" then a
   whole clause, or (for a reporting verb) a clause with no "that". The
   clause is a content prop, never a fact; who it is a claim by is decided
   by whoever weighs it. True if the rest of the sentence was taken. */
::method complement
  expose lex
  use arg t, i, n, p, vf
  if i > n then return .false
  if self~complementOf(t, i, n, p, vf) then return .true
  /* v0.87: "knows where Tom is", "forgot how many keys there were" */
  if wordpos(t[i], 'who whom whose what which where when why how') = 0 then return .false
  if p['ROLES']~hasIndex('content') then return .false
  if self~whereNoun(t, i) then return .false
  /* "likes people who are kind": who they are, nothing asked */
  if wordpos(t[i], 'who whom whose which') > 0 then if i > 1 then if lex~find(t, i - 1, 'noun') \== .nil then if \self~isName(t[i - 1]) then do
    isVerb = .false      /* "knows who": knows is the verb here */
    do c over lex~candidates(t, i - 1)
      if c['E']['POS'] == 'verb' then if c['E']['CONCEPT'] == p['EVENT'] then isVerb = .true
    end
    if \isVerb then return .false
  end
  if \vf~hasIndex('report') then if vf['speech'] \== 'yes' then if \self~inClass(p['EVENT'], '*clausal') then if \self~inClass(p['EVENT'], '*whether') then return .false
  if p['ROLES']~hasIndex('patient') then if \self~inClass(p['EVENT'], '*whether') then return .false
  inner = self~askedClause(t, i, n)
  if inner == .nil then return .false
  p['ROLES']['content'] = inner
  if vf~hasIndex('report') then p['REPORT'] = vf['report']
  return .true

/* v0.88: "the town where", "the day when": the word at i says which town or
   day; nothing is asked */
::method whereNoun
  expose lex cs
  use arg t, i
  if i < 3 then return .false
  if wordpos(t[i], 'where when') = 0 then return .false
  np = .nil
  do h = i - 1 to 1 by -1
    if lex~find(t, h, 'det num') == .nil then if wordpos(t[h], 'my your our his her its their') = 0 then iterate
    np = self~parseNP(t, h)
    leave
  end
  if np == .nil then return .false
  if np['NEXT'] \= i then return .false
  if \np~hasIndex('CORE') then return .false
  if np['CORE'] == .nil then return .false
  c = np['CORE']['CONCEPT']
  if t[i] == 'when' then return self~inClass(c, '*when')
  return self~inClass(c, '*place') | self~inClass(c, '*within')

/* the word that puts something there: "lived in the town", "worked at the
   station", "left on the day" (v0.88) */
::method whereWord
  use arg w, c, noun
  if w == 'where' then return word('at in', 1 + self~inClass(c, '*within'))
  if noun~right(3) == 'day' then return 'on'
  if wordpos(noun, 'time moment night hour') > 0 then return 'at'
  return 'in'

/* v0.87: a question inside a sentence, in the order of a statement: "where
   Tom is", "who ate the cake", "how to swim". The clause with its gap taken
   out, as in a question (see question), or .nil. */
::method askedClause
  expose lex
  use arg t, i, n
  toks = t~section(i, n - i + 1)~~append('?')
  m = n - i + 1
  if m < 2 then return .nil
  q = .Directory~new
  q['WORDS'] = ''
  q['ASKS'] = ''
  q['GAP'] = ''
  w = self~whPhrase(toks, m, q)
  if w == .nil then return .nil
  if w = 0 | w >= m then return .nil
  thing = .Array~of('the', 'thing')
  if q~hasIndex('OFPL') then thing = .Array~of('the', 'items')
  rest = toks~section(w + 1, m - w)
  inf = .false
  if rest[1] == 'to' then if rest~items > 1 then if lex~find(rest, 2, 'verb') \== .nil then do
    /* "how to swim": you swim */
    inf = .true
    rest = .Array~of('you')~~appendAll(rest~section(2))
  end
  tries = .Array~new
  if \inf then if q~hasIndex('NP') then if lex~find(rest, 1, 'verb aux modal') \== .nil then tries~append(.Array~of('thing', thing~copy~~appendAll(rest)))
  if q~hasIndex('FREE') then tries~append(.Array~of('', rest~copy))
  fill = .nil
  gap = 'thing'
  if q~hasIndex('NP') then fill = thing
  else do
    be = wordpos(rest[rest~items], 'is are was were am be') > 0
    if be then select
      when q~hasIndex('ADJ') then do
        fill = .Array~of(q['ADJ'])
        gap = 'attr'
      end
      when q['ASKS'] == 'place' then do
        fill = .Array~of('here')
        gap = 'at'
      end
      when q['ASKS'] == 'time' then do
        fill = .Array~of('on', 'monday')
        gap = 'time'
      end
      when q['ASKS'] == 'manner' then do
        fill = .Array~of('happy')
        gap = 'attr'
      end
      otherwise nop
    end
  end
  if fill \== .nil then do k = rest~items to 1 by -1
    tries~append(.Array~of(gap, rest~section(1, k)~~appendAll(fill)~~appendAll(rest~section(k + 1))))
  end
  do one over tries
    q['GAP'] = one[1]
    q['STMT'] = one[2]~~append('.')
    if \self~questionReads(q, 'content') then iterate
    inner = self~parseClause(q['STMT'], 'content')
    if inner == .nil then iterate
    if inner['EVENT'] == '' then iterate
    if inner['ACT'] == 'order' then iterate
    if \self~takeGap(inner, q) then iterate
    inner~remove('ASKED?')
    inner['WH'] = q['WORDS']
    inner['THATCL'] = 1
    inner['EMBED'] = 1
    if inf then do
      inner['HOWTO'] = 1
      inner['ROLES']~remove('agent')
    end
    return inner
  end
  return .nil

::method complementOf
  expose lex
  use arg t, i, n, p, vf
  if i > n then return .false
  /* v0.79: also what is thought, known, hoped or felt */
  if \vf~hasIndex('report') then if vf['speech'] \== 'yes' then if \self~inClass(p['EVENT'], '*clausal') then if \self~inClass(p['EVENT'], '*whether') then return .false
  j = i
  /* v0.81: "I do not know if Tom ran", "Tell me what you think": a clause
     that is asked or left open. WH is its word; it is never told. */
  wh = ''
  open = .false
  if p['ACT'] == 'narrate' then if i < n then open = wordpos(t[i], 'if whether what how why when where') > 0
  if open then if self~whereNoun(t, i) then return .false
  if open then do
    wh = t[i]
    if wh \== 'if' then if wh \== 'whether' then if lex~find(t, i + 1, 'pron det poss') == .nil then if \self~isName(t[i + 1]) then return .false
    if p['ROLES']~hasIndex('patient') then if \self~inClass(p['EVENT'], '*whether') then return .false
    j = i + 1
  end
  else if t[i] == 'that' then do
    j = i + 1
    /* "I hope that helps you a lot" (v0.83): that is what tells */
    thatOk = .false
    if j <= n then thatOk = lex~find(t, j, 'noun pron det') == .nil
    if \thatOk then if j < n then thatOk = lex~find(t, j + 1, 'pron det poss') \== .nil & lex~find(t, j, 'pron det') == .nil
    if thatOk then do c over lex~candidates(t, j)
      if c['E']['POS'] == 'verb' then if c['E']['FEATS']['form'] == 'pres3' then j = i
    end
  end
  /* v0.79: "I think he would be a good cook", with no "that": the clause
     must start at the verb and be read to its last word */
  else if p['ROLES']~hasIndex('patient') | p['ROLES']~hasIndex('recipient') then return .false
  if j > n then return .false
  /* "remembered what his mother had told him": what, not that (v0.79) */
  if wordpos(t[j], 'what who whom whose which why how when where whether if to , and or but') > 0 then return .false
  sub = t~section(j, n - j + 1)~~append('.')
  inner = self~parseClause(sub, 'content')
  if inner == .nil then return .false
  if inner['NOTE'] \== '' then return .false
  if inner['EVENT'] == '' then return .false
  if inner['ACT'] == 'order' then return .false      /* "feel called to protest" is no order (v0.84) */
  if inner['FORM'] == 'ing' then if inner['PROG'] \== 1 then return .false      /* "learned more about this doing my own research" */
  if inner~hasIndex('SUBJ') then if \inner['ROLES']~hasIndex('agent') then if \inner['ROLES']~hasIndex('holder') then inner['ROLES']['agent'] = inner['SUBJ']
  /* v0.79: without "that", only a clause with its own subject and tense:
     "saw the dog run" is not "saw that the dogs run" */
  if j = i then do
    if \self~inClass(p['EVENT'], '*clausal') then if \vf~hasIndex('adj') then return .false
    if \inner['ROLES']~hasIndex('agent') then if \inner['ROLES']~hasIndex('holder') then return .false
    if inner['MODAL'] == '' then if inner['FORM'] == 'base' | inner['FORM'] == .nil then if wordpos(t[j], 'i you we they') = 0 then return .false
    if self~inClass(p['EVENT'], '*see') then return .false
  end
  /* a verb that somebody must do, and nobody there: not a reading (v0.83) */
  if inner['FORM'] == 'pres3' then if \inner~hasIndex('PASSIVE') then if \inner['ROLES']~hasIndex('agent') then if \inner['ROLES']~hasIndex('holder') then return .false
  /* "I am sure all three of us were together": not "that we were" */
  if inner['ROLES']~items <= 1 then if inner['ROLES']~hasIndex('holder') then return .false
  if wh \== '' then inner['WH'] = wh
  p['ROLES']['content'] = inner
  /* v0.69: a clause with its own tense, said back as one ("that ...") */
  inner['THATCL'] = 1
  if vf~hasIndex('report') then p['REPORT'] = vf['report']
  return .true

/* a particle is a direction word not followed by an NP */
::method particle
  expose lex
  use arg t, i, n, p
  if i > n then return i
  c = lex~find(t, i, 'part')
  if c == .nil then return i
  if t[i] == 'home' then return i      /* where to, or a direction before "to": in the tail (v0.115) */
  /* "walked in", "came in fast"; "fell in love", "in May" are not (v0.113) */
  if t[i] == 'in' then if i < n then if lex~find(t, i + 1, 'prep adv conj') == .nil | lex~find(t, i + 1, 'noun adj') \== .nil then if wordpos(t[i + 1], ', and fast') = 0 then return i
  /* v0.68: "looked up and down", "ran back and forth": two directions
     joined by "and" that end the clause */
  if i + 2 = n then if t[i + 1] == 'and' then do
    c2 = lex~find(t, i + 2, 'part')
    if c2 \== .nil then if c['E']['CONCEPT'] \== '' then if c2['E']['CONCEPT'] \== '' then if \p['ROLES']~hasIndex('dir') then do
      p['ROLES']['dir'] = c['E']['CONCEPT'] c2['E']['CONCEPT']
      p['DIRAND'] = 1
      return n + 1
    end
  end
  word = c['E']['LABEL']
  ph = lex~phrasalFor(p['EVENT'], word)
  phParticle = .false
  if ph \== .nil then if ph['FEATS']~hasIndex('end') then ph = .nil
  if ph \== .nil then do      /* "looked the word up", "looked the hill up" (v0.91) */
    if ph['FEATS']~hasIndex('on') | ph['FEATS']~hasIndex('bare') then do
      if \p['ROLES']~hasIndex('patient') then ph = .nil
      else if \self~phrasalFits(ph, p['ROLES']['patient']) then ph = .nil
    end
  end
  if ph \== .nil then if \ph['FEATS']~hasIndex('pp') then phParticle = .true
  if phParticle then if p['ROLES']~hasIndex('patient') then if i < n then if lex~find(t, i, 'prep') \== .nil then if self~parseNP(t, i + 1) \== .nil then return i
  pr = lex~find(t, i, 'prep')
  if pr \== .nil then if \phParticle then do
    if self~parseNP(t, i + pr['LEN']) \== .nil then return i
  end
  if ph \== .nil then do
    /* "put down the book" is put, and down (v0.83): it was "put the book" */
    if ph['CONCEPT'] == p['EVENT'] then self~passedOver(p, t, i, c['LEN'], 'end')
    p['EVENT'] = ph['CONCEPT']
  end
  else if c['E']['CONCEPT'] == '' then self~passedOver(p, t, i, c['LEN'], 'end')
  else do
    if p['ROLES']~hasIndex('dir') then p['ROLES']['dir'] = p['ROLES']['dir'] c['E']['CONCEPT']
    else p['ROLES']['dir'] = c['E']['CONCEPT']
  end
  return i + c['LEN']

/* v0.70: a comparison after the verb, to the end of the clause.
     by a difference:  [N] more|fewer|less [NOUNS] than X
                       [N] [UNIT] taller|lighter|... than X     (after be)
     by a multiple:    twice | half | N times  as many|much [NOUNS] as X
   Roles set: than (X: a thing, or a kind for a bare plural, "as boas");
   counted (the kind counted or the unit, when said); compare "more" or
   "fewer" with by N (N left out: by is not set); times F. p['CMPWORD']
   is the word as read. Nothing here goes into the story world: the count
   itself is not known. Returns .true when the clause is taken (it may be
   taken as unread, with p['NOTE']); .false and nothing changed otherwise. */
::method comparison
  expose lex cs
  use arg t, i, n, p, afterBe
  if i > n then return .false
  roles = p['ROLES']
  k = i
  by = ''
  times = ''
  nm = self~numAt(t, k)
  /* by a multiple */
  if t[k] == 'twice' then do
    times = 2
    k = k + 1
  end
  else if t[k] == 'half' then if k < n then if t[k + 1] == 'as' then do
    times = 0.5
    k = k + 1
  end
  if times == '' then if nm \== '' then if word(nm, 2) + k <= n then if t[k + word(nm, 2)] == 'times' then do
    times = word(nm, 1)
    k = k + word(nm, 2) + 1
    /* "3 times more than": people mean x3 and x4 by it */
    if k <= n then if wordpos(t[k], 'more fewer less') > 0 then do
      p['NOTE'] = 'unread comparison: "times' t[k] 'than" is said for both N times and N + 1 times'
      return .true
    end
  end
  /* v0.108: "as tall as Tom", "as many cakes as Tom": once as much */
  if times == '' then if nm == '' then if t[k] == 'as' then times = 1
  if times \== '' then do
    if k + 1 > n then return .false
    if t[k] \== 'as' then return .false
    /* "(twice) as tall as Tom" */
    if afterBe then if k + 2 < n then if t[k + 2] == 'as' then if wordpos(t[k + 1], 'many much long soon far well good') = 0 then do
      a = lex~find(t, k + 1, 'adj')
      if a == .nil then return .false
      than = self~thanOf(t, k + 3, n)
      if than == .nil then return .false
      roles['than'] = than
      roles['times'] = times
      p['CMPWORD'] = 'as'
      p['CMPADJ'] = t[k + 1]
      p['SCALE'] = a['E']['CONCEPT']
      return .true
    end
    /* "runs as fast as Tom" (v0.116) */
    if \afterBe then if k > 1 then if k + 2 < n then if t[k + 2] == 'as' then if wordpos(t[k + 1], 'many much long soon far') = 0 then if lex~find(t, k - 1, 'verb') \== .nil then do
      a = lex~find(t, k + 1, 'adj')
      if t[k + 1] == 'well' then a = lex~find(.Array~of('good'), 1, 'adj')
      if a == .nil then return .false
      than = self~thanOf(t, k + 3, n)
      if than == .nil then return .false
      roles['than'] = than
      roles['times'] = times
      p['CMPWORD'] = 'as'
      p['CMPADJ'] = t[k + 1]
      p['SCALE'] = a['E']['CONCEPT']
      return .true
    end
    if wordpos(t[k + 1], 'many much') = 0 then return .false
    k = k + 2
    j = 0
    do m = n to k by -1
      if t[m] == 'as' then do
        j = m
        leave
      end
    end
    if j = 0 | j = n then return .false
    counted = self~kindOf(t, k, j - 1)
    if counted == .nil then return .false
    than = self~thanOf(t, j + 1, n)
    if than == .nil then return .false
    if counted \== '' then roles['counted'] = counted
    roles['than'] = than
    roles['times'] = times
    p['CMPWORD'] = 'as'
    return .true
  end
  /* by a difference */
  if nm \== '' then do
    by = word(nm, 1)
    k = k + word(nm, 2)
  end
  j = 0
  do m = k to n
    if t[m] == 'than' then do
      j = m
      leave
    end
  end
  if j = 0 | j = n | j = k then return .false
  dir = ''
  cw = ''
  first = k
  last = j - 1
  if \afterBe then do
    /* "runs faster than Tom", "sings better than Tom" (v0.114) */
    if j = k + 1 then if nm == '' then if wordpos(t[k], 'more fewer less') = 0 then do
      sc = self~cmpBase(t[k])
      if sc == '' then if wordpos(t[k], 'better worse') = 0 then return .false
      than = self~thanOf(t, j + 1, n)
      if than == .nil then return .false
      roles['than'] = than
      roles['compare'] = 'more'
      p['CMPWORD'] = t[k]
      p['SCALE'] = sc
      if t[k] == 'better' then p['SCALE'] = lex~find(.Array~of('good'), 1, 'adj')['E']['CONCEPT']
      if t[k] == 'worse' then p['SCALE'] = lex~find(.Array~of('bad'), 1, 'adj')['E']['CONCEPT']
      return .true
    end
    /* more|fewer|less, then the kind counted */
    if wordpos(t[k], 'more fewer less') = 0 then return .false
    cw = t[k]
    dir = 'more'
    if cw \== 'more' then dir = 'fewer'
    first = k + 1
  end
  else do
    /* the unit, then the comparative: "eight pounds lighter" */
    cw = t[last]
    if wordpos(cw, lex~cmpMore) > 0 then dir = 'more'
    else if wordpos(cw, lex~cmpFewer) > 0 then dir = 'fewer'
    else return .false
    last = last - 1
  end
  counted = self~kindOf(t, first, last)
  /* v0.78: "five more cups of flour than sugar": cups are the unit, and
     flour is measured against sugar */
  unit = ''
  if counted == .nil then do m = first + 1 to last - 1
    if t[m] \== 'of' then iterate
    unit = self~kindOf(t, first, m - 1)
    if unit == .nil then return .false
    counted = self~kindOf(t, m + 1, last)
    leave
  end
  if counted == .nil then return .false
  than = self~thanOf(t, j + 1, n)
  if unit \== '' then if self~kindOf(t, j + 1, n) \== .nil then than = self~kindOf(t, j + 1, n)
  if than == .nil then return .false
  if unit \== '' then roles['unit'] = unit
  if counted \== '' then roles['counted'] = counted
  roles['than'] = than
  roles['compare'] = dir
  if by \== '' then roles['by'] = by
  p['CMPWORD'] = cw
  /* v0.92: what is compared. "taller than" and "older than" were one and the
     same reading: more, than Tom */
  sc = self~cmpBase(cw)
  if sc \== '' then p['SCALE'] = sc
  return .true

/* a number at token i: "value length", or '' */
::method numAt
  expose lex
  use arg t, i
  if i > t~items then return ''
  if datatype(t[i], 'N') then return t[i] 1
  c = lex~find(t, i, 'num')
  if c == .nil then return ''
  if \c['E']['FEATS']~hasIndex('val') then return ''
  return c['E']['FEATS']['val'] c['LEN']
 
/* the kind tokens a to b name: 'KINDS:cid', '' for no tokens, .nil when
   they are not one known noun */
::method kindOf
  expose lex
  use arg t, a, b
  if b < a then return ''
  c = lex~find(t, a, 'noun')
  if c == .nil then return .nil
  if a + c['LEN'] - 1 \= b then return .nil
  return 'KINDS:'c['E']['CONCEPT']

/* what is compared with: a kind for a bare plural noun ("as boas"),
   otherwise a thing; .nil when tokens a to n are not one of them */
::method thanOf
  expose lex
  use arg t, a, n
  /* "than Tim does", "than Ed did", "than Tim has" (v0.74): the verb said
     again in short adds nothing */
  if n > a then if wordpos(t[n], 'does did do has have had is are was were') > 0 then do
    short = self~thanOf(t, a, n - 1)
    if short \== .nil then return short
  end
  /* "Norman's car is older than mine" (v0.119): than my car */
  if a = n then if wordpos(t[n], 'mine yours his hers ours theirs') > 0 then do
    np = self~parseNP(t, 1)
    if np == .nil then return .nil
    nx = np['NEXT'] - 1
    if nx < 1 | nx >= a then return .nil
    if np['KIND'] == 'name' | lex~find(t, nx, 'noun') == .nil then return .nil
    my = .Array~of(word('my your his her our their', wordpos(t[n], 'mine yours his hers ours theirs')), t[nx])
    return self~parseNP(my, 1)
  end
  c = lex~find(t, a, 'noun')
  if c \== .nil then if a + c['LEN'] - 1 = n then if c['E']['FEATS']~hasIndex('num') then return 'KINDS:'c['E']['CONCEPT']
  np = self~parseNP(t, a)
  if np == .nil then return .nil
  if np['NEXT'] <= n then return .nil
  return np

/* v0.77: be and an -ing verb: "was baking a cake", "were riding on the
   bus". The clause is read as that verb's, marked PROG: under way, not
   said to be finished, so no count and no place changes by it. The word
   itself is kept (INGWORD) for saying it back. A word that says what
   something is like stays an adjective when nothing follows it ("was
   boring", "was missing": lex~ingStates). .nil, and
   nothing changed, when the whole clause does not read that way. */
::method progressive
  expose lex
  use arg t, i, n, p, subj
  if i > n then return .nil
  if t[i]~right(3) \== 'ing' then return .nil
  if t[i]~length < 5 then return .nil
  v = .nil
  do c over lex~candidates(t, i)
    if c['E']['POS'] == 'verb' then if v == .nil then if t[i] \== lex~label('V/'c['E']['CONCEPT']'/base') then v = c
  end
  ingWord = t[i]
  if v \== .nil then if v['LEN'] > 1 then ingWord = self~join(t, i, i + v['LEN'] - 1)
  /* "was going to eat" is not going anywhere: left unread */
  if ingWord == 'going' then if i + 2 <= n then if t[i + 1] == 'to' then if lex~find(t, i + 2, 'verb') \== .nil then return .nil
  /* the lexicon may hold "bark" and not "barking" */
  if v == .nil then do
    /* "were riding on the bus": riding is a noun too (v0.79) */
    if lex~entries~hasIndex(ingWord) then if i = n | lex~find(t, i, 'noun') == .nil | lex~find(t, i, 'adj') \== .nil then return .nil
    st = ingWord~left(ingWord~length - 3)
    do cand over .Array~of(st, st'e', st~left(st~length - 1))
      if cand~length < 2 then iterate
      if cand~length < st~length then if st~right(1) \== cand~right(1) then iterate
      if cand == st'e' then nop
      do c over lex~candidates(.Array~of(cand), 1)
        if c['E']['POS'] == 'verb' then if c['E']['FEATS']['form'] == 'base' then v = c
      end
      if v \== .nil then leave
    end
    if v == .nil then return .nil
    t = t~section(1, t~items)
    t[i] = cand
  end
  if i + v['LEN'] > n then if wordpos(ingWord, lex~ingStates) > 0 then return .nil
  q = self~newProp(p['ACT'])
  q['POL'] = p['POL']
  if subj \== .nil then q['SUBJ'] = subj
  q = self~parseVerbPhrase(t, i, n, q)
  if q == .nil then return .nil
  if q['NOTE'] \== '' then return .nil
  if q['ROLES']~hasIndex('than') then return .nil
  form = p['FORM']
  p['ROLES']~remove('holder')      /* a time said first is kept */
  do k over q['ROLES']~allIndexes
    if p['ROLES']~hasIndex(k) then if \p['ROLES']~hasIndex(k||'2') then p['ROLES'][k||'2'] = p['ROLES'][k]
  end
  do k over q~allIndexes
    if wordpos(k, 'ACT POL MODAL ASPECT NOTE ROLES') > 0 then iterate
    if k == 'HASPERF' then if p~hasIndex('PERFNOW') then iterate
    if k == 'HOW' then if p~hasIndex('HOW') then do
      p['HOW']~appendAll(q['HOW'])
      iterate
    end
    if k == 'PASSED' then if p~hasIndex('PASSED') then do
      p['PASSED']~appendAll(q['PASSED'])
      iterate
    end
    p[k] = q[k]
  end
  do k over q['ROLES']~allIndexes
    p['ROLES'][k] = q['ROLES'][k]
  end
  p['FORM'] = form
  p['PROG'] = 1
  p['INGWORD'] = ingWord
  return p

/* v0.68: the participle of a passive at token i, or .nil */
/* where an adverb before the subject goes when it is said back (v0.83):
   beside the verb; with the subject, "about 1,200 soldiers"; or nowhere */
::method openSlot
  use arg t, i
  if wordpos(t[i], 'about nearly almost over exactly only some') > 0 then if i < t~items then if self~numAt(t, i + 1) \== '' then return 'fore'
  if wordpos(t[i], 'so as too very well bad sure like how enough') > 0 then return 'none'
  if wordpos(t[i], 'both even') > 0 then return 'fore'      /* v0.112: "both boys", "even Kim": it goes with them */
  return 'mid'

::method personNP
  expose lex cs
  use arg np
  if np['KIND'] == 'name' then return \np~hasIndex('PLACE')
  if np['KIND'] == 'pron' then return .false
  c = self~refConcept(np)
  if c == '' then return .false
  return cs~isa(c, lex~nameConcept)

::method passiveVerb
  expose lex
  use arg t, i, n
  if i > n then return .nil
  /* "is cooked by the chefs" (v0.81): cooked is an adjective too, but by
     somebody is who did it; it was said as near them */
  if lex~find(t, i, 'adj') \== .nil then do
    byWho = .false
    do k = i + 1 to n - 1
      if t[k] \== 'by' then iterate
      bnp = self~parseNP(t, k + 1)
      /* v0.99: "surprised by the news", "cancelled by the rain": what
         happens, what is told and an animal do things too */
      if bnp \== .nil then do
        byWho = self~personNP(bnp)
        if \byWho then do
          bc = self~refConcept(bnp)
          if bc \== '' then byWho = self~inClass(bc, '*byforce')
        end
      end
      leave
    end
    if \byWho then return .nil
  end
  /* an -ing form is never a participle of a passive ("is lying"), whatever
     the imported lexicon calls it */
  if t[i]~right(3) == 'ing' then return .nil
  do c over lex~candidates(t, i)
    if c['E']['POS'] \== 'verb' then iterate
    f = c['E']['FEATS']
    if f~hasIndex('cop') then iterate
    /* run, come, put: the participle is the base form */
    if f['form'] \== 'past' then if wordpos(t[i], lex~ppOnly) = 0 then if wordpos(t[i], lex~ppBase) = 0 then iterate
    return c
  end
  return .nil

/* "looks much better", "are far closer", "is even later": where the word that
   says how it is stands; 0, and p noted unread, when it is not known */
::method pastDegree
  expose lex
  use arg t, i, n, p
  if i >= n then return i
  if wordpos(t[i], 'much far even still so') = 0 then return i
  w = t[i + 1]
  if wordpos(w, 'better worse more less') = 0 then if w~length < 5 | w~right(2) \== 'er' then return i
  if lex~find(t, i + 1, 'adj') == .nil then do
    if wordpos(w, 'more less') > 0 then return i
    p['NOTE'] = 'unread copula:' self~join(t, i, n)
    return 0
  end
  self~passedOver(p, t, i, 1, 'deg')
  return i + 1

/* v0.92: the concept of the adjective a comparative is of: "taller" of tall,
   "bigger" of big, "heavier" of heavy; '' for more, less, fewer, farther */
::method cmpBase
  expose lex
  use arg w
  if w~right(2) \== 'er' | w~length < 5 then return ''
  st = w~left(w~length - 2)
  try = .Array~of(st, st'e')
  if st~right(1) == 'i' then try~append(st~left(st~length - 1)'y')
  if st~length > 2 then if st~right(1) == st~substr(st~length - 1, 1) then try~append(st~left(st~length - 1))
  do b over try
    e = lex~find(.Array~of(b), 1, 'adj')
    if e \== .nil then return e['E']['CONCEPT']
  end
  return ''

/* v0.92: the sense of an adjective by what it is said of. C is the first
   sense, THING the concept of what is described. Another sense of the same
   word is chosen when its need is met (wordnet/senses.src: of=CLASS, and
   not=CLASS). "a long road" is long in space, "a long meeting" in time; "a
   hard chair" resists, "a hard question" is difficult. With no need met, or
   a thing of no known kind, the first sense stays. */
::method adjSense
  expose lex adjAlts sensesChosen
  use arg c, thing
  if thing == '' | thing == .nil then return c
  if \var('adjAlts') then do
    adjAlts = .StringTable~new
    do w over lex~entries~allIndexes
      c0 = ''
      do e over lex~entries[w]
        if e['POS'] \== 'adj' then iterate
        if \e['FEATS']~hasIndex('of') then do
          if c0 == '' then c0 = e['CONCEPT']
          iterate
        end
        if c0 == '' then iterate
        if \adjAlts~hasIndex(c0) then adjAlts[c0] = .Array~new
        adjAlts[c0]~append(e)
      end
    end
  end
  if \adjAlts~hasIndex(c) then return c
  do e over adjAlts[c]
    f = e['FEATS']
    if \self~inClass(thing, f['of']) then iterate
    if f~hasIndex('not') then if self~inClass(thing, f['not']) then iterate
    if \var('sensesChosen') then sensesChosen = .StringTable~new
    sensesChosen[e['CONCEPT']] = c
    return e['CONCEPT']
  end
  return c

/* the senses chosen in this reading, each with the first sense of its word:
   a question with nobody yet to hold the attribute ("Who is short?") has
   the first sense, and its answer may hold a chosen one */
::method chosenSenses
  expose sensesChosen
  if \var('sensesChosen') then return .StringTable~new
  return sensesChosen

/* "The road is long", "Is Kim short?", "longer than the river" (v0.92): the
   sense by who or what holds it, once that is known */
::method senseByHolder
  expose ents lex
  use arg p
  roles = p['ROLES']
  if \roles~hasIndex('holder') then return
  if \roles['holder']~isA(.String) then return
  /* "The bread smelled good" (v0.118): it gave off a smell, it did not
     perceive one (`*attr` lines) */
  if roles~hasIndex('attr') then do
    ph = lex~phrasalFor(p['EVENT'], '*attr')
    if ph \== .nil then self~takeSense(p, ph['CONCEPT'])
  end
  hc = ''
  if ents~hasIndex(roles['holder']) then hc = ents[roles['holder']]~concept
  else if roles['holder']~left(6) == 'KINDS:' then parse value roles['holder'] with 'KINDS:' hc '/' .
  if hc == '' then return
  /* "short of money", "hard to move": the adjective has more to say, and
     that decides its sense, not the holder. The first sense stays. */
  do rn over roles~allIndexes
    if wordpos(rn, 'holder attr degree time at before after until because amount counted measure than compare by unit') = 0 then return
  end
  if roles~hasIndex('attr') then if roles['attr']~isA(.String) then roles['attr'] = self~attrsSense(roles['attr'], hc)
  /* "two feet long", "ten feet deep" */
  if roles~hasIndex('measure') then if roles['measure']~isA(.String) then roles['measure'] = self~attrsSense(roles['measure'], hc)
  if p~hasIndex('SCALE') then p['SCALE'] = self~adjSense(p['SCALE'], hc)

/* v0.93: the sense of a verb by what it is done to, once that is known:
   "caught the bus" is to reach it in time, "caught a cold" to be struck by
   it, "caught the ball" stays. lexicon.src: ^first+*objN with on=CLASS and
   not=CLASS. With no need met, or a thing of no known kind, the first sense
   stays. */
/* v0.94: "Kim left. Then Tom did." A bare did, does or do with a doer and
   nothing done stands for what the statement before tells. It is carried
   over only when that statement has no thing done to, given to or owned
   ("Kim went to the park. Tom did too": the same park). "Kim ate an apple.
   Tom did too" is not carried over: whether it is the same apple is not
   told, so the sentence is unread and says why. Until v0.94 both were held
   as "Tom did", an event with nothing in it. */
::method asBefore
  expose props order lex
  use arg p
  c = lex~find(.Array~of('did'), 1, 'verb')
  if c == .nil then return
  if p['EVENT'] \== c['E']['CONCEPT'] then return
  if p['ACT'] \== 'narrate' then return
  if self~asking \== .nil then return      /* "What did Kim do?" asks */
  if p['POL'] == '-' then return
  roles = p['ROLES']
  if \roles~hasIndex('agent') then return
  do r over roles~allIndexes
    if wordpos(r, 'agent time') = 0 then return
  end
  why = '="did" stands for what was told before, and no statement before tells of a deed'
  if order~items = 0 then do
    self~missRef = why
    return
  end
  q = props[order[order~items]]
  if q['ACT'] \== 'narrate' | q['POL'] == '-' | q~hasIndex('SUPPOSED') | q['EVENT'] == '' | q['EVENT'] == .nil | q['EVENT'] == p['EVENT'] then do
    self~missRef = why
    return
  end
  qr = q['ROLES']
  if \qr~hasIndex('agent') then do
    self~missRef = why
    return
  end
  do r over qr~allIndexes
    if wordpos(r, 'agent time to from at') = 0 then do
      rw = r
      if r == 'patient' then rw = 'thing'
      self~missRef = '="did" stands for what was told before; whether the same' rw 'is meant is not told'
      return
    end
    if \qr[r]~isA(.String) then if r \== 'agent' then do
      self~missRef = '="did" stands for what was told before, which has a part this reader does not carry over'
      return
    end
  end
  p['EVENT'] = q['EVENT']
  if q~hasIndex('SAIDEVENT') then p['SAIDEVENT'] = q['SAIDEVENT']
  do r over qr~allIndexes
    if r == 'agent' then iterate
    if roles~hasIndex(r) then iterate
    roles[r] = qr[r]
  end
  p['ASBEFORE'] = q['ID']
  /* v0.100: the "too" of "Tom did too" goes at the end of what is now said,
     not before the place carried over ("went too to the park") */
  if p~hasIndex('HOW') then do k = 1 to p['HOW']~items
    if p['HOW'][k]~word(2) == 'too' then p['HOW'][k] = 'last too'
  end

::method senseByPatient
  expose ents lex sensesChosen
  use arg p
  if p['EVENT'] == '' | p['EVENT'] == .nil then return
  roles = p['ROLES']
  /* v0.96: "Kim got angry", "Kim turned red": a verb with a result and
     nothing done to is to become (lexicon.src `*res` lines). Until v0.96
     "got angry" was coming into possession. */
  if roles~hasIndex('result') then if \roles~hasIndex('patient') then do
    ph = lex~phrasalFor(p['EVENT'], '*res')
    if ph \== .nil then if ph['CONCEPT'] == p['EVENT'] then return      /* stayed calm: no other sense (v0.107) */
    /* "The shelves stood empty"; but "Barnaby stood still" is on his feet */
    if ph \== .nil then if ph['FEATS']~hasIndex('lifeless') then if roles~hasIndex('agent') then do
      dc = self~thingKind(roles['agent'])
      if dc == '' | dc == lex~nameConcept then return
      if self~livingKind(dc) then return
    end
    if ph \== .nil then do
      if \var('sensesChosen') then sensesChosen = .StringTable~new
      sensesChosen[ph['CONCEPT']] = p['EVENT']
      if \p~hasIndex('SAIDEVENT') then p['SAIDEVENT'] = p['EVENT']
      p['EVENT'] = ph['CONCEPT']
    end
    return
  end
  /* v0.110: "hit the ball with a bat": not in the company of an animal. A
     `*with` line names the kind the noun was taken for, and what it is */
  if roles~hasIndex('company') then if roles['company']~isA(.String) then do
    ph = lex~phrasalFor(p['EVENT'], '*with')
    if ph \== .nil then if self~inClass(self~thingKind(roles['company']), ph['FEATS']['on']) then do
      dv = roles['company']
      if ents~hasIndex(dv) then if self~mentionCount(dv) <= 1 then if lex~entries~hasIndex(ph['FEATS']['as']) then do
        ents[dv]~concept = lex~entries[ph['FEATS']['as']][1]['CONCEPT']
        roles['instrument'] = dv
        roles~remove('company')
      end
    end
  end
  /* v0.110: "left the door open" is not going away from it (`*so` lines) */
  if roles~hasIndex('result') then if roles~hasIndex('patient') then do
    ph = lex~phrasalFor(p['EVENT'], '*so')
    if ph \== .nil then do
      self~takeSense(p, ph['CONCEPT'])
      return
    end
  end
  if \roles~hasIndex('patient') then do
    /* v0.98: nothing done to. "Kim got to the shop" is told by where (`*to`
       lines, to=CLASS); "The plan worked", "The price fell" by the doer
       (`*byN` lines, on=CLASS), and then only with a time beside it */
    if roles~hasIndex('to') then if self~thingKind(roles['to']) \== '' then do
      ph = lex~phrasalFor(p['EVENT'], '*to')
      if ph \== .nil then if self~inClass(self~thingKind(roles['to']), ph['FEATS']['on']) then self~takeSense(p, ph['CONCEPT'])
      return
    end
    if \roles~hasIndex('agent') then return
    /* "The alarm went off", "The milk went off", "The lights went out"
       (v0.118): they went nowhere (`off*byN` lines) */
    dirw = ''
    if roles~hasIndex('dir') then do w over .Array~of('off', 'out')
      if roles['dir'] == lex~find(.Array~of(w), 1, 'part')['E']['CONCEPT'] then dirw = w
    end
    do r over roles~allIndexes
      if r == 'dir' & dirw \== '' then iterate
      if wordpos(r, 'agent time') = 0 then return
    end
    dc = self~thingKind(roles['agent'])
    if dc == '' then return
    do k = 1 to 12
      ph = lex~phrasalFor(p['EVENT'], dirw'*by'k)
      if ph == .nil then leave
      if \self~inClass(dc, ph['FEATS']['on']) then iterate
      /* v0.104: "The bill passed": the noun's sense too, as with as= for an
         object, for a thing first told of here */
      f = ph['FEATS']
      if f~hasIndex('as') then if lex~entries~hasIndex(f['as']) then do
        dv = roles['agent']
        if dv~isA(.String) then if ents~hasIndex(dv) then if self~mentionCount(dv) <= 1 then ents[dv]~concept = lex~entries[f['as']][1]['CONCEPT']
      end
      self~takeSense(p, ph['CONCEPT'])
      if dirw \== '' then do
        roles~remove('dir')
        p~remove('SAIDEVENT')
      end
      return
    end
    return
  end
  v = roles['patient']
  if \v~isA(.String) then return
  pc = ''
  if ents~hasIndex(v) then pc = ents[v]~concept
  else if v~left(6) == 'KINDS:' then parse var v 'KINDS:' pc '/' .
  else if v~left(6) == 'COUNT:' then parse var v 'COUNT:' pc ':' .
  if pc == '' then return
  do k = 1 to 12
    ph = lex~phrasalFor(p['EVENT'], '*obj'k)
    if ph == .nil then leave
    f = ph['FEATS']
    if \self~inClass(pc, f['on']) then iterate
    if f~hasIndex('not') then if self~inClass(pc, f['not']) then iterate
    /* v0.107: placed=CLASS: only with a place of that class told, or asked
       for ("Kim kept the book on the shelf", "Where does Kim keep the
       milk?"); "keep the missiles on the move" is no place */
    if f~hasIndex('placed') then do
      if \roles~hasIndex('at') then do
        if p['ASKS'] \== 'place' then iterate
      end
      else if \self~inClass(self~thingKind(roles['at']), f['placed']) then iterate
    end
    /* v0.98: bare=yes: only a thing told with no article ("got home",
       "changed trains"), not "got a home" */
    if f~hasIndex('bare') then do
      if \ents~hasIndex(v) then iterate
      if ents[v]~intro \== 'bare' then iterate
    end
    /* v0.95: the verb picks the noun's sense too ("took a shower": the
       washing). as= names a class of one line: the sense the thing becomes.
       Only a thing first told of here is changed. */
    if f~hasIndex('as') | f~hasIndex('plain') then do
      /* "Kim has a shower in the house", "took the pills from the box",
         "The house has a shower": a place, a source or a doer that is not
         alive keeps the noun's first sense */
      plain = .true
      do r over roles~allIndexes
        if wordpos(r, 'agent patient time recipient') = 0 then if r \== 'at' | f~hasIndex('noat') then plain = .false
      end
      if \plain then iterate
      /* v0.101: anydoer=yes: a doer that is not alive does it too
         ("Parliament passed the bill") */
      /* v0.104: "The match was postponed": with anydoer=yes, nobody need be
         named as doing it */
      if \f~hasIndex('anydoer') then do
        ag = roles['agent']
        if \ag~isA(.String) then iterate
        if \ents~hasIndex(ag) then iterate
        if \self~livingKind(ents[ag]~concept) then if ents[ag]~concept \== lex~nameConcept then iterate
      end
    end
    if f~hasIndex('as') then if ents~hasIndex(v) then if lex~entries~hasIndex(f['as']) then do
      if self~mentionCount(v) > 1 then iterate
      /* v0.103: washed=past: kept to be undone if the clause is present */
      if f~hasIndex('washed') then if \roles~hasIndex('time') then p['WASHUNDO'] = .Array~of(v, ents[v]~concept, p['EVENT'])
      ents[v]~concept = lex~entries[f['as']][1]['CONCEPT']
    end
    if \var('sensesChosen') then sensesChosen = .StringTable~new
    sensesChosen[ph['CONCEPT']] = p['EVENT']
    if \p~hasIndex('SAIDEVENT') then p['SAIDEVENT'] = p['EVENT']
    p['EVENT'] = ph['CONCEPT']
    return
  end

/* v0.98: the kind of the thing a role holds, or '' */
::method thingKind
  expose ents
  use arg v
  if \v~isA(.String) then return ''
  if v~pos('@') > 1 then parse var v . '@' v
  if ents~hasIndex(v) then return ents[v]~concept
  k = ''
  if v~left(6) == 'KINDS:' then parse var v 'KINDS:' k '/' .
  else if v~left(6) == 'COUNT:' then parse var v 'COUNT:' k ':' .
  return k

/* v0.98: hold the event in another sense, keeping the word the text used */
::method takeSense
  expose sensesChosen
  use arg p, concept
  if \var('sensesChosen') then sensesChosen = .StringTable~new
  sensesChosen[concept] = p['EVENT']
  if \p~hasIndex('SAIDEVENT') then p['SAIDEVENT'] = p['EVENT']
  p['EVENT'] = concept

/* the same for a list of attributes; N:, W:, D: and the like stay */
::method attrsSense
  use arg attrs, thing
  if attrs == '' then return attrs
  out = ''
  do a over attrs~subWords
    if a~pos(':') = 0 then a = self~adjSense(a, thing)
    out = out a
  end
  return out~strip

/* v0.88: the adjective of a comparative that stands alone at token i,
   "happier" of happy, or ''. Not before a noun ("a safer house"), not a word
   the lexicon has as an adjective of its own ("better", unless than follows),
   and not where comparison() reads it ("is taller than Kim"). */
::method erBase
  expose lex
  use arg t, i, n
  if i > n then return ''
  w = t[i]
  than = .false
  if i < n then than = t[i + 1] == 'than'
  if than then if wordpos(w, 'better worse') > 0 then return word('good bad', wordpos(w, 'better worse'))
  if w~right(2) \== 'er' | w~length < 5 then return ''
  if than then if wordpos(w, lex~cmpMore lex~cmpFewer) > 0 then return ''
  if \than then if lex~find(t, i, 'adj') \== .nil then return ''
  if i < n then if lex~find(t, i + 1, 'noun') \== .nil then if lex~find(t, i + 1, 'prep adv') == .nil then return ''
  st = w~left(w~length - 2)
  try = .Array~of(st, st'e')
  if st~right(1) == 'i' then try~append(st~left(st~length - 1)'y')
  if st~length > 2 then if st~right(1) == st~substr(st~length - 1, 1) then try~append(st~left(st~length - 1))
  do b over try
    if lex~find(.Array~of(b), 1, 'adj') \== .nil then return b
  end
  return ''

::method parseCopula
  expose lex cs
  use arg t, i, n, p, subj
  roles = p['ROLES']
  roles['holder'] = subj
  do forever
    c = lex~find(t, i, 'neg')
    if c == .nil then leave
    p['POL'] = '-'
    i = i + c['LEN']
  end
  /* "was also killed", "is always sad" (v0.79): the word is kept as passed over */
  do while i < n
    if wordpos(t[i], 'even also always still already now currently usually often again therefore probably finally recently actually really never ever just simply definitely clearly truly certainly indeed not') = 0 then leave
    if t[i] == 'still' | t[i] == 'even' then if i + 1 < n then if wordpos(t[i + 1], 'better worse more less') > 0 then leave
    if t[i] == 'not' then do      /* "is just not worth it" (v0.82) */
      if p['POL'] == '-' then leave
      p['POL'] = '-'
      i = i + 1
      iterate
    end
    if t[i] == 'never' then p['POL'] = '-'
    self~passedOver(p, t, i, 1, 'mid')
    i = i + 1
  end
  /* "is like Tom" (v0.89): and is not Tom */
  if i <= n then if t[i] == 'like' then do
    return self~likeRest(t, i, n, p)
  end
  /* "is the largest", "is the same", "was too much" (v0.82): said as it is
     written; of what it is the largest is not said */
  if i < n then do
    pw = ''
    if t[i] == 'the' then do
      if wordpos(t[i + 1], 'same best worst most least') > 0 then pw = 'the_'t[i + 1]
      else if t[i + 1]~right(3) == 'est' then if lex~find(t, i + 1, 'noun') == .nil then pw = 'the_'t[i + 1]
    end
    else if t[i] == 'too' then if wordpos(t[i + 1], 'much many little few') > 0 then pw = 'too_'t[i + 1]
    if pw \== '' then if i + 1 = n | wordpos(t[min(i + 2, n)], 'in on at for to as with') > 0 then do
      roles['attr'] = 'W:'pw
      j = i + 2
      if j <= n then if t[j] \== 'as' then j = self~tails(t, j, n, p)
      if j <= n then p['NOTE'] = 'unread copula:' self~join(t, i, n)
      return p
    end
  end
  /* "is happier", "felt safer in the garden" (v0.88): more happy, more safe */
  er = self~erBase(t, i, n)
  if er \== '' then do
    p['ERWORD'] = t[i]
    t = t~section(1, i - 1)~~append('more')~~append(er)~~appendAll(t~section(i + 1))
    n = n + 1
  end
  /* v0.68: a passive, "was eaten by the dog", "were run", "was opened":
     the subject is what it was done to. A past form that is not also an
     adjective ("was scared", "was tired" stay states). "by" and a thing
     that is not a place is who did it; with none, nobody is named. */
  /* "is more careful than Tom", "is less expensive" (v0.81): MORE is the word;
     it does not say that he is careful, so no state comes of it */
  if i < n then if wordpos(t[i], 'more less') > 0 then do
    a = lex~find(t, i + 1, 'adj')
    if a \== .nil then if lex~find(t, i + 1 + a['LEN'], 'noun') == .nil then do
      j = i + 1 + a['LEN']
      than = .nil
      if j < n then if t[j] == 'than' then do
        than = self~thanOf(t, j + 1, n)
        if than == .nil then do
          p['NOTE'] = 'unread copula:' self~join(t, i, n)
          return p
        end
        j = n + 1
      end
      p['MORE'] = t[i]
      roles['attr'] = a['E']['CONCEPT']
      if than \== .nil then roles['than'] = than
      else j = self~tails(t, j, n, p)
      if j <= n then p['NOTE'] = 'unread copula:' self~join(t, i, n)
      return p
    end
  end
  /* "are full of scratches", "is right in part" (v0.79): the word is what is
     said, and it was passed over as if it only made the rest stronger */
  if i + 1 < n then if t[i] == 'full' then if t[i + 1] == 'of' then do      /* v0.82 */
    pp = self~parsePP(t, i + 1)
    if pp \== .nil then do
      roles['attr'] = 'W:full'
      roles[pp['ROLE']] = pp
      i = self~tails(t, pp['NEXT'], n, p)
      if i <= n then p['NOTE'] = 'unread copula:' self~join(t, i, n)
      return p
    end
  end
  if i < n then if wordpos(t[i], 'full right') > 0 then if lex~find(t, i + 1, 'prep') \== .nil | t[i + 1] == 'of' then do
    p['NOTE'] = 'unread copula:' self~join(t, i, n)
    return p
  end
  /* "is worth a look", "is not worth it" (v0.81) */
  if i < n then if t[i] == 'worth' then do
    pp = self~parsePP(t, i)
    if pp \== .nil then do
      roles['worth'] = pp
      i = self~tails(t, pp['NEXT'], n, p)
      if i <= n then p['NOTE'] = 'unread copula:' self~join(t, i, n)
      return p
    end
  end
  /* "much better", "far closer" (v0.79): the second word is what is said */
  i2 = self~pastDegree(t, i, n, p)
  if i2 = 0 then return p
  i = i2
  /* "I am sure that Tom is happy" (v0.79) */
  if i < n then if wordpos(t[i], 'sure glad happy sad afraid sorry aware certain confident pleased excited surprised proud grateful thankful worried') > 0 then do
    a = lex~find(t, i, 'adj')
    if a \== .nil then if self~complement(t, i + 1, n, p, .Directory~new~~put('yes', 'speech')~~put('yes', 'adj')) then do
      roles['attr'] = a['E']['CONCEPT']
      return p
    end
  end
  /* v0.112: "It is true that Kim came", "It was nice that ..." */
  if i < n then if t[i + 1] == 'that' then if p~hasIndex('SUBJ') then if p['SUBJ'] \== .nil then if p['SUBJ']['LABEL'] == 'it' then do
    a = lex~find(t, i, 'adj')
    if a \== .nil then if self~complement(t, i + 1, n, p, .Directory~new~~put('yes', 'speech')~~put('yes', 'adj')) then do
      roles['attr'] = a['E']['CONCEPT']
      return p
    end
  end
  /* v0.70: "is eight pounds lighter than Jim" */
  if self~comparison(t, i, n, p, .true) then return p
  if self~measure(t, i, n, p) then return p
  /* v0.77: "was baking a cake", "was running": the act, under way */
  pg = self~progressive(t, i, n, p, subj)
  if pg \== .nil then return pg
  pv = self~passiveVerb(t, i, n)
  if pv \== .nil then do
    keepForm = p['FORM']
    keepEvent = p['EVENT']
    keepNote = p['NOTE']
    keepKeys = ''
    do k over roles~allIndexes
      keepKeys = keepKeys k
    end
    roles~remove('holder')
    p~remove('SUBJ')
    t2 = t
    n2 = n
    doer = .nil
    do k = i + pv['LEN'] to n - 1
      if t[k] \== 'by' then iterate
      bnp = self~parseNP(t, k + 1)
      if bnp == .nil then leave
      bc = self~refConcept(bnp)
      if bc \== '' then if self~inClass(bc, '*place') then leave
      doer = bnp
      t2 = .Array~new
      do m = 1 to t~items
        if m < k | m >= bnp['NEXT'] then t2~append(t[m])
      end
      n2 = n - (bnp['NEXT'] - k)
      leave
    end
    /* v0.69: an adverb that ends the clause is not the thing it was done
       to: "was opened yesterday" (an active clause passes over it too) */
    n2all = n2
    do while n2 > i + pv['LEN'] - 1
      if lex~find(t2, n2, 'adv') == .nil then leave
      if lex~find(t2, n2, 'part') \== .nil then leave
      /* v0.111: "was told that Tom had left": left is what Tom did */
      if t2~hasItem('that') | t2~hasItem('if') | t2~hasItem('whether') then if lex~find(t2, n2, 'verb') \== .nil then leave
      n2 = n2 - 1
    end
    q = self~parseVerbPhrase(t2, i, n2, p)
    if q \== .nil then if p['NOTE'] == keepNote then do
      /* v0.69: what the subject is. Told that S, it is who was told; after
         a verb with two objects ("was given a book") it is who received;
         with nothing else after the verb it is what it was done to.
         "is called Sam" has an object and no such verb: not a passive. */
      subjRole = ''
      if \roles~hasIndex('patient') then do
        subjRole = 'patient'
        if roles~hasIndex('content') then subjRole = 'recipient'
      end
      else if \roles~hasIndex('recipient') then if self~inClass(pv['E']['CONCEPT'], '*ditrans') then subjRole = 'recipient'
      if subjRole \== '' then do
        p['FORM'] = keepForm
        p['PASSIVE'] = 1
        roles[subjRole] = subj
        do m = n2 + 1 to n2all      /* "can be opened easily": dropped without a word until v0.83 */
          self~passedOver(p, t2, m, 1, 'last')
        end
        if doer \== .nil then roles['agent'] = doer
        return p
      end
    end
    /* not a passive after all: as it was before v0.68 */
    do k over roles~allIndexes
      if wordpos(k, keepKeys) = 0 then roles~remove(k)
    end
    roles['holder'] = subj
    p['SUBJ'] = subj
    p['EVENT'] = keepEvent
    p['FORM'] = keepForm
    p['NOTE'] = keepNote
  end
  /* was to watch the back yard */
  c = lex~find(t, i, 'inf')
  if c \== .nil then do
    inner = self~newProp('content')
    inner = self~parseVerbPhrase(t, i + 1, n, inner)
    if inner \== .nil then roles['content'] = inner
    return p
  end
  /* "You are right" (v0.84); elsewhere right is a side */
  if t[i] == 'right' then if i = n then do
    t = t~section(1, n)
    t[i] = 'correct'
    p['ISRIGHT'] = 1
  end
  /* "That is what Kim said" (v0.87) */
  if wordpos(t[i], 'who whom what which where when why how') > 0 then if \roles~hasIndex('content') then do
    inner = self~askedClause(t, i, n)
    if inner \== .nil then do
      roles['content'] = inner
      return p
    end
  end
  /* v0.111: "is next to the plate", "is opposite the school": where it is;
     next to was "following" */
  if i < n then if wordpos(t[i], 'opposite above below') > 0 | (t[i] == 'about' & self~numAt(t, i + 1) == '') | (t[i] == 'next' & t[i + 1] == 'to') then do
    pp = self~parsePP(t, i)
    if pp \== .nil then if \roles~hasIndex(pp['ROLE']) then do
      roles[pp['ROLE']] = pp
      i = self~tails(t, pp['NEXT'], n, p)
      if i <= n then p['NOTE'] = 'unread copula:' self~join(t, i, n)
      return p
    end
  end
  /* "It is ten o'clock", "It was noon" (v0.113) */
  if p~hasIndex('SUBJ') then if p['SUBJ'] \== .nil then if p['SUBJ']['LABEL'] == 'it' then if i < n & t[n] == "o'clock" | i = n & wordpos(t[n], 'noon midnight') > 0 then do
    pp = self~parsePP(.Array~of('at')~~appendAll(t~section(i, n - i + 1)), 1)
    if pp \== .nil then if pp['NEXT'] > n - i + 2 then do
      roles['ident'] = pp['NP']
      p['ITEXPL'] = 1
      return p
    end
  end
  /* that is acorn number one */
  np = self~parseNP(t, i)
  /* "It is Monday", "Today is Monday" (v0.84) */
  if np \== .nil then if i = n then if lex~find(t, i, 'noun') \== .nil then if lex~find(t, i, 'noun')['E']['FEATS']['kind'] == 'day' then do
    roles['ident'] = np
    return p
  end
  /* it was Molly the mouse: who the thing just seen is */
  if np \== .nil then if np['KIND'] == 'name' then do
    roles['ident'] = np
    if np['NEXT'] <= n then p['NOTE'] = 'unread words:' self~join(t, np['NEXT'], n)
    return p
  end
  if np \== .nil then if np['KIND'] == 'ord' then if np['CORE'] \== .nil then do
    roles['kind'] = np['CORE']['CONCEPT']
    p['ORDC'] = np['ORDC']
    p['ORDV'] = np['ORDV']
    if np['NEXT'] <= n then p['NOTE'] = 'unread words:' self~join(t, np['NEXT'], n)
    return p
  end
  /* "is three years old", "am 27 years old" (v0.55): a number and a noun
     after "is" are a measure, not a kind. It was read as a kind and said
     back as "is a years old"; it is left unread and says so. */
  if np \== .nil then if np['KIND'] == 'indef' then if np~hasIndex('COUNT') then if np['COUNT'] \== '' then do
    p['NOTE'] = 'unread copula:' self~join(t, i, n)
    return p
  end
  /* was a big, floppy dog */
  isKind = .false
  if np \== .nil then if np['KIND'] == 'indef' then isKind = .true
  /* "they are lovely sticks": a bare plural is a kind too */
  if np \== .nil then if np['KIND'] == 'bare' then if np['CORE']['PLURAL'] then isKind = .true
  /* "That was good food", "It was hard work" (v0.84): what sort, of a stuff.
     Only an adjective and its noun, to the end of the clause. */
  if np \== .nil then if \isKind then if np['KIND'] == 'bare' then if np['NEXT'] > n then if i < n then if np['CORE']['ATTRS'] \== '' then if lex~find(t, i, 'adj') \== .nil then if lex~find(t, n, 'noun') \== .nil then if lex~find(t, n, 'adj adv prep time') == .nil then do
    isKind = .true
    p['KINDBARE'] = 1
  end
  /* v0.79: "a member of our family" says what kind, and of whom; "my best
     friend", "the head of the firm" say who it is */
  if np \== .nil then if np['KIND'] == 'poss' then do
    if np['DET'] == 'indef' then if np['CORE']~hasIndex('NEXT') then if t[np['CORE']['NEXT']] == 'of' then isKind = .true
    if isKind then np = np['CORE']~~put(np['CORE'], 'CORE')
  end
  if np \== .nil then if np['KIND'] == 'held' then do
    roles['ident'] = np
    i = self~kindTails(t, np['NEXT'], n, p)
    if i <= n then p['NOTE'] = 'unread words:' self~join(t, i, n)
    return p
  end
  if \isKind then if np \== .nil then if wordpos(np['KIND'], 'poss def') > 0 then if np['CORE'] \== .nil then do
    if lex~find(t, i, 'adj') == .nil | lex~find(t, i, 'det poss') \== .nil then do
      roles['ident'] = np
      /* "It is the only key" (v0.84): said back without "only" */
      if t[i] == 'the' then if i < n then if t[i + 1] == 'only' then if np['CORE']['ATTRS']~pos('W:only') = 0 then np['CORE']['ATTRS'] = ('W:only' np['CORE']['ATTRS']~changeStr('D:only', ''))~space(1)
      if np['CORE']['ATTRS'] \== '' then p['IDATTRS'] = np['CORE']['ATTRS']
      if np['KIND'] == 'def' then p['IDNOUN'] = np['CORE']['CONCEPT']
      i = np['NEXT']
      if self~whichTail(t, i, n, p) then return p
      i = self~kindTails(t, i, n, p)
      if i <= n then p['NOTE'] = 'unread words:' self~join(t, i, n)
      return p
    end
  end
  if isKind then do
    roles['kind'] = np['CORE']['CONCEPT']
    roles['attr'] = np['CORE']['ATTRS']
    if t[i] == 'another' then p['ANOTHER'] = 1      /* "That is another question" was "a question" (v0.90) */
    /* "they are a big part of it" is one part; "it was guys" is several (v0.81) */
    if wordpos(t[i], 'a an') > 0 then p['KINDSG'] = 1
    else do
      kn = lex~find(t, np['NEXT'] - 1, 'noun')
      if kn \== .nil then if kn['E']['FEATS']~hasIndex('num') then p['KINDPL'] = 1
    end
    /* v0.79: "a member of our family", "a city in Spain" */
    i = self~kindTails(t, np['NEXT'], n, p)
    if i <= n then p['NOTE'] = 'unread words:' self~join(t, i, n)
    return p
  end
  /* was not scared of Barnaby / is fun */
  /* v0.63: "was very happy": a degree before the adjective is kept as the
     role degree, said back; an intensifier with no concept (so, about,
     only) is not a degree */
  dg = ''
  i = self~degrees(t, i, n, p)
  de = lex~find(t, i, 'intens')
  if de \== .nil then if de['E']['CONCEPT'] \== '-' then if lex~find(t, i + de['LEN'], 'adj') \== .nil then do
    dg = de['E']['CONCEPT']
    i = i + de['LEN']
  end
  a = lex~find(t, i, 'adj')
  if a \== .nil then do
    if dg \== '' then roles['degree'] = dg
    roles['attr'] = a['E']['CONCEPT']
    i = i + a['LEN']
    do forever
      j = i
      /* "is red or blue" (v0.83): which is not told */
      if j < n then if t[j] == 'or' then if self~telling then if words(roles['attr']) = 1 then do
        oa = lex~find(t, j + 1, 'adj')
        if oa \== .nil then do
          roles['attr'] = roles['attr'] oa['E']['CONCEPT']
          p['ATTROR'] = 1
          i = j + 1 + oa['LEN']
          leave
        end
      end
      do while j <= n
        if wordpos(t[j], ', and but') = 0 then leave
        j = j + 1
      end
      if j = i then leave
      j2 = self~degrees(t, j, n, .nil)      /* "nice and very clean" (v0.80) */
      if j2 < n then if lex~find(t, j2, 'intens') \== .nil then if lex~find(t, j2, 'adj') == .nil then if lex~find(t, j2 + 1, 'adj') \== .nil then j2 = j2 + 1
      if lex~find(t, j2, 'adj') \== .nil then do
        do m = j to j2 - 1
          roles['attr'] = roles['attr'] 'D:'t[m]
        end
        j = j2
      end
      a2 = lex~find(t, j, 'adj')
      if a2 == .nil then leave
      roles['attr'] = roles['attr'] a2['E']['CONCEPT']
      i = j + a2['LEN']
    end
    /* "will be able to attend the event", "is ready to eat the bread" (v0.80) */
    if i < n then if t[i] == 'to' then if lex~find(t, i + 1, 'verb') \== .nil then do
      inner = self~newProp('content')
      inner['INF'] = 1
      if t[i + 1]~right(3) == 'ing' then if t[i + 1]~length > 5 then inner['TOING'] = 1
      inner = self~parseVerbPhrase(t, i + 1, n, inner)
      if inner \== .nil then if inner['NOTE'] == '' then do
        roles['content'] = inner
        return p
      end
    end
    i = self~tails(t, i, n, p)
    /* every word must be accounted for, or the sentence is unread */
    if i <= n then p['NOTE'] = 'unread words:' self~join(t, i, n)
    return p
  end
  /* was mud: a mass noun as the substance, in copula position only.
     This is not an adjective entry for the noun, so "on the mud" still
     reads as a noun everywhere else. */
  mn = lex~find(t, i, 'noun')
  if mn \== .nil then if mn['E']['FEATS']~hasIndex('mass') then do
    roles['attr'] = mn['E']['CONCEPT']
    i = i + mn['LEN']
    pp = self~parsePP(t, i)
    if pp \== .nil then do
      roles[pp['ROLE']] = pp
      i = pp['NEXT']
    end
    /* every word must be accounted for, or the sentence is unread */
    if i <= n then p['NOTE'] = 'unread words:' self~join(t, i, n)
    return p
  end
  /* is called Sam: a passive naming. The name is the ident, exactly as
     "it was Molly the mouse" -- the holder is the thing named. */
  if t[i] == 'called' then do
    v = lex~find(t, i, 'verb')
    if v \== .nil then do
      nm = self~parseNP(t, i + v['LEN'])
      if nm \== .nil then if nm['KIND'] == 'name' then do
        roles['ident'] = nm
        i = nm['NEXT']
        if i <= n then p['NOTE'] = 'unread words:' self~join(t, i, n)
        return p
      end
    end
  end
  /* "the dog is here" (v0.79) */
  c = lex~find(t, i, 'deixis')
  hereOn = .false      /* "was here on Monday" (v0.111) */
  if c \== .nil then if i + c['LEN'] <= n then hereOn = lex~find(t, i + c['LEN'], 'prep') \== .nil | self~whenAt(t, i + c['LEN']) > 0
  if c \== .nil then if hereOn | i + c['LEN'] > n then do
    d = .Directory~new
    d['ROLE'] = 'at'
    d['NEXT'] = i + 1
    d['REL'] = ''
    d['NP'] = self~parseNP(t, i)
    roles['at'] = d
    if hereOn then do
      i = self~tails(t, i + c['LEN'], n, p)
      w = self~whenAt(t, i)      /* "will be here tomorrow" (v0.113) */
      if w > 0 then if i + w > n then if \p~hasIndex('WHEN') then do
        dw = lex~find(t, i, 'adv')
        np = self~parseNP(t, i)
        if dw \== .nil then do
          p['WHEN'] = dw['E']['CONCEPT']
          p['WHENWORD'] = self~join(t, i, n)
          i = n + 1
        end
        else if np \== .nil then if np['NEXT'] > n then do
          roles['time'] = np
          i = n + 1
        end
      end
      if i <= n then p['NOTE'] = 'unread copula:' self~join(t, i, n)
    end
    return p
  end
  /* am in my tree / was with me at the bank / was there */
  i0 = i
  do forever
    if i > n then leave
    j = self~tailItem(t, i, n, p, 'at')
    if j > i then do
      i = j
      iterate
    end
    pp = self~parsePP(t, i)
    if pp == .nil then leave
    role = pp['ROLE']
    if roles~hasIndex(role) then role = role||'2'
    roles[role] = pp
    i = pp['NEXT']
  end
  if i > i0 then do
    if i <= n then p['NOTE'] = 'unread words:' self~join(t, i, n)
    return p
  end
  /* "the README was updated yesterday": a past form after the copula is
     the passive, the act done to the subject (no adjective of that word).
     Orders and messages only: a story's passive stays unread until the
     realiser can say one. "is lying" is not a passive (WordNet's import
     marks -ing forms past). */
  pv = .nil
  if p['ACT'] == 'order' then if t[i]~right(3) \== 'ing' then pv = lex~find(t, i, 'verb')
  if pv \== .nil then if pv['E']['FEATS']~hasIndex('form') then if pv['E']['FEATS']['form'] == 'past' then do
    p['EVENT'] = pv['E']['CONCEPT']
    roles~remove('holder')
    roles['patient'] = subj
    i = pv['LEN'] + i
    do forever
      if i > n then leave
      j = self~tailItem(t, i, n, p, 'at')
      if j > i then do
        i = j
        iterate
      end
      pp = self~parsePP(t, i)
      if pp == .nil then leave
      role = pp['ROLE']
      if roles~hasIndex(role) then role = role||'2'
      roles[role] = pp
      i = pp['NEXT']
    end
    if i <= n then p['NOTE'] = 'unread words:' self~join(t, i, n)
    return p
  end
  p['NOTE'] = 'unread copula:' self~join(t, i, n)
  return p

/* one item after the verb that is not a PP: an adverb ("alone", "together"
   mark who was in company), "there" (the place last named), or a time NP
   ("that afternoon"). Returns the next index, or i if nothing was taken. */
::method tailItem
  expose lex cs
  use arg t, i, n, p, placeRole
  roles = p['ROLES']
  /* "proud of what we have done", "agree with what Kim said" (v0.82) */
  if p['ACT'] == 'narrate' then if i + 2 < n then if wordpos(t[i + 1], 'what how why where whether') > 0 then do
    wp = lex~find(t, i, 'prep')
    if wp \== .nil then if wp['LEN'] = 1 then do
      role = 'about'
      inner = .nil
      if role \== .nil then if \roles~hasIndex(role) then if wordpos(role, self~roleNames) > 0 then inner = self~parseClause(t~section(i + 2, n - i - 1)~~append('.'), 'content')
      if inner \== .nil then if inner['NOTE'] == '' & inner['EVENT'] \== '' then do
        if inner~hasIndex('SUBJ') then if \inner['ROLES']~hasIndex('agent') then if \inner['ROLES']~hasIndex('holder') then inner['ROLES']['agent'] = inner['SUBJ']
        if inner['ROLES']~hasIndex('agent') | inner['ROLES']~hasIndex('holder') then do
          inner['WH'] = t[i + 1]
          inner['THATCL'] = 1
          inner['PREPWORD'] = t[i]
          roles[role] = inner
          return n + 1
        end
      end
      return i
    end
  end
  /* "twice a week", "three times a day", "once" (v0.113): how often, passed
     over and said back */
  ln = 0
  if wordpos(t[i], 'once twice') > 0 then ln = 1
  else if i < n then if wordpos(t[i + 1], 'times') > 0 then if self~numAt(t, i) \== '' | wordpos(t[i], 'many several') > 0 then ln = 2
  if ln > 0 then do
    if i + ln < n then if wordpos(t[i + ln], 'a an every each per') > 0 then if lex~find(t, i + ln + 1, 'noun') \== .nil then ln = ln + 2
    if i + ln > n then do
      self~passedOver(p, t, i, ln, 'end')
      return i + ln
    end
    if ln > 2 | t[i + 1] == 'times' then if lex~find(t, i + ln, 'prep') \== .nil then do
      self~passedOver(p, t, i, ln, 'end')
      return i + ln
    end
  end
  /* v0.111: "walked round the lake" is where; "turned round" how */
  if t[i] == 'round' then if i < n then if self~parsePP(t, i) \== .nil then return i
  /* v0.80: "did it very well", "likes it a lot", "not at all" */
  two = ''
  if i < n then two = t[i] t[i + 1]
  if wordpos(t[i], 'very so too quite pretty really more less') > 0 then if i < n then if lex~find(t, i + 1, 'adv') \== .nil then if i + 1 = n | lex~find(t, i + 1, 'adj noun') == .nil then do
    self~passedOver(p, t, i, 2, 'end')
    return i + 2
  end
  if two == 'a lot' | two == 'a bit' | two == 'a little' | two == 'at all' then if i + 1 = n then do
    self~passedOver(p, t, i, 2, 'end')
    return i + 2
  end
  /* "there are other dogs also", "did it on her own" (v0.81) */
  if i = n then if wordpos(t[i], 'also too though either instead again anyway as well already yet perhaps maybe much') > 0 then if t[i] \== 'as' then do
    self~passedOver(p, t, i, 1, 'end')
    return i + 1
  end
  if i + 1 = n then if two == 'as well' then do
    self~passedOver(p, t, i, 2, 'end')
    return i + 2
  end
  if i + 2 = n then if t[i] == 'on' then if t[n] == 'own' then if lex~find(t, i + 1, 'poss') \== .nil then do
    self~passedOver(p, t, i, 3, 'end')
    return i + 3
  end
  /* "trained her myself" (v0.81): said for weight */
  if i = n then if lex~find(t, i, 'pron') \== .nil then if lex~find(t, i, 'pron')['E']['FEATS']['ref'] == 'self' then if roles~hasIndex('patient') then do
    self~passedOver(p, t, i, 1, 'end')
    return i + 1
  end
  /* "is the key here", "is very happy here" */
  if (i = n & placeRole == 'at') | wordpos(t[i], 'outside inside') > 0 then if \roles~hasIndex('at') then do
    c = lex~find(t, i, 'deixis')
    hereNp = .nil
    if c \== .nil then hereNp = self~parseNP(t, i)
    if hereNp \== .nil then if hereNp['KIND'] == 'deixis' then do
      d = .Directory~new
      d['ROLE'] = 'at'
      d['NEXT'] = i + 1
      d['REL'] = ''
      d['NP'] = hereNp
      roles['at'] = d
      return i + 1
    end
  end
  c = lex~find(t, i, 'locpron')
  if c \== .nil then do
    d = .Directory~new
    d['ROLE'] = placeRole
    d['NEXT'] = i + 1
    d['REL'] = c['E']['CONCEPT']
    d['WORD'] = c['E']['LABEL']
    there = .Directory~new
    there['KIND'] = 'there'
    /* v0.66: "everywhere" is at every thing, as "on every system" is at
       every system (claims.cls compares the two) */
    if c['E']['FEATS']~hasIndex('every') then do
      there['KIND'] = 'every'
      evCore = .Directory~new
      evCore['CONCEPT'] = c['E']['FEATS']['every']
      there['CORE'] = evCore
      /* where it happened, unless it was a movement: "the tests passed
         everywhere" is at, as "on macOS" is; "ran everywhere" stays to */
      if p['EVENT'] \== '' then if \self~inClass(p['EVENT'], '*move') then do
        placeRole = 'at'
        d['ROLE'] = 'at'
        d['NEXT'] = i + 1
      end
    end
    there['NEXT'] = i + c['LEN']
    d['NP'] = there
    d['NEXT'] = i + c['LEN']
    if roles~hasIndex(placeRole) then roles[placeRole||'2'] = d
    else roles[placeRole] = d
    return i + c['LEN']
  end
  c = lex~find(t, i, 'adv')
  /* "find that hard to believe", "paid much more" (v0.81): what is said, not
     how much it is so */
  if i + 1 < n then if t[i + 1] == 'to' then if lex~find(t, i, 'adj') \== .nil then if lex~find(t, i + 2, 'verb') \== .nil then return i
  if i = n then if wordpos(t[i], 'more less') > 0 then return i
  if wordpos(t[i], 'someplace somewhere anyplace anywhere elsewhere nowhere halfway') > 0 then return i      /* where is said, not passed over (v0.82) */
  if t[i] == 'half' then return i
  if c \== .nil then if self~parsePP(t, i) == .nil then do
    if c['E']['FEATS']~hasIndex('company') then do
      /* "told Tom to go alone": the going is alone (v0.112) */
      to = p
      do r over .Array~of('content', 'purpose')
        if roles~hasIndex(r) then if roles[r]~isA(.Directory) then if roles[r]~hasIndex('INF') then to = roles[r]
      end
      to['COMPANY'] = c['E']['FEATS']['company']
    end
    else self~passedOver(p, t, i, c['LEN'], 'end')
    return i + c['LEN']
  end
  /* v0.75: "per hour", "per pound"; "two acorns a day", "$12 an hour" after
     a number of things; "every day" and "each hour" are when */
  if t[i] == 'per' then if \roles~hasIndex('per') then do
    c = lex~find(t, i + 1, 'noun')
    if c \== .nil then if \c['E']['FEATS']~hasIndex('num') then do
      roles['per'] = 'KINDS:'c['E']['CONCEPT']
      return i + 1 + c['LEN']
    end
  end
  if lex~find(t, i, 'det') \== .nil then do
    np = self~parseNP(t, i)
    if np \== .nil then if self~timeUnit(np) then do
      if np['KIND'] == 'every' then do
        if roles~hasIndex('time') then roles['time2'] = np
        else roles['time'] = np
        return np['NEXT']
      end
      if wordpos(t[i], 'a an') > 0 then if \roles~hasIndex('per') then if roles~hasIndex('patient') then do
        pt = roles['patient']
        cnt = ''
        if pt~isA(.Directory) then if pt~hasIndex('COUNT') then cnt = pt['COUNT']
        if cnt == .nil then cnt = ''
        if cnt \== '' then if np['CORE']['ATTRS'] == '' then do
          roles['per'] = 'KINDS:'np['CORE']['CONCEPT']
          return np['NEXT']
        end
      end
    end
    if np \== .nil then if np['KIND'] \== 'clock' then if cs~isa(self~refConcept(np), lex~clockConcept) then do
      if roles~hasIndex('time') then roles['time2'] = np
      else roles['time'] = np
      return np['NEXT']
    end
  end
  return i

::method join
  use arg t, a, b
  s = ''
  do k = a to b
    if self~heldRefs~hasIndex(t[k]) then s = s self~heldRefs[t[k]]     /* v0.80 */
    else s = s self~lex~bare(t[k])
  end
  return s~strip

/* ------------------------------------------------------------------ */
/* narration and speech                                               */
/* ------------------------------------------------------------------ */
/* "slipped and rolled under a flowerpot" (v0.57): when the parse stopped
   at "and" and a verb with the tense of the clause's verb follows, the two
   token arrays to read: the clause up to "and", and the clause's subject
   with the words after "and". .nil otherwise. */
/* "dogs and cats" (v0.80): a noun on each side of the "and" at k, the last
   word of the sentence after it, and no verb before it: nobody cats */
::method nounPair
  expose lex
  use arg toks, k
  if k < 2 | k + 1 > toks~items then return .false
  if k + 2 <= toks~items then if toks[k + 2] \== '.' then return .false
  if lex~find(toks, k + 1, 'noun') == .nil then return .false
  if lex~find(toks, k - 1, 'noun') == .nil then return .false
  return lex~find(toks, k - 1, 'verb') == .nil

::method verbAnd
  expose lex
  use arg toks, p
  parse value p['NOTE'] with kind ':' tail
  if kind~strip \== 'unread words' then return .nil
  tail = tail~strip
  if tail~word(1) \== 'and' then return .nil
  n = toks~items
  do while n > 0
    if wordpos(toks[n], '. ! ? ,') = 0 then leave
    n = n - 1
  end
  k = n - tail~words + 1
  if k < 3 | k >= n then return .nil
  if toks[k] \== 'and' then return .nil
  if self~nounPair(toks, k) then return .nil
  if p['FORM'] == .nil then return .nil
  ok = .false
  do c over lex~candidates(toks, k + 1)
    if c['E']['POS'] \== 'verb' then iterate
    if c['E']['FEATS']['form'] == p['FORM'] then ok = .true
  end
  if \ok then return .nil
  subj = self~parseNP(toks, 1)
  if subj == .nil then return .nil
  e = subj['NEXT']
  if e < 2 | e >= k then return .nil
  a = toks~section(1, k - 1)~~append('.')
  b = self~sameAgain(toks~section(1, e - 1))
  do m = k + 1 to toks~items
    b~append(toks[m])
  end
  return .array~of(a, b)

/* "glowed faintly, waiting" (v0.57): the index of the comma when the parse
   stopped there and an -ing verb follows it (after at most one adverb,
   "already thinking"); 0 otherwise */
::method freeAdjunct
  expose lex
  use arg toks, note
  parse var note kind ':' tail
  if kind~strip \== 'unread words' then return 0
  tail = tail~strip
  if tail~word(1) \== ',' then return 0
  n = toks~items
  do while n > 0
    if wordpos(toks[n], '. ! ?') = 0 then leave
    n = n - 1
  end
  c = n - tail~words + 1
  if c < 3 | toks[c] \== ',' then return 0
  j = c + 1
  if j < n then if lex~find(toks, j, 'adv') \== .nil then if lex~find(toks, j, 'verb') == .nil then j = j + 1
  if j > n then return 0
  do cand over lex~candidates(toks, j)
    if cand['E']['POS'] == 'verb' then if cand['E']['FEATS']['form'] == 'ing' then return c
  end
  return 0

/* v0.60: verb forms that are only participles are Lexicon~ppOnly. A
   clause whose first verb is one of these, with no auxiliary before it,
   is not read as a finite clause: "The work done." was read as "The work
   made." */
::constant PP_AUX "had has have having was were is are am be been being get got gets getting"

/* the index of a participle-only first verb with no auxiliary before it
   (v0.60), or 0 */
::method bareParticiple
  expose lex
  use arg toks
  do k = 1 to toks~items
    if k > 1 then if wordpos(toks[k - 1], 'the a an') > 0 then iterate
    if lex~find(toks, k, 'verb aux modal') == .nil then iterate
    if wordpos(toks[k], lex~ppOnly) = 0 then return 0
    do j = 1 to k - 1
      if wordpos(toks[j], self~PP_AUX) > 0 then return 0
      if lex~find(toks, j, 'modal') \== .nil then return 0
    end
    return k
  end
  return 0

/* does a token array open as a clause does (v0.60): a determiner, a
   pronoun or a name first, and no relative, subordinate or joining word */
::method opensClause
  expose lex
  use arg b
  if b~items < 3 then return .false
  if wordpos(b[1], 'where which who whom whose that when whenever while whereas because if unless although though as since until after before and but or nor so then yet') > 0 then return .false
  if lex~find(b, 1, 'det pron') \== .nil then return .true
  if self~isName(b[1]) then return .true
  return .false

/* a sentence that did not read, split at a comma (v0.60). Answers .nil,
   or a directory: MODE 'splice' when both sides read whole as clauses
   ("Mara slept, Tom ran": two sentences), or MODE 'front' when only the
   side after the comma reads ("In 1943, the war was long", "The work
   done, Mara slept", "When Tom ran, Mara slept"): that side is read and
   the front is kept as unread with its reason. A front that opens with
   a subordinator is never read as a clause of its own. A and B are the
   two token arrays, each ending in '.'. The trial parses leave no trace:
   subject, patient and mentions are put back. */
::method commaSplit
  expose lex lastSubj
  use arg toks
  n = toks~items
  do while n > 0
    if wordpos(toks[n], '. ! ?') = 0 then leave
    n = n - 1
  end
  out = .nil
  keepSubj = lastSubj
  keepPat = self~lastPatient
  keepM = self~mentions~items
  subord = wordpos(toks[1], 'when whenever if unless because after before since until while although though as once') > 0
  front = 0
  do c = 2 to n - 2
    if toks[c] \== ',' then iterate
    if c + 1 <= n then if toks[c + 1] == 'and' then iterate
    a = toks~section(1, c - 1)~~append('.')
    b = toks~section(c + 1, n - c)~~append('.')
    /* the part after the comma must open like a clause's subject: a
       determiner, a pronoun or a name; never a relative or subordinate
       word ("..., where the tiles glowed") or a word inside a list of
       adjectives ("they were enormous, gleaming engines") */
    if \self~opensClause(b) then iterate
    /* a whole clause before the comma: read it, and the rest as its own
       sentence (which may split again, or be unread with its reason) */
    okA = .false
    if \subord then if self~bareParticiple(a) = 0 then do
      pa = self~parseClause(a, 'narrate')
      if pa \== .nil then okA = (pa['NOTE'] == '')
      lastSubj = keepSubj; self~lastPatient = keepPat; self~dropMentions(keepM)
    end
    if okA then do
      out = .Directory~new
      out['A'] = a; out['B'] = b; out['C'] = c; out['MODE'] = 'splice'
      return out
    end
    /* otherwise remember the first comma after which a whole clause reads */
    if front = 0 then if self~bareParticiple(b) = 0 then do
      pb = self~parseClause(b, 'narrate')
      if pb \== .nil then if pb['NOTE'] == '' then front = c
      lastSubj = keepSubj; self~lastPatient = keepPat; self~dropMentions(keepM)
    end
  end
  if front = 0 then return .nil
  out = .Directory~new
  out['A'] = toks~section(1, front - 1)~~append('.')
  out['B'] = toks~section(front + 1, n - front)~~append('.')
  out['C'] = front
  out['MODE'] = 'front'
  return out

/* where a sentence that stopped at "and" starts a second clause (v0.55):
   the index of that "and" in toks when the words after it are a noun
   phrase and then a verb; 0 otherwise. note is the parse's note: "unread
   words: and ..." or "unread words: , and ...". */
::method clauseAnd
  expose lex
  use arg toks, note
  parse var note kind ':' tail
  if kind~strip \== 'unread words' then return 0
  tail = tail~strip
  if tail~word(1) == ',' then tail = tail~subWord(2)
  if tail~word(1) \== 'and' then return 0
  n = toks~items
  do while n > 0
    if wordpos(toks[n], '. ! ? ,') = 0 then leave
    n = n - 1
  end
  k = n - tail~words + 1
  if k < 3 | k >= n then return 0
  if toks[k] \== 'and' then return 0
  np = self~parseNP(toks, k + 1)
  if np == .nil then return 0
  if np['NEXT'] > n then return 0
  if lex~find(toks, np['NEXT'], 'verb') == .nil then return 0
  return k

/* v0.60: narrate a sentence that did not read, split at a comma; 0 when
   commaSplit finds no split */
::method noPast
  expose lex
  use arg toks
  do k = 1 to toks~items
    if wordpos(toks[k], 'did had was were') > 0 then return .false
    do c over lex~candidates(toks, k)
      if c['E']['POS'] == 'verb' then if c['E']['FEATS']['form'] == 'past' then return .false
    end
  end
  return .true

::method narrateSplit
  expose unread
  use arg toks
  /* v0.78: "If the wall falls, Ed ran" with an unread first half does not say
     that Ed ran; until v0.77 the second half was told as a fact */
  if toks~items > 0 then if wordpos(toks[1], 'if unless until whenever') > 0 then return 0
  /* nor "When it rains, Kim sleeps" that Kim is asleep (v0.79) */
  if toks~items > 0 then if wordpos(toks[1], 'when before once') > 0 then if self~noPast(toks) then return 0
  sp = self~commaSplit(toks)
  if sp == .nil then return 0
  if sp['MODE'] == 'splice' then do
    self~narrate(sp['A'])
    return self~narrate(sp['B'])
  end
  r = self~narrate(sp['B'])
  unread~append(self~join(toks, 1, toks~items) '  [unread front:' self~join(toks, 1, sp['C'] - 1)'; the clause after the comma is read]')
  return r

/* v0.77: a subject said once for two clauses, in the second: "A crab took a
   key and ran" is one crab. The words were copied, so a second crab ran. */
::method sameAgain
  use arg s
  if s~items = 0 then return s
  if wordpos(s[1], 'a an some') > 0 then s[1] = 'the'
  else if s~items > 1 then if self~numAt(s, 1) \== '' then do
    s2 = .Array~of('the')
    do w over s
      s2~append(w)
    end
    return s2
  end
  return s

/* v0.77: does a sentence read whole? Leaves no trace. */
::method readsWhole
  expose lastSubj
  use arg toks
  keepSubj = lastSubj
  keepPat = self~lastPatient
  keepM = self~mentions~items
  ok = .false
  if self~bareParticiple(toks) = 0 then do
    q = self~parseClause(toks, 'narrate')
    if q \== .nil then ok = (q['NOTE'] == '')
  end
  lastSubj = keepSubj
  self~lastPatient = keepPat
  self~dropMentions(keepM)
  return ok

/* v0.77: a sentence that did not read, as several that do: an array of
   token arrays, or .nil. Every part must read whole; otherwise the sentence
   stays unread as it was.
     two clauses       He found six marbles while he lost five marbles.
     one subject       Fred washed cars and now has 115 dollars.
     a list, each item with its own time, place or purpose
                       Jack got 4 letters in the morning, 5 in ... */
::method joinParts
  expose lex lastSubj
  use arg toks, depth
  if depth > 4 then return .nil
  n = toks~items
  do while n > 0
    if wordpos(toks[n], '. ! ? ,') = 0 then leave
    n = n - 1
  end
  if n < 5 | n > 60 then return .nil
  if wordpos(toks[1], 'if when because although though unless until since') > 0 then return .nil
  subj = self~parseNP(toks, 1)
  do k = 3 to n - 1
    if wordpos(toks[k], 'that which who whom whose until when whenever because if unless whereas although though') > 0 then leave
    if wordpos(toks[k], 'and while but') = 0 then iterate
    if toks[k] == 'but' then if wordpos(toks[k - 1], 'thing nothing anything everything all none last') > 0 then iterate      /* nothing but */
    if toks[k] == 'but' then if toks~hasItem('only') then iterate      /* not only ... but */
    e = k - 1
    if toks[e] == ',' then e = e - 1
    a = toks~section(1, e)~~append('.')
    b = toks~section(k + 1, n - k)~~append('.')
    opens = self~opensClause(b)
    if \opens then opens = lex~find(b, 1, 'expl num') \== .nil | b[1] == 'some'
    if \opens then if toks[k] \== 'while' then if subj \== .nil then if subj['NEXT'] <= e then do
      /* the subject once, a verb after "and", with "now" or "then" before it */
      h = 1
      do while h < b~items
        if wordpos(b[h], 'now then also later') = 0 then leave
        h = h + 1
      end
      fin = .false
      do c over lex~candidates(b, h)
        if c['E']['POS'] == 'verb' then if wordpos(c['E']['FEATS']['form'], 'past pres3 pres') > 0 then fin = .true
      end
      if h = 1 then if lex~find(b, h, 'det prep') \== .nil then fin = .false
      /* "is happy and will add a book" (v0.80) */
      aux = .false
      if h + 1 < b~items then if lex~find(b, h, 'modal') \== .nil then if lex~find(b, h + 1, 'verb neg adv') \== .nil then aux = .true
      /* with no such word the tense must be the first verb's: "was placing
         her pencils and crayons": crayons is no verb there */
      if h = 1 then if fin then if \(h + 1 < b~items & b[h + 1] == 'now') then do
        t1 = ''
        do m = subj['NEXT'] to e
          do c over lex~candidates(toks, m)
            if c['E']['POS'] == 'verb' then t1 = t1 c['E']['FEATS']['form']
          end
          /* "you read 4 books and watched ...": read is its own past (v0.78) */
          if wordpos(toks[m], 'read put cut hit set let cost hurt shut spread split bet quit burst cast beat') > 0 then t1 = t1 'past'
          if t1 \== '' then leave
        end
        /* is, are and has are one tense: "is happy and has a car" (v0.80) */
        if wordpos('pres', t1) + wordpos('pres2', t1) + wordpos('pres3', t1) > 0 then if wordpos(b[h], 'is are has') > 0 then t1 = 'pres pres2 pres3'
        if wordpos(b[h], 'is are has') > 0 then t1 = t1~changeStr('pres2', 'pres pres2 pres3')
        fin = .false
        do c over lex~candidates(b, h)
          if c['E']['POS'] == 'verb' then if wordpos(c['E']['FEATS']['form'], t1) > 0 then if wordpos(c['E']['FEATS']['form'], 'past pres3 pres2 pres') > 0 then fin = .true
        end
      end
      /* "was baking a cake and eating an apple": the "was" again too */
      be = ''
      if \fin then if b[h]~right(3) == 'ing' then if wordpos(toks[subj['NEXT']], 'is was are were am') > 0 then do
        be = toks[subj['NEXT']]
        fin = .true
      end
      if self~nounPair(toks, k) then fin = .false
      if fin | aux then do
        b2 = self~sameAgain(toks~section(1, subj['NEXT'] - 1))
        if be \== '' then b2~append(be)
        do m = 1 to b~items      /* with its "now" or "then" */
          b2~append(b[m])
        end
        b = b2
        opens = .true
      end
    end
    if \opens then iterate
    /* "4 water bottles and 87 soda bottles a day": 87 soda do not bottle */
    if self~numAt(b, 1) \== '' then if word(self~numAt(b, 1), 1) \= 1 then do
      kS = lastSubj; kP = self~lastPatient; kM = self~mentions~items
      q = self~parseClause(b, 'narrate')
      lastSubj = kS; self~lastPatient = kP; self~dropMentions(kM)
      if q \== .nil then if q['FORM'] == 'pres3' then iterate
    end
    pa = self~joinTry(a, depth)
    if pa == .nil then iterate
    /* "Last week Fred had 47 dollars and Jason had 99": when, for both */
    fw = self~whenAt(toks, 1)
    if fw > 0 then if toks[1] \== 'now' then do
      hasOwn = .false
      do m = 1 to b~items
        if self~whenAt(b, m) > 0 then hasOwn = .true
      end
      if \hasOwn then do
        b2 = toks~section(1, fw)
        b2~appendAll(b)
        b = b2
      end
    end
    pb = self~joinTry(b, depth)
    if pb == .nil then iterate
    return pa~~appendAll(pb)
  end
  return self~joinList(toks, n, depth)

::method joinTry
  use arg toks, depth
  if self~readsWhole(toks) then return .Array~of(toks)
  return self~joinParts(toks, depth + 1)

/* a list whose items each say more than what: "8 kids on Monday and 11 kids
   on Tuesday", "$16 to buy books and $8 to buy pens", "9 shirts yesterday
   and 8 shirts today", "8 fewer peaches and 10 more apples than Steven" */
::method joinList
  expose lex
  use arg toks, n, depth
  q = 0
  do k = 2 to n
    if self~numAt(toks, k) \== '' then do
      q = k
      leave
    end
    if wordpos(toks[k], ', and that which who if') > 0 then return .nil
  end
  if q = 0 then return .nil
  segs = .Array~new
  cur = .Array~new
  k = q
  do while k <= n
    if toks[k] == ',' | toks[k] == 'and' then do
      if toks[k] == ',' then if k < n then if toks[k + 1] == 'and' then k = k + 1
      if cur~items = 0 then return .nil
      segs~append(cur)
      cur = .Array~new
    end
    else cur~append(toks[k])
    k = k + 1
  end
  if cur~items = 0 then return .nil
  segs~append(cur)
  if segs~items < 2 then return .nil
  /* the words of a comparison shared by all */
  last = segs[segs~items]
  th = 0
  do m = 3 to last~items - 1
    if last[m] == 'than' then th = m
  end
  heads = .Array~new
  do s over segs
    nm = self~numAt(s, 1)
    if nm == '' then return .nil
    if th > 0 then do
      w = word(nm, 2) + 1
      if w > s~items then return .nil
      if wordpos(s[w], 'more fewer less') = 0 then return .nil
      heads~append('than')
      iterate
    end
    np = self~parseNP(s, 1)
    if np == .nil then return .nil
    if np['NEXT'] > s~items then return .nil
    h = s[np['NEXT']]
    if self~whenAt(s, np['NEXT']) > 0 then h = 'when'
    else if lex~find(s, np['NEXT'], 'prep inf') == .nil then return .nil
    if h == 'of' then return .nil
    heads~append(h)
  end
  do h over heads
    if h \== heads[1] then return .nil
  end
  out = .Array~new
  do si = 1 to segs~items
    s = segs[si]
    pt = toks~section(1, q - 1)
    if si > 1 then pt = self~sameAgain(pt)
    pt~appendAll(s)
    if th > 0 then if si < segs~items then if \s~hasItem('than') then pt~appendAll(last~section(th))
    pt~append('.')
    if \self~readsWhole(pt) then return .nil
    out~append(pt)
  end
  return out

::attribute joinedLast
/* the parts narrated one after the other; .false when there are none */
::method narrateJoined
  use arg toks
  parts = self~joinParts(toks, 0)
  if parts == .nil then return .false
  if parts~items < 2 then return .false
  self~joinedLast = .nil
  do pt over parts
    self~joinedLast = self~narrate(pt)
  end
  return .true

/* v0.78: "If Kim ate two acorns, she had three left", "Kim will run if Ed
   sleeps". The premise is supposed, as "If X." on its own is. What follows
   holds only given the premise: GIVEN names it. Neither is told, so neither
   changes the world or a count. Read only when both sides read whole;
   "asked if", "knew if" are not conditions. .false when it is not one. */
/* v0.81: the tokens of a request with its "you" put in, or .nil: "please"
   and a verb, or a sentence that starts with a verb that is no noun. "let
   me know" is "tell me". */
::method asked
  expose lex
  use arg toks
  n = toks~items
  if n < 3 then return .nil
  if toks[1] == 'last' then return .nil      /* "Last week Kim left." (v0.112) */
  if toks[n] \== '.' & toks[n] \== '!' then return .nil
  i = 1
  polite = toks[1] == 'please'
  if polite then i = 2
  if i + 1 > n then return .nil
  t = .Array~of('you')
  if toks[i] == 'do' then if toks[i + 1] == 'not' then do
    t~append('do')
    t~append('not')
    i = i + 2
  end
  if i + 2 <= n then if toks[i] == 'let' then if wordpos(toks[i + 1], 'me us') > 0 then if toks[i + 2] == 'know' then do
    t~append('tell')
    t~append(toks[i + 1])
    return t~~appendAll(toks~section(i + 3))
  end
  base = .false
  do c over lex~candidates(toks, i)
    if c['E']['POS'] == 'verb' then if c['E']['FEATS']['form'] == 'base' then base = .true
  end
  if \base then return .nil
  /* "Do cats like looking at T.V.?" cut at a point (v0.86): nobody is told to */
  if toks[i] == 'do' then do
    np = self~parseNP(toks, i + 1)
    if np \== .nil then if np['NEXT'] <= n then do c over lex~candidates(toks, np['NEXT'])
      if c['E']['POS'] == 'verb' then if c['E']['FEATS']['form'] == 'base' then return .nil
    end
  end
  if \polite then if t~items = 1 then if wordpos(toks[i], 'make call try keep take give send check note see watch use start') = 0 then if lex~find(toks, i, 'noun adj prep det pron') \== .nil then return .nil
  if \polite then if self~isName(toks[i]) then return .nil
  return t~~appendAll(toks~section(i))

/* what is asked is not told: the propositions are SUPPOSED, asked */
::method narrateAsked
  expose unread
  use arg b, toks
  if toks~hasItem('if') then if toks[1] \== 'please' then if toks[1] \== 'let' then return .false
  if b[b~items] == '!' then b[b~items] = '.'
  if \self~readsWhole(b) then return .false
  un0 = unread~items
  np0 = self~order~items
  self~supposing = .true
  self~joinedLast = self~narrate(b)
  self~supposing = .false
  if unread~items > un0 then do
    do while unread~items > un0
      why = unread[unread~items]
      unread~delete(unread~items)
    end
    why = why~substr(why~pos('  [') + 0)~strip
    unread~append(self~join(toks, 1, toks~items) ' 'why)
    return .true
  end
  do k = np0 + 1 to self~order~items
    q = self~props[self~order[k]]
    q['SUPPOSED'] = 'asked'
    if toks~hasItem('let') then if toks~hasItem('know') then q['LETKNOW'] = 1
  end
  return .true

::method narrateIf
  expose unread
  use arg toks
  n = toks~items
  do while n > 0
    if wordpos(toks[n], '. ! ? ,') = 0 then leave
    n = n - 1
  end
  if n < 5 then return .false
  prem = .nil
  if toks[1] == 'if' then do k = 4 to n - 1
    if wordpos(toks[k], ', then') = 0 then iterate
    j = k + 1
    if toks[k] == ',' then if toks[j] == 'then' then j = j + 1
    if j > n then leave
    a = toks~section(2, k - 2)~~append('.')
    b = toks~section(j, n - j + 1)~~append('.')
    prem = self~joinTry(a, 0)
    if prem == .nil then iterate
    b2 = self~asked(b)
    ask = b2 \== .nil
    if ask then b = b2
    cons = self~joinTry(b, 0)
    if cons \== .nil then leave
    prem = .nil
  end
  else do k = 3 to n - 2
    if toks[k] \== 'if' then iterate
    if wordpos(toks[k - 1], 'as even only what') > 0 then return .false
    do m = 1 to k - 1
      if wordpos(toks[m], 'ask asked asks asking wonder wondered wonders wondering know knew knows see saw sees check checked checks tell told tells say said says decide decided sure doubt doubted find found learn learned remember remembered') > 0 then return .false
    end
    b = toks~section(1, k - 1)
    if b[b~items] == ',' then b = b~section(1, b~items - 1)
    b~append('.')
    a = toks~section(k + 1, n - k)~~append('.')
    prem = self~joinTry(a, 0)
    if prem == .nil then return .false
    /* "Please call me if you like bread" (v0.82) */
    b2 = self~asked(b)
    ask = b2 \== .nil
    if ask then b = b2
    cons = self~joinTry(b, 0)
    if cons == .nil then return .false
    leave
  end
  if prem == .nil then return .false
  if \var('ask') then ask = .false
  self~supposing = .true
  given = .Array~new
  np0 = self~order~items
  un0 = unread~items
  self~joinedLast = .nil
  do a over prem
    self~narrate(a)
  end
  do k = np0 + 1 to self~order~items
    self~props[self~order[k]]['SUPPOSED'] = 1
    given~append(self~order[k])
  end
  /* the premise parsed, but nobody fits its "it": then what follows is not
     told either, with or without a condition */
  if unread~items > un0 | given~items = 0 then do
    self~supposing = .false
    do while unread~items > un0
      why = unread[unread~items]
      unread~delete(unread~items)
    end
    unread~append(self~join(toks, 1, toks~items) '  [the condition is not read:' why']')
    return .true
  end
  np0 = self~order~items
  do b over cons
    self~joinedLast = self~narrate(b)
  end
  self~supposing = .false
  if given~items > 0 then do k = np0 + 1 to self~order~items
    self~props[self~order[k]]['GIVEN'] = given
    if ask then self~props[self~order[k]]['ASKED'] = 1
    if ask then if toks~hasItem('let') then if toks~hasItem('know') then self~props[self~order[k]]['LETKNOW'] = 1
  end
  return .true

/* v0.79: "After Tom ate, he ran", "Kim was at home when Tom arrived", "Kim
   slept because she was tired": two clauses, both told, and the second
   thing knows the first: LINK is the word, LINKED the propositions of the
   clause after it. "Before X" does not tell X ("caught the glass before it
   fell"), so X is supposed. Only a clause in the past is told by "when",
   "after", "once" and "while": "when it rains" is any time it rains. Both
   clauses must read whole or the sentence is left to be read as it was. */
::method narrateWhen
  expose unread lex byName
  use arg toks
  n = toks~items
  if n < 6 then return .false
  if toks[n] \== '.' then return .false
  n = n - 1
  words = 'after before when once while because until although though unless whenever'
  at = 0
  do k = 1 to n - 2
    if wordpos(toks[k], words) = 0 then iterate
    if self~whereNoun(toks, k) then return .false      /* "the day when Tom left" (v0.88) */
    if toks[k] == 'though' then if k = n | toks[k + 1] == ',' then iterate
    if wordpos(toks[k], 'though when until before after') > 0 then if k > 1 then if wordpos(toks[k - 1], 'as even from only ever since') > 0 then return .false
    if at > 0 then return .false      /* two of them: which hangs on which? */
    at = k
  end
  if at = 0 | at = 2 then return .false
  w = toks[at]
  ask = .false
  x = .nil
  if at = 1 then do k = 4 to n - 1
    if toks[k] \== ',' then iterate
    a = toks~section(2, k - 2)~~append('.')
    x = self~joinTry(a, 0)
    if x == .nil then iterate
    y = self~joinTry(toks~section(k + 1, n - k)~~append('.'), 0)
    if y \== .nil then leave
    x = .nil
  end
  else do
    if wordpos(toks[at - 1], 'just soon right shortly long only except not') > 0 then return .false
    do m = 1 to at - 1
      if wordpos(toks[m], 'ask asked asks asking wonder wondered wonders wondering know knew knows remember remembered forgot forget tell told tells say said says think thinks thought believe believed not never') > 0 then return .false
    end
    b = toks~section(1, at - 1)
    if b[b~items] == ',' then b = b~section(1, b~items - 1)
    b~append('.')
    a = toks~section(at + 1, n - at)~~append('.')
    x = self~joinTry(a, 0)
    if x \== .nil then do
      /* "Please call Tom before you leave" (v0.82) */
      b2 = self~asked(b)
      ask = b2 \== .nil
      if ask then b = b2
      y = self~joinTry(b, 0)
    end
    if x \== .nil then if y == .nil then x = .nil
  end
  if x == .nil then return .false
  if a[1]~right(3) == 'ing' then return .false      /* "after being treated": who was? */
  /* v0.82: "She is friendly when we see her": any time we do, so neither is
     told on its own. "They stay until they die": that they die is not told.
     "Kim runs unless it rains": neither is told. */
  loose = w == 'unless' | w == 'whenever' | ask
  if \loose then if wordpos(w, 'because although though') = 0 then do
    past = .false
    do k = 1 to a~items
      if lex~find(a, k, 'modal') \== .nil then if w \== 'until' then return .false
      do c over lex~candidates(a, k)
        if c['E']['POS'] == 'verb' then if c['E']['FEATS']['form'] == 'past' then past = .true
      end
      if wordpos(a[k], 'did had was were read put cut hit set let shut beat') > 0 then past = .true
    end
    if \past then if wordpos(w, 'when until before') = 0 then return .false
    if \past then loose = .true
  end
  /* what happened first is told first. After Y with "after X", an X about
     "he" or "she" would have nobody to mean before Y is told. */
  firstX = at = 1 | w == 'after' | w == 'once'
  if firstX then if at > 1 then if wordpos(a[1], 'i you we') = 0 then if lex~find(a, 1, 'pron') \== .nil then do
    /* "Tom ran after he ate" (v0.80): he is Tom, when Tom may be a he */
    s = self~parseNP(b, 1)
    if s == .nil then return .false
    if wordpos(s['KIND'], 'name def poss') = 0 | wordpos(a[1], 'he she it') = 0 then return .false
    if a[1] == 'it' then do
      if s['KIND'] == 'name' then return .false
      if s['CORE']['PLURAL'] then return .false
    end
    else do
      if s['KIND'] == 'name' then do
        if byName~hasIndex(s['LABEL']) then if wordpos(self~genderOf(byName[s['LABEL']]), word('f m', wordpos(a[1], 'he she'))) > 0 then return .false
      end
      else if \self~livingKind(s['CORE']['CONCEPT']) then return .false
    end
    a = b~section(1, s['NEXT'] - 1)~~appendAll(a~section(2))
    x = self~joinTry(a, 0)
    if x == .nil then return .false
  end
  un0 = unread~items
  self~joinedLast = .nil
  xs = .Array~new
  ys = .Array~new
  do part over .Array~of(firstX, \firstX)
    np0 = self~order~items
    if part then do
      if loose | w == 'before' then self~supposing = .true
      /* v0.102: "Tom thanked Ben because he had helped": what Ben did */
      if w == 'because' then if \firstX then if ys~items = 1 then self~reasonDoer = self~reasonFor(ys[1])
      do c over x
        self~narrate(c)
      end
      self~reasonDoer = ''
      self~supposing = .false
    end
    else do
      if loose then self~supposing = .true
      do c over y
        self~joinedLast = self~narrate(c)
      end
      self~supposing = .false
    end
    do k = np0 + 1 to self~order~items
      if part then do
        xs~append(self~order[k])
        if loose | w == 'before' then self~props[self~order[k]]['SUPPOSED'] = w
      end
      else do
        ys~append(self~order[k])
        if loose then do
          self~props[self~order[k]]['SUPPOSED'] = 'linked'
          if ask then self~props[self~order[k]]['ASKED'] = 1
        end
      end
    end
  end
  if xs~items > 0 then do pid over ys
    self~props[pid]['LINK'] = w
    self~props[pid]['LINKED'] = xs
  end
  return .true

/* v0.80: "Tom saw a site that charges money", "The dog that bit Kim ran",
   "Kim ate the apple which Tom picked": two statements about one thing. The
   thing is found or made by the first of them and handed to the second as
   itself (a held reference), not found again by its words. The clause after
   who, that or which has DESCRIBES, the entity it tells of.

   Left unread, because the clause or the rest would then be told and may be
   false: a first clause with not, never, no, a modal or a question ("I never
   met a hamster that didn't bite", "that would take somebody who had ..."),
   and a kind with no article ("likes people who are kind" is not "likes
   people"). "the dog that bit Kim" is the dog known to have bitten Kim, or
   else a dog not yet spoken of. */
::method narrateWhich
  expose unread lex ents props
  use arg toks
  n = toks~items
  if n < 5 then return .false
  if toks[n] \== '.' then return .false
  n = n - 1
  /* v0.84: "This is the food that Kim ate": the clause says which food. As
     two sentences it was "The food is the food". */
  if lex~find(toks, 1, 'pron') \== .nil | self~isName(toks[1]) then if wordpos(toks[2], 'is was are were') > 0 then if self~readsWhole(toks) then return .false
  k = 0
  do m = 2 to n - 1
    if wordpos(toks[m], 'who that which whose whom') = 0 then if \self~whereNoun(toks, m) then iterate
    if wordpos(toks[m], 'whose whom') > 0 | k > 0 then return .false
    k = m
  end
  if k < 3 then return .false
  /* the thing: the longest phrase that ends just before the word */
  np = .nil
  do h = 1 to k - 2
    if lex~find(toks, h, 'det num') == .nil then if wordpos(toks[h], 'my your our his her its their some') = 0 then iterate
    np = self~parseNP(toks, h)
    if np \== .nil then if np['NEXT'] = k then leave
    np = .nil
  end
  if np == .nil then return .false
  if \np~hasIndex('CORE') then return .false
  if np['CORE'] == .nil then return .false
  if wordpos(np['KIND'], 'indef def poss') = 0 then return .false
  do m = h to k - 1
    if wordpos(toks[m], "of 's , and any every each no all") > 0 then return .false
  end
  if np['CORE']['REMAINING'] == 1 then return .false
  if np['CORE']['PLURAL'] then if np['KIND'] == 'indef' then if wordpos(toks[h], 'some many several two three four five six seven eight nine ten') = 0 then if \datatype(toks[h], 'W') then return .false
  do m = 1 to h - 1
    if wordpos(toks[m], 'not never no if') > 0 then return .false
    if lex~find(toks, m, 'neg modal wh') \== .nil then return .false
  end
  /* "told the man that Kim ran" is no such clause; before a verb it always is */
  there = ''      /* v0.88: "the house where Tom lived": Tom lived in the house */
  if wordpos(toks[k], 'where when') > 0 then there = self~whereWord(toks[k], np['CORE']['CONCEPT'], toks[k - 1])
  if there == '' then if lex~find(toks, k + 1, 'verb aux modal') == .nil then if self~readsWhole(toks) then return .false
  head = toks~section(h, k - h)
  /* "ate the best cake she had tasted" is not "she tasted a best cake" (v0.84) */
  if self~singlesOut(head) then return .false
  /* where its clause ends: at the end, or where the rest goes on with a verb */
  told = .nil
  ends = .Array~new
  if h > 1 then ends~append(n)
  else do e = n - 1 to k + 1 by -1      /* "that liked milk ran": milk is no verb there */
    if lex~find(toks, e + 1, 'verb aux modal') \== .nil then ends~append(e)
  end
  do e over ends
    told = self~whichClause(toks~section(k + 1, e - k), head, there)
    if told == .nil then iterate
    rest = toks~section(1, k - 1)
    do m = e + 1 to n
      rest~append(toks[m])
    end
    rest~append('.')
    if h = 1 then do
      bad = .false
      do m = k to rest~items
        if wordpos(rest[m], 'not never') > 0 | lex~find(rest, m, 'neg modal') \== .nil then bad = .true
      end
      if bad & np['KIND'] \== 'def' then return .false
    end
    if self~readsWhole(rest) then leave
    told = .nil
  end
  if told == .nil then return .false
  cid = np['CORE']['CONCEPT']
  /* the dog already told of in those words, or a new one */
  id = ''
  if np['KIND'] == 'def' then do
    q = self~parseClause(told['T'], 'narrate')
    ev = q['EVENT']
    role = 'agent holder'
    if told['GAP'] == 'object' then role = 'patient'
    if told['GAP'] == 'there' then role = 'at time place'
    do pid over props~allIndexes
      p = props[pid]
      if p['EVENT'] \== ev | p['POL'] == '-' then iterate
      if p~hasIndex('SUPPOSED') then iterate
      do rn over role~subWords
        if \p['ROLES']~hasIndex(rn) then iterate
        v = p['ROLES'][rn]
        if \v~isA(.String) then iterate
        if v~pos('@') > 0 then v = v~substr(v~pos('@') + 1)
        if \ents~hasIndex(v) then iterate
        if ents[v]~concept \== cid | v == id then iterate
        if id \== '' then return .false      /* two that did it: which? */
        id = v
      end
    end
  end
  np0 = self~order~items
  un0 = unread~items
  self~joinedLast = .nil
  whichFirst = np['KIND'] == 'def'
  /* "went back to the house where he lived": he is in the first part (v0.88) */
  if there \== '' then if h > 1 then if lex~find(toks, k + 1, 'pron') \== .nil then if id == '' then whichFirst = .false
  a = rest
  b = told['T']
  if whichFirst then do
    a = told['T']
    b = rest
  end
  if id \== '' then a = self~heldFor(a, head, id)
  else if whichFirst then do
    /* "the dog that ...", none known: a dog comes into the story */
    a = a~section(1)
    at = self~seqAt(a, head)
    if np['CORE']['PLURAL'] then a[at] = 'some'
    else a[at] = 'a'
  end
  self~coming = whichFirst & id == '' & np['CORE']['PLURAL']
  p = self~narrate(a)
  self~coming = .false
  if unread~items > un0 | p == .nil then do
    do while unread~items > un0
      unread~delete(unread~items)
    end
    unread~append(self~join(toks, 1, toks~items) '  [unread words:' self~join(toks, k, n)']')
    return .true
  end
  if id == '' then id = self~thingOf(p, cid)
  if id == '' then do
    unread~append(self~join(toks, 1, toks~items) '  [unread words:' self~join(toks, k, n)']')
    return .true
  end
  mid = self~order~items
  self~joinedLast = self~narrate(self~heldFor(b, head, id))
  first1 = np0 + 1
  last1 = mid
  if \whichFirst then do
    first1 = mid + 1
    last1 = self~order~items
  end
  do m = first1 to last1
    self~props[self~order[m]]['DESCRIBES'] = id
  end
  return .true

/* v0.82: "The people at the bank were kind", "The dogs living in the house
   ran": the people who were at the bank were kind. Only where the sentence
   does not read as it is. */
::method narrateWhere
  expose lex unread
  use arg toks
  n = toks~items
  if n < 7 then return .false
  if toks[n] \== '.' then return .false
  if wordpos(toks[1], 'the my your our his her their some') = 0 & self~numAt(toks, 1) == '' then return .false
  do m = 2 to n - 1
    if wordpos(toks[m], 'who that which not never no if') > 0 then return .false
  end
  np = self~parseNP(toks, 1)
  if np == .nil then return .false
  if \np~hasIndex('CORE') then return .false
  if np['CORE'] == .nil then return .false
  k = np['NEXT']
  if k > n - 3 then return .false
  ing = .false
  if toks[k]~right(3) == 'ing' then if lex~find(toks, k, 'verb') \== .nil then ing = .true
  if \ing then if wordpos(toks[k], 'at in on near under inside behind from') = 0 then return .false
  if self~readsWhole(toks) then return .false
  /* the verb of the sentence says when */
  past = toks~hasItem('was') | toks~hasItem('were') | toks~hasItem('did')
  seen = past
  if \seen then do m = k + 2 to n - 1
    c = lex~find(toks, m, 'verb aux modal')
    if c == .nil then iterate
    seen = .true
    if wordpos(toks[m], 'was were had did') > 0 then past = .true
    else if c['E']['FEATS']~hasIndex('form') then if c['E']['FEATS']['form'] == 'past' then past = .true
    leave
  end
  if \seen then return .false
  be = word('is are was were', 1 + np['CORE']['PLURAL'] + 2 * past)
  t = toks~section(1, k - 1)~~append('that')~~append(be)~~appendAll(toks~section(k))
  un0 = unread~items
  np0 = self~order~items
  if \self~narrateWhich(t) then return .false
  if unread~items > un0 then if self~order~items = np0 then do
    do while unread~items > un0
      unread~delete(unread~items)
    end
    return .false
  end
  return .true

/* how many words before the first comma are only a way of starting; 0 */
::method opener
  use arg toks
  c = toks~index(',')
  if c == .nil then return 0
  if c < 2 | c > 5 | c > toks~items - 3 then return 0
  w = self~join(toks, 1, c - 1)
  if w == 'yeah' | w == 'yes' | w == 'thanks' | w == 'well' | w == 'so' | w == 'hence' | w == 'however' | w == 'sorry' | w == 'anyway' | w == 'basically' | w == 'personally' | w == 'otherwise' | w == 'therefore' | w == 'right' | w == 'also' | w == 'overall' then return c - 1
  /* v0.82 */
  if wordpos(w, 'hi hello ok okay oh hey first firstly second secondly third lastly finally honestly frankly sadly unfortunately fortunately luckily thankfully clearly obviously actually simply still yet then now again plus moreover furthermore meanwhile instead') > 0 then return c - 1
  if w == 'in short' | w == 'in fact' | w == 'of course' | w == 'in general' | w == 'oh my' | w == 'oh well' | w == 'no worries' | w == 'for example' | w == 'in addition' | w == 'most importantly' then return c - 1
  return 0

/* "The picture I described is good", "ate the apple Tom picked" (v0.80):
   that is left out. Only where the sentence does not read as it is. */
::method narrateBare
  expose lex
  use arg toks
  n = toks~items
  if n < 6 then return .false
  if toks[n] \== '.' | toks~hasItem('that') | toks~hasItem('who') | toks~hasItem('which') then return .false
  /* "it was the best food I have ever had" would be "the food was the food" */
  if wordpos(toks[1], 'it this these those') > 0 then if wordpos(toks[2], 'is was are were') > 0 then return .false
  do k = 3 to n - 2
    if wordpos(toks[k], 'i you we he she they') = 0 then if \self~isName(toks[k]) then iterate
    if lex~find(toks, k + 1, 'verb aux modal') == .nil then iterate
    if lex~find(toks, k - 1, 'noun') == .nil then iterate
    /* "The way Tom sings", "The day Tom left" (v0.89): he does not sing a way */
    if wordpos(toks[k - 1], 'way reason time times moment day night morning evening week month year') > 0 then return .false
    if self~readsWhole(toks) then return .false
    t = toks~section(1, k - 1)~~append('that')~~appendAll(toks~section(k))
    un = self~unread~items
    if \self~narrateWhich(t) then iterate
    return .true
  end
  return .false

/* the clause after who, that or which as a sentence of its own: T its
   tokens with the thing put back, GAP subject or object; .nil if none reads */
::method whichClause
  expose lex
  use arg c, head, there = ''
  d = .Directory~new
  if there \== '' then do
    if self~parseNP(c, 1) == .nil then return .nil
    if wordpos(c[c~items], 'in at on from to near by') > 0 then return .nil
    t = c~section(1)~~append(there)~~appendAll(head)~~append('.')
    if \self~readsWhole(t) then return .nil
    d['T'] = t
    d['GAP'] = 'there'
    return d
  end
  if lex~find(c, 1, 'verb aux modal neg adv') \== .nil then do
    t = head~section(1)~~appendAll(c)~~append('.')
    if self~readsWhole(t) then do
      d['T'] = t
      d['GAP'] = 'subject'
      return d
    end
  end
  if self~parseNP(c, 1) == .nil then return .nil
  t = c~section(1)~~appendAll(head)~~append('.')
  if \self~readsWhole(t) then return .nil
  d['T'] = t
  d['GAP'] = 'object'
  return d

/* where the tokens of head stand in t, or 0 */
::method seqAt
  use arg t, head
  do i = 1 to t~items - head~items + 1
    do j = 1 to head~items
      if t[i + j - 1] \== head[j] then iterate i
    end
    return i
  end
  return 0

/* t with the entity itself in place of the words of head */
::method heldFor
  use arg t, head, id
  at = self~seqAt(t, head)
  if at = 0 then return t
  self~heldRefs['qref'id] = self~join(head, 1, head~items)
  out = t~section(1, at - 1)~~append('qref'id)
  out~appendAll(t~section(at + head~items))
  return out

/* the one thing of concept cid that proposition p tells of; '' for none or
   several. "Kim is a man who ...": the man is Kim. */
::method thingOf
  expose ents
  use arg p, cid
  if p['ROLES']~hasIndex('kind') then if p['ROLES']['kind'] == cid then if p['ROLES']~hasIndex('holder') then return p['ROLES']['holder']
  id = ''
  do v over p['ROLES']~allItems
    if \v~isA(.String) then iterate
    if v~pos('@') > 0 then v = v~substr(v~pos('@') + 1)
    if \ents~hasIndex(v) then iterate
    if ents[v]~concept \== cid | v == id then iterate
    if id \== '' then return ''
    id = v
  end
  return id

/* v0.100: "So is Tom." "Tom is too." "Tom can too." say of Tom what the
   sentence before said of another: its words after "is" or "can" are said
   again of him. Only when that sentence was read whole, told it as so, and
   said nothing that could be another's ("his job", "not"). Gives the words to
   read and the proposition they come from, or .nil. */
::method carried
  expose props order lex
  use arg toks, de
  if self~supposing | self~asking \== .nil then return .nil
  pt = self~prevToks
  if \pt~isA(.Array) then return .nil
  if order~items = 0 | de < 3 then return .nil
  auxes = 'is was can could will would should must may might'
  subj = .Array~new
  if toks[1] == 'so' & wordpos(toks[2], auxes) > 0 then do
    aux = toks[2]
    do k = 3 to de
      subj~append(toks[k])
    end
  end
  else if toks[de] == 'too' & wordpos(toks[de - 1], auxes) > 0 then do
    aux = toks[de - 1]
    do k = 1 to de - 2
      subj~append(toks[k])
    end
  end
  else return .nil
  if subj~items < 1 | subj~items > 2 then return .nil
  if subj~items = 1 then do
    if wordpos(subj[1], 'he she') = 0 then if \self~isName(subj[1]) then return .nil
  end
  else if wordpos(subj[1], 'the a an') = 0 then return .nil
  q = props[order[order~items]]
  if q['ACT'] \== 'narrate' | q['POL'] == '-' | q~hasIndex('SUPPOSED') then return .nil
  qr = q['ROLES']
  if aux == 'is' | aux == 'was' then do
    be = lex~find(.Array~of('is'), 1, 'verb')
    if be == .nil then return .nil
    if q['EVENT'] \== be['E']['CONCEPT'] | \qr~hasIndex('holder') | qr~items < 2 then return .nil
    if q~hasIndex('MODAL') then if q['MODAL'] \== '' then return .nil
    fit = 'holder attr kind at'
    if qr~hasIndex('measure') then fit = 'holder amount counted measure'
    marks = 'is was'
  end
  else do
    if \q~hasIndex('MODAL') then return .nil
    if q['MODAL'] == '' then return .nil
    fit = 'agent to from at'
    marks = aux
  end
  do r over qr~allIndexes
    if wordpos(r, fit) = 0 then return .nil
  end
  words = pt
  if words[1] == 'so' then return .nil
  at = 0
  do k = 1 to words~items
    if wordpos(words[k], marks) > 0 then do
      at = k
      leave
    end
  end
  if at = 0 then return .nil
  tail = .Array~new
  do k = at + 1 to words~items
    w = words[k]
    if w == '.' | w == 'too' | w == 'also' then iterate
    if wordpos(w, "not never no he she it they him her his hers its their theirs my your our and but or , ; 's") > 0 then return .nil
    tail~append(w)
  end
  if tail~items = 0 then return .nil
  nt = subj~~append(aux)~~appendAll(tail)~~append('too')~~append('.')
  return .Array~of(nt, q['ID'])

/* v0.100: "Kim is ten." tells an age. Only of a name, he or she, and a whole
   number from 2 to 120 with nothing after it. */
::method aged
  expose lex
  use arg toks, de
  if de \= 3 | self~asking \== .nil then return .nil
  if toks~items > 3 then if toks[toks~items] \== '.' then return .nil
  if wordpos(toks[2], 'is was turned') = 0 then return .nil
  if wordpos(toks[1], 'he she') = 0 then if \self~isName(toks[1]) then return .nil
  parse value self~numAt(toks, 3) with v used .
  if v == '' | used \== 1 then return .nil
  if \datatype(v, 'W') then return .nil
  if v < 2 | v > 120 then return .nil
  verb = toks[2]
  if verb == 'turned' then verb = 'was'
  nt = .Array~of(toks[1], verb, toks[3], 'years', 'old', '.')
  self~lastWords = nt
  p = self~narrate(nt)
  if p == .nil then return p
  if toks[2] == 'turned' then do
    c = lex~find(.Array~of('became'), 1, 'verb')
    if c \== .nil then p['EVENT'] = c['E']['CONCEPT']
  end
  return p

::method narrate
  expose unread lex lastSubj ents
  use arg toks
  /* v0.95: "So did Tom." is "Tom did too."; "Tom did not." is the bare did,
     denied. Both go through asBefore: the deed is that of the statement
     before, on the same terms as "Tom did." */
  otoks = toks
  self~didNot = .false
  dn = toks~items
  de = dn
  if dn > 0 then if toks[dn] == '.' then de = dn - 1
  /* v0.111: "Kim fell, so she cried." is "Because Kim fell, she cried.", and
     "Kim was so tired that she slept." the same of being so tired */
  if \self~supposing then do
    nt = self~soBecause(toks, de)
    if nt \== .nil then toks = nt
    if nt \== .nil then do
      dn = toks~items
      de = dn - 1
    end
  end
  /* v0.100: "Kim left, and so did Tom." is two statements */
  if de >= 6 & \self~supposing then do k = 2 to de - 3
    if toks[k] \== ',' | toks[k + 1] \== 'and' | toks[k + 2] \== 'so' then iterate
    if wordpos(toks[k + 3], 'did does do is was can could will would') = 0 then iterate
    if de - k - 3 < 1 | de - k - 3 > 2 then iterate
    a = toks~section(1, k - 1)~~append('.')
    if \self~readsWhole(a) then leave
    o0 = self~order~items
    self~narrate(a)
    if self~order~items > o0 then self~prevToks = a
    else self~prevToks = .nil
    b = toks~section(k + 2, de - k - 1)~~append('.')
    return self~narrate(b)
  end
  if de < dn & \self~supposing then do
    two = self~pairedDoings(toks, de)
    if two \== .nil then do
      ok = .true
      if two~items > 1 then do s over two
        if ok then ok = self~readsWhole(s)
      end
      if ok then do
        r = .nil
        do s over two
          r = self~narrate(s)
        end
        if r \== .nil then r['OTHERWORDS'] = 'neither nor both not only but also as well'
        return r
      end
    end
  end
  c = self~carried(toks, de)
  if c \== .nil then do
    self~lastWords = c[1]
    p = self~narrate(c[1])
    if p \== .nil then p['ASBEFORE'] = c[2]
    return p
  end
  p = self~aged(toks, de)
  if p \== .nil then return p
  simple = (de <= 6)
  do k = 1 to de
    if wordpos(toks[k], ', ; : but and or because when if while that who which') > 0 then simple = .false
  end
  if de >= 3 & simple then do
    if toks[1] == 'so' & wordpos(toks[2], 'did does do') > 0 then do
      nt = .Array~new
      do k = 3 to de
        nt~append(toks[k])
      end
      nt~append(toks[2])
      nt~append('too')
      if de < dn then nt~append('.')
      toks = nt
    end
    else if toks[de] == 'not' & wordpos(toks[de - 1], 'did does do') > 0 then do
      nt = .Array~new
      do k = 1 to de - 1
        nt~append(toks[k])
      end
      if de < dn then nt~append('.')
      toks = nt
      self~didNot = .true
    end
  end
  /* v0.76: "If Kim ate two acorns." on its own supposes; it does not tell.
     The clause is read, marked supposed, and changes nothing in the world
     and no count. "If ..., ..." with a second clause is not read here. */
  if toks~items > 3 then if toks[1] == 'if' then if \self~supposing then do
    whole = .true
    do k = 2 to toks~items
      if wordpos(toks[k], ', then ;') > 0 then whole = .false
    end
    if whole then do
      np0 = self~order~items
      un0 = unread~items
      self~supposing = .true
      p = self~narrate(toks~section(2))
      self~supposing = .false
      do k = np0 + 1 to self~order~items
        self~props[self~order[k]]['SUPPOSED'] = 1
      end
      do k = un0 + 1 to unread~items
        unread[k] = 'if' unread[k]
      end
      return p
    end
  end
  /* v0.86: "Did Kim leave?", "What did Kim open?" */
  if self~asking == .nil then if \self~supposing then if toks~items > 2 then if toks[toks~items] == '?' then do
    q = self~question(toks, 'narrate')
    if q \== .nil then return self~narrateQuestion(q, toks)
    /* "So what happened?", "And do you like it?" */
    if wordpos(toks[1], 'so and but or also well now then') > 0 then do
      k = 2
      if toks[2] == ',' then k = 3
      q = .nil
      if toks~items - k > 1 then q = self~question(toks~section(k), 'narrate')
      if q \== .nil then do
        r = self~narrateQuestion(q, toks)
        if r \== .nil then self~passedOver(r, toks, 1, 1)
        return r
      end
    end
    half = toks[1] == 'if'
    if \half then if toks[2] == 'if' then half = wordpos(toks[1], 'and but or so') > 0
    if \half & \toks~hasItem('anyone') & \toks~hasItem('anybody') & \toks~hasItem('everyone') & \toks~hasItem('everybody') then do
      /* "Kim left?" is asked, not told */
      q = .Directory~new
      q['WORDS'] = ''
      q['ASKS'] = 'whether'
      q['GAP'] = ''
      q['DECL'] = 1
      q['STMT'] = toks~section(1, toks~items - 1)~~append('.')
      if wordpos(toks[1], 'who whom whose what which where when why how do does did can could will would shall should may might must is are was were am has have had') = 0 then if self~questionReads(q, 'narrate') then return self~narrateQuestion(q, toks)
      unread~append(self~join(toks, 1, toks~items))
      return .nil
    end
  end
  /* "Everyone was happy" (v0.81): every person was */
  at = toks~index('everyone')
  if at == .nil then at = toks~index('everybody')
  if at \== .nil then if at < toks~items then if wordpos(toks[at + 1], "'s else") = 0 then return self~narrate(toks~section(1, at - 1)~~append('every')~~append('person')~~appendAll(toks~section(at + 1)))
  /* v0.81: "Please call Tom", "Let me know if ..." */
  if \self~supposing then do
    b = self~asked(toks)
    if b \== .nil then if self~narrateAsked(b, toks) then return self~joinedLast
  end
  /* "There are other dogs also" (v0.81) */
  n = toks~items
  asWell = .false
  if n > 5 then if toks[n] == '.' then asWell = toks[n - 2] == 'as' & toks[n - 1] == 'well'      /* never "as a well" */
  if n > 4 then if toks[n] == '.' then if asWell | (wordpos(toks[n - 1], 'also too though anyway either') > 0 & \self~readsWhole(toks)) then do
    e = n - 2
    if asWell then e = n - 3
    if toks[e] == ',' then e = e - 1
    un0 = unread~items
    r = self~narrate(toks~section(1, e)~~append('.'))
    if r \== .nil then self~passedOver(r, toks, n - 1 - asWell, 1 + asWell, 'last')
    else if unread~items > un0 then unread[unread~items] = self~join(toks, 1, n) unread[unread~items]~substr(max(1, unread[unread~items]~pos('  [')))
    return r
  end
  /* "Perhaps the dog was sad": it may have been; that is not told */
  if \self~supposing then if n > 3 then if wordpos(toks[1], 'perhaps maybe') > 0 then do
    np0 = self~order~items
    self~supposing = .true
    b = toks~section(2)
    if b[1] == ',' then b = b~section(2)
    r = self~narrate(b)
    self~supposing = .false
    do k = np0 + 1 to self~order~items
      self~props[self~order[k]]['SUPPOSED'] = 'perhaps'
      self~props[self~order[k]]['HEDGE'] = toks[1]
    end
    return r
  end
  /* "Tom is probably sad", "he reportedly ran" (v0.81): not told as so */
  if \self~supposing then if n > 3 then do hk = 1 to n - 1
    if wordpos(toks[hk], 'probably possibly reportedly supposedly allegedly apparently presumably') = 0 then iterate
    b = toks~section(1, hk - 1)~~appendAll(toks~section(hk + 1))
    if b[1] == ',' then b = b~section(2)
    if \self~readsWhole(b) then leave
    np0 = self~order~items
    self~supposing = .true
    r = self~narrate(b)
    self~supposing = .false
    do k = np0 + 1 to self~order~items
      self~props[self~order[k]]['SUPPOSED'] = 'perhaps'
      self~props[self~order[k]]['HEDGE'] = toks[hk]
    end
    return r
  end
  /* "Kim almost fell", "Kim hardly slept" (v0.90): it is not told that she
     did. The word stays where it was said. */
  if \self~supposing then if n > 3 then do hk = 2 to n - 2
    /* "does not always eat bread" is not that she does not */
    notAll = .false
    if toks[hk - 1] == 'not' then notAll = wordpos(toks[hk], 'always often usually necessarily entirely completely fully quite exactly') > 0
    if \notAll then if wordpos(toks[hk], 'almost nearly hardly barely scarcely practically virtually') = 0 then iterate
    if self~numAt(toks, hk + 1) \== '' then iterate      /* "nearly two apples" */
    if wordpos(toks[hk + 1], 'a an as') > 0 then iterate
    if self~quantifierAt(toks, hk + 1) then do
      unread~append(self~join(toks, 1, n) '  [unread words:' toks[hk] toks[hk + 1]']')
      return .nil
    end
    if \self~readsWhole(toks) then leave
    np0 = self~order~items
    self~supposing = .true
    r = self~narrate(toks)
    self~supposing = .false
    do k = np0 + 1 to self~order~items
      self~props[self~order[k]]['SUPPOSED'] = 'notquite'
      self~props[self~order[k]]['NOTQUITE'] = word('- not', 1 + notAll)~strip('L', '-') toks[hk]
      self~props[self~order[k]]['NOTQUITE'] = self~props[self~order[k]]['NOTQUITE']~strip
    end
    return r
  end
  /* "Kim left, Tom said" (v0.90) is what Tom said, and not told */
  if \self~supposing then if n > 5 then if toks[n] == '.' then do
    k = n - 1
    do while k > 2 & toks[k] \== ','
      k = k - 1
    end
    sv = .nil
    if k > 2 then if n - k > 2 then if n - k < 7 then sv = lex~find(toks, n - 1, 'verb')
    if sv \== .nil then if self~inClass(sv['E']['CONCEPT'], '*clausal') then if wordpos(toks[1], 'if when after before because although though as since while unless until') = 0 then do
      who = self~parseNP(toks, k + 1)
      if who \== .nil then if who['NEXT'] = n - 1 then do
        b = toks~section(k + 1, n - 1 - k)~~append('that')~~appendAll(toks~section(1, k - 1))~~append('.')
        if self~readsWhole(b) then return self~narrate(b)
        unread~append(self~join(toks, 1, n) '  [unread words:' self~join(toks, k, n - 1)']')
        return .nil
      end
    end
  end
  /* "Good to hear from you" (v0.81): nobody is said to hear */
  if n > 3 then if toks[2] == 'to' then if lex~find(toks, 1, 'adj') \== .nil then if lex~find(toks, 3, 'verb') \== .nil then if \self~isName(toks[1]) then do
    unread~append(self~join(toks, 1, n))
    return .nil
  end
  /* "But in my view ...", "Then the dog slept" */
  if \self~supposing then if toks~items > 3 then if wordpos(toks[1], 'but and so or') > 0 then if toks[2] \== ',' then if \self~readsWhole(toks) then do
    un0 = unread~items
    r = self~narrate(toks~section(2))
    if r \== .nil then self~passedOver(r, toks, 1, 1)
    if unread~items > un0 then unread[un0 + 1] = toks[1] unread[un0 + 1]
    return r
  end
  if \self~supposing then if toks~hasItem('if') then if self~narrateIf(toks) then return self~joinedLast
  /* v0.80: "Kim left two years ago" is when, not for two years */
  at = toks~index('ago')
  if at \== .nil then if at > 2 then do
    b = at - 1
    do while b > 2
      if lex~find(toks, b - 1, 'num det') == .nil then if wordpos(toks[b - 1], 'a an few many several some about over nearly almost') = 0 then leave
      b = b - 1
    end
    un0 = unread~items
    r = self~narrate(toks~section(1, b - 1)~~appendAll(toks~section(at + 1)))
    if r \== .nil then do
      self~passedOver(r, toks, b, at - b + 1)
      r['AGO'] = self~join(toks, b, at)
    end
    else if unread~items > un0 then unread[unread~items] = self~join(toks, 1, toks~items) '  [unread words:' self~join(toks, b, at)']'
    return r
  end
  /* "Kim bought a red one", "wrote another one", "The other is white"
     (v0.117): of the kind the text has just spoken of */
  ow = self~otherOne(toks)
  if ow \== .nil then do
    un0 = unread~items
    r = self~narrate(ow['TOKS'])
    if r \== .nil then r['OTHERWORDS'] = ow['OTHER']
    else if unread~items > un0 then unread[unread~items] = self~join(toks, 1, toks~items)
    return r
  end
  /* "has a pony called Star", "The cat is called Snow" (v0.121): a name, for
     all that it is a word too */
  do k = 2 to toks~items - 1
    if wordpos(toks[k], 'called named') = 0 then iterate
    nw = toks[k + 1]
    if k + 2 <= toks~items then if wordpos(toks[k + 2], '. , ! and') = 0 then iterate
    if self~isName(nw) then iterate
    if \self~capSeen~hasIndex(nw) then iterate
    if \datatype(nw, 'M') then iterate
    self~castNames[nw] = 1
  end
  /* "visits him on Sundays": every Sunday, and nobody called Sundays (v0.119) */
  do k = 1 to toks~items - 1
    if k = 2 then iterate
    if toks[k] \== 'on' then iterate
    at = wordpos(toks[k + 1], 'mondays tuesdays wednesdays thursdays fridays saturdays sundays')
    if at = 0 then iterate
    un0 = unread~items
    day = word('monday tuesday wednesday thursday friday saturday sunday', at)
    no = .false
    do nw over .Array~of('not', 'never', 'no', 'nobody', 'none')
      if toks~hasItem(nw) then no = .true
    end
    if k = 1 then do      /* "On Mondays she visits her gran" */
      ft = toks~section(3)
      if ft~items > 0 then if ft[1] == ',' then ft = ft~section(2)
      fs = .Array~new
      if ft~items > 0 then if wordpos(ft[ft~items], '. !') > 0 then do
        fs = .Array~of(ft[ft~items])
        ft = ft~section(1, ft~items - 1)
      end
      if ft~items < 2 then leave
      ft = ft~~appendAll(.Array~of(word('every on', 1 + no), day))~~appendAll(fs)
    end
    /* "does not work on Mondays" is not "not every Monday" */
    else ft = toks~section(1, k - 1)~~append(word('every on', 1 + no))~~append(day)~~appendAll(toks~section(k + 2))
    r = self~narrate(ft)
    if r \== .nil then do
      r['OTHERWORDS'] = 'on' toks[k + 1]
      capDay = day~left(1)~upper||day~substr(2)
      if no then r['SAYAS'] = .Array~of('on' capDay, 'on' capDay's')
    end
    else if unread~items > un0 then unread[unread~items] = self~join(toks, 1, toks~items)
    return r
  end
  /* "at the heart of the greenhouse" is in the middle of it (v0.117), and
     not its organ */
  do k = 3 to toks~items - 2
    if toks[k] \== 'heart' then iterate
    if toks[k + 1] \== 'of' | toks[k - 1] \== 'the' | wordpos(toks[k - 2], 'at in') = 0 then iterate
    un0 = unread~items
    r = self~narrate(toks~section(1, k - 1)~~append('middle')~~appendAll(toks~section(k + 1)))
    if r \== .nil then do
      w = lex~label('N/'lex~find(.Array~of('middle'), 1, 'noun')['E']['CONCEPT']'/sg')
      r['SAYAS'] = .Array~of('the' w 'of', 'the heart of')
      r['OTHERWORDS'] = 'heart middle'
    end
    else if unread~items > un0 then unread[unread~items] = self~join(toks, 1, toks~items)
    return r
  end
  /* "left two days later" is after two days (v0.116) */
  n = toks~items - (wordpos(toks[toks~items], '. !') > 0)
  if n > 4 then if toks[n] == 'later' then if wordpos(toks[n - 1], 'second seconds minute minutes hour hours day days week weeks month months year years') > 0 then do
    b = 0
    if wordpos(toks[n - 2], 'a an') > 0 then b = n - 2
    else do k = n - 2 to 2 by -1 until b > 0
      if self~numAt(toks, k) \== '' then if k + word(self~numAt(toks, k), 2) = n - 1 then b = k
    end
    if b > 2 then if toks[b - 1] \== 'after' then do
      un0 = unread~items
      said = self~join(toks, b, n - 1)
      r = self~narrate(toks~section(1, b - 1)~~append('after')~~appendAll(toks~section(b, n - b))~~appendAll(toks~section(n + 1)))
      if r \== .nil then r['SAYAS'] = .Array~of('after' said, said 'later')
      else if unread~items > un0 then unread[unread~items] = self~join(toks, 1, toks~items) '  [unread words:' said 'later]'
      return r
    end
  end
  /* "Yeah, the dog is sad", "In short, ..." (v0.80) */
  cut = self~opener(toks)
  if cut > 0 then do
    un0 = unread~items
    r = self~narrate(toks~section(cut + 2))
    if r \== .nil then self~passedOver(r, toks, 1, cut, word('none mid', 1 + (cut = 1 & toks[1]~right(2) == 'ly')))
    else if unread~items > un0 then unread[unread~items] = self~join(toks, 1, cut + 1) unread[unread~items]
    return r
  end
  if \self~supposing then if self~narrateWhen(toks) then return self~joinedLast
  if \self~supposing then if self~narrateBare(toks) then return self~joinedLast
  if \self~supposing then if self~narrateWhere(toks) then return self~joinedLast
  /* v0.110: "the man with the hat" is the man who had it */
  if \self~supposing then toks = self~withHad(toks)
  if \self~supposing then if toks~hasItem('that') | toks~hasItem('who') | toks~hasItem('which') | toks~hasItem('where') | toks~hasItem('when') then if self~narrateWhich(toks) then return self~joinedLast
  keepPatient = self~lastPatient
  self~lastPatient = ''
  /* "closed his eyes and rested his paws": two clauses, one subject */
  firstV = 0
  do k = 1 to toks~items
    /* "In the middle sat ...": a word after the or a is not the verb (v0.39) */
    afterArt = .false
    if k > 1 then if wordpos(toks[k - 1], 'the a an') > 0 then afterArt = .true
    /* "this place is clean and ...": place is no verb there (v0.79) */
    if k > 1 then if k < toks~items then if wordpos(toks[k - 1], 'this that these those my your our his its their every each') > 0 then if lex~find(toks, k, 'noun') \== .nil then if lex~find(toks, k + 1, 'verb aux modal') \== .nil then afterArt = .true
    /* "The old man sat down and ...": man can be a verb (v0.113) */
    if k > 2 then if k < toks~items then if firstV = 0 then if lex~find(toks, k - 1, 'adj') \== .nil then if lex~find(toks, k, 'noun') \== .nil then do c over lex~candidates(toks, k + 1)
      if c['E']['POS'] == 'verb' then if wordpos(c['E']['FEATS']['form'], 'past pres3') > 0 | wordpos(toks[k + 1], self~unchanging) > 0 then afterArt = .true
    end
    if firstV = 0 then if \afterArt then if lex~find(toks, k, 'verb') \== .nil then firstV = k
    v2 = .nil
    /* "announced that the missile had failed and spiraled": an "and" after
       that, until, which ... joins inside that clause (v0.41) */
    if firstV > 0 then if k > firstV then if wordpos(toks[k], 'that which who until when whenever because if unless while whereas although though after before since where whereupon') > 0 then leave
    if toks[k] == 'and' then if firstV > 0 then if k > firstV then v2 = lex~find(toks, k + 1, 'verb')
    /* "ate, drank and slept" (v0.113): the comma joins as the and does */
    if toks[k] == ',' then if firstV > 0 then if k > firstV then if self~oneOfDoings(toks, k, firstV) then v2 = lex~find(toks, k + 1, 'verb')
    /* bread and milk: "milk" can be a verb, but not one in the same tense as "wanted" */
    if v2 \== .nil then do
      v1 = lex~find(toks, firstV, 'verb')
      if v1['E']['FEATS']['form'] \== v2['E']['FEATS']['form'] then if \(v1['E']['FEATS']['form'] == 'base' & wordpos(toks[k + 1], self~unchanging) > 0) then if \self~sameTense(toks, firstV, k + 1) then v2 = .nil      /* "review and let me know" */
      /* "nothing to do with poverty and despair" (v0.80): a noun after a noun,
         at the end */
      if v2 \== .nil then if self~nounPair(toks, k) then v2 = .nil
      /* v0.62: after a copula or a linking verb, a word after "and" that
         can be an adjective is the copula's second attribute, which the
         copula reads itself ("cool and wet"): "Tom was happy and tired"
         was read "Tom tired" ("tired" as the past of "tire") */
      if v2 \== .nil then if lex~find(toks, k + 1, 'adj') \== .nil then do
        isLink = v1['E']['FEATS']~hasIndex('cop')
        if \isLink then isLink = self~inClass(v1['E']['CONCEPT'], '*linking')
        if isLink then v2 = .nil
      end
    end
    if v2 \== .nil then do
      a = toks~section(1, k - 1)~~append('.')
      b = self~sameAgain(toks~section(1, firstV - 1))
      do m = k + 1 to toks~items
        b~append(toks[m])
      end
      self~narrate(a)
      return self~narrate(b)
    end
  end
  self~lastPatient = keepPatient
  /* "Kim likes tea but not coffee.", "... tea, not coffee." (v0.113) */
  if firstV > 1 then if \self~supposing then do k = firstV + 1 to toks~items - 2
    if wordpos(toks[k], 'but ,') = 0 | toks[k + 1] \== 'not' then iterate
    a = toks~section(1, k - 1)~~append('.')
    np = self~parseNP(toks, k + 2)
    if np == .nil then leave
    if np['NEXT'] \= toks~items then leave
    if lex~find(toks, firstV, 'aux modal') \== .nil then leave
    v1 = lex~find(toks, firstV, 'verb')
    bw = lex~label('V/'v1['E']['CONCEPT']'/base')
    if bw == '' | v1['E']['FEATS']~hasIndex('cop') then leave
    if \self~readsWhole(a) then leave
    aux = word('did does do', 1 + wordpos(v1['E']['FEATS']['form'], 'pres3 base'))
    b = self~sameAgain(toks~section(1, firstV - 1))~~append(aux)~~append('not')~~append(bw)~~appendAll(toks~section(k + 2))
    if \self~readsWhole(b) then leave
    self~narrate(a)
    return self~narrate(b)
  end
  /* a bare number list: "One, two, three." -- the count itself, spoken
     after a count statement. Attach it to that statement and read it. */
  nums = self~numberList(toks)
  if nums \== .nil then do
    p = self~countList(nums)
    if p \== .nil then return p
  end
  /* a sentence that is not read leaves no subject behind from the failed
     parse ("the Hunt" in "In the 1984 Tom Clancy thriller, The Hunt for Red
     October ..."); only salvageNames may name one (v0.41) */
  keepSubj = lastSubj
  /* nor any mention from the failed parse (v0.45): "they got their hands
     on the T42" unread left "the hands" for the next "they" */
  keepM = self~mentions~items
  keepP = self~nextP
  bpK = self~bareParticiple(toks)
  if bpK > 0 then p = .nil
  else p = self~parseClause(toks, 'narrate')
  /* v0.79: what cannot be the whole of the sentence is not told as if it
     were: "One night was" of "was too much", "had" with nothing had, half of
     "Even though you are late", a question out of a statement */
  if p \== .nil then if p['NOTE'] == '' then p['NOTE'] = self~halfRead(p, toks)
  if p \== .nil then if p['NOTE'] == '' then if self~asking \== .nil then if \self~takeGap(p, self~asking) then p['NOTE'] = 'a question the reader cannot take apart'
  if p == .nil then do
    self~lastPatient = ''
    lastSubj = keepSubj
    self~dropMentions(keepM)
    if self~narrateJoined(toks) then return self~joinedLast
    r = self~narrateSplit(toks)
    if r \== 0 then return r
    if bpK > 0 then unread~append(self~join(toks, 1, toks~items) '  [participle with no auxiliary: 'toks[bpK]'; not read as a finite verb]')
    else unread~append(self~join(toks, 1, toks~items))
    self~salvageNames(toks)
    return .nil
  end
  /* words left unread in a clause inside this one leave it unread too: "seems
     to know that they are food" was told as "seems to know that" (v0.81) */
  if p['NOTE'] == '' then do r over p['ROLES']~allIndexes
    v = p['ROLES'][r]
    if \v~isA(.Directory) then iterate
    if v~hasIndex('ROLES') then if v['NOTE']~isA(.String) then if v['NOTE'] \== '' then p['NOTE'] = v['NOTE']
  end
  if p['NOTE'] \== '' then do
    lastSubj = keepSubj
    self~dropMentions(keepM)
    /* "A crab carried a key and a crab carried a jar" (v0.55): two clauses,
       each with its own subject. Only a sentence that stopped at such an
       "and" is cut there; one that reads whole is left whole. */
    k = self~clauseAnd(toks, p['NOTE'])
    if k > 0 then do
      a = toks~section(1, k - 1)~~append('.')
      b = toks~section(k + 1)
      self~narrate(a)
      return self~narrate(b)
    end
    /* "The blue jar slipped and rolled under a flowerpot" (v0.57): a clause
       that stopped at "and" and a verb of the same tense as the clause's
       own; the second verb shares the subject the parser found */
    sp = self~verbAnd(toks, p)
    if sp \== .nil then do
      self~narrate(sp[1])
      return self~narrate(sp[2])
    end
    /* "Barnaby thought, sniffing the cool autumn air" (v0.57): a clause
       followed by a comma and a phrase on an -ing verb is read without the
       phrase, which is kept as unread with that reason */
    if self~narrateJoined(toks) then return self~joinedLast
    c = self~freeAdjunct(toks, p['NOTE'])
    if c > 0 then do
      r = self~narrate(toks~section(1, c - 1)~~append('.'))
      unread~append(self~join(toks, 1, toks~items) '  [unread adjunct:' self~join(toks, c, toks~items - 1)'; the clause before it is read]')
      return r
    end
    r = self~narrateSplit(toks)
    if r \== 0 then return r
    unread~append(self~join(toks, 1, toks~items) '  ['p['NOTE']']')
    self~salvageNames(toks)
    return .nil
  end
  ctx = .Directory~new
  /* v0.79: "I" in a text is whoever wrote it, "you" whoever reads it. In
     speech they are the speaker and the one spoken to, as before. */
  ctx['SPEAKER'] = ''
  ctx['ADDRESSEE'] = ''
  ctx['WRITTEN'] = 1
  self~missRef = ''
  self~resolveProp(p, ctx)
  if self~missRef == '' then self~asBefore(p)      /* "Then Tom did." (v0.94) */
  if self~didNot then if self~missRef == '' then do
    if p~hasIndex('ASBEFORE') then p['POL'] = '-'
    else self~missRef = '="did not" denies a deed told before, and no statement before tells of one'
  end
  /* v0.85: a thing the reader could not find is not "[someone]" */
  if self~missRef == '' then do rl over p['ROLES']~allIndexes
    if wordpos(rl, 'content attr kind') > 0 then iterate
    if p['ROLES'][rl]~isA(.String) then if p['ROLES'][rl] == '' then self~missRef = 'the' rl
  end
  if self~missRef \== '' then do
    self~lastPatient = ''
    lastSubj = keepSubj
    self~dropMentions(keepM)
    /* the clauses inside a sentence that is refused go with it (v0.79) */
    do while self~nextP > keepP
      self~props~remove('P'||self~nextP~right(max(2, self~nextP~length), '0'))
      self~nextP = self~nextP - 1
    end
    if self~missRef~left(1) == '=' then unread~append(self~join(otoks, 1, otoks~items) '  ['self~missRef~substr(2)']')
    else if self~sharedName(self~missRef) then unread~append(self~join(toks, 1, toks~items) '  [more than one "'self~missRef'"]')
    else unread~append(self~join(toks, 1, toks~items) '  [no one for "'self~missRef'" to refer to]')
    self~salvageNames(toks)
    return .nil
  end
  self~lastKinds = ''
  ks = self~doerOf(p)
  if ks~isA(.String) then if ks~pos('KINDS:') = 1 then self~lastKinds = ks
  if self~isPresent(p, toks) then p['PRESENT'] = 1
  /* v0.103: "Kim had a shower" washed; "Kim has a shower" owns one, unless a
     time is said ("every day") */
  if p~hasIndex('WASHUNDO') then if p~hasIndex('PRESENT') then self~unwash(p)
  /* the text's own "are": "the fries are cold"; and "the rest are boys" is
     several boys, "you are an idiot" one idiot */
  if p~hasIndex('PRESENT') then if toks~hasItem('are') then if \p['ROLES']~hasIndex('content') | p['ROLES']~hasIndex('holder') then do
    p['ARE'] = 1
    at = toks~index('are')
    if at < toks~items then if p['ROLES']~hasIndex('kind') then if wordpos(toks[at + 1], 'a an not') = 0 then p['KINDPL'] = 1
  end
  /* the words as read, for people checking a premise; never reasoned on */
  if \p~hasIndex('TEXT') then p['TEXT'] = self~join(toks, 1, toks~items)
  if self~voiceTier == 'DOCUMENTARY' then do
    p['TIER'] = 'DOCUMENTARY'
    p['SECTION'] = self~scene
  end
  self~store(p)
  /* "Kim wants tea or milk" (v0.82): that she wants tea is not told */
  isChoice = p~hasIndex('ATTROR')
  do cv over p['ROLES']~allItems
    if cv~isA(.String) then do cw over cv~translate(' ', '@')~subWords
      if ents~hasIndex(cw) then if ents[cw]~choice == 1 then isChoice = .true
    end
  end
  if isChoice then do
    p['CHOICE'] = 1
    if \p~hasIndex('SUPPOSED') then p['SUPPOSED'] = 'choice'
  end
  if p~hasIndex('ASKED?') then do
    p['ACT'] = 'ask'
    p['SUPPOSED'] = 'asked'
  end
  if p['ACT'] == 'narrate' then if \self~supposing then if \isChoice then self~apply(p)
  self~unreadThen = unread~items
  lastSubj = ''
  /* "that" can only point at what the previous sentence handled */
  self~lastPatient = ''
  if p['ROLES']['patient']~isA(.String) then self~lastPatient = p['ROLES']['patient']
  if p['ROLES']~hasIndex('agent') then lastSubj = p['ROLES']['agent']
  if p['ROLES']~hasIndex('holder') then lastSubj = p['ROLES']['holder']
  /* the last two different people who were subjects, for "they" */
  if lastSubj~isA(.String) then do
    sp = self~speakerOf(lastSubj)
    if sp \== '' then if ents[sp]~person \== '' then sp = ''
    if sp \== '' then if ents[sp]~members == '' then do
      h = self~subjHist
      k = wordpos(sp, h)
      if k > 0 then h = delword(h, k, 1)
      self~subjHist = subword((h sp)~strip, max(1, words((h sp)~strip) - 1))
    end
  end
  return p

/* v0.86: a question, taken back to the statement it asks about.
     Did Kim open the door?      Kim did open the door.
     Who opened the door?        [the thing] opened the door.
     What did Kim open?          Kim did open [the thing].
     Where is Kim?               Kim is [here].
   STMT the statement, WORDS what stands in front of the question ("" for a
   yes or no), ASKS what is asked for, GAP the phrase put in for it. The
   statement has to read whole, with the gap in it, or there is no question
   and .nil comes back. Nothing in it is told. */
::method question
  expose lex
  use arg toks, act
  n = toks~items - 1
  if n < 2 then return .nil
  do k = 1 to n
    /* one clause only */
    if wordpos(toks[k], ', ; : .') > 0 then return .nil
    if k > 1 then if k < n then if wordpos(toks[k], 'and or but') > 0 then if lex~find(toks, k + 1, 'verb aux modal pron') \== .nil then if \self~isName(toks[k + 1]) then if \self~nounPair(toks, k) then return .nil
  end
  auxes = 'do does did can could will would shall should may might must is are was were am has have had'
  q = .Directory~new
  q['WORDS'] = ''
  q['ASKS'] = 'whether'
  q['GAP'] = ''
  w = self~whPhrase(toks, n, q)
  if w == .nil then return .nil
  i = w + 1
  if i > n then return .nil
  thing = .Array~of('the', 'thing')
  if q~hasIndex('OFPL') then thing = .Array~of('the', 'items')
  if w > 0 then if wordpos(toks[i], auxes) = 0 then do
    /* "Who opened the door?" */
    if \q~hasIndex('NP') then return .nil
    q['STMT'] = thing~~appendAll(toks~section(i, n - i + 1))~~append('.')
    q['GAP'] = 'thing'
    if self~questionReads(q, act) then return q
    return .nil
  end
  if wordpos(toks[i], auxes) = 0 then return .nil
  a = toks[i]
  neg = .false
  s = i + 1
  if s <= n then if toks[s] == 'not' then do
    neg = .true
    s = s + 1
  end
  if s > n then return .nil
  if toks[s] == 'there' then subjEnd = s + 1
  else do
    np = self~parseNP(toks, s)
    subjEnd = 0
    if np \== .nil then subjEnd = np['NEXT']
    /* "How was your trip to Paris?" (v0.87) */
    if subjEnd > 0 then if subjEnd < n then if toks[subjEnd] == 'to' then if np~hasIndex('CORE') then do
      np = self~parseNP(toks, subjEnd + 1)
      if np \== .nil then subjEnd = np['NEXT']
    end
    /* "Did Kim and Tom leave?" */
    if subjEnd > 0 then if subjEnd < n then if toks[subjEnd] == 'and' then do
      np = self~parseNP(toks, subjEnd + 1)
      if np \== .nil then subjEnd = np['NEXT']
    end
  end
  isBe = wordpos(a, 'is are was were am') > 0
  /* "Who is happy?", "What was in the box?": the asked thing is the subject */
  if w > 0 then if q~hasIndex('NP') then if wordpos(a, 'do does did') = 0 then if \neg then do
    q['STMT'] = thing~copy~~appendAll(toks~section(i, n - i + 1))~~append('.')
    q['GAP'] = 'thing'
    /* "How many dogs were barking?", "How many keys were found?" */
    going = .false
    do c over lex~candidates(toks, min(s, n))
      if c['E']['POS'] == 'verb' then if wordpos(c['E']['FEATS']['form'], 'ing past') > 0 then going = .true
    end
    if subjEnd = 0 | \isBe | going then if self~questionReads(q, act) then return q
  end
  if subjEnd = 0 then return .nil
  if self~questionFrom(q, toks, act, n, w, a, s, subjEnd, neg) then return q
  /* "Was the door open?", "Is this a good place?": the subject is shorter */
  if toks[s] \== 'there' then do cut = min(subjEnd, n + 1) - 1 to s + 1 by -1
    np = self~parseNP(toks~section(s, cut - s), 1)
    if np == .nil then iterate
    if np['NEXT'] \= cut - s + 1 then iterate
    if self~questionFrom(q, toks, act, n, w, a, s, cut, neg) then return q
  end
  return .nil

/* the statement with its subject ending before subjEnd */
::method questionFrom
  expose lex
  use arg q, toks, act, n, w, a, s, subjEnd, neg
  thing = .Array~of('the', 'thing')
  if q~hasIndex('OFPL') then thing = .Array~of('the', 'items')
  isBe = wordpos(a, 'is are was were am') > 0
  if wordpos(a, 'do does did') > 0 then do
    if subjEnd > n then return .false
    /* "Does any person know Tom?": not a person-know who does Tom */
    base = .false
    do k = subjEnd to n until lex~find(toks, k, 'adv') == .nil
      do c over lex~candidates(toks, k)
        if c['E']['POS'] == 'verb' then if c['E']['FEATS']['form'] == 'base' then base = .true
      end
    end
    if \base then return .false
    q['DO'] = word('present past', 1 + (a == 'did'))
  end
  if wordpos(a, 'have has had') > 0 then q['PERFECT'] = a
  head = toks~section(s, subjEnd - s)
  rest = .Array~new
  if subjEnd <= n then rest = toks~section(subjEnd, n - subjEnd + 1)
  /* "Did Kim really leave?": Kim really did leave */
  if wordpos(a, 'do does did') > 0 then do while rest~items > 1
    if lex~find(rest, 1, 'adv') == .nil then leave
    head~append(rest[1])
    rest = rest~section(2)
  end
  head~append(a)
  if neg then head~append('not')
  if w = 0 | (q~hasIndex('FREE') & \(isBe & rest~items = 0)) then do
    q['STMT'] = head~copy~~appendAll(rest)~~append('.')
    q['GAP'] = ''
    if self~questionReads(q, act) then return .true
    if \q~hasIndex('NP') then return .false
  end
  /* what stands where the answer would */
  fill = .nil
  if q~hasIndex('NP') then do
    fill = thing
    q['GAP'] = 'thing'
  end
  else if isBe then do
    if q~hasIndex('ADJ') then do
      fill = .Array~of(q['ADJ'])
      q['GAP'] = 'attr'
    end
    else if q['ASKS'] == 'place' then do
      fill = .Array~of('here')
      q['GAP'] = 'at'
    end
    else if q['ASKS'] == 'time' then do
      fill = .Array~of('on', 'monday')
      q['GAP'] = 'time'
    end
    else if q['ASKS'] == 'manner' then do
      fill = .Array~of('happy')
      q['GAP'] = 'attr'
    end
  end
  if fill == .nil then return .false
  do k = rest~items to 0 by -1
    st = head~copy
    do m = 1 to k
      st~append(rest[m])
    end
    st~appendAll(fill)
    do m = k + 1 to rest~items
      st~append(rest[m])
    end
    q['STMT'] = st~~append('.')
    q~remove('STRAND')
    if k > 0 then if k = rest~items then if lex~find(rest, k, 'prep') \== .nil then q['STRAND'] = rest[k]
    if self~questionReads(q, act) then return .true
    /* "What do you think of Kim?" (v0.89): not a thing of Kim's */
    if q~hasIndex('NP') then if k > 0 & k < rest~items then if rest[k + 1] == 'of' then do
      self~ofApart = .true
      ok = self~questionReads(q, act)
      self~ofApart = .false
      if ok then do
        q['OFAPART'] = 1      /* and read so again when it is told */
        return .true
      end
    end
  end
  return .false

/* v0.86: the words in front: how many there are (0 for none), or .nil for
   a phrase that is not read. NP: asks for a thing; FREE: for a when, a why,
   a how that no part of the clause is missing for. */
::method whPhrase
  expose lex
  use arg toks, n, q
  h = toks[1]
  if wordpos(h, 'who whom whose what which where when why how') = 0 then return 0
  w = 1
  select
    when h == 'who' | h == 'whom' then do
      q['ASKS'] = 'agent'
      q['NP'] = 1
    end
    when h == 'where' then q['ASKS'] = 'place'
    when h == 'when' then q['ASKS'] = 'time'
    when h == 'why' then q['ASKS'] = 'purpose'
    when h == 'what' | h == 'which' | h == 'whose' then do
      q['ASKS'] = word('thing which owner', wordpos(h, 'what which whose'))
      q['NP'] = 1
      w = self~whNoun(toks, 1, n, q)
      if h == 'whose' then if w = 1 then return .nil
    end
    otherwise do
      q['ASKS'] = 'manner'
      if n > 2 then do
        if toks[2] == 'many' | toks[2] == 'much' then do
          q['ASKS'] = word('count amount', 1 + (toks[2] == 'much'))
          q['NP'] = 1
          w = self~whNoun(toks, 2, n, q)
        end
        else if lex~find(toks, 2, 'verb aux modal') == .nil | lex~find(toks, 2, 'adj adv') \== .nil then if wordpos(toks[2], 'is are was were do does did can could will would should has have had') = 0 then do
          if lex~find(toks, 2, 'adj adv') \== .nil then do      /* "how to swim", "how Kim did it" (v0.87) */
          if lex~find(toks, 2, 'adj') \== .nil then q['ADJ'] = toks[2]
          q['ASKS'] = 'degree'
          w = 2
          end
        end
      end
    end
  end
  if wordpos(h, 'when why how') > 0 & \q~hasIndex('NP') then q['FREE'] = 1
  if h == 'where' then q['FREE'] = 1
  /* "What time did Kim leave?" */
  if q~hasIndex('OF') then if self~inClass(q['OF'], '*when') then q['FREE'] = 1
  q['WORDS'] = self~join(toks, 1, w)
  return w

/* "which dog", "how many red cakes": where the noun ends */
::method whNoun
  expose lex
  use arg toks, w, n, q
  if w + 1 > n then return w
  if lex~find(toks, w + 1, 'aux modal') \== .nil then return w
  np = self~parseNP(.Array~of('the')~~appendAll(toks~section(w + 1, n - w)), 1)
  if np == .nil then return w
  if \np~hasIndex('CORE') then return w
  if np['CORE'] == .nil then return w
  e = w + np['NEXT'] - 2
  /* "What happened?", "Which won?": a verb, not a thing */
  if e >= n then return w
  /* v0.87: and inside a sentence what comes next is who did it */
  if lex~find(toks, e + 1, 'verb aux modal pron det poss expl') == .nil then if \self~isName(toks[e + 1]) then return w
  q['OF'] = np['CORE']['CONCEPT']
  if np['CORE']['PLURAL'] then q['OFPL'] = 1
  return e

/* does the statement read whole, and is the gap found in it? */
::method questionReads
  expose lastSubj lex
  use arg q, act
  keepSubj = lastSubj
  keepPat = self~lastPatient
  keepM = self~mentions~items
  ok = .false
  /* "Are we going to sing?": we will sing */
  at = q['STMT']~index('going')
  if at \== .nil then if at > 1 then if at + 2 < q['STMT']~items then if q['STMT'][at + 1] == 'to' then if wordpos(q['STMT'][at - 1], 'is are am') > 0 then if lex~find(q['STMT'], at + 2, 'verb') \== .nil then q['STMT'] = q['STMT']~section(1, at - 2)~~append('will')~~appendAll(q['STMT']~section(at + 2))
  p = self~parseClause(q['STMT'], act)
  if p \== .nil then if p['NOTE'] == '' then do
    ok = self~halfRead(p, q['STMT']) == ''
    if ok then do r over p['ROLES']~allIndexes
      v = p['ROLES'][r]
      if v~isA(.Directory) then if v~hasIndex('ROLES') then if v['NOTE']~isA(.String) then if v['NOTE'] \== '' then ok = .false
    end
    if ok then ok = self~takeGap(p, q)
  end
  lastSubj = keepSubj
  self~lastPatient = keepPat
  self~dropMentions(keepM)
  return ok

/* take the phrase that stood for the answer out again */
::method takeGap
  expose lex
  use arg p, q
  roles = p['ROLES']
  if p['ACT'] == 'order' then return .false
  gap = ''
  if q['GAP'] == 'thing' then do
    c = lex~find(.Array~of('thing'), 1, 'noun')['E']['CONCEPT']
    if q~hasIndex('OFPL') then c = lex~find(.Array~of('items'), 1, 'noun')['E']['CONCEPT']
    do r over roles~allIndexes
      v = roles[r]
      if \v~isA(.Directory) then iterate
      if v~hasIndex('NP') then v = v['NP']
      if \v~isA(.Directory) then iterate
      if v['KIND'] \== 'def' | \v~hasIndex('CORE') then iterate
      if v['CORE'] == .nil then iterate
      if v['CORE']['CONCEPT'] == c then if v['CORE']['ATTRS'] == '' then gap = r
    end
    if gap == '' then return .false
    if roles[gap]~hasIndex('NP') then if \q~hasIndex('STRAND') then return .false
  end
  else if q['GAP'] \== '' then do
    if \roles~hasIndex(q['GAP']) then return .false
    gap = q['GAP']
  end
  if gap \== '' then do
    roles~remove(gap)
    p['ASKSROLE'] = gap
  end
  /* "What time is it?", "what day it was" (v0.87) */
  if gap == 'ident' then if q~hasIndex('OF') then if self~inClass(q['OF'], '*when') then p['WEATHER'] = 1
  if q~hasIndex('DO') then p['FORM'] = word('pres3 past', 1 + (q['DO'] == 'past'))
  p['ASKED?'] = 1
  p['ASKS'] = q['ASKS']
  p['QWORDS'] = q['WORDS']
  if q~hasIndex('OF') then p['ASKSOF'] = q['OF']
  if q~hasIndex('OFPL') then if wordpos(gap, 'agent holder patient') > 0 then if gap \== 'patient' | p~hasIndex('PASSIVE') then p['QPL'] = 1
  if q~hasIndex('STRAND') then p['STRAND'] = q['STRAND']
  if q~hasIndex('PERFECT') then if p['HASPERF'] == 1 then p['QPERF'] = q['PERFECT']
  if q~hasIndex('DECL') then p['DECL'] = 1
  return .true

/* a question in the text: held as asked, and it changes nothing */
::method narrateQuestion
  expose unread
  use arg q, toks
  np0 = self~order~items
  un0 = unread~items
  was = self~supposing
  self~asking = q
  self~supposing = .true
  self~ofApart = q~hasIndex('OFAPART')
  p = self~narrate(q['STMT'])
  self~ofApart = .false
  self~supposing = was
  self~asking = .nil
  do k = np0 + 1 to self~order~items
    self~props[self~order[k]]['SUPPOSED'] = 'asked'
  end
  if p == .nil then do
    /* the reason, with the words of the text */
    if unread~items > un0 then do
      at = unread[unread~items]~pos('  [')
      why = ''
      if at > 0 then why = unread[unread~items]~substr(at)
      do while unread~items > un0
        unread~delete(unread~items)
      end
      unread~append(self~join(toks, 1, toks~items) why)
    end
    return .nil
  end
  p['TEXT'] = self~join(toks, 1, toks~items)
  return p

/* a sentence of only number words and an end mark: the values, or .nil */
::method numberList
  expose lex
  use arg toks
  vals = .Array~new
  do k = 1 to toks~items
    w = toks[k]
    if wordpos(w, '. ! ?') > 0 then do
      if k \== toks~items then return .nil
      iterate
    end
    if w == ',' then iterate
    c = lex~find(toks, k, 'num')
    if c == .nil then return .nil
    vals~append(c['E']['FEATS']['val'])
  end
  if vals~items = 0 then return .nil
  return vals

/* the concept of the verb "count" */
::method countConcept
  expose lex
  t = .Array~new
  t~append('count')
  c = lex~find(t, 1, 'verb')
  if c == .nil then return ''
  return c['E']['CONCEPT']

/* attach a counted list to the preceding count statement, if there is one.
   The count is the last number spoken. A proper count runs 1, 2, 3, ...;
   a list whose last number is not how many numbers it has is a count error. */
::method countList
  expose ents
  use arg vals
  last = .nil
  ord = self~order
  if ord~items > 0 then last = self~props[ord[ord~items]]
  if last == .nil then return .nil
  cc = self~countConcept
  if cc == '' then return .nil
  if last['EVENT'] \== cc then return .nil
  n = vals[vals~items]
  last['COUNTED'] = n
  if vals~items \= n then do
    cid = ''
    if last['ROLES']~hasIndex('patient') then do
      pid = last['ROLES']['patient']
      if pid~isA(.String) then if ents~hasIndex(pid) then cid = ents[pid]~concept
    end
    self~countFinding('count', n, vals~items, last, cid)
  end
  return last

/* one sentence of a witness's statement: parsed like speech, stored as the
   witness's claim (testimony tier), with the witness as I and the party as we */
::method testify
  expose unread lex
  use arg toks
  blocked = self~pronBlock
  self~pronBlock = .false
  p = self~parseClause(toks, 'tell')
  if p == .nil then do
    unread~append(self~join(toks, 1, toks~items) '  [testimony of' self~nameOfEnt(self~voice)']')
    self~salvageNames(toks)
    self~pronBlock = .true
    return
  end
  if p['NOTE'] \== '' then do
    unread~append(self~join(toks, 1, toks~items) '  ['p['NOTE']'; testimony of' self~nameOfEnt(self~voice)']')
    self~salvageNames(toks)
    self~pronBlock = .true
    return
  end
  /* "I do not understand how Liam could ... He was standing next to me":
     the person "he" means may be in the sentence that was not read */
  if blocked then do k = 1 to toks~items
    c = lex~find(toks, k, 'pron')
    if c == .nil then iterate
    f = c['E']['FEATS']
    if f['ref'] \== 'third' then iterate
    if f~hasIndex('gender') then do
      unread~append(self~join(toks, 1, toks~items) '  ["'toks[k]'" may mean someone in the unread sentence before; testimony of' self~nameOfEnt(self~voice)']')
      self~pronBlock = .true
      return
    end
  end
  ctx = .Directory~new
  ctx['SPEAKER'] = self~voice
  ctx['ADDRESSEE'] = ''
  self~missRef = ''
  self~resolveProp(p, ctx)
  if self~missRef \== '' then do
    unread~append(self~join(toks, 1, toks~items) '  [no one for "'self~missRef'" to refer to; testimony of' self~nameOfEnt(self~voice)']')
    return
  end
  if p['ACT'] == 'tell' then p['ACT'] = 'testify'
  p['TEXT'] = self~join(toks, 1, toks~items)
  p['SPEAKER'] = self~voice
  p['ADDRESSEE'] = ''
  p['SVERB'] = ''
  p['SOURCE'] = ''
  p['TIER'] = 'TESTIMONY'
  p['SECTION'] = self~scene
  self~store(p)
  self~joinParty(p)
  self~notePlace(p)

/* "there" means the last place a sentence put someone at or to */
::method notePlace
  expose ents lex cs
  use arg p
  do r over .array~of('to', 'at', 'from')
    v = p['ROLES'][r]
    if v == .nil then iterate
    if \v~isA(.String) then iterate
    parse var v . '@' eid
    if eid == '' then eid = v
    if \ents~hasIndex(eid) then iterate
    if cs~isa(ents[eid]~concept, lex~clockConcept) then iterate
    self~lastPlace = eid
    return
  end

/* people who go "with" the witness, or come "with us", join the party "we" means */
::method joinParty
  expose ents
  use arg p
  roles = p['ROLES']
  c = roles['company']
  if \c~isA(.String) then return
  parse var c . '@' cid
  if cid == '' then cid = c
  if \ents~hasIndex(cid) then return
  inParty = .false
  do m over self~membersOf(cid)
    if wordpos(m, self~party) > 0 then inParty = .true
  end
  a = roles['agent']
  if a == .nil then a = roles['holder']
  if \a~isA(.String) then return
  if inParty | wordpos(a, self~party) > 0 then do
    do m over (self~membersOf(cid) self~membersOf(a))~subWords
      if wordpos(m, self~party) = 0 then self~party = (self~party m)~strip
    end
  end

::method membersOf
  expose ents
  use arg id
  if \ents~hasIndex(id) then return ''
  if ents[id]~members \== '' then return ents[id]~members
  return id

::method namesIn
  use arg toks
  do k = 1 to toks~items
    if self~isName(toks[k]) then return .true
  end
  return .false

/* "the shop" when only a supermarket has been named: a definite building with
   no match is taken as the latest building of a sibling kind (same parent),
   and the reader says so as a SAME? finding. Only buildings: the dirt and the
   lawn are different ground, but a shop and a supermarket are one place. */
::method bridge
  expose ents cs lex findings
  use arg core
  pc = lex~buildingConcept
  if pc == '' then return .nil
  c = core['CONCEPT']
  if \cs~isa(c, pc) then return .nil
  par = cs~parent(c)
  if par == '' | par == pc then return .nil
  do id over self~recent
    e = ents[id]
    if e~concept == c then iterate
    if \cs~isa(e~concept, par) then iterate
    if e~plural \== core['PLURAL'] then if (e~plural == 1) \= (core['PLURAL'] == 1) then iterate
    f = .Directory~new
    f['TYPE'] = 'BRIDGE'
    f['A'] = id
    f['CONCEPT'] = c
    findings~append(f)
    return id
  end
  return .nil

/* "It was Molly the mouse": the thing just seen is Molly, or a part of her.
   A part (its concept has a whole) gets Molly as its whole; Molly takes the
   place the thing was seen at, with the same inference trail if it had one. */
::method identify
  expose ents cs
  use arg h, n, p
  if \ents~hasIndex(h) then return
  if \ents~hasIndex(n) then return
  if h == n then return
  eh = ents[h]
  en = ents[n]
  if cs~wholeOfKind(eh~concept) \== '' then if eh~partOf == '' then eh~partOf = n
  if eh~loc \== '' then if en~loc == '' then do
    en~loc = eh~loc
    en~locHist = (en~locHist eh~loc)~strip
    en~locInfer = (eh~locInfer p['ID'])~strip
    if eh~locInfer == '' then en~locInfer = ''
  end

/* two values of one slot (red and blue; northeast and northwest) */
/* the slot of a value; a slot in a slot counts as the outer one ("middle" is a
   level, a level is a height, as "high" is: v0.77); '' for none */
::method slotOf
  expose cs
  use arg a, slots
  pa = cs~parent(a)
  if wordpos(pa, slots) = 0 then return ''
  do while wordpos(cs~parent(pa), slots) > 0
    pa = cs~parent(pa)
  end
  return pa

::method slotClash
  expose cs lex
  use arg had, new
  slots = lex~slotConcepts
  do a over new~subWords
    pa = self~slotOf(a, slots)
    if pa == '' then iterate
    do b over had~subWords
      if b \== a then if self~slotOf(b, slots) == pa then return .true
    end
  end
  return .false

/* "the finger wharves" are not "the ferry wharves": a noun before a noun
   says which kind, so two different ones are two things (adjectives may
   still add: "the soft leaf" after "a green leaf") */
::method kindClash
  expose lex
  use arg had, new
  /* v0.64: a name before a noun also says which one. "The Clock job" and
     "the Suite job" are two jobs, though Suite is an unknown word kept as a
     name (N:suite) and clock is a known noun (REQ-00012101, lane alchemytest) */
  do a over new~subWords
    if \self~isWhichWord(a) then iterate
    do b over had~subWords
      if b \== a then if self~isWhichWord(b) then return .true
    end
  end
  return .false

/* a noun or a name before the head noun: a word that picks out which one */
::method isWhichWord
  use arg a
  if a~left(2) == 'D:' then return .false
  if a~left(2) == 'N:' | a~left(2) == 'W:' then return .true
  return self~isKindWord(a)

::method isKindWord
  expose lex
  use arg a
  if a~left(2) == 'N:' | a~left(2) == 'W:' | a~left(2) == 'D:' then return .false
  if lex~label('A/'a) \== '' then return .false
  return lex~label('N/'a'/sg') \== '' | lex~label('N/'a'/pl') \== ''

/* Does a word of the description stand in a sentence that was not read
   (v0.74)? Then the story may have said which thing it describes, and it
   is not given to the thing already known. The words are those of attrs
   that the entity e does not have yet. */
::method unreadSaid
  expose lex
  use arg attrs, e
  words = ''
  do a over attrs~subWords
    if wordpos(a, e~attrs) > 0 then iterate
    if a~left(2) == 'N:' | a~left(2) == 'W:' | a~left(2) == 'D:' then iterate
    do key over .Array~of('A/'a, 'N/'a'/sg', 'N/'a'/pl')
      w = lex~label(key)
      if w \== '' then if words(w) = 1 then words = words w
    end
  end
  if words == '' then return .false
  do u over self~unread
    text = u
    if u~pos('  [') > 0 then do
      parse var u sent '  [' why
      text = sent
      if why~left(7) == 'unread ' then parse var why . ':' text ';' .
      text = text~strip('T', ']')
    end
    do w over words~subWords
      if wordpos(w, text) > 0 then return .true
    end
  end
  return .false

::method properClash
  expose lex capSeen
  use arg had, new
  ph = ''
  do a over had~subWords
    if a~left(2) == 'N:' then ph = ph a
    else do
      w = lex~label('A/'a)
      if w \== '' then if capSeen~hasIndex(w) then ph = ph a
    end
  end
  if ph == '' then return .false
  do a over new~subWords
    if a~left(2) \== 'N:' then do
      w = lex~label('A/'a)
      if w == '' then iterate
      if \capSeen~hasIndex(w) then iterate
    end
    if wordpos(a, ph) = 0 then return .true
  end
  return .false

/* v0.116: given names of one gender */
::method namesOfMen class
  return "abel adam adrian alan albert albie alec alexander alfie alfred andrew angus anthony" ,
    "archie arnold arthur barnaby barry basil ben benjamin bernard bert bill bob bradley" ,
    "brendan brian bruce calum carl cecil cedric charles christopher clarence clive colin" ,
    "conor craig cyril damian daniel darren dave david dennis derek desmond dominic donald" ,
    "douglas duncan dylan edgar edmund edward edwin elliot eric ernest ernie ethan eugene ewan" ,
    "felix fergus finlay frank frankie fred freddie frederick gareth gary geoff geoffrey" ,
    "george gerald gilbert giles glen gordon graeme graham greg gregor gregory gus guy hamish" ,
    "harold harry harvey hector henry horace howard hugh hugo humphrey ian isaac ivan ivor" ,
    "jack jacob jake james jason jasper jeffrey jeremy jerry jim joe john johnny jonah jonas" ,
    "jonathan joseph joshua julian justin keir keith ken kenneth kevin kieran lachlan larry" ,
    "laurence leo leonard lewis liam lionel louis lucas luke malcolm marcus mark martin" ,
    "matthew maurice max michael mick mike milo mohammed muhammad nathan ned neil neville" ,
    "nicholas nigel noah norman oliver oscar oswald owen patrick paul percy perry peter philip" ,
    "quentin ralph ray raymond reggie rex rhys richard robert rodney roger ronald rory ross" ,
    "roy rufus rupert samuel scott sean sebastian seth sid sidney simon spencer stan stanley" ,
    "stephen steve steven stewart stuart ted terence theo thomas tim timothy toby todd tom" ,
    "tony trevor tristan vernon victor vincent wallace walter warren wayne wilfred william" ,
    "winston zachary"

::method namesOfWomen class
  return "abigail ada adele agatha agnes aisha alana alexandra alice alicia alison amanda amelia" ,
    "amy anastasia andrea angela angelica anita ann anna annabel anne annette annie april" ,
    "ariel astrid audrey ava barbara beatrice bella bernadette beryl bessie beth betty" ,
    "beverley blanche bonnie brenda bridget camilla candice carla carmen carol caroline" ,
    "carolyn cassandra catherine cecilia celia charlene charlotte cheryl chloe christina" ,
    "christine cindy claire clara clarissa claudia colette connie constance cordelia corinne" ,
    "crystal cynthia daisy danielle daphne daria dawn debbie deborah deirdre delia delilah" ,
    "della denise diana diane dolly dolores donna dora doreen doris dorothy edith edna eileen" ,
    "elaine eleanor elena elisabeth eliza elizabeth ella ellen ellie eloise elsa elsie emily" ,
    "emma enid erica erin estelle esther ethel eunice eva eve evelyn evie faith fatima fern" ,
    "fiona flora florence frances freda freya gail gemma georgina geraldine gertrude gillian" ,
    "gina ginny gladys glenda gloria grace greta gwen gwendolyn hannah harriet hattie hazel" ,
    "heather heidi helen helena henrietta hetty hilary hilda holly imogen ines ingrid irene" ,
    "iris isabel isabella isla ivy jacqueline jade jane janet janice jasmine jean jeanette" ,
    "jemima jenna jennifer jenny jessica jill joan joanna josephine joy joyce judith judy" ,
    "julia julie juliet june karen kate katherine kathleen katie katrina katy kelly kirsten" ,
    "kirsty lara laura lauren leah lena letitia lila lilian lillian lily linda lisa lizzie" ,
    "lola lorna lorraine lottie louisa louise lucille lucinda lucy lydia mabel maeve maggie" ,
    "maisie mandy margaret margot maria marie marina marion marjorie marlene martha martina" ,
    "mary matilda maureen mavis maxine meg megan melanie mia mildred millie minnie miriam" ,
    "moira mollie molly mona monica muriel myrtle nadia nancy naomi natalie natasha nell" ,
    "nellie nettie nicola nicole nina nora noreen norma olga olive olivia pam pamela patricia" ,
    "patsy paula paulette pauline pearl peggy penelope petra phoebe phyllis pippa polly poppy" ,
    "portia priscilla prudence rachel rebecca rhoda rhona rita roberta rosa rosalie rosalind" ,
    "rosanna rose rosemary rosie rowena roxanne ruby ruth sadie sally samantha sandra sarah" ,
    "selina serena sharon sheila shirley shona simone sinead siobhan sonia sonja sophia sophie" ,
    "stacey stella stephanie sue susan susanna susannah suzanne sybil sylvia tabitha tamara" ,
    "tania tanya tara teresa tessa thelma theresa tilly tina tracy trisha trudy una ursula" ,
    "valerie vanessa velma vera veronica victoria violet virginia vivien wendy willa winifred" ,
    "yasmin yvonne zoe"

/* gender learnt from a pronoun, else from the concept (a girlfriend is female) */
::method genderOf
  expose ents cs lex
  use arg id
  if ents[id]~gender \== '' then return ents[id]~gender
  do g over lex~genderClass~allIndexes
    do gc over lex~genderClass[g]~subWords
      if cs~isa(ents[id]~concept, gc) then return g
    end
  end
  /* v0.116: Tom is he and Mary is she, as long as the text has not said
     otherwise. Names of both (Kim, Chris, Sam) are not in the lists */
  if ents[id]~name \== '' then do
    w = ents[id]~name~lower~word(1)
    if .Reader~namesOfMen~wordpos(w) > 0 then return 'm'
    if .Reader~namesOfWomen~wordpos(w) > 0 then return 'f'
  end
  return ''

::method nameOfEnt
  expose ents
  use arg id
  if ents~hasIndex(id) then return ents[id]~name
  return '?'

/* a quoted phrase with no verb: "No thief," "Footprints!" "Maybe a very small
   elephant?" kept as what the speaker named, with no and not as negation and
   maybe as a guess */
::method fragment
  expose lex
  use arg toks
  n = toks~items
  do while n > 0
    if wordpos(toks[n], '. ! ? ,') = 0 then leave
    n = n - 1
  end
  if n = 0 then return .nil
  p = self~newProp('fragment')
  i = 1
  do while i <= n
    c = lex~find(toks, i, 'adv neg intens conj')
    if c == .nil then leave
    if c['E']['POS'] == 'neg' then p['POL'] = '-'
    if c['E']['FEATS']~hasIndex('hypo') then p['HYPO'] = 1
    i = i + c['LEN']
  end
  np = self~parseNP(toks, i)
  if np == .nil then return .nil
  if np['NEXT'] <= n then return .nil
  if np['KIND'] == 'name' then return .nil
  if np['KIND'] == 'no' then do
    p['POL'] = '-'
    p['NODET'] = 1
  end
  p['ROLES']['content'] = np
  return p

/* an unread sentence still tells us who is in the scene: its names are
   mentioned, and a name before the first verb becomes the subject */
::method salvageNames
  expose lex lastSubj
  use arg toks
  seenVerb = .false
  first = ''
  /* "In the 1984 Tom Clancy thriller, ... Marco Ramius takes command": a
     name inside a phrase that starts with a preposition is not the
     subject; a comma ends the phrase (v0.41) */
  inPP = .false
  runHead = ''
  finSubj = ''
  do k = 1 to toks~items
    vk = lex~find(toks, k, 'verb')
    if vk \== .nil then do
      /* a name just before a verb in a finite form is its subject, wherever
         that verb falls: "..., its 1990 film adaptation, Soviet Captain
         Marco Ramius takes command" ("film" is a verb too, in base form) */
      if finSubj == '' then if k > 1 then if runHead \== '' then if self~isName(toks[k - 1]) then
        if wordpos(vk['E']['FEATS']['form'], 'past pres3') > 0 then finSubj = runHead
      seenVerb = .true
    end
    if toks[k] == ',' then inPP = .false
    if \seenVerb then if lex~find(toks, k, 'prep') \== .nil then if \self~isName(toks[k]) then inPP = .true
    if \self~isName(toks[k]) then iterate
    if k > 1 then if self~isName(toks[k - 1]) then iterate
    id = self~nameEntity(toks[k])
    runHead = id
    self~mention(id)
    self~ents[id]~stale = 1
    if \seenVerb then if \inPP then if first == '' then first = id
  end
  if finSubj \== '' then first = finSubj
  if first \== '' then lastSubj = first
  self~salvSubj = first

/* forget the mentions after the first n (a parse that failed) */
::method dropMentions
  use arg n
  do while self~mentions~items > n
    self~mentions~delete(self~mentions~items)
  end

/* an event, an attribute, or an idea (an abstraction that is no social
   group): by the lexicon's classes *idea and *agentgroup, which compile to
   ids, so no concept name is read (the gloss-scramble test) (v0.45) */
::method abstractKind
  use arg cid
  if cid == '' then return .false
  if self~inClass(cid, '*agentgroup') then return .false
  return self~inClass(cid, '*idea')

/* who a subject stands for as a speaker: itself if alive, else its owner */
::method speakerOf
  expose ents cs lex
  use arg id
  if \ents~hasIndex(id) then return ''
  if cs~isa(ents[id]~concept, lex~nameConcept) then return id
  o = ents[id]~owner
  if o \== '' then if ents~hasIndex(o) then if cs~isa(ents[o]~concept, lex~nameConcept) then return o
  return ''

::method speech
  expose lastSpeaker unread ents
  use arg text, speaker, sverb, source
  self~lastAsk = ''
  sents = self~sentences(text)
  /* vocatives: a sentence that is only a name, or ", Name" at the end */
  addressee = ''
  do toks over sents
    n = toks~items
    if n = 2 then if self~isName(toks[1]) then addressee = self~nameEntity(toks[1])
    if n >= 4 then if toks[n - 2] == ',' then if self~isName(toks[n - 1]) then addressee = self~nameEntity(toks[n - 1])
  end
  voc = addressee \== ''
  if addressee == '' then if lastSpeaker \== '' then if lastSpeaker \== speaker then addressee = lastSpeaker
  if addressee == '' then addressee = self~recentOther(speaker)
  /* a guessed addressee who is named in the quote, not as a vocative, is not the addressee */
  if \voc then if addressee \== '' then do toks over sents
    n = toks~items
    do k = 1 to n
      if \self~isName(toks[k]) then iterate
      if self~nameEntity(toks[k]) \== addressee then iterate
      isVoc = .false
      if n = 2 then isVoc = .true
      if k = n - 1 then if k > 1 then if toks[k - 1] == ',' then isVoc = .true
      if \isVoc then addressee = ''
    end
  end
  ctx = .Directory~new
  ctx['SPEAKER'] = speaker
  ctx['ADDRESSEE'] = addressee
  do toks over sents
    n = toks~items
    /* strip a trailing vocative */
    if n >= 3 then if self~isName(toks[n - 1]) then if toks[n - 2] == ',' then do
      toks = toks~section(1, n - 3)~~append(toks[n])
    end
    if toks~items = 2 then if self~isName(toks[1]) then iterate
    q = toks[toks~items] == '?'
    qd = .nil
    if q then qd = self~question(toks, 'tell')      /* v0.86 */
    if qd \== .nil then do
      self~ofApart = qd~hasIndex('OFAPART')
      p = self~parseClause(qd['STMT'], 'tell')
      self~ofApart = .false
      if p \== .nil then if \self~takeGap(p, qd) then p = .nil
    end
    else p = self~parseClause(toks, 'tell')
    if p == .nil then p = self~fragment(toks)
    if p == .nil then do
      unread~append('"'self~join(toks, 1, toks~items)'"')
      iterate
    end
    if p['NOTE'] \== '' then do
      unread~append('"'self~join(toks, 1, toks~items)'"  ['p['NOTE']']')
      iterate
    end
    if p['SKIPPED'] \== .nil then unread~append('"'self~join(toks, 1, toks~items)'"  ['p['SKIPPED']']')
    if q then if p['ACT'] \== 'fragment' then p['ACT'] = 'ask'
    p['Q'] = q
    self~missRef = ''
    p['EMPH'] = toks[toks~items] == '!'
    p['VOC'] = voc
    self~resolveProp(p, ctx)
    if self~missRef \== '' then do
      unread~append('"'self~join(toks, 1, toks~items)'"  [no one for "'self~missRef'" to refer to]')
      iterate
    end
    p['SPEAKER'] = speaker
    p['ADDRESSEE'] = addressee
    /* "Fire!" Kim cried: she shouted it (v0.90: to cry is to weep) */
    if sverb \== '' then if self~inClass(sverb, '*weep') then if self~lex~entries~hasIndex('yelled') then sverb = self~lex~find(.Array~of('yelled'), 1, 'verb')['E']['CONCEPT']
    p['SVERB'] = sverb
    p['SOURCE'] = source
    self~store(p)
    self~checkSpeech(p)
    /* "Maybe a small elephant?" "Not a dog": a guess or a denial, never a fact */
    if p['ACT'] == 'fragment' then do
      cid = p['ROLES']['content']
      if ents~hasIndex(cid) then do
        if p['HYPO'] == 1 then ents[cid]~status = 'guessed'
        else if p['POL'] == '-' then ents[cid]~status = 'denied'
      end
    end
    asked = ''
    if p['ACT'] == 'ask' then asked = addressee
    self~lastAsk = asked
  end

/* ------------------------------------------------------------------ */
/* reference                                                          */
/* ------------------------------------------------------------------ */
::method newEntity
  expose ents nextE
  use arg concept
  nextE = nextE + 1
  e = .Entity~new('E'||nextE~right(max(2, nextE~length), '0'), concept)
  ents[e~id] = e
  return e

::method mention
  expose mentions ents scene
  use arg id
  if id == '' then return
  mentions~append(id)
  if ents~hasIndex(id) then if wordpos(scene, ents[id]~scenes) = 0 then ents[id]~scenes = (ents[id]~scenes scene)~strip

/* v0.90: words that turn the sentence round, or set somebody apart from it,
   and have no place in the reading. Each of these was told without them:
   "Everyone but Kim left" said that Kim left, "No dogs or cats slept" that
   dogs or cats did. Such a sentence is unread, with the word as the reason. */
::method turnsRound
  expose lex
  use arg p, toks
  n = toks~items
  do k = 2 to n - 2
    if toks[k] \== 'but' then if toks[k] \== 'except' then iterate
    if wordpos(toks[k + 1], 'also') > 0 then iterate
    if p['ROLES']~hasIndex('except') then iterate      /* it is told (v0.116) */
    do m = 1 to k - 1
      if lex~find(toks, m, 'verb aux modal') \== .nil then if lex~find(toks, m, 'noun adj det') == .nil then leave
      if wordpos(toks[m], 'every everyone everybody everything all any anyone anybody anything no nobody nothing none') > 0 then return 'unread words:' toks[k] toks[k + 1]
    end
  end
  /* "Kim is a former cook" (v0.90): "the cook" is not Kim, then */
  if p['ROLES']~hasIndex('kind') then if p['ROLES']~hasIndex('attr') then if p['ROLES']['attr']~isA(.String) then do x over p['ROLES']['attr']~subWords
    if self~inClass(x~substr(x~pos(':') + 1), '*notkind') then return 'unread words:' self~join(toks, 3, n - 1)
  end
  if toks[1] == 'no' then do k = 3 to n - 2
    if lex~find(toks, k, 'verb aux modal') \== .nil then if lex~find(toks, k, 'noun') == .nil then leave
    if toks[k] == 'or' then return 'unread words: no ... or'
    if toks[k] == 'and' then return 'unread words: no ... and'
  end
  do k = 2 to n - 2
    if toks[k] == 'no' then if toks[k + 1] == 'more' then return 'unread words: no more'
    if toks[k] == 'yet' then if toks[k + 1] == 'to' then return 'unread words: yet to'      /* "has yet to leave" was "has to leave yet" */
  end
  /* "left ten minutes later" is not for ten minutes */
  do k = 3 to n
    if wordpos(toks[k], 'later earlier early late') = 0 then iterate
    if p['ROLES']~hasIndex('measure') then iterate      /* "two hours late" is measured (v0.121) */
    if lex~find(toks, k - 1, 'noun') == .nil then iterate
    if self~numAt(toks, k - 2) == '' then if wordpos(toks[k - 2], 'a an few several some') = 0 then iterate
    if lex~find(toks, k - 1, 'noun')['E']['FEATS']['kind'] == 'day' then iterate
    if self~inClass(lex~find(toks, k - 1, 'noun')['E']['CONCEPT'], '*span') then return 'unread words:' toks[k - 1] toks[k]
  end
  if n > 3 then if wordpos(toks[1], 'almost nearly hardly barely scarcely practically virtually') > 0 then if self~quantifierAt(toks, 2) then return 'unread words:' toks[1] toks[2]
  return self~byWhat(p)

/* does a word of number begin at i ("all", "every", "any")? */
::method quantifierAt
  use arg toks, i
  if i > toks~items then return .false
  return wordpos(toks[i], 'all every everyone everybody everything any anyone anybody anything no nobody nothing none each half') > 0

/* v0.90: "by" is near only where something is, stands or goes: "sat by the
   river". "Held the dog by the ear", "won by two points", "fine by me",
   "wrote it by hand" were near them. */
::method byWhat
  use arg p
  do k over p['ROLES']~allIndexes
    v = p['ROLES'][k]
    if \v~isA(.Directory) then iterate
    if v~hasIndex('ROLES') then do
      w = self~byWhat(v)
      if w \== '' then return w
      iterate
    end
    if \v~hasIndex('WORD') then iterate
    if v['WORD'] \== 'by' then iterate
    if v['ROLE'] == 'instrument' then iterate      /* "came by car" (v0.112) */
    ok = self~inClass(p['EVENT'], '*byplace')
    if \p['ROLES']~hasIndex('agent') then if \p['ROLES']~hasIndex('holder') then ok = .true      /* "was eaten by the river" */
    do x over .Array~of('patient', 'attr', 'kind', 'amount')
      if p['ROLES']~hasIndex('agent') | p['ROLES']~hasIndex('holder') then if p['ROLES']~hasIndex(x) then if p['ROLES'][x] \== '' then ok = .false
    end
    if self~inClass(p['EVENT'], '*byput') then ok = .true      /* "set the nut by the tree" */
    if p['ROLES']~hasIndex('to') then ok = .true               /* "came to the lantern by the door" */
    np = v['NP']
    if np~hasIndex('COUNT') then if np['COUNT'] \== '' then ok = .false
    if v['ROLE'] == 'time' then ok = .true      /* "finish by Monday" (v0.121) */
    if \ok then return 'unread words: by'
  end
  return ''

::method halfRead
  expose lex
  use arg p, toks
  if toks~items > 2 then if wordpos(toks[1], 'although though because unless whereas') > 0 | (toks[1] == 'even' & toks[2] == 'though') then return 'half a sentence:' toks[1]
  if p['ACT'] == 'ask' then if toks[toks~items] == '.' then return 'a question in form, a statement by its full stop'
  w = self~turnsRound(p, toks)
  if w \== '' then return w
  r = p['ROLES']
  be = lex~find(.Array~of('was'), 1, 'verb')['E']['CONCEPT']
  have = lex~find(.Array~of('had'), 1, 'verb')['E']['CONCEPT']
  if p['EVENT'] == be then if p['EXIST'] \== 1 then do
    more = p~hasIndex('COMPANY')      /* "Kim was alone" (v0.112) */
    do k over r~allIndexes
      if wordpos(k, 'holder time') = 0 then more = .true
    end
    /* "The party is on Monday" (v0.86); "One night was" is still half */
    if \more then if r~hasIndex('time') & r~hasIndex('holder') then if toks~items > 2 then if lex~find(toks, toks~items - 1, 'verb') == .nil then more = .true
    if \more then return 'unread copula: nothing read after it'
  end
  /* "You appear to be ...": the be inside it has nothing after it either */
  do x over .Array~of('purpose', 'content')
    q = r[x]
    if \q~isA(.Directory) then iterate
    if q['EVENT'] == be then if \q~hasIndex('ASKSROLE') then if q~hasIndex('ROLES') then do
      more = .false
      do k over q['ROLES']~allIndexes
        if k == 'patient' then do      /* "to be feeling", not "to be the rat" */
          if \q['ROLES'][k]~isA(.Directory) then more = .true
          else if \q['ROLES'][k]~hasIndex('EVENT') then more = .true
        end
        else if wordpos(k, 'holder agent time') = 0 then more = .true
      end
      if \more then return 'unread copula: nothing read after be'
    end
  end
  if p['EVENT'] == have then if \r~hasIndex('patient') then if \r~hasIndex('purpose') then if \r~hasIndex('content') then if \r~hasIndex('compare') then if \r~hasIndex('than') then return 'unread words: what was had'
  return ''

/* v0.79: is a sentence said in the present? Until now every narrated clause
   was said back in the past, and the reading did not hold which it was. */
::method isPresent
  expose lex
  use arg p, toks
  if p['MODAL'] \== '' then return .false
  f = p['FORM']
  if f == .nil then return .false
  if p['HASPERF'] == 1 then return .false     /* "has become" */
  if f~left(4) == 'pres' then return .true
  if f \== 'base' then return .false
  if p~hasIndex('DID') then return .false      /* not the "did" of "love what she did" (v0.81) */
  /* "Kim cut the rope", "Kim read a book": the past is written the same */
  do w over toks
    if wordpos(w, 'read put cut hit set let cost hurt shut spread split bet quit burst cast beat') = 0 then iterate
    /* the word of this statement, not of one inside it: "I hope you read
       this" was "I hoped" (v0.82) */
    do c over lex~candidates(.Array~of(w), 1)
      if c['E']['CONCEPT'] == p['EVENT'] then return .false
    end
  end
  return .true

/* the writer, the reader, or "we" of a text; made when first spoken of.
   None is ever taken for "he", "she" or "they": they are not mentions. */
::method personOf
  expose persons lex ents
  use arg who
  if persons~hasIndex(who) then return persons[who]
  e = self~newEntity(lex~nameConcept)
  e~person = who
  if who == 'we' then e~plural = .true
  persons[who] = e~id
  return e~id

/* its id, or '' when the text never speaks of it */
::method personId
  expose persons
  use arg who
  if persons~hasIndex(who) then return persons[who]
  return ''

/* v0.79: "Jeff Sherrar" is the Jeff there is, unless that one has another
   last name; then he is a second one, and a bare "Jeff" is either */
::method fullNamed
  expose byName ents
  use arg first, full
  if byName~hasIndex(full) then return byName[full]
  if byName~hasIndex(first) then do
    e = ents[byName[first]]
    if e~fullName == full then return e~id
    if e~fullName \== '' then do
      id = self~nameEntity(full)
      ents[id]~fullName = full
      self~twoOf[first] = 1
      return id
    end
    e~fullName = full
    byName[full] = e~id
    return e~id
  end
  id = self~nameEntity(first)
  ents[id]~fullName = full
  byName[full] = id
  return id

/* "Sherrar slept" after "Jeff Sherrar": the one person with that last name.
   A first name two people have is nobody in particular: ''. */
::method byLastName
  expose byName ents
  use arg label
  if self~twoOf~hasIndex(label) then return ''
  if byName~hasIndex(label) then return label
  hit = ''
  do full over byName~allIndexes
    if words(full) < 2 then iterate
    if word(full, words(full)) \== label then iterate
    if hit \== '' then if byName[hit] \== byName[full] then return label
    hit = full
  end
  if hit \== '' then return hit
  return label

::attribute twoOf unguarded
::attribute lastKinds unguarded
::attribute heldRefs unguarded
::attribute placeNames unguarded

::method nameEntity
  expose byName lex
  use arg label
  if label == '' then return ''
  if byName~hasIndex(label) then return byName[label]
  e = self~newEntity(lex~nameConcept)
  e~name = label
  byName[label] = e~id
  return e~id

/* Tom Dyer, 22 December 2026: "Old Sal" is Sal who has the state old; "black
   Jackson and white Jackson ... are different Jacksons"; "a reference to
   Jackson when you have more than one Jackson is ambiguous".
   Which bearer of this name is meant by the name with these states?
     - one who already holds them all;
     - one with no state yet (Sal, then "Old Sal");
     - for a lower-case description, one whose states are not contrary
       ("hungry Barnaby", then "happy Barnaby", is one Barnaby);
     - otherwise somebody else. */
::method statedName
  expose byName ents bearers stateOf
  use arg label, head, states, stWords, caps
  if \bearers~hasIndex(head) then do
    bearers[head] = .Array~new
    if byName~hasIndex(head) then bearers[head]~append(byName[head])
  end
  id = ''
  if caps then if byName~hasIndex(label) then id = byName[label]
  if id == '' then do b over bearers[head]
    if stateOf~hasIndex(b) then if self~holdsAll(stateOf[b], stWords) then id = b
  end
  if id == '' then do b over bearers[head]
    if id \== '' then leave
    if \stateOf~hasIndex(b) then id = b
    else if \caps then if \self~contrary(stateOf[b], stWords) then if bearers[head]~items = 1 then id = b
  end
  if id == '' then do
    /* a second bearer: from here the first is told apart by its state too */
    do b over bearers[head]
      if ents[b]~name == head then if stateOf~hasIndex(b) then ents[b]~name = stateOf[b]~word(1) head
    end
    e = self~newEntity(self~lexName)
    /* the only bearer keeps the bare name: "Hungry Barnaby ran. Happy
       Barnaby ate." is Barnaby, hungry and then happy */
    if bearers[head]~items = 0 then e~name = head
    else e~name = label
    id = e~id
    bearers[head]~append(id)
  end
  if caps then do
    ents[id]~name = label
    byName[label] = id
  end
  if \byName~hasIndex(head) then byName[head] = id
  if \stateOf~hasIndex(id) then stateOf[id] = ''
  do w over stWords~makeArray(' ')
    if wordpos(w, stateOf[id]) = 0 then stateOf[id] = (stateOf[id] w)~strip
  end
  self~addAttrs(ents[id], states)
  return id

::method lexName
  expose lex
  return lex~nameConcept

::method holdsAll
  use arg held, wanted
  do w over wanted~makeArray(' ')
    if wordpos(w, held) = 0 then return .false
  end
  return .true

/* states one person cannot hold at once */
::method contrary
  use arg held, wanted
  do pair over .Array~of('old young', 'black white', 'big little', 'big small', 'tall short', 'fat thin', 'rich poor')
    parse var pair a b
    if wordpos(a, held) > 0 then if wordpos(b, wanted) > 0 then return .true
    if wordpos(b, held) > 0 then if wordpos(a, wanted) > 0 then return .true
  end
  return .false

::method sharedName
  expose bearers
  use arg label
  if self~twoOf~hasIndex(label) then return .true
  if \bearers~hasIndex(label) then return .false
  return bearers[label]~items > 1

/* a bare name borne by more than one: nobody is chosen; the finding says who
   it could be */
::method whichBearer
  expose bearers ents findings
  use arg label
  if \bearers~hasIndex(label) then return .false
  if bearers[label]~items < 2 then return .false
  f = .Directory~new
  f['TYPE'] = 'WHICH'
  f['NAME'] = label
  ids = ''
  do b over bearers[label]
    ids = (ids b)~strip
  end
  f['IDS'] = ids
  findings~append(f)
  return .true

/* recent entities, newest first, each once */
::method recent
  expose mentions
  seen = .StringTable~new
  out = .Array~new
  do k = mentions~items to 1 by -1
    id = mentions[k]
    if seen~hasIndex(id) then iterate
    seen[id] = 1
    out~append(id)
  end
  return out

/* v0.65: "the seven acorns" are not a known set of another size: twelve
   buried acorns (a group of twelve members) or "twelve acorns" (counted
   twelve). A definite with no number, or a thing of unknown size, does not
   clash. */
::method countClash
  expose ents
  use arg id, cnt
  if cnt == '' | cnt == .nil then return .false
  if \datatype(cnt, 'W') then return .false
  if \ents~hasIndex(id) then return .false
  if ents[id]~members \== '' then return words(ents[id]~members) \= cnt
  if self~counts~hasIndex(id) then if datatype(self~counts[id], 'W') then return self~counts[id] \= cnt
  return .false

/* how many times an entity has been mentioned so far (v0.65) */
::method mentionCount
  expose mentions
  use arg id
  n = 0
  do m over mentions
    if m == id then n = n + 1
  end
  return n

/* a group entity for several members (we, Pip and Barnaby) */
::method groupOf
  expose ents lex
  use arg list, choice = .false
  list = list~space
  do id over ents~allIndexes
    if ents[id]~members == list then if (ents[id]~choice == 1) == choice then return id
  end
  e = self~newEntity(self~groupConcept(list))
  e~plural = .true
  e~members = list
  if choice then do
    e~choice = 1
    last = list~word(words(list))
    if ents~hasIndex(last) then e~plural = ents[last]~plural
  end
  e~intro = 'group'
  return e~id

/* v0.65: a group is the kind its members share, "on macOS and Linux" a
   group of systems. A living kind, the root or no shared kind keeps the
   name concept, as before ("Pip and Barnaby"). */
::method groupConcept
  expose ents lex cs
  use arg list
  common = ''
  do m over list~subWords
    if \ents~hasIndex(m) then return lex~nameConcept
    c = ents[m]~concept
    if c == '' then return lex~nameConcept
    if common == '' then common = c
    else do while \cs~isa(c, common)
      common = cs~parent(common)
      if common == '' then return lex~nameConcept
    end
  end
  if common == '' then return lex~nameConcept
  if cs~isa(common, lex~nameConcept) then return lex~nameConcept
  /* "the flour and the water" are things: nobody there is alive (v0.115) */
  if cs~parent(common) == '' then do m over list~subWords
    if ents[m]~name \== '' | self~livingKind(ents[m]~concept) then return lex~nameConcept
  end
  return common

::method recentOther
  expose ents lex cs
  use arg not
  do id over self~recent
    if id == not then iterate
    if cs~isa(ents[id]~concept, lex~nameConcept) then return id
  end
  return ''

::method attrsMatch
  use arg e, attrs
  do a over attrs~subWords
    if a~left(2) == 'D:' then iterate      /* how good does not say which (v0.83) */
    if wordpos(a, e~attrs) = 0 then return .false
  end
  return .true

/* find the most recent entity of a concept (and attrs); else any; else .nil */
::method findOf
  use arg concept, attrs, owner, plural
  num = arg(4, 'E')
  /* v0.87: "how Liam could have robbed a bank": that bank is not the one the
     text is about, unless there is no other */
  if num then id = self~findThing(concept, attrs, owner, plural, .false)
  else id = self~findThing(concept, attrs, owner, , .false)
  if id \== .nil then return id
  if num then return self~findThing(concept, attrs, owner, plural, .true)
  return self~findThing(concept, attrs, owner, , .true)

::method findThing
  expose ents cs
  use arg concept, attrs, owner, plural, only
  /* "the oak tree" is not "the trees": a singular never means a plural thing */
  num = arg(4, 'E')
  do id over self~recent
    e = ents[id]
    if (e~status == 'supposed') \= only then iterate
    if e~concept \== concept then iterate
    if self~tooWide(e, concept) then iterate
    if \self~attrsMatch(e, attrs) then iterate
    if num then if (e~plural == 1) \= (plural == 1) then iterate
    if e~ofWhole \== '' then if e~plural == 1 then iterate
    if owner \== '' then if e~owner \== owner then if e~partOf \== owner then iterate
    return id
  end
  do id over self~recent
    e = ents[id]
    if (e~status == 'supposed') \= only then iterate
    if \cs~isa(e~concept, concept) then iterate
    if self~tooWide(e, concept) then iterate
    if \self~attrsMatch(e, attrs) then iterate
    if num then if (e~plural == 1) \= (plural == 1) then iterate
    if e~ofWhole \== '' then if e~plural == 1 then iterate
    if owner \== '' then if e~owner \== owner then if e~partOf \== owner then iterate
    return id
  end
  do id over ents~allIndexes~sortWith(.CaselessComparator~new)
    e = ents[id]
    if (e~status == 'supposed') \= only then iterate
    if \cs~isa(e~concept, concept) then iterate
    if self~tooWide(e, concept) then iterate
    if \self~attrsMatch(e, attrs) then iterate
    if num then if (e~plural == 1) \= (plural == 1) then iterate
    if e~ofWhole \== '' then if e~plural == 1 then iterate
    if owner \== '' then if e~owner \== owner then do
      if ents~hasIndex(owner) then if ents[owner]~home \== '' then if self~placeEntity(ents[owner]~home) == id then return id
      iterate
    end
    return id
  end
  return .nil

/* "the object was red" was "I was red" (v0.83): a person is a thing, but
   "the object", "the thing" is never said of one; nor is any description
   said of the writer or the reader */
::method tooWide
  expose lex cs
  use arg e, concept
  if e~person == 'writer' | e~person == 'reader' then return .true
  if wordpos('W:most', e~attrs) > 0 then return .true      /* "the dogs" are not only "most dogs" */
  if e~concept == concept then return .false
  return cs~isa(lex~nameConcept, concept) & cs~isa(e~concept, lex~nameConcept) & lex~nameConcept \== concept

/* was this thing last said to be had by someone else? */
::method hadByOther
  expose lex cs
  use arg id, who
  if who == '' then return .false
  hv = lex~find(.Array~of('had'), 1, 'verb')
  if hv == .nil then return .false
  had = ''
  do pid over self~order
    q = self~props[pid]
    if q['ACT'] \== 'narrate' | q['POL'] \== '+' then iterate
    if q['ROLES']['patient'] \== id then iterate
    if \cs~isa(q['EVENT'], hv['E']['CONCEPT']) then iterate
    if q['ROLES']['agent']~isA(.String) then had = q['ROLES']['agent']
  end
  return had \== '' & had \== who

::method addAttrs
  use arg e, attrs
  do a over attrs~subWords
    if a~left(2) == 'D:' then iterate
    if wordpos(a, e~attrs) = 0 then e~attrs = (e~attrs a)~strip
  end

::method makeOf
  expose cs
  use arg core
  e = self~newEntity(core['CONCEPT'])
  /* a thing first named in "had never carried a green jar", "the purple jar
     could sit", "needed five jars", or a tally "One jar glowed" is spoken
     of, not in the world, so COUNT leaves it out (v0.38, Grok's Rosie) */
  mp = self~mkProp
  if mp~isA(.Directory) then if mp['ACT'] == 'narrate' then do
    if mp['POL'] == '-' then e~hypo = 1
    if mp['MODAL'] \== '' then e~hypo = 1
    if self~mkRole == 'patient' then do
      mkNeed = self~lex~find(.array~of('needed'), 1, 'verb')
      if mkNeed \== .nil then if cs~isa(mp['EVENT'], mkNeed['E']['CONCEPT']) then e~hypo = 1
    end
    if self~mkCount == 1 then if wordpos(self~mkRole, 'agent holder') > 0 then e~hypo = 1
    if wordpos(self~mkRole, 'like instead') > 0 then e~hypo = 1      /* v0.89 */
  end
  e~attrs = core['ATTRS']
  e~introAttrs = core['ATTRS']
  e~plural = core['PLURAL']
  whole = cs~wholeOf(core['CONCEPT'])
  /* a branch joins the latest tree; a nose is never guessed onto an animal */
  if whole \== '' then if cs~isa(whole, self~lex~nameConcept) then whole = ''
  if whole \== '' then do
    w = self~findOf(whole, '', '')
    if w == .nil then if wordpos(whole, core['ATTRS']) > 0 then do
      we = self~newEntity(whole)
      w = we~id
    end
    if w \== .nil then e~partOf = w
  end
  return e

/* v0.84: "This morning was hot", "Yesterday was fine": the time is what is
   told of, not when. The phrase, or .nil. */
::method timeThatIs
  expose lex
  use arg t, i
  if i >= t~items then return .nil
  if wordpos(t[i], 'this that last next yesterday today tomorrow the') = 0 then return .nil
  c = lex~find(t, i, 'adv')
  if t[i] == 'the' then do      /* "The next day was cold" (v0.116) */
    if c == .nil then return .nil
    if c['LEN'] \= 3 then return .nil
  end
  else  if wordpos(t[i], 'yesterday today tomorrow') > 0 then c = lex~find(t, i, 'noun')
  else if c \== .nil then if c['LEN'] \= 2 then return .nil
  if c == .nil then return .nil
  k = i + c['LEN']
  if k >= t~items then return .nil
  if wordpos(t[k], 'is was') = 0 then return .nil
  ref = .Directory~new
  ref['KIND'] = 'deixis'
  ref['CONCEPT'] = c['E']['CONCEPT']
  ref['NEXT'] = k
  return ref

/* v0.84: is the "it" of this clause the weather or the time: "It rained",
   "It was a hot day", "It was the worst day of my life"? */
::method itsTime
  expose lastSubj ents
  use arg p, role
  if p == .nil then return .false
  if \p~isA(.Directory) then return .false
  if p~hasIndex('WEATHER') then return .true
  /* "He goes by train. It takes him an hour." (v0.117): the going does */
  if role == 'agent' then if p['ROLES']~hasIndex('patient') then if p['ROLES']['patient']~isA(.Directory) then if self~timeUnit(p['ROLES']['patient']) then if p~hasIndex('TAKESTIME') then return .true
  if role \== 'holder' then return .false
  /* "It is true that Kim came" (v0.112): nothing the text has named */
  if p~hasIndex('ITEXPL') then return .true
  if p['ROLES']~hasIndex('attr') then if p['ROLES']~hasIndex('content') then do
    pl = p['ROLES']['content']
    if pl~isA(.Directory) then if pl~hasIndex('THATCL') then return .true
  end
  /* "It was cold outside" (v0.86): not the dog of the sentence before */
  if p['ROLES']~hasIndex('attr') then if p['ROLES']~hasIndex('at') then do
    pl = p['ROLES']['at']
    if pl~isA(.Directory) then if pl['NP']~isA(.Directory) then if pl['NP']['KIND'] == 'deixis' then if self~inClass(pl['NP']['CONCEPT'], '*outdoors') then return .true
  end
  if p['ROLES']~hasIndex('kind') then if p['ROLES']['kind']~isA(.String) then return self~inClass(p['ROLES']['kind'], '*when')
  /* "It was very windy" (v0.119): the weather, and not the sea */
  if p['ROLES']~hasIndex('attr') then if p['ROLES']['attr']~isA(.String) then if words(p['ROLES']['attr']) = 1 then if self~inClass(p['ROLES']['attr'], '*weather-like') then return .true
  if \p['ROLES']~hasIndex('ident') then return .false
  np = p['ROLES']['ident']
  if \np~isA(.Directory) then return .false
  /* "Tom heard a noise. It was only the cat.", "It was Tom." (v0.117): who it
     was, and not that the room was a cat */
  /* but "A little nose appeared. It was Molly the mouse." says whose nose */
  if lastSubj \== '' then if ents~hasIndex(lastSubj) then if self~inClass(ents[lastSubj]~concept, '*bodily') then return .false
  if np['KIND'] == 'name' then return .true
  if np~hasIndex('CORE') then if np['CORE'] \== .nil then if self~livingKind(np['CORE']['CONCEPT']) then return .true
  if np~hasIndex('CONCEPT') then if np['CONCEPT'] \== .nil then if self~inClass(np['CONCEPT'], '*when') then return .true
  if \np~hasIndex('CORE') then return .false
  if np['CORE'] == .nil then return .false
  return self~inClass(np['CORE']['CONCEPT'], '*when')

/* v0.113: "let the boys go", "saw the boys leave": what they did, and not
   "the boys' go", "a leave of boys". The noun is at i; after it a plain verb,
   and before it a verb of letting, making or seeing */
::method seenDoing
  expose lex
  use arg toks, i, n
  j = i + n['LEN']
  if j > toks~items then return .false
  base = .false
  do c over lex~candidates(toks, j)
    if c['E']['POS'] == 'verb' then if c['E']['FEATS']['form'] == 'base' then base = .true
  end
  if \base then return .false
  do k = i - 1 to max(1, i - 4) by -1
    if wordpos(toks[k], 'let lets') > 0 then return .true
    if \(n['E']['FEATS']~hasIndex('num') | self~inClass(n['E']['CONCEPT'], '*body')) then iterate
    if wordpos(toks[k], 'make makes made see sees saw seen watch watches watched hear hears heard feel felt help helps helped') > 0 then return .true
  end
  return .false

/* verbs that can have "a lot" as their thing (v0.117) */
::constant lotsTaken "eat eats ate eaten drink drinks drank know knows knew have has had get gets got buy buys bought learn learns learned learnt do does did done cost costs say says said see sees saw earn earns earned spend spends spent pay pays paid owe owes owed give gives gave take takes took want wants wanted lose loses lost find finds found make makes made sell sells sold read reads own owns owned need needs needed"

/* verbs whose past is their plain form */
::constant unchanging "put cut hit set let shut hurt read cast cost split spread beat burst bet quit"

/* v0.113: "sat down and read a book": read is past there, its form does not
   say. One of the two must be past by its form, or both unchanging */
::method sameTense
  expose lex
  use arg toks, i, j
  past = 0
  do k over .Array~of(i, j)
    if wordpos(toks[k], self~unchanging) > 0 then iterate
    ok = .false
    do c over lex~candidates(toks, k)
      if c['E']['POS'] == 'verb' then if c['E']['FEATS']['form'] == 'past' then ok = .true
    end
    if \ok then return .false
    past = past + 1
  end
  return past > 0 | toks[i] \== toks[j]

/* v0.117: TOKS with the noun in place of "one" (another one, a red one, the
   blue one) or after "the other", and OTHER, the word it stood for; .nil when
   there is no such word, or nothing of a kind to take it from */
::method otherOne
  expose lex ents props order
  use arg toks
  n = toks~items - (wordpos(toks[toks~items], '. !') > 0)
  at = 0
  other = .false
  do k = 2 to n
    if toks[k] == 'one' then do
      if k < n then if lex~find(toks, k + 1, 'noun') \== .nil & lex~find(toks, k + 1, 'verb prep conj') == .nil then iterate
      if k < n then if toks[k + 1] == 'of' then iterate
      if toks[k - 1] == 'another' then at = k
      if toks[k - 1] == 'other' then if k > 2 then if toks[k - 2] == 'the' then do
        at = k
        other = .true
      end
      if at = 0 then if k > 2 then if lex~find(toks, k - 1, 'adj') \== .nil then if wordpos(toks[k - 2], 'a an the') > 0 then at = k
    end
    else if toks[k] == 'other' then if toks[k - 1] == 'the' then do
      /* not "one after the other" */
      if toks~section(max(1, k - 4), min(k - 1, 3))~hasItem('one') then iterate
      if k < n then if toks[k + 1] == 'one' then iterate
      if k < n then if lex~find(toks, k + 1, 'noun adj num') \== .nil then if wordpos(toks[k + 1], 'is was has had') = 0 then iterate
      if k < n then if wordpos(toks[k + 1], 'day side') > 0 then iterate
      at = k + 1
      other = .true
    end
    if at > 0 then leave
  end
  some = .false
  /* "had to buy another" (v0.118) */
  if at = 0 then if n > 2 then if toks[n] == 'another' then if lex~find(toks, n - 1, 'verb') \== .nil then at = n + 1
  /* "baked some bread. Her brother wanted some." */
  if at = 0 then if n > 2 then if toks[n] == 'some' then if lex~find(toks, n - 1, 'verb') \== .nil then do
    at = n + 1
    some = .true
  end
  /* "gave some to his neighbours", "He had too many" (v0.119) */
  if at = 0 then do k = 3 to n
    if toks[k] \== 'some' & toks[k] \== 'many' then iterate
    if toks[k] == 'many' then if wordpos(toks[k - 1], 'too very so') = 0 | k < n then iterate
    if toks[k] == 'some' then if k = n then iterate
    if toks[k] == 'some' then if toks[k + 1] \== 'to' & toks[k + 1] \== 'for' then iterate
    if lex~find(toks, k - 1 - (toks[k] == 'many'), 'verb') == .nil then iterate
    at = k + 1
    some = .true
    leave
  end
  if at = 0 then return .nil
  noun = ''
  /* not "Kim is the tall one" */
  if \other then do k = 2 to at - 1
    if wordpos(toks[k], 'is was are were am be') > 0 then if self~isName(toks[1]) | wordpos(toks[1], 'he she i you we they') > 0 then return .nil
  end
  /* where somebody went is not what was bought there */
  places = ''
  do k = order~items to max(1, order~items - 6) by -1
    r = props[order[k]]['ROLES']
    do x over r~allIndexes
      if r[x]~isA(.String) then if r[x]~pos('@') > 0 then places = places r[x]~substr(r[x]~pos('@') + 1)
    end
  end
  /* the thing last handled, or for "the other" one of a number */
  do k = order~items to max(1, order~items - 6) by -1 until noun \== ''
    r = props[order[k]]['ROLES']
    do x over .Array~of('patient', 'agent', 'holder')
      if \r~hasIndex(x) then iterate
      id = r[x]
      if \id~isA(.String) then iterate
      if some then if id~left(6) == 'KINDS:' then do      /* "grows tomatoes ... gave some away" */
        parse var id 'KINDS:' kc '/' .
        if wordpos('/', kc) = 0 then noun = lex~label('N/'kc'/pl')
        if noun \== '' then leave
      end
      if \ents~hasIndex(id) then iterate
      e = ents[id]
      if e~name \== '' | e~members \== '' then iterate
      if other then if \e~plural then if e~kindFrom == '' then iterate
      if \other then if (x \== 'patient' & \some) | wordpos(id, places) > 0 then iterate
      w = lex~label('N/'e~concept'/'word('sg pl', 1 + (some & e~plural == 1)))
      if some then if e~plural \== 1 then if e~amount == '' then if wordpos(lex~find(.Array~of('some'), 1, 'adj')['E']['CONCEPT'], e~attrs) = 0 then iterate
      if w == '' | w~words > 1 then iterate
      noun = w
      leave
    end
  end
  if noun == '' then return .nil
  out = .Directory~new
  if at <= toks~items then if toks[at] == 'one' then out['TOKS'] = toks~section(1, at - 1)~~append(noun)~~appendAll(toks~section(at + 1))
  if \out~hasIndex('TOKS') then out['TOKS'] = toks~section(1, at - 1)~~append(noun)~~appendAll(toks~section(at))
  out['OTHER'] = 'one'
  if other then out['OTHER'] = 'other one'
  return out

/* v0.113: is the comma at k the first of "V1 ..., V2 ... and V3 ..."? All
   three in one tense, and no clause word between */
::method oneOfDoings
  expose lex
  use arg toks, k, v1
  if k + 3 > toks~items then return .false
  if lex~find(toks, k + 1, 'verb') == .nil | lex~find(toks, k + 1, 'adj') \== .nil then return .false
  if \self~sameTense(toks, v1, k + 1) then return .false
  do m = k + 2 to toks~items - 1
    if wordpos(toks[m], 'that which who when because if unless while but or') > 0 then return .false
    if toks[m] == 'and' then do
      if lex~find(toks, m + 1, 'verb') == .nil then return .false
      return self~sameTense(toks, k + 1, m + 1)
    end
  end
  return .false

/* v0.116: "neither smokes nor drinks", "both sang and danced", "not only sang
   but also danced", "Kim as well as Tom left": the sentences they come to */
::method pairedDoings
  expose lex
  use arg toks, de
  k = 0
  do m = 2 to de - 2
    if wordpos(toks[m], 'neither both only well either') > 0 then do
      k = m
      leave
    end
  end
  if k = 0 then return .nil
  w = toks[k]
  if w == 'well' then do
    if toks[k - 1] \== 'as' | toks[k + 1] \== 'as' | k < 3 then return .nil
    np = self~parseNP(toks, k + 2)
    if np == .nil then return .nil
    if np['NEXT'] > de then return .nil
    if lex~find(toks, np['NEXT'], 'verb aux modal') == .nil then return .nil
    return .Array~of(toks~section(1, k - 2)~~append('and')~~appendAll(toks~section(k + 2)))
  end
  if w == 'only' then do
    if toks[k - 1] \== 'not' | k < 3 then return .nil
    if lex~find(toks, k + 1, 'verb') == .nil then return .nil
    j = toks~index('but')
    if j == .nil then return .nil
    if j < k + 2 then return .nil
    a = j - 1
    if toks[a] == ',' then a = a - 1
    b = j + 1
    if toks[b] == 'also' then b = b + 1
    if lex~find(toks, b, 'verb') == .nil then return .nil
    return .Array~of(toks~section(1, k - 2)~~appendAll(toks~section(k + 1, a - k))~~append('and')~~appendAll(toks~section(b)))
  end
  v1 = lex~find(toks, k + 1, 'verb')
  if v1 == .nil then return .nil
  link = word('nor and or', wordpos(w, 'neither both either'))
  j = 0
  do m = k + 2 to de - 1
    if toks[m] == link then j = m
  end
  if j = 0 then return .nil
  v2 = lex~find(toks, j + 1, 'verb')
  if v2 == .nil then return .nil
  s = toks~section(1, k - 1)
  if w == 'both' then return .Array~of(s~copy~~appendAll(toks~section(k + 1)))
  aux = lex~find(toks, k - 1, 'modal') \== .nil | wordpos(toks[k - 1], 'did does do') > 0
  if w == 'either' then do
    if \aux then return .nil
    return .Array~of(s~copy~~appendAll(toks~section(k + 1)))
  end
  a = toks~section(k + 1, j - k - 1)
  b = toks~section(j + 1)
  if aux then return .Array~of(s~copy~~append('not')~~appendAll(a)~~append('.'), self~sameAgain(s~copy)~~append('not')~~appendAll(b))
  f = v1['E']['FEATS']['form']
  if v2['E']['FEATS']['form'] \== f then return .nil
  if wordpos(f, 'past pres3 base') = 0 then return .nil
  b1 = lex~label('V/'v1['E']['CONCEPT']'/base')
  b2 = lex~label('V/'v2['E']['CONCEPT']'/base')
  if b1 == '' | b2 == '' then return .nil
  a[1] = b1
  b[1] = b2
  d = word('did does do', wordpos(f, 'past pres3 base'))
  return .Array~of(s~copy~~append(d)~~append('not')~~appendAll(a)~~append('.'), self~sameAgain(s~copy)~~append(d)~~append('not')~~appendAll(b))

/* v0.111: the words of "S1, so S2" and "S1 was so tired that S2" with because
   first, or .nil. Both halves must read whole by themselves */
::method soBecause
  expose lex
  use arg toks, de
  if de < 5 then return .nil
  if de = toks~items then return .nil
  if toks[de + 1] \== '.' then return .nil
  do w over .Array~of('because', 'if', 'when', 'while', 'although', 'unless', 'who', 'which')
    if toks~hasItem(w) then return .nil
  end
  k = toks~index('so')
  if k == .nil then return .nil
  if k < 3 | k > de - 2 then return .nil
  a = .nil
  if toks[k + 1] == 'that' then return .nil
  if k + 2 < de then if toks[k + 2] == 'that' then if lex~find(toks, k + 1, 'adj') \== .nil then do
    a = toks~section(1, k + 1)
    b = toks~section(k + 3)
  end
  if a == .nil then do
    m = k - 1
    if toks[m] == ',' then m = m - 1
    a = toks~section(1, m)
    b = toks~section(k + 1)
    if a~hasItem(',') then return .nil
    if wordpos(b[1], 'did does do is was are were can could will would has have much many far that') > 0 then return .nil
  end
  if \self~opensClause(a~copy~~append('.')) then return .nil
  if \self~opensClause(b) then return .nil
  if \self~readsWhole(a~copy~~append('.')) then return .nil
  if \self~readsWhole(b) then return .nil
  return .Array~of('because')~~appendAll(a)~~append(',')~~appendAll(b)

/* v0.108: a doing inside another: "keep it running all night", "wanted to
   wait ten minutes": the time is how long, not what is run or waited */
::method spanFix
  expose lex
  use arg p
  roles = p['ROLES']
  if roles~hasIndex('duration') then return
  np = roles['patient']
  if \np~isA(.Directory) then return
  if \np~hasIndex('CORE') | np['KIND'] == 'def' then return
  if np['CORE'] == .nil then return
  if \self~inClass(np['CORE']['CONCEPT'], '*span') then return
  ok = self~inClass(p['EVENT'], '*lasting')
  if \ok then do
    ok = np['KIND'] == 'all' & \np['CORE']['PLURAL'] & \self~inClass(p['EVENT'], '*spends')
  end
  if \ok then return
  roles~remove('patient')
  if np['KIND'] == 'every' then roles['time'] = np
  else roles['duration'] = self~spanRole(np)
  return

/* v0.110: "The girl with the red coat left.", "Kim saw the man with the hat.":
   with tells whose it is, and the words are read as "who had". Before the verb
   it can be nothing else; after one it is so only for what is worn or a part
   of the body, and a verb nobody does with such a thing (class *met). "Kim
   hit the man with the hat" may be either, and stays as it was */
::method withHad
  expose lex
  use arg toks
  n = toks~items - 1
  k = toks~index('with')
  if k == .nil then return toks
  if k < 3 | k + 2 > n then return toks
  do w over .Array~of('who', 'that', 'which', 'whose')
    if toks~hasItem(w) then return toks
  end
  b = self~parseNP(toks, k + 1)
  if b == .nil then return toks
  bc = self~npConcept(b)
  if bc == '' then return toks
  if self~livingKind(bc) then return toks
  a = self~parseNP(toks, 1)
  st = 1
  if a == .nil then return toks
  if a['NEXT'] \= k then do
    /* after the verb: to the end, and the verb right before the thing met */
    if b['NEXT'] <= n then return toks
    v = lex~find(toks, a['NEXT'], 'verb')
    if v == .nil then return toks
    if \self~inClass(v['E']['CONCEPT'], '*met') then return toks
    if \self~inClass(bc, '*worn') & \self~inClass(bc, '*bodily') then return toks
    st = a['NEXT'] + v['LEN']
    a = self~parseNP(toks, st)
    if a == .nil then return toks
    if a['NEXT'] \= k then return toks
  end
  else do
    v = lex~find(toks, b['NEXT'], 'verb')
    if v == .nil then return toks
    if v['E']['FEATS']['form'] == 'base' | v['E']['FEATS']['form'] == 'ing' then return toks
  end
  ac = self~npConcept(a)
  if ac == '' then return toks
  if \self~livingKind(ac) then return toks
  if a['KIND'] == 'name' then return toks
  return toks~section(1, k - 1)~~append('who')~~append('had')~~appendAll(toks~section(k + 1))

/* the concept a parsed thing is called by, or '' */
::method npConcept
  use arg np
  if \np~hasIndex('CORE') then return ''
  if np['CORE'] == .nil then return ''
  return np['CORE']['CONCEPT']

/* a span of time as how long something lasts, said with no for (v0.108) */
::method spanRole
  use arg np
  sp = .Directory~new
  sp['ROLE'] = 'duration'
  sp['REL'] = self~lex~find(.Array~of('for'), 1, 'prep')['E']['CONCEPT']
  sp['WORD'] = 'for'
  sp['NP'] = np
  sp['NEXT'] = np['NEXT']
  return sp

/* does a time stand at token i: "all day", "the whole day", "tomorrow"? (v0.84) */
::method timeAt
  expose lex
  use arg t, i
  if self~whenAt(t, i) > 0 then return .true
  if t[i] == 'every' | t[i] == 'each' then return .true
  if lex~find(t, i, 'time') \== .nil then return .true
  np = self~parseNP(t, i)
  if np == .nil then return .false
  if \np~hasIndex('CORE') then return .false
  if np['CORE'] == .nil then return .false
  return self~inClass(np['CORE']['CONCEPT'], '*when')

/* resolve a parsed ref to an entity id (or a value). event/role give
   the preconditions a pronoun must meet. */
::method resolveRef
  expose ents cs lex findings
  use arg ref, ctx, role, p
  if ref == .nil then return ''
  if \ref~isA(.Directory) then return ref
  /* for makeOf: is a new thing only spoken of, not in the world? (v0.38) */
  self~mkRole = role
  self~mkProp = p
  self~mkCount = ''
  if ref~hasIndex('COUNT') then self~mkCount = ref['COUNT']
  kind = ref['KIND']
  /* v0.73: what remains is never the whole: its own thing, or unread */
  if ref~hasIndex('CORE') then if ref['CORE'] \== .nil then if ref['CORE']['REMAINING'] == 1 then return self~resolveRemaining(ref, ctx, p)
  select
    when kind == 'held' then do
      self~mention(ref['ID'])
      return ref['ID']
    end
    when kind == 'short' then return self~resolveShort(ref, role, p)
    when kind == 'share' then do
      id = self~resolveRef(ref['INNER'], ctx, role, p)
      if self~missRef \== '' then return ''
      if \ents~hasIndex(id) then do
        self~missRef = ref['WORDS'] 'of it'
        return ''
      end
      e = self~partEntity(id)
      e~share = ref['SHARE']
      e~shareWords = ref['WORDS']
      return e~id
    end
    when kind == 'name' then do
      if ref~hasIndex('STATES') then id = self~statedName(ref['LABEL'], ref['HEAD'], ref['STATES'], ref['STWORDS'], ref['CAPS'])
      else if self~whichBearer(ref['LABEL']) then do
        self~missRef = ref['LABEL']
        return ''
      end
      else if ref~hasIndex('FULL') then id = self~fullNamed(ref['LABEL'], ref['FULL'])
      else id = self~nameEntity(self~byLastName(ref['LABEL']))
      if id == '' then do
        self~missRef = ref['LABEL']
        return ''
      end
      /* v0.71: a name with its kind in it ("Jar A", "Lake Crystal") is
         that kind from its first mention */
      if ref~hasIndex('TYPE') then if ents[id]~concept == lex~nameConcept then if self~mentionCount(id) = 0 then ents[id]~concept = ref['TYPE']
      if ref~hasIndex('APPOS') then if cs~isa(ref['APPOS'], ents[id]~concept) then ents[id]~concept = ref['APPOS']
      self~mention(id)
      return id
    end
    when kind == 'pron' then do
      f = ref['FEATS']
      who = f['ref']
      /* v0.78: "Kim did it": an act, not the last thing named */
      if role == 'patient' then if p \== .nil then if wordpos(ref['LABEL'], 'it that this') > 0 then if p['EVENT'] == lex~find(.Array~of('did'), 1, 'verb')['E']['CONCEPT'] then do
        /* v0.82: in what is written, an act the reader is not told: kept as
           itself, never taken for a thing and never what a later "it" is */
        if ctx \== .nil then if ctx['WRITTEN'] == 1 then do
          e = self~newEntity('')
          if ref['LABEL'] == 'it' then e~unnamed = 'it'
          else e~demo = ref['LABEL']
          return e~id
        end
        self~missRef = ref['LABEL']
        return ''
      end
      /* I / you with nobody known to be speaking: unread, never a blank subject */
      if who == 'speaker' | who == 'addressee' then do
        v = ''
        if ctx \== .nil then do
          if who == 'speaker' then v = ctx['SPEAKER']
          else v = ctx['ADDRESSEE']
        end
        if v == .nil then v = ''
        if v == '' then if ctx \== .nil then if ctx['WRITTEN'] == 1 then do
          if who == 'speaker' then return self~personOf('writer')
          return self~personOf('reader')
        end
        if v == '' then self~missRef = ref['LABEL']
        return v
      end
      /* v0.68: himself, herself, itself: the subject of this clause */
      if who == 'self' then do
        v = ''
        if p \== .nil then do
          pr = p['ROLES']
          if pr~hasIndex('agent') then v = pr['agent']
          else if pr~hasIndex('holder') then v = pr['holder']
        end
        if v~isA(.Directory) then v = ''
        if v == '' then self~missRef = ref['LABEL']
        else self~mention(v)
        if p \== .nil then p['SELFWORD'] = ref['LABEL']
        return v
      end
      /* nobody / everyone: no single referent; the reader does not invent one */
      if who == 'none' then do
        self~missRef = ref['LABEL']
        return ''
      end
      /* "It rained" (v0.84): the weather, one thing for the whole text, and
         never what a later "it" means */
      if ref['LABEL'] == 'it' then if wordpos(role, 'agent holder') > 0 then if self~itsTime(p, role) then do
        do wid over ents~allIndexes
          if ents[wid]~demo == 'it' then if ents[wid]~concept == lex~entries['*sky'][1]['CONCEPT'] then return wid
        end
        e = self~newEntity(lex~entries['*sky'][1]['CONCEPT'])
        e~demo = 'it'
        return e~id
      end
      if who == 'new' then do
        e = self~newEntity(f['need'])
        e~intro = 'someone'
        if \cs~isa(f['need'], lex~nameConcept) then e~intro = 'something'
        self~mention(e~id)
        return e~id
      end
      if who == 'we' then do
        sp = ''
        if ctx \== .nil then sp = ctx['SPEAKER']
        if sp == .nil then sp = ''
        if sp == '' then do
          if ctx \== .nil then if ctx['WRITTEN'] == 1 then return self~personOf('we')
          self~missRef = ref['LABEL']
          return ''
        end
        ad = ctx['ADDRESSEE']
        if ad == .nil then ad = ''
        if ad == '' then if self~party \== '' then do
          if words(self~party) = 1 then return self~party
          return self~groupOf(self~party)
        end
        return self~groupOf(sp ad)
      end
      id = self~pronoun(ref, role, p)
      if id~pos('KINDS:') = 1 then return id      /* "Dogs are fast but they bite" (v0.80) */
      if p \== .nil then if id \== '' then do      /* who was meant by a pronoun, and as what (v0.119) */
        if \p~hasIndex('BYPRON') then p['BYPRON'] = .Directory~new
        p['BYPRON'][role] = id
      end
      /* v0.94: what else the pronoun agrees with is kept beside the choice
         (reading: `alsoFits`), nearest first, three at most. The choice is by
         rule (the subject stays the subject, "it" is the thing just handled);
         the text does not always bear it out. */
      if p \== .nil then if id \== '' then if ents~hasIndex(id) then if self~pronAlso \== .nil then do
        al = ''
        do x over self~pronAlso
          if x == id then iterate
          if wordpos(x, ents[id]~members) > 0 then iterate
          if wordpos(id, ents[x]~members) > 0 then iterate
          if words(al) < 3 then al = al x
        end
        if al \== '' then do
          if \p~hasIndex('ALSOFITS') then p['ALSOFITS'] = .Array~new
          p['ALSOFITS']~append(.Array~of(role, ref['LABEL'], id, al~strip))
        end
      end
      /* "These are the steps" after two people: not them (v0.81) */
      if id \== '' then if f~hasIndex('demo') then if ents~hasIndex(id) then if ctx \== .nil then if ctx['WRITTEN'] == 1 then do gm over self~membersOf(id)~subWords
        if ents~hasIndex(gm) then if cs~isa(ents[gm]~concept, lex~nameConcept) then id = ''
      end
      /* "This was the worst meal" after a note: not the note (v0.84) */
      if id \== '' then if f~hasIndex('demo') | ref['LABEL'] == 'it' then if role == 'holder' then if ents~hasIndex(id) then if ctx \== .nil then if ctx['WRITTEN'] == 1 then if p \== .nil then if p['ROLES']~hasIndex('ident') then do
        idn = p['ROLES']['ident']
        if idn~isA(.Directory) then if idn~hasIndex('CORE') then if idn['CORE'] \== .nil then do
          idc = idn['CORE']['CONCEPT']
          if \cs~isa(idc, ents[id]~concept) then if \cs~isa(ents[id]~concept, idc) then do
            if f~hasIndex('demo') then id = ''
            else if p~hasIndex('IDATTRS') | p['ROLES']~hasIndex('content') then do
              /* "It was the best food" after a world: some thing not named */
              e = self~newEntity(f['need'])
              e~demo = 'it'
              return e~id
            end
          end
        end
      end
      /* v0.80: "This is good": what the writer points at, not named. It is a
         thing of its own, never taken for one of the text's. */
      if id == '' then if f~hasIndex('demo') then if ctx \== .nil then if ctx['WRITTEN'] == 1 then do
        e = self~newEntity(f['need'])
        e~demo = ref['LABEL']
        if f['num'] == 'pl' then e~plural = .true
        return e~id      /* not a mention: "my book" later is not this */
      end
      /* v0.81: "I warmly recommend her", in a text that has brought in nobody
         she could be: somebody of whom nothing else is known */
      if id == '' then if ctx \== .nil then if ctx['WRITTEN'] == 1 then if self~nobodyFor(f, p) then do
        e = self~newEntity('')
        if f~hasIndex('need') then e~concept = f['need']
        e~unnamed = self~unnamedFor(f)
        if e~unnamed == 'they' then e~plural = .true
        if f~hasIndex('gender') then e~gender = f['gender']
        id = e~id
      end
      if id == '' then self~missRef = ref['LABEL']
      else if f~hasIndex('gender') then if ents[id]~gender == '' then ents[id]~gender = f['gender']
      self~mention(id)
      return id
    end
    when kind == 'clock' then return 'CLOCK:'ref['MIN']
    when kind == 'there' then do
      if self~lastPlace == '' then do
        /* "I lived there" (v0.81): a place pointed at, not named */
        if ctx \== .nil then if ctx['WRITTEN'] == 1 then do
          e = self~newEntity(self~lex~placeConcept)
          e~demo = 'there'
          return e~id
        end
        self~missRef = 'there'
        return ''
      end
      return self~lastPlace
    end
    when kind == 'allof' then do
      inner = ref['INNER']
      /* v0.85: "all three of the cakes" is the three cakes, all of them */
      if ref['COUNT'] \== '' then if inner~hasIndex('CORE') then if inner['CORE'] \== .nil then if wordpos(inner['KIND'], 'def poss') > 0 then if inner['CORE']['PLURAL'] then if self~countable(inner['CORE']['CONCEPT'])~items = 0 then do
        id = self~resolveCounted(ref, inner, ctx, role, p)
        self~sayAll(p, id, ref)
        return id
      end
      id = self~resolveRef(inner, ctx, role, p)
      self~sayAll(p, id, ref)
      known = words(self~membersOf(id))
      /* a group with a number and no list (v0.85) */
      if ents~hasIndex(id) then if ents[id]~plural then if ents[id]~members == '' then do
        known = ref['COUNT']
        if datatype(self~counts[id], 'W') then known = self~counts[id]
      end
      if ref['COUNT'] \== '' then if ents~hasIndex(id) then if known \= ref['COUNT'] then do
        fd = .Directory~new
        fd['TYPE'] = 'COUNT'
        fd['WHAT'] = 'all'
        fd['CLAIMED'] = ref['COUNT']
        fd['ACTUAL'] = known
        fd['CONCEPT'] = lex~nameConcept
        fd['TRUE'] = .false
        fd['PROP'] = p
        findings~append(fd)
      end
      return id
    end
    when kind == 'poss' then if ref~hasIndex('APPNAME') then do
      /* my brother, Noah */
      owner = self~resolveRef(ref['OWNER'], ctx, 'owner', p)
      id = self~nameEntity(ref['APPNAME'])
      e = ents[id]
      if cs~isa(ref['CORE']['CONCEPT'], e~concept) then e~concept = ref['CORE']['CONCEPT']
      e~relation = ref['CORE']['CONCEPT']
      e~relOf = owner
      self~mention(id)
      return id
    end
    else do
      owner = self~resolveRef(ref['OWNER'], ctx, 'owner', p)
      core = ref['CORE']
      /* v0.73: "her acorns" is never the one acorn she gave away */
      id = self~findOf(core['CONCEPT'], core['ATTRS'], owner, core['PLURAL'])
      /* v0.106: but "the second page of the book" is never the first */
      if id == .nil then if \ref~hasIndex('ORDOF') then do
        id = self~findOf(core['CONCEPT'], '', owner, core['PLURAL'])
        if id \== .nil then self~addAttrs(ents[id], core['ATTRS'])
      end
      if id == .nil then do
        id = self~findOf(core['CONCEPT'], core['ATTRS'], '', core['PLURAL'])
        /* Pip's head is not Molly's head: a part already belongs to its whole */
        if id \== .nil then if ents[id]~owner \== '' | ents[id]~partOf \== '' then id = .nil
        /* "Kim's dog" is not Rex, a dog told of by name (v0.77) */
        if id \== .nil then if ents[id]~intro == 'called' then id = .nil
        /* nor are the acorns Mara had Pip's acorns (v0.73) */
        if id \== .nil then if self~hadByOther(id, owner) then id = .nil
      end
      if ref~hasIndex('COUNT') then if id \== .nil then if self~countClash(id, ref['COUNT']) then id = .nil
      /* v0.77: "12 cups of sugar" with no "the" or "her" is a new twelve,
         as "twelve acorns" is */
      if ref~hasIndex('COUNT') then if ref['COUNT'] \== '' then if ref['DET'] == 'bare' then id = .nil
      if id == .nil then do
        e = self~makeOf(core)
        if ref~hasIndex('COUNT') then self~setCount(e, ref)
        e~intro = 'poss'
        if ref['DET'] == 'indef' then e~intro = 'indef'
        whole = cs~wholeOf(core['CONCEPT'])
        isPart = .false
        if whole \== '' then if ents~hasIndex(owner) then if cs~isa(ents[owner]~concept, whole) then isPart = .true
        if isPart then e~partOf = owner
        else e~owner = owner
        id = e~id
      end
      else if ents[id]~owner == '' then ents[id]~owner = owner
      self~mention(id)
      return id
    end
    when kind == 'def' then do
      core = ref['CORE']
      id = self~findOf(core['CONCEPT'], core['ATTRS'], '', core['PLURAL'])
      if id \== .nil then if self~countClash(id, ref['COUNT']) then id = .nil
      if id == .nil then do
        id = self~findOf(core['CONCEPT'], '', '', core['PLURAL'])
        if id \== .nil then if self~countClash(id, ref['COUNT']) then id = .nil
        /* "the Russian guns" are not "the British guns" (proper adjectives
           pick a thing out), and "the northwest pylon" is not "the northeast
           pylon" (two values of one slot). "The soft leaf" after "a green
           leaf" is the same leaf: new words of another slot add to it. */
        if id \== .nil then if self~properClash(ents[id]~attrs, core['ATTRS']) then id = .nil
        if id \== .nil then if self~slotClash(ents[id]~attrs, core['ATTRS']) then id = .nil
        if id \== .nil then if self~kindClash(ents[id]~attrs, core['ATTRS']) then id = .nil
        /* v0.74: "One brass, one iron, one made of driftwood." was not
           read: "the iron key" is then not known to be the brass key */
        if id \== .nil then if core['ATTRS'] \== '' then if self~unreadSaid(core['ATTRS'], ents[id]) then id = .nil
        /* "One lantern glowed. ... The middle lantern hung": a thing only
           spoken of (a tally, a need) takes no new words (v0.38) */
        if id \== .nil then if ents[id]~hypo == 1 then if core['ATTRS'] \== '' then id = .nil
        /* "Mara had twelve acorns. ... the green acorns": some of the twelve,
           nobody said how many (v0.73) */
        if id \== .nil then if core['ATTRS'] \== '' then if core['PLURAL'] then if self~counts~hasIndex(id) then id = .nil
        /* "gave one to Tom. She ate the other apple." (v0.117): not that one */
        if id \== .nil then do wa over core['ATTRS']~subWords
          if wa == lex~find(.Array~of('other'), 1, 'adj')['E']['CONCEPT'] then id = .nil
        end
        /* "the largest dog" is not any dog there is (v0.82) */
        if id \== .nil then do wa over core['ATTRS']~subWords
          if wa~left(2) == 'W:' then id = .nil
        end
        if id \== .nil then self~addAttrs(ents[id], core['ATTRS'])
      end
      if id == .nil then id = self~bridge(core)
      if id == .nil then do
        e = self~makeOf(core)
        id = e~id
        /* v0.73: "the five acorns", five of which nothing was said before */
        if ref['COUNT'] \== '' then if ref['COUNT'] \== .nil then self~setCount(e, ref)
      end
      self~mention(id)
      return id
    end
    when kind == 'indef' then do
      core = ref['CORE']
      /* "Nobody fired a gun" (v0.82): not any gun, so not only mine */
      if p \== .nil then if p~hasIndex('NOSUBJ') then if ref['COUNT'] == '' | ref['COUNT'] == .nil then if \core['PLURAL'] then return 'KINDS:'||core['CONCEPT']||'/'||space('W:any' core['ATTRS'], 1, '+')
      /* "Six acorns remained": a count to check, not six new acorns */
      if ref['COUNT'] \== '' then if p \== .nil then do
        r = self~ruleFor(p['EVENT'])
        if r \== .nil then if r~pre == 'remains-if' then return 'COUNT:'core['CONCEPT']':'ref['COUNTC']':'ref['COUNT']
      end
      if ref~hasIndex('APPNAME') then do
        id = self~nameEntity(ref['APPNAME'])
        e = ents[id]
        if cs~isa(core['CONCEPT'], e~concept) then e~concept = core['CONCEPT']
        self~addAttrs(e, core['ATTRS'])
        if self~mentionCount(id) = 0 then do
          e~intro = 'called'
          e~introAttrs = core['ATTRS']
        end
        self~mention(id)
        return id
      end
      e = self~makeOf(core)
      e~intro = 'indef'
      if ref~hasIndex('AMOUNT') then e~amount = ref['AMOUNT']
      /* "three keys": the number, for the holdings rule (story_rules.cls) */
      if ref['COUNT'] \== '' then self~counts[e~id] = ref['COUNT']
      if ref['OTHER'] == 1 then e~intro = 'other'
      else self~maybeSame(e, p)
      self~mention(e~id)
      return e~id
    end
    when kind == 'every' then do
      if wordpos(role, 'agent holder patient') > 0 then if ref['CORE']~hasIndex('ATTRS') then if ref['CORE']['ATTRS'] \== .nil then if ref['CORE']['ATTRS'] \== '' then return 'KINDS:'||ref['CORE']['CONCEPT']||'/'||space('W:every' ref['CORE']['ATTRS'], 1, '+')
      return 'EVERY:'||ref['CORE']['CONCEPT']
    end
    when kind == 'ord' then return self~resolveOrdinal(ref)
    when kind == 'all' then return self~resolveAll(ref, p, role)
    when kind == 'partof' then do
      id = self~resolvePartOf(ref, ctx, p)
      if id == '' then self~missRef = 'one of them'
      else self~mention(id)
      return id
    end
    when kind == 'no' then do
      /* "no red dog ran" (v0.83): of the red ones */
      if wordpos(role, 'agent holder') > 0 then if ref['CORE']~hasIndex('ATTRS') then if ref['CORE']['ATTRS'] \== '' then return 'KINDS:'||ref['CORE']['CONCEPT']||'/'||ref['CORE']['ATTRS']~space(1, '+')
      /* "a sky with no lullaby" (v0.82) was "with lullaby": the no belongs to
         the phrase, where the statement has none to carry it */
      if wordpos(role, 'agent holder patient content kind ident') = 0 then return 'KINDS:'||ref['CORE']['CONCEPT']||'/W:no'
      if ref['CORE']['PLURAL'] then return 'KINDS:'||ref['CORE']['CONCEPT']
      return 'KIND:'||ref['CORE']['CONCEPT']
    end
    when kind == 'group' then do
      ids = ''
      do r over ref['REFS']
        ids = ids self~resolveRef(r, ctx, role, p)
      end
      g = self~groupOf(ids, ref~hasIndex('OR'))
      self~mention(g)
      return g
    end
    when kind == 'deixis' then return ref['CONCEPT']
    when kind == 'bare' then do
      core = ref['CORE']
      episodic = .false
      if p \== .nil then if p['FORM'] == 'past' then episodic = .true
      /* "the books in the box are red" (v0.82): those books, not the kind */
      if self~coming then episodic = .true
      if core~hasIndex('ANY') then return 'KINDS:'||core['CONCEPT']||'/'||core['ATTRS']~space(1, '+')
      /* dogs have very good noses: the kind keeps its adjectives */
      if core['PLURAL'] then if \episodic then do
        if core['ATTRS'] \== '' then return 'KINDS:'||core['CONCEPT']||'/'||core['ATTRS']~space(1, '+')
        return 'KINDS:'||core['CONCEPT']
      end
      if core['PLURAL'] then do
        e = self~makeOf(core)
        e~intro = 'bare'
        self~mention(e~id)
        return e~id
      end
      id = self~findOf(core['CONCEPT'], core['ATTRS'], '')
      if id == .nil then do
        e = self~makeOf(core)
        e~intro = 'bare'
        id = e~id
      end
      self~mention(id)
      return id
    end
    when kind == 'gerund' then do
      inner = self~newProp('content')
      inner['EVENT'] = ref['EVENT']
      if ref['PATIENT'] \== .nil then inner['ROLES']['patient'] = ref['PATIENT']
      /* v0.108: "Kim stopped eating meat", "kept running": her own doing.
         Not "enjoys singing", which may be another's */
      if role == 'patient' then if p \== .nil then if p~hasIndex('ROLES') then if p['ROLES']['agent']~isA(.String) then if self~inClass(p['EVENT'], '*own-deed') then inner['ROLES']['agent'] = p['ROLES']['agent']
      if role \== 'patient' then if p \== .nil then if p~hasIndex('ROLES') then self~doerOfDeed(p, role, inner)
      self~resolveProp(inner, ctx)
      self~store(inner)
      return inner['ID']
    end
    otherwise return ''
  end

/* the sixth acorn: the acorn carrying that number, or else the latest
   unnumbered acorn, which takes the number */
::method resolveOrdinal
  expose ents cs lastOrdConcept
  use arg ref
  cid = ''
  if ref['CORE'] \== .nil then cid = ref['CORE']['CONCEPT']
  if cid == '' then cid = lastOrdConcept
  if cid == '' then return ''
  if ref['ORDV'] == 'last' then do
    best = ''
    bv = -1
    do id over ents~allIndexes
      e = ents[id]
      if \cs~isa(e~concept, cid) then iterate
      if datatype(e~ordval, 'W') then if e~ordval > bv then do
        bv = e~ordval
        best = id
      end
    end
    if best \== '' then do
      self~mention(best)
      return best
    end
    /* "Kim ate the last cake" (v0.85), and no cakes are numbered: that cake.
       Nothing came back, and it was read as "Kim ate [someone]". */
    if ref['CORE'] == .nil then do
      self~missRef = 'the last one'
      return ''
    end
    core = ref['CORE']~copy
    core['ATTRS'] = space('W:last' core['ATTRS'])
    id = self~findOf(core['CONCEPT'], core['ATTRS'], '')
    if id == .nil then id = self~makeOf(core)~id
    self~mention(id)
    return id
  end
  do id over ents~allIndexes
    e = ents[id]
    if e~ordinal == ref['ORDC'] then if cs~isa(e~concept, cid) then do
      self~mention(id)
      return id
    end
  end
  do id over self~recent
    e = ents[id]
    if \cs~isa(e~concept, cid) then iterate
    if e~ordinal \== '' | e~members \== '' | e~plural | e~status \== '' then iterate
    e~ordinal = ref['ORDC']
    e~ordval = ref['ORDV']
    lastOrdConcept = cid
    self~mention(id)
    return id
  end
  /* v0.71: "the first school", with no school yet: a new one, labelled by
     its ordinal. Until v0.70 nothing came back and the sentence was read
     without its subject ("Had ten dogs."). */
  if ref['CORE'] \== .nil then do
    e = self~makeOf(ref['CORE'])
    e~ordinal = ref['ORDC']
    e~ordval = ref['ORDV']
    e~intro = 'ord'
    lastOrdConcept = cid
    self~mention(e~id)
    return e~id
  end
  self~missRef = 'the one with that number'
  return ''

/* singular, real things of a kind, in the world now */
::method countable
  expose ents cs
  use arg cid
  out = .Array~new
  do id over ents~allIndexes~sortWith(.CaselessComparator~new)
    e = ents[id]
    if \cs~isa(e~concept, cid) then iterate
    if e~plural | e~members \== '' | e~status \== '' then iterate
    if e~ofWhole \== '' then iterate
    if e~hypo == 1 | e~demo \== '' then iterate
    out~append(id)
  end
  return out

/* does a thing still remain (by the rules' remains-if condition)? */
::method remains
  expose remainsCond
  use arg id, p
  if remainsCond == '' then return .true
  return self~preState(id, 'x.'remainsCond, p) \== 'fail'

::method countFinding
  expose findings
  use arg kind, claimed, actual, p, cid
  fd = .Directory~new
  fd['TYPE'] = 'COUNT'
  fd['WHAT'] = kind
  fd['CLAIMED'] = claimed
  fd['ACTUAL'] = actual
  fd['CONCEPT'] = cid
  fd['TRUE'] = claimed = actual
  fd['PROP'] = p
  findings~append(fd)

/* all twelve acorns: every one there is, checked against the number given */
::method resolveAll
  use arg ref, p, role = ''
  cid = ref['CORE']['CONCEPT']
  /* v0.79: "all day", "all week" is one whole day. It was read as every
     day, which is another claim. v0.84: it is "the whole day". */
  if \ref['CORE']['PLURAL'] then if self~inClass(cid, '*when') then do
    wc = self~lex~find(.Array~of('whole'), 1, 'adj')
    if wc == .nil then do
      self~missRef = 'all (one whole time)'
      return ''
    end
    whole = ref~copy
    whole['CORE'] = ref['CORE']~copy
    whole['KIND'] = 'def'
    whole['CORE']['ATTRS'] = space(wc['E']['CONCEPT'] ref['CORE']['ATTRS'])
    return self~resolveRef(whole, .nil, role, p)
  end
  list = self~countable(cid)
  /* "worked all four days" (v0.84): no days are laid out in the text to be
     counted. It was a conflict, 4 against 0. */
  if ref['COUNT'] \== '' then if list~items = 0 then if self~inClass(cid, '*when') then do
    days = ref~copy
    days['KIND'] = 'def'
    return self~resolveRef(days, .nil, role, p)
  end
  /* v0.85: "Kim baked three cakes. Tom ate all three cakes": the cakes are
     one group with a number, not three things on a list. It was a conflict,
     3 against 0, and nothing was eaten. */
  if ref['COUNT'] \== '' then if list~items = 0 then do
    group = ref~copy
    group['KIND'] = 'def'
    id = self~resolveCounted(ref, group, .nil, role, p)
    self~sayAll(p, id, ref)
    return id
  end
  if ref['COUNT'] \== '' then self~countFinding('all', ref['COUNT'], list~items, p, cid)
  ids = ''
  do id over list
    ids = ids id
  end
  /* v0.66: all X with no X known yet is every X, as "every X" is; until
     v0.65 the role was left with nothing in it ("passed on all systems") */
  /* "all outstanding transactions" (v0.82) was every transaction */
  if wordpos(role, 'agent holder patient') > 0 then if ref['COUNT'] == '' then if ref['CORE']['ATTRS'] \== '' then return 'KINDS:'cid'/'space('W:every' ref['CORE']['ATTRS'], 1, '+')
  if ids == '' then if ref['COUNT'] == '' then return 'EVERY:'cid
  /* v0.67: so is all X when some are known: "the tests passed on all
     platforms" claims every platform, not only the ones named so far.
     "all the platforms" (allof) and "all twelve acorns" (a count) are the
     known ones. */
  if ref['COUNT'] == '' then return 'EVERY:'cid
  if ids == '' then return ''
  g = self~groupOf(ids)
  ents = self~ents
  ents[g]~intro = 'all'
  ents[g]~amount = ref['COUNTC']
  self~mention(g)
  return g

/* v0.85: all N of a group: the one known group of that number, or else the
   phrase with its number, "the three cakes" */
::method resolveCounted
  expose ents cs
  use arg ref, inner, ctx, role, p
  found = ''
  do id over ents~allIndexes~sortWith(.CaselessComparator~new)
    e = ents[id]
    if \e~plural then iterate
    if \cs~isa(e~concept, inner['CORE']['CONCEPT']) then iterate
    if self~counts[id] == ref['COUNT'] then found = found id
  end
  if words(found) = 1 then if inner['CORE']['ATTRS'] == '' then if inner['KIND'] == 'def' then do
    id = found~strip
    self~mention(id)
    return id
  end
  inner = inner~copy
  inner['COUNT'] = ref['COUNT']
  if ref~hasIndex('COUNTC') then inner['COUNTC'] = ref['COUNTC']
  return self~resolveRef(inner, ctx, role, p)

/* v0.85: said back with its all. The word for the number, or '' */
::method sayAll
  use arg p, id, ref
  if p == .nil then return
  if \p~isA(.Directory) then return
  if id == '' | \id~isA(.String) then return
  if \p~hasIndex('ALLOF') then p['ALLOF'] = .Directory~new
  num = ''
  if ref['COUNT'] \== '' then if ref~hasIndex('COUNTC') then num = ref['COUNTC']
  p['ALLOF'][id] = num

/* a number given with a new thing ("the five acorns") */
::method setCount
  use arg e, ref
  e~amount = ref['COUNTC']
  self~counts[e~id] = ref['COUNT']

/* some of a known thing: same kind, a new thing, tied to the whole */
::method partEntity
  expose ents
  use arg whole
  w = ents[whole]
  e = self~newEntity(w~concept)
  e~plural = w~plural
  if w~members \== '' then e~plural = .true
  e~ofWhole = whole
  e~intro = 'indef'
  self~mention(e~id)
  return e

/* "the remaining acorns", "his five remaining acorns" (v0.73): what is left
   when this is said. It is a new thing each time, because what is left
   changes; it carries "remaining" and any number given. "The remaining
   acorn" is the one known acorn still there, if there is just one.
   "Each remaining acorn" and "no remaining acorns" are left unread. */
::method resolveRemaining
  expose ents
  use arg ref, ctx, p
  core = ref['CORE']
  kind = ref['KIND']
  if wordpos(kind, 'def poss indef bare all allof') = 0 | ref~hasIndex('APPNAME') then do
    self~missRef = 'remaining'
    return ''
  end
  owner = ''
  if kind == 'poss' then do
    owner = self~resolveRef(ref['OWNER'], ctx, 'owner', p)
    if self~missRef \== '' then return ''
  end
  if kind == 'def' then if \core['PLURAL'] then do
    left = .Array~new
    do id over self~countable(core['CONCEPT'])
      if self~remains(id, p) then left~append(id)
    end
    if left~items = 1 then do
      self~mention(left[1])
      return left[1]
    end
  end
  e = self~makeOf(core)
  e~remaining = 1
  if owner \== '' then do
    e~owner = owner
    e~intro = 'poss'
  end
  else if kind == 'indef' then e~intro = 'indef'
  else if kind == 'bare' then e~intro = 'bare'
  if ref~hasIndex('COUNT') then if ref['COUNT'] \== '' then if ref['COUNT'] \== .nil then do
    self~setCount(e, ref)
    /* v0.77: "had four stones left": four of hers, not all there are */
    if p \== .nil then if p['LEFT'] == 1 then do
      e~saidLeft = 1
      self~mention(e~id)
      return e~id
    end
    known = self~countable(core['CONCEPT'])
    if known~items > 0 then do
      n = 0
      do id over known
        if id \== e~id then if self~remains(id, p) then n = n + 1
      end
      if n > 0 then self~countFinding('remaining', ref['COUNT'], n, p, core['CONCEPT'])
    end
  end
  self~mention(e~id)
  return e~id

/* one of the seven remaining acorns: checks the seven, picks one if any.
   v0.73: where the acorns are known only as a number of them, or more than
   one is taken ("two of the acorns"), the part is a new thing of its own;
   no count is checked against acorns nobody has named. */
::method resolvePartOf
  expose ents
  use arg ref, ctx, p
  inner = ref['INNER']
  if inner['KIND'] \== 'pron' then if inner['CORE'] == .nil then return ''
  list = .Array~new
  if inner['CORE'] \== .nil then list = self~countable(inner['CORE']['CONCEPT'])
  /* v0.107: "the first of the apples" is the one already called so, or new */
  if ref~hasIndex('ORDW') then do
    id = self~findOf(inner['CORE']['CONCEPT'], ref['ORDW'], '', .false)
    if id \== .nil then return id
    list = .Array~new
  end
  if ref['OFN'] \= 1 | list~items = 0 then do
    whole = self~resolveRef(inner, ctx, 'patient', p)
    if self~missRef \== '' then return ''
    if \ents~hasIndex(whole) then return ''
    if \(ents[whole]~plural == 1 | ents[whole]~members \== '') then return ''
    e = self~partEntity(whole)
    e~plural = ref['OFN'] \= 1
    e~amount = ref['OFC']
    self~counts[e~id] = ref['OFN']
    if ref~hasIndex('ORDW') then do
      self~addAttrs(e, ref['ORDW'])
      e~introAttrs = ref['ORDW']
    end
    return e~id
  end
  cid = inner['CORE']['CONCEPT']
  if inner['CORE']['REMAINING'] = 1 then do
    keep = .Array~new
    do id over list
      if self~remains(id, p) then keep~append(id)
    end
    list = keep
  end
  if inner['COUNT'] \== '' then do
    what = 'all'
    if inner['CORE']['REMAINING'] = 1 then what = 'remaining'
    self~countFinding(what, inner['COUNT'], list~items, p, cid)
  end
  if list~items = 0 then return ''
  return list[list~items]

/* a new indefinite thing that may be one we already know */
::method maybeSame
  expose ents cs findings
  use arg e, p
  do id over self~recent
    o = ents[id]
    if o~id == e~id then iterate
    if o~concept \== e~concept then iterate
    if o~plural \== e~plural then iterate
    if e~attrs == '' then iterate
    if \self~attrsMatch(o, e~attrs) then iterate
    f = .Directory~new
    f['TYPE'] = 'MAYBE-SAME'
    f['A'] = e~id
    f['B'] = o~id
    findings~append(f)
    return
  end

/* is EV the having of "had"? (v0.119) */
::method isHaving
  expose lex
  use arg ev
  c = lex~find(.Array~of('had'), 1, 'verb')
  if c == .nil then return .false
  return ev == c['E']['CONCEPT']

/* v0.119: the one of AGREE that the deed of P, or the one it undoes, was done
   to in the last statements; '' otherwise */
::method sameDeed
  expose props order lex
  use arg p, agree
  ev = p['EVENT']
  if ev == '' | ev == .nil then return ''
  /* "left the lighthouse" and "left the key in the clock" are no one deed */
  do w over .Array~of('left', 'got', 'took', 'made', 'did', 'gave', 'saw')
    c = lex~find(.Array~of(w), 1, 'verb')
    if c \== .nil then if c['E']['CONCEPT'] == ev then return ''
  end
  evs = ev
  do k = 1 to 9
    ph = lex~phrasalFor(ev, '*undo'k)
    if ph == .nil then leave
    evs = evs ph['CONCEPT']
  end
  do w over .Array~of('is', 'has')
    c = lex~find(.Array~of(w), 1, 'verb cop aux')
    if c \== .nil then if c['E']['CONCEPT'] == ev then return ''
  end
  do k = order~items to max(1, order~items - 5) by -1
    qs = .Array~of(props[order[k]])
    do x over .Array~of('purpose', 'content')      /* "wanted to open the jar" */
      v = qs[1]['ROLES'][x]
      if v~isA(.String) then if props~hasIndex(v) then qs~append(props[v])
    end
    do q over qs
      if wordpos(q['EVENT'], evs) = 0 then iterate
      v = q['ROLES']['patient']
      if \v~isA(.String) then iterate
      if agree~index(v) \== .nil then return v
    end
  end
  return ''

/* v0.118: was ID eaten or drunk in the last statements? */
::method eatenUp
  expose props order lex
  use arg id
  do k = order~items to max(1, order~items - 4) by -1
    q = props[order[k]]
    if q['ROLES']['patient'] \== id then iterate
    if q['POL'] == '-' then iterate
    do w over .Array~of('eat', 'drink')
      c = lex~find(.Array~of(w), 1, 'verb')
      if c \== .nil then if q['EVENT'] == c['E']['CONCEPT'] then return .true
    end
  end
  return .false

/* v0.116: of AGREE, newest first: where the newest last stood as a place, a
   tool or a goal, the one of AGREE that was patient or agent of the same
   deed; '' otherwise. Looks three statements back */
::method aboutBefore
  expose props order ents
  use arg agree, wantPlace = .false
  new = agree[1]
  if wantPlace then do k = order~items to max(1, order~items - 1) by -1
    r = props[order[k]]['ROLES']
    if \r~hasIndex('patient') then iterate
    do x over .Array~of('at', 'to')
      if \r~hasIndex(x) then iterate
      v = r[x]
      if \v~isA(.String) then iterate
      if v~pos('@') = 0 then iterate
      v = v~substr(v~pos('@') + 1)
      if agree~index(v) == .nil then iterate
      if r['patient'] == new | v == new then return v
    end
  end
  if wantPlace then return ''
  do k = order~items to max(1, order~items - 2) by -1
    q = props[order[k]]
    r = q['ROLES']
    place = .false
    core = .false
    do x over r~allIndexes
      v = r[x]
      if \v~isA(.String) then iterate
      if v == new then core = .true
      else if v~pos('@') > 0 then if v~substr(v~pos('@') + 1) == new then place = .true
    end
    /* a tool is a tool only in somebody's hand: "The match flared with a
       steady flame. She held it to the stove." is the flame */
    if r~hasIndex('instrument') then if r['instrument'] == new then if ents~hasIndex(r['agent']) then if ents[r['agent']]~name \== '' | self~livingKind(ents[r['agent']]~concept) then do
      place = .true
      core = .false
    end
    if core then return ''
    if \place then iterate
    do x over .Array~of('patient', 'agent', 'holder')      /* "Her money is under the bed. Nobody knows about it." (v0.119) */
      if \r~hasIndex(x) then iterate
      if agree~index(r[x]) \== .nil then return r[x]
    end
  end
  return ''

/* pronoun: agreement, recency, then the event's precondition decides */
::method pronoun
  expose ents cs findings lastSubj nextE lex props order
  use arg ref, role, p
  self~pronAlso = .nil
  f = ref['FEATS']
  need = ''
  avoid = ''
  if f~hasIndex('need') then need = f['need']
  if f~hasIndex('avoid') then avoid = f['avoid']
  agree = .Array~new
  unsure = .Array~new
  later = .Array~new
  others = .Array~new
  gen = ''
  if f~hasIndex('gender') then gen = f['gender']
  num = ''
  if f~hasIndex('num') then num = f['num']
  /* "Dogs are fast, but they bite" (v0.80): the kind just spoken of */
  if num == 'pl' then if self~lastKinds \== '' then return self~lastKinds
  /* "it is a clever elephant": it must be something that can be an elephant */
  kind = ''
  if role == 'holder' then if p \== .nil then if p['ROLES']['kind']~isA(.String) then kind = p['ROLES']['kind']
  /* v0.60: a plain pronoun is never another participant of its own clause
     ("She gave him a single shrimp": him is not the shrimp, nor she). The
     lexicon has no reflexives; a possessive (role owner) may be the subject's
     own ("she put her hat on"), so owners are not held to this. */
  coArgs = ''
  if p \== .nil then if role \== 'owner' then do r over p['ROLES']~allIndexes
    if r == role then iterate
    v = p['ROLES'][r]
    if v~isA(.String) then if ents~hasIndex(v) then coArgs = coArgs v ents[v]~members
  end
  /* v0.77: nor a thing this clause itself brings in: "3 more birds came to
     join them", "He put them into bags with 9 pieces in each" */
  newFrom = nextE + 1
  if p \== .nil then if role \== 'owner' then if p~hasIndex('FIRSTE') then newFrom = p['FIRSTE']
  /* v0.78: "Each pot has 40 flowers in it": in the pot */
  if ref['LABEL'] == 'it' then if role == 'at' then if p \== .nil then if self~doerOf(p) \== '' & p['ROLES']~hasIndex('patient') then if p['EVENT'] == lex~find(.Array~of('had'), 1, 'verb')['E']['CONCEPT'] then do
    v = self~doerOf(p)
    if v~isA(.String) then if ents~hasIndex(v) then if ents[v]~name == '' then if \self~livingKind(ents[v]~concept) then return v
  end
  do id over self~recent
    if wordpos(id, coArgs) > 0 then iterate
    /* v0.97: in testimony the one speaking is "I"; "he", "she" or "they" is
       someone else ("Liam had shown me a gun. He said ...": he is Liam) */
    if self~voice \== '' then if self~voice \== .nil then if id == self~voice then iterate
    if id~substr(2) >= newFrom then if ents[id]~name == '' then iterate
    if ents[id]~status == 'supposed' then iterate      /* v0.87 */
    c = ents[id]~concept
    /* "Kim left on Monday. It rolled." (v0.84): a time is "it" only where the
       text was already telling of that time */
    if ref['LABEL'] == 'it' then if id \== lastSubj then if self~inClass(c, '*when') then iterate
    /* nor is somebody ever "it": "The man was red" (v0.84) */
    if ref['LABEL'] == 'it' then if self~inClass(c, '*somebody') then iterate
    if gen \== '' then if self~placeNames~hasIndex(id) then iterate
    /* "She will not see it. It is red.": she is not it (v0.81) */
    if ents[id]~unnamed \== '' then if ents[id]~unnamed \== self~unnamedFor(f) then iterate
    if gen \== '' then do
      eg = self~genderOf(id)
      if eg \== '' then if eg \== gen then iterate
    end
    if num == 'pl' then if \ents[id]~plural then iterate
    if num == 'sg' then if ents[id]~plural then iterate
    if kind \== '' then if \cs~isa(kind, c) then if \cs~isa(c, kind) then iterate
    /* "drank some coffee. At last it arrived." (v0.118): what was eaten up
       or drunk does nothing any more */
    if role == 'agent' then if p \== .nil then if p['EVENT'] \== '' then if p['EVENT'] \== .nil then if self~inClass(p['EVENT'], '*arrives') then if self~eatenUp(id) then iterate
    if need \== '' then if \cs~isa(c, need) then do
      others~append(id)
      iterate
    end
    if avoid == 'named' then if ents[id]~name \== '' then do
      later~append(id)
      iterate
    end
    agree~append(id)
  end
  if avoid \== 'named' then do id over later
    agree~append(id)
  end
  /* v0.60: "He thanked her" after "Old Sal ... She gave him a shrimp":
     a pronoun with a gender passes over an unnamed thing whose gender is
     unknown (the shrimp) when one known to have that gender is in reach.
     A named one keeps its place by recency ("Mara met Kim. She smiled."
     does not skip Kim), and the passed-over ones stay as the fallback. */
  if gen \== '' then do
    hasKnown = .false
    do id over agree
      if self~genderOf(id) == gen then hasKnown = .true
    end
    if hasKnown then do
      kept = .Array~new
      passed = .Array~new
      do id over agree
        if self~genderOf(id) == '' then if ents[id]~name == '' then do
          passed~append(id)
          iterate
        end
        kept~append(id)
      end
      do id over passed
        kept~append(id)
      end
      agree = kept
      /* v0.116: "Kim phoned Tom. He did not answer.": he is Tom, whose name
         says so, and not Kim, whose name does not. It was Kim */
      sure = .Array~new
      do id over agree
        if ents[id]~name \== '' then if self~genderOf(id) == gen then do
          w = ents[id]~name~lower~word(1)
          if gen == 'm' then if .Reader~namesOfMen~wordpos(w) > 0 then sure~append(id)
        end
      end
      if role \== 'owner' then if sure~items > 0 then do      /* "Kim is happy with his job" */
        passed = .Array~new
        rest = .Array~new
        do id over agree
          /* only for names that are mostly hers: a Marco the lists do not
             know may well be he */
          if ents[id]~name \== '' then if wordpos(ents[id]~name~lower~word(1), 'kim jo nicky') > 0 then if self~genderOf(id) == '' then do
            passed~append(id)
            iterate
          end
          rest~append(id)
        end
        agree = rest
        unsure = passed
      end
    end
  end
  /* "They all demanded their piece of the pie" after "There were two main
     reasons": "they" doing something is people, a group (an army, an
     organisation) or things, not an event, an attribute or an idea (v0.45).
     "It" is left alone: "The plan was bold. It failed." The same for
     "their" as an owner, and for a thing that is part of an idea ("the
     hands" of the reasons, left by an unread sentence). */
  if f['ref'] == 'third' then if num == 'pl' then if wordpos(role, 'agent owner') > 0 then if p \== .nil then if wordpos(p['ACT'], 'narrate tell') > 0 then do
    k = agree~items
    do while k > 0
      cand = ents[agree[k]]
      drop_ = self~abstractKind(cand~concept)
      if \drop_ then if cand~owner \== '' then if ents~hasIndex(cand~owner) then drop_ = self~abstractKind(ents[cand~owner]~concept)
      if drop_ then do
        /* the nearest is an idea: the writer means someone the text has not
           named, not an older thing further back ("the missiles") */
        /* unless two people were the last subjects: "They both laughed"
           is them (the rule below) */
        if k = 1 then if role \== 'agent' | p['ACT'] \== 'narrate' | words(self~subjHist) < 2 then return ''
        agree~delete(k)
      end
      k = k - 1
    end
  end
  /* "David asked Lucy to marry him. She said yes. They got married." (v0.117):
     the two people of the newest deed between two */
  if agree~items = 0 then if num == 'pl' then if need == '' | self~livingKind(lex~nameConcept) then if wordpos(role, 'agent holder owner') > 0 then if p \== .nil then if p['ACT'] == 'narrate' then do k = order~items to max(1, order~items - 3) by -1
    r = props[order[k]]['ROLES']
    if \r~hasIndex('agent') then iterate
    do x over .Array~of('recipient', 'patient', 'with')
      if \r~hasIndex(x) then iterate
      a = r['agent']
      b = r[x]
      if \a~isA(.String) | \b~isA(.String) then iterate
      if b~pos('@') > 0 then b = b~substr(b~pos('@') + 1)
      if a == b | \ents~hasIndex(a) | \ents~hasIndex(b) then iterate
      if ents[a]~name == '' | ents[b]~name == '' then iterate
      return self~groupOf(a b)
    end
  end
  if agree~items = 0 then return ''
  /* "One of them had a dog. It sat under the seat." (v0.117): where the
     sentence just before was not read and brings in a thing of its own, "it"
     may well be that, and nothing is guessed. The train had sat there */
  /* "The dog found a fish. Ken told him to leave it." (v0.118): of two that
     are as likely to be him, the one who did the last deed */
  if gen \== '' then if agree~items > 1 then if wordpos(role, 'patient recipient') > 0 then if order~items > 1 then if ents[agree[1]]~name == '' then if self~genderOf(agree[1]) == '' then do k = order~items to order~items - 1 by -1
    r = props[order[k]]['ROLES']
    if \r~hasIndex('agent') | \r~hasIndex('patient') then iterate
    if r['patient'] \== agree[1] then iterate
    m = agree~index(r['agent'])
    if m == .nil then leave
    if ents[agree[m]]~name \== '' then leave
    if self~genderOf(agree[m]) \== '' then leave
    did = agree[m]
    agree~delete(m)
    agree = .Array~of(did)~~appendAll(agree)
    leave
  end
  says = .false      /* "It was Molly the mouse." is another matter */
  if p \== .nil then says = p['ROLES']~hasIndex('ident')
  if ref['LABEL'] == 'it' then if \says then if self~unread~items > self~unreadThen then do
    text = self~unread[self~unread~items]
    if text~pos('  [') > 0 then text = text~left(text~pos('  [') - 1)
    uw = text~makeArray(' ')
    do k = 1 to uw~items - 1
      if wordpos(uw[k], 'a an') = 0 then iterate
      do m = k + 1 to min(k + 3, uw~items)
        c = lex~find(uw, m, 'noun')
        if c == .nil then iterate
        if \self~inClass(c['E']['CONCEPT'], '*somebody') then if \self~inClass(c['E']['CONCEPT'], '*span') then return ''
        leave
      end
    end
  end
  /* "turned on the radio. The news was bad. She turned it off." (v0.119): the
     radio, which the same deed or its undoing (`*undoN` lines) was done to */
  if ref['LABEL'] == 'it' then if agree~items > 1 then if role == 'patient' then if p \== .nil then do
    first = self~sameDeed(p, agree)
    if first \== '' then do
      agree~delete(agree~index(first))
      agree = .Array~of(first)~~appendAll(agree)
      self~pronAlso = agree~copy~~appendAll(unsure)
      return first
    end
  end
  /* v0.119: "found a bird with a broken wing. He put it in a box": the bird.
     "It uses a lot of oil. He washes it": the car, which the text goes on
     calling it, and not the oil. "The next day it was dead": what can die */
  if ref['LABEL'] == 'it' then if agree~items > 1 then do
    first = ''
    if wordpos(role, 'patient recipient') > 0 then do
      e = ents[agree[1]]
      if self~inClass(e~concept, '*bodily') then do
        do wo over .Array~of(e~owner, e~partOf, e~holder)
          if wo == .nil then iterate
          if \wo~isA(.String) then iterate
          if first == '' then if agree~index(wo) \== .nil then first = wo
        end
        /* "... a bird. The bird had a broken wing." */
        do k = order~items to max(1, order~items - 2) by -1
          q = props[order[k]]
          if first \== '' | q['ROLES']['patient'] \== agree[1] | \q['ROLES']~hasIndex('agent') then iterate
          if \self~isHaving(q['EVENT']) then iterate
          if agree~index(q['ROLES']['agent']) \== .nil then first = q['ROLES']['agent']
        end
      end
      else if self~inClass(e~concept, '*stuff') then if order~items > 0 then do k = order~items to max(1, order~items - 1) by -1
        q = props[order[k]]
        if \q~hasIndex('BYPRON') then iterate
        do x over .Array~of('agent', 'holder')
          if first == '' then if q['BYPRON']~hasIndex(x) then if agree~index(q['BYPRON'][x]) \== .nil then if q['BYPRON'][x] \== agree[1] then first = q['BYPRON'][x]
        end
      end
    end
    if role == 'holder' then if p \== .nil then if p['ROLES']['attr']~isA(.String) then if words(p['ROLES']['attr']) = 1 then if self~inClass(p['ROLES']['attr'], '*of-the-living') then do id over agree
      if first == '' then if self~livingKind(ents[id]~concept) then first = id
    end
    if first \== '' then do
      agree~delete(agree~index(first))
      agree = .Array~of(first)~~appendAll(agree)
      self~pronAlso = agree~copy~~appendAll(unsure)
      return first
    end
  end
  /* "Ralph's boat had a hole in it. Water came in. He tried to fix it."
     (v0.119): what is mended is a thing that was made (`*needs` lines) */
  if ref['LABEL'] == 'it' then if agree~items > 1 then if role == 'patient' | role == 'agent' then if p \== .nil then if p['EVENT'] \== '' then if p['EVENT'] \== .nil then do
    ph = lex~phrasalFor(p['EVENT'], '*needs'copies('-doer', role == 'agent'))      /* -doer: v0.120 */
    if ph \== .nil then do
      fit = .Array~new
      left = .Array~new
      do id over agree
        isFit = self~inClass(ents[id]~concept, ph['FEATS']['on'])
        if isFit then if ph['FEATS']~hasIndex('not') then isFit = \self~inClass(ents[id]~concept, ph['FEATS']['not'])
        if isFit then fit~append(id)
        else left~append(id)
      end
      if fit~items > 0 then agree = fit~~appendAll(left)
      if fit~items > 0 then if left~items > 0 then do
        self~pronAlso = agree~copy~~appendAll(unsure)
        return agree[1]
      end
    end
  end
  /* v0.116: "He left the book on the seat. A boy found it.": the book, which
     the sentence was about, before the seat, which said where. What was last
     in such a place gives way to what was done to, or did, in the same
     sentence. Not for opening, closing, filling and going in, nor for what it
     is like ("It was deep") */
  if ref['LABEL'] == 'it' then if agree~items > 1 then if role == 'patient' then if p \== .nil then if self~inClass(p['EVENT'], '*on-places') then do
    first = self~aboutBefore(agree, .true)      /* "put the ball in the box and closed it" */
    if first \== '' then do
      agree~delete(agree~index(first))
      agree = .Array~of(first)~~appendAll(agree)
      self~pronAlso = agree
      return first
    end
  end
  /* "wrote her name on the box. She put her toys in it." (v0.119): nothing is
     put in a name */
  if ref['LABEL'] == 'it' then if agree~items > 1 then if role == 'at' then do
    fit = .Array~new
    left = .Array~new
    do id over agree
      if self~abstractKind(ents[id]~concept) | self~inClass(ents[id]~concept, '*no-place') then left~append(id)
      else fit~append(id)
    end
    if fit~items > 0 then do
      agree = fit
      unsure~appendAll(left)
    end
  end
  if ref['LABEL'] == 'it' then if agree~items > 1 then if wordpos(role, 'agent patient at about') > 0 then if p \== .nil then if \self~inClass(p['EVENT'], '*on-places') then do
    first = self~aboutBefore(agree)
    if first \== '' then do
      k = agree~index(first)
      agree~delete(k)
      agree = .Array~of(first)~~appendAll(agree)
    end
  end
  self~pronAlso = agree~copy~~appendAll(unsure)
  /* "they" as a narrated subject: the last two different people who were subjects */
  if num == 'pl' then if wordpos(role, 'agent holder') > 0 then if p \== .nil then if p['ACT'] == 'narrate' then do
    hist = self~subjHist~subWords
    /* "Her parents have a farm. They keep cows." (v0.117): the parents, who
       are more than one already, and not Amy with them */
    same = .false
    if lastSubj \== '' then if ents~hasIndex(lastSubj) then if ents[lastSubj]~plural then if ents[lastSubj]~members == '' then same = agree~index(lastSubj) \== .nil
    /* "Her son laughed. They were on her head." (v0.120): her glasses, and
       neither of the two is on it */
    if \same then if role == 'holder' then do x over .Array~of('at')
      if \p['ROLES']~hasIndex(x) then iterate
      hv = p['ROLES'][x]
      if hv~isA(.Directory) then hv = hv['NP']
      if \hv~isA(.Directory) then iterate
      if \hv~hasIndex('CORE') then iterate
      if hv['CORE'] == .nil then iterate
      if \self~inClass(hv['CORE']['CONCEPT'], '*bodily') then iterate
      same = .true
    end
    if hist~items >= 2 then if \same then do
      g = self~groupOf(hist[hist~items - 1] hist[hist~items])
      return g
    end
  end
  /* "That is acorn number two": that points at what was just handled */
  if f~hasIndex('demo') then do
    k = .nil
    if self~lastPatient \== '' then k = agree~index(self~lastPatient)
    /* "That is not true": no thing was just handled, so that is a statement, not a thing */
    if k == .nil then return ''
    return self~lastPatient
  end
  /* an owner is this clause's subject if that agrees, else the last subject */
  if role == 'owner' then if p \== .nil then do
    cur = ''
    if p['ROLES']~hasIndex('agent') then cur = p['ROLES']['agent']
    /* "Somebody took her bag" (v0.121): hers who has a name, not somebody's own */
    if cur~isA(.String) then if ents~hasIndex(cur) then if ents[cur]~intro == 'someone' then do id over agree
      if id \== cur then if ents[id]~name \== '' then return id
    end
    if cur~isA(.String) then if agree~index(cur) \== .nil then return cur
  end
  /* the subject of the last sentence stays the subject if it agrees */
  /* "Frank was driving too fast. A policeman stopped him. He had to pay a
     fine." (v0.119): whoever the text goes on calling him is he, before
     somebody just brought in */
  if wordpos(role, 'agent holder') > 0 then if gen \== '' then if agree~items > 1 then if order~items > 0 then do
    q = props[order[order~items]]
    if q~hasIndex('BYPRON') then if \q['BYPRON']~hasIndex('agent') then if \q['BYPRON']~hasIndex('holder') then do x over .Array~of('patient', 'recipient', 'owner')
      if \q['BYPRON']~hasIndex(x) then iterate
      /* "Somebody took her bag. She told a policeman." (v0.121) */
      if x == 'owner' then do
        if lastSubj == '' then iterate
        if \ents~hasIndex(lastSubj) then iterate
        if ents[lastSubj]~intro \== 'someone' & ents[lastSubj]~intro \== 'indef' then iterate
      end
      k = agree~index(q['BYPRON'][x])
      if k == .nil then iterate
      first = agree[k]
      agree~delete(k)
      agree = .Array~of(first)~~appendAll(agree)
      self~pronAlso = agree~copy~~appendAll(unsure)
      return first
    end
  end
  if wordpos(role, 'agent holder owner') > 0 then if lastSubj \== '' then do
    k = agree~index(lastSubj)
    /* nor the cat for she where Alice is in reach (v0.117) */
    if k \== .nil then if k > 1 then if gen \== '' then if ents[lastSubj]~name == '' then if self~genderOf(lastSubj) == '' then if self~genderOf(agree[1]) == gen then k = .nil
    if k \== .nil then if later~index(lastSubj) == .nil then do
      agree~delete(k)
      agree~insert(lastSubj, .nil)
    end
  end
  /* "She pushed the flowerpot with her nose. It was heavy." (v0.36): "it"
     is first the thing the last sentence handled, not a thing named on the
     way (the nose she pushed with) */
  /* but when that sentence's subject is itself an "it" ("A caterpillar
     chewed a leaf. It left holes"), the subject stays first */
  itSubj = .false
  if lastSubj \== '' then if agree~index(lastSubj) \== .nil then itSubj = .true
  if ref['LABEL'] == 'it' then if \itSubj then if self~lastPatient \== '' then do
    k = agree~index(self~lastPatient)
    if k \== .nil then do
      agree~delete(k)
      agree~insert(self~lastPatient, .nil)
    end
  end
  /* v0.94: "Kim gave the dog a bone. It ate it." Eating, drinking, seeing,
     feeling, saying, thinking and sleeping are done by the living (class
     *alive-does). Among the things "it" or "they" can be, a living one comes
     first for such a deed; the order is otherwise kept. Until v0.94 the bone
     ate the dog. */
  /* nor did the beds come home (v0.117) */
  goHome = .false
  if role == 'agent' then if gen == '' then if p \== .nil then if p['ROLES']~hasIndex('to') then do
    hv = p['ROLES']['to']
    if hv~isA(.Directory) then if hv['NP']~isA(.Directory) then goHome = self~refConcept(hv['NP']) == lex~find(.Array~of('home'), 1, 'noun')['E']['CONCEPT']
  end
  if role == 'agent' then if gen == '' then if p \== .nil then if p['EVENT'] \== '' then if p['EVENT'] \== .nil then if goHome | self~inClass(p['EVENT'], '*alive-does') then do
    alive = .Array~new
    rest_ = .Array~new
    do id over agree
      if self~livingKind(ents[id]~concept) then alive~append(id)
      else rest_~append(id)
    end
    if alive~items > 0 then if rest_~items > 0 then do
      do id over rest_
        alive~append(id)
      end
      agree = alive
      self~pronAlso = agree
    end
  end
  /* v0.102: the one thanked, praised, blamed or paid is the one who had done
     something for it. Only for a deed ("had helped"), not a state ("was
     grateful" is the thanker's). The other stays in alsoFits. */
  if role == 'agent' then if self~reasonDoer \== '' then if agree~index(self~reasonDoer) \== .nil then return self~reasonDoer
  /* v0.104: "The ball hit the window. It broke." What breaks is what can
     break (class *fragile); and who shouts or whispers is a person before an
     animal ("The dog bit the man. He shouted."). Only when some can and some
     cannot; the others stay in alsoFits. */
  if role == 'agent' then if p \== .nil then if p['EVENT'] \== '' then if p['EVENT'] \== .nil then do
    wanted = ''
    if self~inClass(p['EVENT'], '*breaking') then wanted = '*fragile'
    else if self~inClass(p['EVENT'], '*person-does') then wanted = '*somebody'
    if wanted \== '' then do
      first = .Array~new
      rest_ = .Array~new
      do id over agree
        if self~inClass(ents[id]~concept, wanted) | (wanted == '*somebody' & ents[id]~name \== '') then first~append(id)
        else rest_~append(id)
      end
      if first~items > 0 then if rest_~items > 0 then do
        do id over rest_
          first~append(id)
        end
        agree = first
        self~pronAlso = agree
      end
    end
  end
  pre = self~preFor(p, role)
  if pre == '' then return agree[1]
  /* known to pass beats unknown; unknown beats known to fail */
  do id over agree
    if self~preState(id, pre, p) == 'pass' then return id
  end
  do id over others
    if self~preState(id, pre, p) == 'pass' then do
      fd = .Directory~new
      fd['TYPE'] = 'PRONOUN-MISMATCH'
      fd['WORD'] = ref['LABEL']
      fd['CHOSEN'] = id
      fd['TEXT'] = agree[1]
      fd['EVENT'] = p['EVENT']
      fd['PRE'] = pre
      fd['PROP'] = p
      findings~append(fd)
      return id
    end
  end
  do id over agree
    if self~preState(id, pre, p) == 'unknown' then return id
  end
  fd = .Directory~new
  fd['TYPE'] = 'PRECONDITION-FAILS'
  fd['CHOSEN'] = agree[1]
  fd['EVENT'] = p['EVENT']
  fd['PRE'] = pre
  fd['PROP'] = p
  findings~append(fd)
  return agree[1]

/* v0.102: the patient of a deed that answers another's: the one a
   "because he had ..." tells of. '' when the clause is no such deed. */
::method reasonFor
  expose props ents
  use arg pid
  p = props[pid]
  if p['EVENT'] == '' | p['EVENT'] == .nil then return ''
  if \self~inClass(p['EVENT'], '*answers-a-deed') then return ''
  r = p['ROLES']
  if \r~hasIndex('agent') | \r~hasIndex('patient') then return ''
  v = r['patient']
  if \v~isA(.String) then return ''
  if \ents~hasIndex(v) then return ''
  if \self~livingKind(ents[v]~concept) then if ents[v]~name == '' then return ''
  return v

/* v0.102: "Tom gave Ben a book. He thanked Tom.": he is not Tom, or it would
   have been "himself". The object is found after the subject, so this is set
   right once both are known. */
::method notHimself
  use arg p
  if \p~hasIndex('ALSOFITS') then return
  r = p['ROLES']
  do a over p['ALSOFITS']
    if a[1] \== 'agent' then iterate
    id = a[3]
    if \r~hasIndex('agent') then return
    if r['agent'] \== id then return
    same = .false
    do o over .Array~of('patient', 'recipient')
      if r~hasIndex(o) then if r[o]~isA(.String) then if r[o] == id then same = .true
    end
    if \same then return
    other = word(a[4], 1)
    r['agent'] = other
    a[3] = other
    a[4] = strip(id subword(a[4], 2))
  end

::method unwash
  expose ents
  use arg p
  u = p['WASHUNDO']
  ents[u[1]]~concept = u[2]
  p['EVENT'] = u[3]
  if p~hasIndex('SAIDEVENT') then p~remove('SAIDEVENT')

::method ruleFor
  expose rules cs
  use arg ev
  cur = ev
  do 64
    if cur == '' then return .nil
    if rules~hasIndex(cur) then return rules[cur]
    cur = cs~parent(cur)
  end
  return .nil

/* the precondition clause that applies to a role, if any */
::method preFor
  use arg p, role
  if p == .nil then return ''
  r = self~ruleFor(p['EVENT'])
  if r == .nil then return ''
  do clause over r~pre~makeArray(';')
    parse var clause r1 '.' .
    if r1 == role then return clause
  end
  return ''

::method placeEntity
  use arg place
  parse var place . '@' id
  return id

::method prePasses
  use arg id, clause, p
  return self~preState(id, clause, p) \== 'fail'

/* open world: 'pass', 'fail' (a known contradiction) or 'unknown' */
::method preState
  expose ents cs
  use arg id, clause, p
  if id == '' then return 'unknown'
  if \ents~hasIndex(id) then return 'unknown'
  e = ents[id]
  parse var clause . '.' rest
  if rest~pos('~') > 0 then do
    parse var rest field '~' target
    neg = field~right(1) == '!'
    if neg then field = field~left(field~length - 1)
    if field \== 'loc' then return 'unknown'
    if e~loc == '' then return 'unknown'
    parse var target trel '@' tcon
    if tcon == '' then do
      tcon = trel
      trel = ''
    end
    parse value e~loc with prel '@' pent
    ok = .false
    if trel == '' | prel == trel then do
      /* in a hole that is in the dirt is in the dirt */
      x = pent
      do 4
        if x == '' then leave
        if \ents~hasIndex(x) then leave
        if cs~isa(ents[x]~concept, tcon) then do
          ok = .true
          leave
        end
        parse value ents[x]~loc with r2 '@' x
        if r2 \== prel then leave
      end
    end
    if neg then ok = \ok
    if ok then return 'pass'
    return 'fail'
  end
  parse var rest op '=' r2
  v = p['ROLES'][r2]
  if v == .nil then return 'unknown'
  if \v~isA(.String) then return 'unknown'
  if op == 'within' then do
    if e~loc == '' then return 'unknown'
    if self~inside(id, self~placeEntity(v)) then return 'pass'
    return 'fail'
  end
  if op == 'on-same' then do
    if e~loc == '' then return 'unknown'
    up = ''
    x = self~placeEntity(e~loc)
    do 32
      if x == '' then leave
      up = up x
      x = ents[x]~partOf
    end
    x = self~placeEntity(v)
    do 32
      if x == '' then leave
      if wordpos(x, up) > 0 then return 'pass'
      x = ents[x]~partOf
    end
    return 'fail'
  end
  if e~send(op) == '' then return 'unknown'
  if e~send(op) == v then return 'pass'
  return 'fail'

/* "That is acorn number one": the thing it points at carries that number */
::method nameOrdinal
  expose ents findings lastOrdConcept
  use arg p
  h = p['ROLES']['holder']
  if \h~isA(.String) then return
  if \ents~hasIndex(h) then return
  e = ents[h]
  if e~ordinal == '' then do
    e~ordinal = p['ORDC']
    e~ordval = p['ORDV']
    lastOrdConcept = e~concept
  end
  else if e~ordinal \== p['ORDC'] then do
    fd = .Directory~new
    fd['TYPE'] = 'CONFLICT-NUMBER'
    fd['PROP'] = p
    findings~append(fd)
  end

/* is entity id in or on target (or a part of it)? */
::method inside
  expose ents
  use arg id, target
  if id == '' then return .false
  x = self~placeEntity(ents[id]~loc)
  do 32
    if x == '' then return .false
    if x == target then return .true
    x = ents[x]~partOf
  end
  return .false

::method resolvePlace
  use arg pp, ctx, role, p
  np = pp['NP']
  id = self~resolveRef(np, ctx, role, p)
  /* v0.79: "Tom was captured in Paris. He turned away.": a name first met
     after "in" is a place, not somebody for "he" or "she" to mean */
  if np \== .nil then if np['KIND'] == 'name' then if pp['REL'] == self~lex~find(.Array~of('in'), 1, 'prep')['E']['CONCEPT'] then if self~mentionCount(id) <= 1 then self~placeNames[id] = 1
  return pp['REL']||'@'||id

/* resolve all refs in a prop; the agent first, then the rest */
::method resolveProp
  expose roleNames nextE
  use arg p, ctx
  roles = p['ROLES']
  self~spanFix(p)
  /* v0.87: the phrases in the order of the text; those before the doer last */
  if \p~hasIndex('PPORDER') then do
    from = 0
    do dr over .Array~of('agent', 'holder')
      if roles~hasIndex(dr) then if roles[dr]~isA(.Directory) then if datatype(roles[dr]['NEXT'], 'W') then from = roles[dr]['NEXT']
    end
    at. = ''
    seq = .Array~new
    do pr over roles~allIndexes
      v = roles[pr]
      if \v~isA(.Directory) then iterate
      if \v~hasIndex('ROLE') | \datatype(v['NEXT'], 'W') then iterate
      key = v['NEXT']
      if key <= from | v~hasIndex('FRONT') then key = key + 500
      seq~append(key~right(5, '0') pr)
    end
    p['PPORDER'] = ''
    do s1 over seq~sort
      p['PPORDER'] = space(p['PPORDER'] s1~word(2))
    end
  end
  p['FIRSTE'] = nextE + 1
  if p~hasIndex('OUTERFIRST') then p['FIRSTE'] = p['OUTERFIRST']
  order = 'agent holder' roleNames
  done = ''
  do r over order~subWords
    if wordpos(r, done) > 0 then iterate
    done = done r
    call one r
    call one r||'2'
  end
  if p~hasIndex('SUBJ') then p~remove('SUBJ')
  if p~hasIndex('EACHWORD') then self~eachOver(p)
  self~notHimself(p)
  self~senseByHolder(p)
  self~senseByPatient(p)
  return

one:
  parse arg rr
  if \roles~hasIndex(rr) then return
  v = roles[rr]
  if \v~isA(.Directory) then return
  if v~hasIndex('ROLES') then do
    /* a nested prop: shares the outer agent if it has none */
    /* "Kim knows who ate the cake" (v0.87): and not that Kim did */
    if v~hasIndex('EMBED') then if wordpos(v['ASKSROLE'], 'agent holder') > 0 then do
      self~resolveProp(v, ctx)
      self~store(v)
      roles[rr] = v['ID']
      return
    end
    /* "Kim knows that Sal was seen": nobody is said to have seen her (v0.81) */
    if \v~hasIndex('PASSIVE') then if \v['ROLES']~hasIndex('agent') then if \v['ROLES']~hasIndex('holder') then if roles~hasIndex('agent') then v['ROLES']['agent'] = roles['agent']
    if \v~hasIndex('PASSIVE') then if \v['ROLES']~hasIndex('agent') then if roles~hasIndex('holder') then do
      h = roles['holder']
      if \h~isA(.Directory) then v['ROLES']['agent'] = self~ownerOf(h)
    end
    if v~hasIndex('INFBE') then do
      who = ''
      if roles~hasIndex('agent') then who = roles['agent']
      if roles~hasIndex('holder') then who = roles['holder']
      v['ROLES']~remove('agent')
      v['ROLES']['holder'] = who
    end
    /* "they like to be handled" (v0.83): they are who is handled; it had
       nobody there, and the say-back stopped */
    if v~hasIndex('PASSIVE') then do pr over .Array~of('patient', 'recipient')
      if \v['ROLES']~hasIndex(pr) then iterate
      if v['ROLES'][pr] \== .nil then iterate
      who = ''
      if roles~hasIndex('agent') then who = roles['agent']
      if roles~hasIndex('holder') then who = roles['holder']
      if who~isA(.String) & who \== '' then v['ROLES'][pr] = who
      else v['ROLES']~remove(pr)
    end
    /* "we need a man to help us", "Tom needs a man to help him" (v0.81): the
       man helps */
    if v~hasIndex('INF') then if rr == 'purpose' then if roles['patient']~isA(.String) then if v['ROLES']['patient']~isA(.Directory) then if v['ROLES']['patient']['KIND'] == 'pron' then do
      pf = v['ROLES']['patient']['FEATS']
      if pf~isA(.Directory) | pf~isA(.StringTable) then if wordpos(pf['ref'], 'self refl') = 0 then if self~ents~hasIndex(roles['patient']) then if self~cs~isa(self~ents[roles['patient']]~concept, self~lex~nameConcept) then v['ROLES']['agent'] = roles['patient']
    end
    /* v0.108: "Kim wanted Tom to leave", "asked Tom to help", "was told to
       wait": the one wanted, asked or told does it. It was Kim. "wants a book
       to read" is still hers; so is "promised Tom to help" */
    if v~hasIndex('INF') then if rr == 'purpose' then if roles['patient']~isA(.String) then if self~inClass(p['EVENT'], '*has-do') then do
      dc = self~thingKind(roles['patient'])
      /* v0.109: "wanted the car to stop": what stops of itself; "wants a book
         to read" is still to be read by Kim */
      if dc \== '' then if dc == self~lex~nameConcept | self~livingKind(dc) | (self~inClass(v['EVENT'], '*of-itself') & \v['ROLES']~hasIndex('patient')) then do
        if v~hasIndex('INFBE') then v['ROLES']['holder'] = roles['patient']
        else if \v~hasIndex('PASSIVE') then v['ROLES']['agent'] = roles['patient']
      end
    end
    /* v0.111: "is too tired to work", "old enough to vote", "afraid to ask":
       it is the one who is so. Not "easy to please" (class *ready-to) */
    if v~hasIndex('INF') then if rr == 'content' then if roles['holder']~isA(.String) then if roles['attr']~isA(.String) then if self~inClass(roles['attr'], '*ready-to') then do
      dc = self~thingKind(roles['holder'])
      if dc == self~lex~nameConcept | self~inClass(dc, '*body') then if \v~hasIndex('PASSIVE') then do
        if v~hasIndex('INFBE') then v['ROLES']['holder'] = roles['holder']
        else if \v['ROLES']~hasIndex('agent') then v['ROLES']['agent'] = roles['holder']
      end
    end
    /* "had no chance to send it" (v0.82): it is not the chance */
    if v~hasIndex('INF') then if p~hasIndex('FIRSTE') then v['OUTERFIRST'] = p['FIRSTE']
    e0 = nextE
    self~resolveProp(v, ctx)
    if v~hasIndex('EMBED') then if v['MODAL'] \== '' then do k = e0 + 1 to nextE
      eid = 'E'||k~right(max(2, k~length), '0')
      if self~ents~hasIndex(eid) then if self~ents[eid]~status == '' then if self~ents[eid]~name == '' then self~ents[eid]~status = 'supposed'
    end
    self~store(v)
    roles[rr] = v['ID']
    return
  end
  /* where the phrase stood, for readObservations (v0.55) */
  np = v
  if v~hasIndex('ROLE') then np = v['NP']
  if self~obsTrack \== .nil then if np \== .nil then if np~isA(.Directory) then if np~hasIndex('TOK1') then do
    if \p~hasIndex('SPANS') then p['SPANS'] = .Directory~new
    p['SPANS'][rr] = .array~of(np['TOK1'], np['TOKN'])
  end
  if v~hasIndex('ROLE') then do
    if v['NP'] == .nil then roles[rr] = v['REL']
    else if v['REL'] == '' then roles[rr] = self~resolveRef(v['NP'], ctx, rr, p)
    else do
      m0 = self~mentions~items
      roles[rr] = self~resolvePlace(v, ctx, rr, p)
      /* "ran like a dog. It ...": never that dog (v0.89) */
      if rr == 'like' then do
        parse value roles[rr] with . '@' lkId
        if self~ents~hasIndex(lkId) then if self~ents[lkId]~hypo == 1 then self~dropMentions(m0)
      end
    end
    if np \== .nil then if np~hasIndex('EACHOF') then do
      parse value roles[rr] with . '@' eoId
      if eoId \== '' then roles['each'] = eoId
    end
    return
  end
  /* v0.77: "saw three birds singing": the birds seen are the birds singing,
     one phrase in two roles, resolved once (it was three birds, and three) */
  if v~hasIndex('DONEAS') then roles[rr] = v['DONEAS']
  else do
    roles[rr] = self~resolveRef(v, ctx, rr, p)
    if roles[rr]~isA(.String) then if roles[rr] \== '' then v['DONEAS'] = roles[rr]
  end
  if v~hasIndex('TOTAL') then p['TOTAL'] = 1
  if v~hasIndex('EACHOF') then roles['each'] = roles[rr]
  return

::method ownerOf
  expose ents
  use arg id
  if ents~hasIndex(id) then return ents[id]~owner
  return ''

::method store
  expose props order nextP
  use arg p
  if p~hasIndex('ID') then return
  nextP = nextP + 1
  p['ID'] = 'P'||nextP~right(max(2, nextP~length), '0')
  props[p['ID']] = p
  if \p~hasIndex('LINE') then p['LINE'] = self~lineNo
  if p['ACT'] \== 'content' then order~append(p['ID'])

/* ------------------------------------------------------------------ */
/* world: apply narrated events, check what speakers claim            */
/* ------------------------------------------------------------------ */
::method apply
  expose ents cs findings
  use arg p
  roles = p['ROLES']
  r0 = self~ruleFor(p['EVENT'])
  /* copula: kind and attributes */
  if roles~hasIndex('holder') then if roles~hasIndex('kind') then do
    h = roles['holder']
    if ents~hasIndex(h) then do
      e = ents[h]
      if e~demo \== '' then nop      /* this stays this (v0.80) */
      else if e~concept == '' | cs~isa(roles['kind'], e~concept) then e~concept = roles['kind']
      /* v0.65: a name says what it names in its first sentence, "MacOS was
         an operating system": a name not yet typed takes a kind that is
         not a living thing only there, so "Mara was a pain" later on does
         not make Mara a pain */
      else if p['POL'] \== '-' then if e~name \== '' then if e~concept == self~lex~nameConcept then if self~mentionCount(h) <= 1 then e~concept = roles['kind']
      e~attrs = (e~attrs roles['attr'])~strip
    end
  end
  if p~hasIndex('ORDC') then self~nameOrdinal(p)
  if p['POL'] == '-' then return
  if roles~hasIndex('holder') then if roles~hasIndex('ident') then do
    self~identify(roles['holder'], roles['ident'], p)
    return
  end
  /* "Six acorns remained": count what remains and compare */
  if r0 \== .nil then if r0~pre == 'remains-if' then if roles['agent']~isA(.String) then if roles['agent']~pos('COUNT:') = 1 then do
    parse value roles['agent'] with 'COUNT:' cid ':' . ':' cnt
    n2 = 0
    do id over self~countable(cid)
      if self~remains(id, p) then n2 = n2 + 1
    end
    self~countFinding('remaining', cnt, n2, p, cid)
    return
  end
  if p~hasIndex('MORE') then nop
  else if roles~hasIndex('holder') then if \roles~hasIndex('kind') then if roles['attr'] \== .nil then do
    if ents~hasIndex(roles['holder']) then self~addAttrs(ents[roles['holder']], roles['attr'])
  end
  r = self~ruleFor(p['EVENT'])
  if r == .nil then return
  /* narrated preconditions that fail are findings, not stops */
  do clause over r~pre~makeArray(';')
    if clause == '' then iterate
    parse var clause r1 '.' .
    if \roles~hasIndex(r1) then iterate
    if self~preState(roles[r1], clause, p) == 'fail' then do
      fd = .Directory~new
      fd['LOC'] = ''
      if ents~hasIndex(roles[r1]) then fd['LOC'] = ents[roles[r1]]~loc
      fd['TYPE'] = 'PRECONDITION-FAILS'
      /* an unread sentence about them since their state was last known: unsure */
      if ents~hasIndex(roles[r1]) then if ents[roles[r1]]~stale = 1 then fd['UNSURE'] = 1
      fd['CHOSEN'] = roles[r1]
      fd['EVENT'] = p['EVENT']
      fd['PRE'] = clause
      fd['PROP'] = p
      findings~append(fd)
    end
  end
  /* v0.77: "was carrying the jar out" is under way: nothing is done yet */
  if p['PROG'] == 1 then return
  if p~hasIndex('BEENTO') then return      /* v0.88: has been there, is not said to be */
  if p~hasIndex('USEDTO') then return      /* v0.108: so no longer */
  do eff over r~effects~makeArray(';')
    if eff == '' then iterate
    /* "Kim hit the ball" does not put Kim on the ball; the nut that fell and
       hit the ground is on it (v0.114) */
    if eff~pos('@patient') > 0 then if r~pre~pos('~') > 0 then do
      parse value r~pre with r1 '.' .
      if roles~hasIndex(r1) then if ents~hasIndex(roles[r1]) then if ents[roles[r1]]~name \== '' | self~livingKind(ents[roles[r1]]~concept) then if self~preState(roles[r1], r~pre, p) \== 'pass' then iterate
    end
    self~effect(eff, p)
  end

::method effect
  expose ents findings cs
  use arg eff, p
  roles = p['ROLES']
  /* a bush that shakes by itself: something unseen may be in it */
  if eff~left(8) == 'hiding<-' then do
    parse var eff 'hiding<-' who '!' notc
    if \roles~hasIndex(who) then return
    id = roles[who]
    if \ents~hasIndex(id) then return
    if notc \== '' then if cs~isa(ents[id]~concept, notc) then return
    self~hiding = id
    self~hidingProp = p['ID']
    return
  end
  inferred = ''
  check = .false
  if eff~pos('?=') > 0 then do
    parse var eff lhs '?=' rhs
    check = .true
  end
  else parse var eff lhs '<-' rhs
  parse var lhs who '.' field
  if \roles~hasIndex(who) then return
  id = roles[who]
  if \ents~hasIndex(id) then return
  e = ents[id]
  val = ''
  do alt over rhs~makeArray('/')
    /* ^rel@hidden: the place last marked hiding, as an inference with its trail */
    if alt~pos('@hidden') > 0 then do
      if self~hiding == '' then iterate
      inferred = self~hidingProp p['ID']
    end
    val = self~value(alt, p)
    if val \== '' then leave
  end
  if val == '' then return
  if field == 'loc' then if self~placeEntity(val)~left(1) == 'P' then return      /* good at swimming is no place (v0.114) */
  if val == 'none' then val = ''
  if e~members \== '' then do m over e~members~subWords
    if ents~hasIndex(m) then if \check then do
      ents[m]~send(field'=', val)
      if field == 'loc' then if val \== '' then ents[m]~locHist = (ents[m]~locHist val)~strip
    end
  end
  if field == 'loc' then if val \== '' then if \check then do
    e~locHist = (e~locHist val)~strip
    e~stale = 0
    e~locInfer = inferred
  end
  if check then do
    old = e~send(field)
    if old \== '' then do
      if self~placeEntity(old) \== self~placeEntity(val) then do
        fd = .Directory~new
        fd['TYPE'] = 'CONFLICT'
        fd['ENT'] = id
        fd['OLD'] = old
        fd['NEW'] = val
        fd['PROP'] = p
        findings~append(fd)
      end
      else do
        fd = .Directory~new
        fd['TYPE'] = 'CONSISTENT'
        fd['ENT'] = id
        fd['NEW'] = val
        fd['PROP'] = p
        findings~append(fd)
      end
      return
    end
    if field == 'loc' then e~locHist = (e~locHist val)~strip
  end
  e~send(field'=', val)

::method value
  expose roleNames ents cs
  use arg alt, p
  roles = p['ROLES']
  if alt == 'none' then return 'none'
  if alt~pos('@') > 0 then do
    parse var alt rel '@' tgt
    if wordpos(tgt, roleNames) > 0 then do
      if \roles~hasIndex(tgt) then return ''
      v = roles[tgt]
      if v~pos('@') > 0 then v = self~placeEntity(v)
      return rel||'@'||v
    end
    if tgt == 'hidden' then return rel||'@'||self~hiding
    id = self~findOf(tgt, '', '')
    if id == .nil then id = self~newEntity(tgt)~id
    return rel||'@'||id
  end
  if roles~hasIndex(alt) then return roles[alt]
  return ''

::method checkSpeech
  expose ents findings
  use arg p
  roles = p['ROLES']
  /* a claim about where something is; only when the location is known.
     An unknown location is not a contradiction (open world), so a claim
     about an entity whose location is not known is not checked. */
  if roles~hasIndex('holder') then if roles~hasIndex('at') then do
    h = roles['holder']
    tgt = self~placeEntity(roles['at'])
    if ents~hasIndex(h) then if ents~hasIndex(tgt) then if ents[h]~loc \== '' then do
      truth = self~inside(h, tgt)
      if p['POL'] == '-' then truth = \truth
      fd = .Directory~new
      fd['TYPE'] = 'CLAIM'
      fd['TRUE'] = truth
      fd['LOC'] = ents[h]~loc
      fd['PROP'] = p
      findings~append(fd)
    end
  end
  /* a character numbering things: "That is acorn number one," Pip chattered */
  if p~hasIndex('ORDC') then self~nameOrdinal(p)
  /* an order presupposes its precondition */
  if p['ACT'] == 'order' then do
    r = self~ruleFor(p['EVENT'])
    if r \== .nil then do clause over r~pre~makeArray(';')
      if clause == '' then iterate
      parse var clause r1 '.' .
      if \roles~hasIndex(r1) then iterate
      st = self~preState(roles[r1], clause, p)
      if st == 'unknown' then iterate
      fd = .Directory~new
      fd['TYPE'] = 'PREMISE'
      fd['TRUE'] = st == 'pass'
      fd['WHO'] = roles[r1]
      fd['LOC'] = ''
      if ents~hasIndex(roles[r1]) then fd['LOC'] = ents[roles[r1]]~loc
      fd['PROP'] = p
      findings~append(fd)
    end
  end
  /* an answer: a purpose fragment after a why-question */
  if p~hasIndex('FRAG') then do
    do k = self~order~items to 1 by -1
      q = self~props[self~order[k]]
      if q['ID'] == p['ID'] then iterate
      if q~hasIndex('ASKS') then do
        fd = .Directory~new
        fd['TYPE'] = 'ANSWER'
        fd['Q'] = q
        fd['PROP'] = p
        findings~append(fd)
        leave
      end
    end
  end

/* lower-case Cyrillic in UTF-8: А-П, Р-Я, Ё, Є, І, Ї, Ґ */
::routine cyrLower
  use arg t
  out = ''
  i = 1
  n = t~length
  do while i <= n
    b = t~substr(i, 1)
    if i < n then do
      c = t~substr(i + 1, 1)
      if b == 'D0'x then do
        cv = c2d(c)
        select
          when cv >= 144 & cv <= 159 then do; out = out || 'D0'x || d2c(cv + 32); i = i + 2; iterate; end
          when cv >= 160 & cv <= 175 then do; out = out || 'D1'x || d2c(cv - 32); i = i + 2; iterate; end
          when cv >= 128 & cv <= 143 then do; out = out || 'D1'x || d2c(cv + 16); i = i + 2; iterate; end
          otherwise nop
        end
      end
      if b == 'D2'x then if c == '90'x then do
        out = out || 'D2'x || '91'x
        i = i + 2
        iterate
      end
    end
    out = out || b
    i = i + 1
  end
  return out
