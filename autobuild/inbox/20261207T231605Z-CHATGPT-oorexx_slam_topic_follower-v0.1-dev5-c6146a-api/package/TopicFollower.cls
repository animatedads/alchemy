/* Topic Follower SLAM v0.1-dev5. Concepts, lexical forms and hypotheses are objects. */
::class TopicNode public
::attribute id get
::attribute axis get
::attribute parent get
::attribute children get
::attribute counts get
::attribute total
::attribute documents
::method init
  expose id axis parent children counts total documents
  use strict arg id, axis, parent
  children = .array~new
  counts = .table~new
  total = 0
  documents = 0
  if parent <> .nil then parent~children~append(self)
::method string
  expose id
  return id
::method includes
  use strict arg node
  do while node <> .nil
    if node == self then return .true
    node = node~parent
  end
  return .false
::method addWord
  expose counts total
  use strict arg token, amount
  counts[token] = self~count(token) + amount
  total += amount
::method count
  expose counts
  use strict arg token
  if counts~hasIndex(token) then return counts[token]
  return 0

::class TopicConcept public
::attribute id get
::attribute displayName
::attribute parent
::attribute topic
::attribute relations get
::method init
  expose id parent topic relations displayName
  use strict arg id
  parse var id displayName "~" .
  displayName = displayName~translate(" ","-")
  parent = .nil
  topic = .nil
  relations = .array~new
::method string
  expose displayName
  return displayName
::method segment
  expose topic parent
  if topic <> .nil then return topic
  cursor = parent
  seen = .set~new
  seen~put(self)
  do while cursor <> .nil
    if seen~hasIndex(cursor) then return .nil
    seen~put(cursor)
    if cursor~topic <> .nil then return cursor~topic
    cursor = cursor~parent
  end
  return .nil

::class TopicRelation public
::attribute kind get
::attribute source get
::attribute target get
::method init
  expose kind source target
  use strict arg kind, source, target

::class LexicalForm public
::attribute text get
::attribute language get
::attribute concepts get
::method init
  expose text language concepts
  use strict arg text, language
  concepts = .array~new
::method string
  expose text
  return text
::method link
  expose concepts
  use strict arg concept
  if \concepts~hasItem(concept) then concepts~append(concept)

::class TopicHypothesis public
::attribute node get
::attribute probability get
::method init
  expose node probability
  use strict arg node, probability

::class SenseHypothesis public
::attribute concept get
::attribute probability get
::method init
  expose concept probability
  use strict arg concept, probability
::method string
  expose concept
  return concept~string

::class WordHypothesis public
::attribute form get
::attribute probability get
::attribute senses get
::method init
  expose form probability senses
  use strict arg form, probability, senses
::method string
  expose form
  return form~string
::method concept
  expose senses
  return .TopicSelection~select(senses)

::class TokenObservation public
::attribute surface get
::attribute offset get
::attribute length get
::attribute kind get
::attribute form get
::attribute senses get
::attribute usedAsEvidence get
::method init
  expose form senses usedAsEvidence surface offset length kind
  use strict arg form, senses, usedAsEvidence, surface, offset = .nil, kind = 'word'
  length = surface~length
::method string
  expose surface
  return surface
::method concept
  expose senses
  return .TopicSelection~select(senses)

::class ConceptObservation public
::attribute concept get
::attribute segment get
::attribute usedAsEvidence get
::method init
  expose concept segment usedAsEvidence
  use strict arg concept, segment, usedAsEvidence
::method string
  expose concept
  return concept~string

::class TopicSelection
::method select class
  use strict arg rankedSenses
  if rankedSenses~items == 0 then return .nil
  /* More likely than not; retain all alternatives in ~senses. */
  if rankedSenses[1]~probability <= 0.5 then return .nil
  return rankedSenses[1]~concept

::class TopicSentence public subclass Array
::attribute source
::method concepts
  /* Keep each token's position even when the sense cannot be determined. */
  selected = .array~new
  do token over self
    selected~append(token~concept)
  end
  return selected
::method string
  expose source
  if var('SOURCE') then return source
  sentenceText = ''
  do token over self
    if sentenceText == '' then sentenceText = token~string
    else sentenceText = sentenceText token~string
  end
  return sentenceText

::class TopicSpan
::attribute surface get
::attribute offset get
::attribute kind get
::method init
  expose surface offset kind
  use strict arg surface, offset, kind

::class TopicModel public
::attribute nodes get
::attribute concepts get
::attribute forms get
::attribute background get
::attribute total get
::attribute imported get
::attribute conceptStore get
::method init
  expose nodes concepts forms background total imported conceptStore metadata wordTopics binding synsets
  conceptStore = .nil
  metadata = .table~new
  wordTopics = .table~new
  binding = .table~new
  synsets = .table~new
  nodes = .table~new
  concepts = .table~new
  forms = .table~new
  background = .table~new
  total = 0
  imported = 0
::method module_version class
  return '0.1-dev5'
::method module_version
  return self~class~module_version
::method module_lastChanged class
  return '2026-12-07'
::method module_lastChanged
  return self~class~module_lastChanged
::method load class
  use strict arg root, boston = '', store = .nil
  model = self~new
  model~readTopics(root'/topics.txt')
  model~readConcepts(root'/concepts.txt')
  model~readSynsets(root'/synsets.txt')
  model~readSenses(root'/senses.txt')
  if boston <> '' then model~importBoston(boston, root'/boston-anchors.txt')
  model~readWordTopics(root'/word-topics.txt')
  model~bindConceptStore(store)
  model~readTraining(root'/train.txt')
  model~prepareVocabulary
  return model
::method readTopics
  expose nodes
  use strict arg file
  do line over self~records(file)
    parse var line axis '|' id '|' parent
    if nodes~hasIndex(id) then raise syntax 93.900 array('duplicate node' id)
    p = .nil
    if parent <> '' then do
      p = nodes[parent]
      if p == .nil then raise syntax 93.900 array('missing parent' parent)
      if p~axis <> axis then raise syntax 93.900 array('axis mismatch' id)
    end
    nodes[id] = .TopicNode~new(id, axis, p)
  end
::method records
  use strict arg file
  if stream(file, 'C', 'QUERY EXISTS') == '' then raise syntax 93.900 array('missing file' file)
  resultRows = .array~new
  inputStream = .stream~new(file)
  inputStream~open('READ')
  do while inputStream~lines > 0
    row = inputStream~linein~strip
    if row == '' then iterate
    if row~left(1) == '#' then iterate
    resultRows~append(row)
  end
  inputStream~close
  return resultRows
::method readConcepts
  expose concepts nodes
  use strict arg file
  rows = self~records(file)
  do line over rows
    parse var line id '|' parent '|' topic '|' display
    if concepts~hasIndex(id) then raise syntax 93.900 array('duplicate concept' id)
    concepts[id] = .TopicConcept~new(id)
    if display <> '' then concepts[id]~displayName = display
  end
  do line over rows
    parse var line id '|' parent '|' topic '|' .
    if parent <> '' then do
      if \concepts~hasIndex(parent) then raise syntax 93.900 array('unknown concept parent' parent)
      concepts[id]~parent = concepts[parent]
    end
    if topic <> '' then do
      if \nodes~hasIndex(topic) then raise syntax 93.900 array('unknown topic' topic)
      concepts[id]~topic = nodes[topic]
    end
  end
::method readWordTopics
  expose wordTopics nodes
  use strict arg file
  do line over self~records(file)
    parse var line token '|' topic
    if \nodes~hasIndex(topic) then raise syntax 93.900 array('unknown lexical topic' topic)
    if nodes[topic]~axis <> 'subject' then raise syntax 93.900 array('lexical anchors require a subject' topic)
    if \wordTopics~hasIndex(token) then wordTopics[token] = .set~new
    wordTopics[token]~put(nodes[topic])
    self~lexeme(token)
  end
::method bindConceptStore
  expose concepts metadata conceptStore forms binding
  use strict arg store
  conceptStore = store
  /* Clone the key mapping, not the graph. The local source metadata is a
     sidecar and never overrides the live store's canonical Concept object. */
  do id over concepts~allIndexes
    metadata[id] = concepts[id]
    binding[id] = 'SOURCE_ONLY'
    if store == .nil then iterate
    canonical = store~concept(id)
    if canonical == .nil then do
      binding[id] = 'PENDING_IMPORT'
      iterate
    end
    if canonical~id \== id then raise syntax 93.900 array('canonical identity mismatch' id)
    concepts[id] = canonical
    binding[id] = 'CANONICAL'
  end
  do form over forms~allItems
    do i = 1 to form~concepts~items
      form~concepts[i] = concepts[form~concepts[i]~id]
    end
  end
::method readSynsets
  expose synsets concepts
  use strict arg file
  do line over self~records(file)
    parse var line synset '|' name
    if \concepts~hasIndex(name) then raise syntax 93.900 array('unresolved synset' synset name)
    if synsets~hasIndex(synset) then if synsets[synset] \== name then raise syntax 93.900 array('synset name conflict' synset name synsets[synset])
    synsets[synset] = name
  end
::method conceptBySynset
  expose synsets concepts conceptStore
  use strict arg synset
  if synset~left(5) == 'oewn:' then synset = synset~substr(6)
  if \synsets~hasIndex(synset) then return .nil
  name = synsets[synset]
  return concepts[name]
::method conceptStatus
  expose binding
  use strict arg id
  if binding~hasIndex(id) then return binding[id]
  return 'UNKNOWN'
::method ownsConcept
  expose concepts conceptStore
  use strict arg concept
  if concept == .nil then return .false
  if \concept~hasMethod('ID') then return .false
  id = concept~id
  if concepts~hasIndex(id) then return concepts[id] == concept
  /* Store-owned concepts outside the imported snapshot may still provide
     direct graph evidence through a known ancestor. Do not mutate the model. */
  if conceptStore == .nil then return .false
  return conceptStore~concept(id) == concept
::method segmentFor
  expose metadata conceptStore
  use strict arg concept
  if \self~ownsConcept(concept) then return .nil
  cursor = concept
  seen = .set~new
  do while cursor <> .nil
    id = cursor~id
    if seen~hasIndex(id) then return .nil
    seen~put(id)
    if metadata~hasIndex(id) then do
      if metadata[id]~topic <> .nil then return metadata[id]~topic
    end
    /* Canonical parentage (when bound) outranks source-only metadata. */
    if \cursor~hasMethod('PARENT') then return .nil
    cursor = cursor~parent
  end
  return .nil
::method relationsFor
  expose metadata concepts
  use strict arg concept
  answer = .array~new
  if \self~ownsConcept(concept) then return answer
  if \metadata~hasIndex(concept~id) then return answer
  do relation over metadata[concept~id]~relations
    target = concepts[relation~target~id]
    answer~append(.TopicRelation~new(relation~kind,concept,target))
  end
  return answer
::method readSenses
  expose concepts
  use strict arg file
  do line over self~records(file)
    parse var line lang '|' formText '|' id
    if \concepts~hasIndex(id) then raise syntax 93.900 array('unresolved sense' id)
    self~lexeme(formText, lang)~link(concepts[id])
  end
::method lexeme
  expose forms
  use strict arg formText, lang = 'en-GB'
  key = lang'|'formText~lower
  if \forms~hasIndex(key) then forms[key] = .LexicalForm~new(formText~lower, lang)
  return forms[key]
::method form
  expose forms
  use strict arg formText, lang = 'en-GB'
  key = lang'|'formText~lower
  if forms~hasIndex(key) then return forms[key]
  /* An unknown observation or prediction must not mutate training state. */
  return .LexicalForm~new(formText~lower,lang)
::method prepareVocabulary
  expose forms background
  /* Normalise the model on the registered single-token vocabulary plus UNK.
     Reserve a fixed pseudo-count budget per graph segment rather than allowing
     a large imported subtree to drown out a smaller labelled corpus. */
  graph = .table~new
  do form over forms~allItems
    if form~language <> 'en-GB' then iterate
    tokens = self~tokens(form~text)
    if tokens~items <> 1 then iterate
    if tokens[1] <> form~text then iterate
    token = form~text
    if \background~hasIndex(token) then background[token] = 0
    segments = self~lexicalTopics(token)
    do node over segments
      if \graph~hasIndex(node) then graph[node] = .table~new
      graph[node][token] = 1 / segments~items
    end
  end
  do node over graph~allIndexes
    weights = graph[node]
    mass = 0
    do weight over weights~allItems
      mass += weight
    end
    do token over weights~allIndexes
      node~addWord(token, 8 * weights[token] / mass)
    end
  end
::method importBoston
  expose concepts nodes imported
  use strict arg root, anchorFile
  rows = self~records(root'/concepts.src')
  rows~appendAll(self~records(root'/wordnet/concepts_wn.src'))
  do line over rows
    parse var line id '|' parent '|' .
    if \concepts~hasIndex(id) then concepts[id] = .TopicConcept~new(id)
  end
  do line over rows
    parse var line id '|' parent '|' definitions
    if parent <> '' & concepts~hasIndex(parent) then concepts[id]~parent = concepts[parent]
    /* Retain named concept-valued relations as objects. Deliberately do not
       infer is-a membership from an arbitrary relationship such as part-of. */
    do while definitions <> ''
      parse var definitions property ';' definitions
      parse var property kind '=' target
      if target~left(1) <> '^' then iterate
      target = target~substr(2)~strip
      if concepts~hasIndex(target) then do
        sourceObject = concepts[id]
        sourceObject~relations~append(.TopicRelation~new(kind~strip,sourceObject,concepts[target]))
      end
    end
  end
  if stream(root'/wordnet/wn_map.words','C','QUERY EXISTS') <> '' then self~readSynsets(root'/wordnet/wn_map.words')
  do line over self~records(anchorFile)
    parse var line id '|' topic
    if \concepts~hasIndex(id) then raise syntax 93.900 array('Boston anchor missing' id)
    if \nodes~hasIndex(topic) then raise syntax 93.900 array('Boston topic missing' topic)
    concepts[id]~topic = nodes[topic]
  end
  rows = self~records(root'/lexicon.src')
  rows~appendAll(self~records(root'/wordnet/lexicon_wn.src'))
  do line over rows
    parse var line formText '|' pos '|' id '|' .
    if formText~left(1) == '*' then iterate
    if id~left(1) <> '^' then iterate
    id = id~substr(2)
    if \concepts~hasIndex(id) then iterate
    self~lexeme(formText)~link(concepts[id])
    imported += 1
  end
::method scan
  use strict arg text
  chars = 'abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789'
  whitespace = ' ' || '09'x || '0a'x || '0d'x
  out = .array~new
  i = 1
  do while i <= text~length
    ch = text~substr(i,1)
    if whitespace~pos(ch) > 0 then do
      i += 1
      iterate
    end
    startAt = i
    if chars~pos(ch) > 0 then do
      i += 1
      do while i <= text~length
        ch = text~substr(i,1)
        if chars~pos(ch) > 0 then i += 1
        else leave
      end
      out~append(.TopicSpan~new(text~substr(startAt,i-startAt),startAt,'word'))
    end
    else if c2d(ch) >= 128 then do
      /* Retain unknown non-ASCII byte runs whole; do not claim Unicode
         lexical classification until a Unicode boundary is supplied. */
      i += 1
      do while i <= text~length
        if c2d(text~substr(i,1)) < 128 then leave
        i += 1
      end
      out~append(.TopicSpan~new(text~substr(startAt,i-startAt),startAt,'unknown'))
    end
    else do
      out~append(.TopicSpan~new(ch,startAt,'punctuation'))
      i += 1
    end
  end
  return out
::method tokens
  use strict arg text, preserveCase = .false
  out = .array~new
  do span over self~scan(text)
    if span~kind <> 'word' then iterate
    if preserveCase then out~append(span~surface)
    else out~append(span~surface~lower)
  end
  return out
::method readTraining
  expose background total nodes
  use strict arg file
  do line over self~records(file)
    parse var line register '|' subject '|' text
    rNode = nodes[register]
    sNode = nodes[subject]
    if rNode == .nil | sNode == .nil then raise syntax 93.900 array('unknown training label' line)
    if rNode~axis <> 'register' | sNode~axis <> 'subject' then raise syntax 93.900 array('wrong axis' line)
    if rNode~children~items > 0 | sNode~children~items > 0 then raise syntax 93.900 array('training must label leaves')
    rNode~documents += 1
    sNode~documents += 1
    do token over self~tokens(text)
      self~lexeme(token)
      if \background~hasIndex(token) then background[token] = 0
      background[token] += 1
      total += 1
      rNode~addWord(token, 1)
      sNode~addWord(token, 1)
    end
  end
::method leaves
  expose nodes
  use strict arg axis
  res = .array~new
  do n over nodes~allItems
    if n~axis == axis & n~children~items == 0 then res~append(n)
  end
  return res
::method priorWord
  expose background total
  use strict arg token
  count = 0
  if background~hasIndex(token) then count = background[token]
  return (count + 0.5) / (total + 0.5 * (background~items + 1))
::method lexicalTopics
  expose forms wordTopics
  use strict arg token, lang = 'en-GB'
  found = .set~new
  key = lang'|'token
  segments = .set~new
  if lang == 'en-GB' & wordTopics~hasIndex(token) then do
    do segment over wordTopics[token]
      segments~put(segment)
    end
  end
  if forms~hasIndex(key) then do
    do concept over forms[key]~concepts
      segment = self~segmentFor(concept)
      if segment <> .nil then segments~put(segment)
    end
  end
  do segment over segments
    do leaf over self~leaves('subject')
      if segment~includes(leaf) then found~put(leaf)
    end
  end
  return found
::method likelihood
  use strict arg node, token, lang = 'en-GB'
  base = self~priorWord(token)
  /* Properly normalised over vocabulary plus a single unknown bucket. */
  return (node~count(token) + 20 * base) / (node~total + 20)
::method session
  return .TopicSession~new(self)

/* A read-only snapshot of one axis. TopicNode is the actual model object.
   TRACKING exposes a candidate, but only LOCKED activates lexical weighting. */
::class TopicContext public
::attribute axis get
::attribute state get
::attribute node get
::attribute probability get
::attribute margin get
::attribute support get
::attribute evidence get
::method init
  expose axis state node probability margin support evidence
  use strict arg axis,state,node,probability,margin,support,evidence
::method string
  expose state node
  if node == .nil then return state
  return state node

/* Qualifying cue. The key identifies a distinct lexical form or concept,
   not an untrusted guess; a nil node means nondiscriminative evidence. */
::class TopicCue
::attribute key get
::attribute node get
::method init
  expose key node
  use strict arg key,node

::class TopicSession public
::attribute model get
::attribute evidence get
::attribute axisEvidence get
::attribute observed get
::attribute observations get
::method init
  expose model scores evidence observed previous repeatCount observations axisEvidence contexts cues
  use strict arg model
  scores = .table~new
  evidence = 0
  axisEvidence = .table~new
  axisEvidence['subject'] = 0
  axisEvidence['register'] = 0
  contexts = .table~new
  cues = .table~new
  observed = 0
  observations = .array~new
  previous = ''
  repeatCount = 0
  do axis over .array~of('subject','register')
    leaves = model~leaves(axis)
    cues[axis] = .array~new
    contexts[axis] = .TopicContext~new(axis,'UNKNOWN',.nil,0,0,0,0)
    if leaves~items == 0 then raise syntax 93.900 array('empty axis' axis)
    do node over leaves
      scores[node] = 1 / leaves~items
    end
  end
::method observe
  use strict arg text
  self~observeSentence(text)
  return self
::method observeSentence
  expose model observations observed
  use strict arg text
  sentence = .TopicSentence~new
  sentence~source = text
  do span over model~scan(text)
    if span~kind == 'word' then entry = self~observeForm(model~form(span~surface),span~surface,span~offset)
    else do
      entry = .TokenObservation~new(model~form(span~surface),.array~new,.false,span~surface,span~offset,span~kind)
      observations~append(entry)
      observed += 1
    end
    sentence~append(entry)
  end
  return sentence
::method observeForm
  expose model evidence observed previous repeatCount observations axisEvidence
  use strict arg form, surface = .nil, offset = .nil
  if \form~isA(.LexicalForm) then raise syntax 93.900 array('expected LexicalForm')
  if form~language <> 'en-GB' then raise syntax 93.900 array('unsupported model language' form~language)
  token = form~text
  form = model~form(token,form~language)
  if surface == .nil then surface = form~text
  /* Snapshot sense alternatives before updating with the ambiguous token itself.
     A word must not bootstrap its own choice via its topic frequency. */
  rankedSenses = self~senses(token,form~language)
  observed += 1
  if token == previous then repeatCount += 1
  else repeatCount = 1
  previous = token
  used = .false
  if repeatCount <= 2 & wordpos(token, 'the a an and or to of in is was it be by for with on at that this as from') == 0 then do
    if model~background~hasIndex(token) then do
      if model~background[token] > 0 | model~lexicalTopics(token)~items > 0 then do
        evidence += 1
        axisEvidence['subject'] += 1
        self~update('subject', token)
        if model~background[token] > 0 then do
          axisEvidence['register'] += 1
          self~update('register', token)
        end
        used = .true
      end
    end
  end
  observation = .TokenObservation~new(form,rankedSenses,used,surface,offset)
  observations~append(observation)
  return observation
::method observeConcept
  expose model evidence observed observations axisEvidence
  use strict arg concept
  if \model~ownsConcept(concept) then raise syntax 93.900 array('concept must belong to this graph')
  observed += 1
  segment = model~segmentFor(concept)
  used = .false
  if segment <> .nil then do
    evidence += 1
    axisEvidence['subject'] += 1
    self~updateConcept(segment,concept)
    used = .true
  end
  observation = .ConceptObservation~new(concept,segment,used)
  observations~append(observation)
  return observation
::method updateConcept private
  expose model scores
  use strict arg segment,concept
  leaves = model~leaves('subject')
  uniform = 1 / leaves~items
  denom = 0
  cueNode = .nil
  members = 0
  do node over leaves
    scores[node] = 0.94 * scores[node] + 0.06 * uniform
    if segment~includes(node) then do
      scores[node] *= 16
      members += 1
      cueNode = node
    end
    denom += scores[node]
  end
  do node over leaves
    scores[node] /= denom
  end
  if members <> 1 then cueNode = .nil
  self~trackCue('subject','concept|'||concept~id,cueNode)
::method update private
  expose model scores
  use strict arg axis, token
  leaves = model~leaves(axis)
  uniform = 1 / leaves~items
  denom = 0
  base = model~priorWord(token)
  best = 0
  second = 0
  leader = .nil
  do node over leaves
    likelihoodRatio = model~likelihood(node, token) / base
    if likelihoodRatio > best then do
      second = best
      best = likelihoodRatio
      leader = node
    end
    else second = max(second,likelihoodRatio)
    /* Bound single-word dominance; retain a recovery path on every observation. */
    likelihoodRatio = max(0.1, min(10, likelihoodRatio))
    scores[node] = (0.94 * scores[node] + 0.06 * uniform) * likelihoodRatio
    denom += scores[node]
  end
  do node over leaves
    scores[node] /= denom
  end
  /* A cue must individually distinguish one leaf. A high posterior alone
     is not enough: repeated tokens cannot create independent support. */
  if best < 1.5 * second | best <= 1 then leader = .nil
  self~trackCue(axis,'word|'||token,leader)
::method trackCue private
  expose contexts cues axisEvidence
  use strict arg axis,key,node
  window = cues[axis]
  window~append(.TopicCue~new(key,node))
  if window~items > 12 then window~delete(1)
  ranked = self~rank(axis)
  top = ranked[1]
  margin = top~probability
  if ranked~items > 1 then margin -= ranked[2]~probability
  distinct = .set~new
  do cue over window
    if cue~node == top~node then distinct~put(cue~key)
  end
  support = distinct~items
  old = contexts[axis]
  state = 'TRACKING'
  /* Hysteresis is conditional on keeping the same leader. A challenger
     must qualify in its own right; no hard topic constraint is imposed. */
  if top~probability >= 0.70 & margin >= 0.35 & support >= 3 then state = 'LOCKED'
  else if old~state == 'LOCKED' & old~node == top~node then do
    if top~probability >= 0.55 & margin >= 0.15 & support >= 2 then state = 'LOCKED'
  end
  contexts[axis] = .TopicContext~new(axis,state,top~node,top~probability,margin,support,axisEvidence[axis])
::method context
  expose contexts
  use strict arg axis
  if \contexts~hasIndex(axis) then raise syntax 93.900 array('unknown topic axis' axis)
  return contexts[axis]
::method probability
  expose scores
  use strict arg node
  if scores~hasIndex(node) then return scores[node]
  total = 0
  do child over node~children
    total += self~probability(child)
  end
  return total
::method rank
  expose model
  use strict arg axis
  answer = .array~new
  do node over model~leaves(axis)
    answer~append(.TopicHypothesis~new(node,self~probability(node)))
  end
  return answer~sortWith(.HypothesisOrder~new)
::method status
  expose axisEvidence
  use strict arg axis
  if axisEvidence[axis] == 0 then return 'UNKNOWN'
  ranking = self~rank(axis)
  if ranking[1]~probability <= 0.5 then return 'AMBIGUOUS'
  return 'LIKELY'
::method senses
  expose model
  use strict arg text, lang = 'en-GB'
  key = lang'|'text~lower
  answer = .array~new
  if \model~forms~hasIndex(key) then return answer
  form = model~forms[key]
  weights = .array~new
  total = 0
  do concept over form~concepts
    segment = model~segmentFor(concept)
    weight = 1
    if segment <> .nil then do
      leaves = model~leaves('subject')
      members = 0
      do leaf over leaves
        if segment~includes(leaf) then members += 1
      end
      if members > 0 then weight = self~probability(segment) * leaves~items / members
    end
    weights~append(weight)
    total += weight
  end
  do i = 1 to form~concepts~items
    answer~append(.SenseHypothesis~new(form~concepts[i], weights[i] / total))
  end
  return answer~sortWith(.HypothesisOrder~new)
::method wordScore
  use strict arg token
  return self~scoreWord(token,.false)
::method rawWordScore
  /* Diagnostic ungated mixture, not a recommendation to bias prediction. */
  use strict arg token
  return self~scoreWord(token,.true)
::method scoreWord private
  expose model scores contexts
  use strict arg token,raw
  subjectWeight = 0
  registerWeight = 0
  do axis over .array~of('subject','register')
    leaves = model~leaves(axis)
    mixture = 0
    active = raw | contexts[axis]~state == 'LOCKED'
    do node over leaves
      weight = 1 / leaves~items
      if active then weight = scores[node]
      mixture += weight * model~likelihood(node,token)
    end
    if axis == 'subject' then subjectWeight = mixture
    else registerWeight = mixture
  end
  return subjectWeight * registerWeight / model~priorWord(token)
::method predictVocabulary
  expose model
  use strict arg prefix = '', limit = 10
  prefix = prefix~lower
  candidates = .array~new
  do token over model~background~allIndexes
    if model~background[token] == 0 & model~lexicalTopics(token)~items == 0 then iterate
    if prefix <> '' then do
      if token~left(prefix~length) <> prefix then iterate
    end
    candidates~append(model~form(token))
  end
  return self~predict(candidates, limit)
::method predict
  expose model
  use strict arg candidates, limit = 10, priors = .nil
  /* A candidate is a LexicalForm (or a string resolved at the boundary). */
  forms = .array~new
  raw = .array~new
  seen = .set~new
  total = 0
  do candidate over candidates
    if candidate~isA(.LexicalForm) then form = candidate
    else form = model~form(candidate)
    if form~language <> 'en-GB' then raise syntax 93.900 array('unsupported model language' form~language)
    form = model~form(form~text,form~language)
    key = form~language'|'form~text
    if seen~hasIndex(key) then iterate
    seen~put(key)
    score = self~wordScore(form~text)
    if priors <> .nil then do
      if priors~hasIndex(form~text) then score *= max(0, priors[form~text])
    end
    forms~append(form)
    raw~append(score)
    total += score
  end
  answer = .array~new
  if total == 0 then return answer
  do i = 1 to forms~items
    answer~append(.WordHypothesis~new(forms[i],raw[i]/total,self~senses(forms[i]~text,forms[i]~language)))
  end
  answer~sortWith(.HypothesisOrder~new)
  if limit <= 0 then return .array~new
  if limit < answer~items then return answer~section(1,limit)
  return answer

::class HypothesisOrder subclass Comparator
::method compare
  use strict arg a,b
  if a~probability > b~probability then return -1
  if a~probability < b~probability then return 1
  if a~isA(.TopicHypothesis) then do
    aKey = a~node~id
    bKey = b~node~id
  end
  else if a~isA(.SenseHypothesis) then do
    aKey = a~concept~id
    bKey = b~concept~id
  end
  else do
    aKey = a~form~language || '|' || a~form~text
    bKey = b~form~language || '|' || b~form~text
  end
  if aKey < bKey then return -1
  if aKey > bKey then return 1
  return 0
