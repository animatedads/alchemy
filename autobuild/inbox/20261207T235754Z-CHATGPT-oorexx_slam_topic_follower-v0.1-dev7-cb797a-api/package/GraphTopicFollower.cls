/* OEWN graph topic projection. Runtime is ooRexx; the ConceptStore owns
   every meaning. Evidence and forecasts retain object references. */
::class GraphLexeme public
::attribute form get
::attribute lemma get
::attribute senses get
::method init
  expose form lemma senses
  use strict arg form,lemma,senses
::method string
  expose form
  return form~string

::class GraphObservation public
::attribute surface get
::attribute lexeme get
::attribute senses get
::attribute votes get
::attribute offset get
::method init
  expose surface lexeme senses votes offset
  use strict arg surface,lexeme,senses,votes,offset
::method string
  expose surface
  return surface
::method form
  expose lexeme
  return lexeme~form
::method concept
  expose senses
  if senses~items == 0 then return .nil
  if senses[1]~probability <= 0.5 then return .nil
  return senses[1]~concept

::class GraphTopicRank public
::attribute node get
::attribute support get
::attribute weight get
::attribute state get
::attribute sources get
::method init
  expose node support weight state sources
  use strict arg node,support,weight,sources
  state = 'TRACKING'
  if support >= 3 & weight >= 1.5 then state = 'LOCKED'
::method string
  expose node
  return node~string

::class GraphRankOrder subclass Comparator
::method compare
  use strict arg a,b
  if a~weight > b~weight then return -1
  if a~weight < b~weight then return 1
  if a~node~id < b~node~id then return -1
  if a~node~id > b~node~id then return 1
  return 0

::class GraphCaption public subclass Array
::attribute stamp
::attribute source
::method string
  expose source
  return source

::class GraphRelation public
::attribute source get
::attribute target get
::attribute kind get
::attribute weight get
::method init
  expose source target kind weight
  use strict arg source,target,kind,weight

::class GraphTopicModel public
::attribute store get
::attribute nodes get
::attribute lexemes get
::method init
  expose store nodes lexemes edges anchors cache voteCache scanner
  use strict arg root,store
  nodes = .table~new
  lexemes = .table~new
  edges = .table~new
  anchors = .table~new
  cache = .table~new
  voteCache = .table~new
  scanner = .TopicModel~new
  do line over scanner~records(root'/graph-topics.txt')
    parse var line id '|' parent '|' ids
    p = .nil
    if parent <> '' then do
      p = nodes[parent]
      if p == .nil then raise syntax 93.900 array('unknown projection parent' parent)
    end
    if nodes~hasIndex(id) then raise syntax 93.900 array('duplicate projection node' id)
    node = .TopicNode~new(id,'semantic-graph',p)
    nodes[id] = node
    do sid over ids~subWords
      c = self~requireConcept(sid)
      if \anchors~hasIndex(c) then anchors[c] = .set~new
      anchors[c]~put(node)
    end
  end
  do line over scanner~records(root'/projection-edges.txt')
    parse var line source '|' kind '|' target '|' weight
    if wordpos(kind,'hypernym instance_hypernym domain_topic part_of') == 0 then raise syntax 93.900 array('unsupported graph edge' kind)
    src = self~requireConcept(source)
    dest = self~requireConcept(target)
    if src == dest then iterate
    if weight == '' then weight = 1
    if \datatype(weight,'N') then raise syntax 93.900 array('bad edge weight')
    if weight <= 0 | weight > 1 then raise syntax 93.900 array('bad edge weight')
    if \edges~hasIndex(src) then edges[src] = .array~new
    edges[src]~append(.GraphRelation~new(src,dest,kind,weight))
  end
  do line over scanner~records(root'/projection-lexicon.txt')
    parse var line wordText '|' lemma '|' senses
    form = .LexicalForm~new(wordText,'en-GB')
    prior = .table~new
    denom = 0
    do i = 1 to senses~words
      c = self~requireConcept(senses~word(i))
      w = 1 / i
      if prior~hasIndex(c) then prior[c] += w
      else prior[c] = w
      denom += w
      form~link(c)
    end
    ranking = .array~new
    do c over prior~allIndexes
      ranking~append(.SenseHypothesis~new(c,prior[c]/denom))
    end
    lexemes[wordText] = .GraphLexeme~new(form,lemma,ranking~sortWith(.GraphSenseOrder~new))
  end
::method requireConcept private
  expose store
  use strict arg sid
  c = store~concept('oewn:'||sid)
  if c == .nil then raise syntax 93.900 array('unmapped OEWN synset' sid)
  return c
::method spans
  expose scanner
  use strict arg text
  return scanner~scan(text)
::method lexeme
  expose lexemes
  use strict arg wordText
  key = wordText~lower
  if lexemes~hasIndex(key) then return lexemes[key]
  return .GraphLexeme~new(.LexicalForm~new(key,'en-GB'),key,.array~new)
::method topicsFor
  expose cache edges anchors
  use strict arg concept
  if cache~hasIndex(concept) then return cache[concept]
  answer = .table~new
  seen = .table~new
  pending = .queue~new
  pending~queue(.array~of(concept,1))
  do while pending~items > 0
    pair = pending~pull
    c = pair[1]
    affinity = pair[2]
    if seen~hasIndex(c) then if seen[c] >= affinity then iterate
    seen[c] = affinity
    if anchors~hasIndex(c) then do node over anchors[c]
      do while node <> .nil
        if \answer~hasIndex(node) then answer[node] = affinity
        else answer[node] = max(answer[node],affinity)
        node = node~parent
      end
    end
    /* Follow native primary hierarchy and the verified OEWN relationships.
       At most one weakened part-of traversal; never claim part is-a whole. */
    p = c~parent
    if p <> .nil then pending~queue(.array~of(p,affinity))
    if edges~hasIndex(c) then do rel over edges[c]
      if rel~kind == 'part_of' & affinity < 1 then iterate
      pending~queue(.array~of(rel~target,affinity*rel~weight))
    end
  end
  cache[concept] = answer
  return answer
::method votesFor
  expose voteCache
  use strict arg lexeme
  if voteCache~hasIndex(lexeme) then return voteCache[lexeme]
  votes = .table~new
  do sense over lexeme~senses
    memberships = self~topicsFor(sense~concept)
    do node over memberships~allIndexes
      score = sense~probability * memberships[node]
      if votes~hasIndex(node) then votes[node] += score
      else votes[node] = score
    end
  end
  /* Only stored lexemes are cached, never arbitrary unseen words. */
  if self~lexemes~hasIndex(lexeme~form~text) then voteCache[lexeme] = votes
  return votes
::method session
  use strict arg localWindow = 48
  return .GraphTopicSession~new(self,localWindow)

::class GraphSenseOrder subclass Comparator
::method compare
  use strict arg a,b
  if a~probability > b~probability then return -1
  if a~probability < b~probability then return 1
  if a~concept~id < b~concept~id then return -1
  if a~concept~id > b~concept~id then return 1
  return 0

::class GraphTopicSession public
::attribute model get
::attribute observed get
::attribute matched get
::attribute content get
::attribute localWindow get
::method init
  expose model observed matched content recent documentLemmas localWindow
  use strict arg model,localWindow = 48
  if \datatype(localWindow,'W') | localWindow < 1 | localWindow > 10000 then raise syntax 93.900 array('invalid content window')
  observed = 0
  matched = 0
  content = 0
  recent = .queue~new
  documentLemmas = .table~new
::method resetLocal
  expose recent
  recent = .queue~new
::method observeCaption
  expose model observed matched content recent documentLemmas localWindow
  use strict arg stamp,text,factory = .nil
  answer = .GraphCaption~new
  answer~stamp = stamp
  answer~source = text
  spans = model~spans(text)
  i = 1
  do while i <= spans~items
    span = spans[i]
    surface = span~surface
    l = model~lexeme(surface)
    best = 1
    bestWords = 1
    if span~kind == 'word' then do
      candidate = surface~lower
      cursor = i+1
      wordsSeen = 1
      do while cursor <= spans~items & wordsSeen < 5
        nextSpan = spans[cursor]
        /* WordNet normalises hyphenated compounds to spaces. Only an
           attached ASCII hyphen may be consumed, and only when a known
           lexical form matches; other punctuation remains a boundary. */
        if nextSpan~kind == 'punctuation' then do
          if nextSpan~surface \== '-' | cursor == spans~items then leave
          leftSpan = spans[cursor-1]
          rightSpan = spans[cursor+1]
          if rightSpan~kind \== 'word' then leave
          if leftSpan~offset+leftSpan~surface~length \== nextSpan~offset then leave
          if nextSpan~offset+1 \== rightSpan~offset then leave
          cursor += 1
          nextSpan = rightSpan
        end
        if nextSpan~kind \== 'word' then leave
        candidate = candidate nextSpan~surface~lower
        wordsSeen += 1
        if model~lexemes~hasIndex(candidate) then do
          l = model~lexemes[candidate]
          best = cursor-i+1
          bestWords = wordsSeen
        end
        cursor += 1
      end
      lastSpan = spans[i+best-1]
      surface = text~substr(span~offset,lastSpan~offset+lastSpan~surface~length-span~offset)
    end
    votes = .table~new
    senses = .array~new
    /* Source lexical priors vote; contextual sense rankings are outputs.
       Never feed the context-enhanced hypothesis back into the graph. */
    if span~kind == 'word' then do
      observed += bestWords
      if l~senses~items > 0 then matched += bestWords
      senses = self~senses(l)
      if bestWords > 1 | self~contentWord(l~lemma) then do
        votes = model~votesFor(l)
        content += 1
      end
    end
    if factory == .nil then observation = .GraphObservation~new(surface,l,senses,votes,span~offset)
    else observation = factory~makeObservation(self,surface,l,senses,votes,span~offset)
    if span~kind == 'word' then if bestWords > 1 | self~contentWord(l~lemma) then do
      recent~queue(observation)
      if recent~items > localWindow then recent~pull
      if \documentLemmas~hasIndex(l~lemma) then documentLemmas[l~lemma] = observation
    end
    answer~append(observation)
    i += best
  end
  return answer
::method contentWord private
  use strict arg wordText
  if wordText~length < 2 then return .false
  if datatype(wordText,'N') then return .false
  return wordpos(wordText,'the a an and or to of in is was it be by for with on at that this as from its their his her they he she we you i me my your our us them it has have had were are been not no can could would should will shall do does did but if so when where what which who how than then there here both also very much more most about into over under between while up down out one two three first last other some any each all such only even just now new own same') == 0
::method snapshot
  expose model recent documentLemmas
  use strict arg wholeDocument = .false
  /* One distinct lemma contributes at most once. Unknown content ages
     the local context; the document graph preserves longer-scale evidence. */
  if wholeDocument then byLemma = documentLemmas
  else do
    byLemma = .table~new
    do observation over recent
      lemma = observation~lexeme~lemma
      if \byLemma~hasIndex(lemma) then byLemma[lemma] = observation
    end
  end
  weights = .table~new
  sources = .table~new
  do node over model~nodes~allItems
    weights[node] = 0
    sources[node] = .array~new
  end
  do observation over byLemma~allItems
    votes = observation~votes
    do node over votes~allIndexes
      weights[node] += votes[node]
      if votes[node] >= 0.25 then sources[node]~append(observation)
    end
  end
  answer = .table~new
  do node over model~nodes~allItems
    supporting = sources[node]
    answer[node] = .GraphTopicRank~new(node,supporting~items,weights[node],supporting)
  end
  return answer
::method rank
  expose model
  use strict arg parent = .nil, wholeDocument = .false
  if parent == .nil then parent = model~nodes['knowledge']
  state = self~snapshot(wholeDocument)
  answer = .array~new
  do node over parent~children
    answer~append(state[node])
  end
  return answer~sortWith(.GraphRankOrder~new)
::method active
  expose model
  use strict arg wholeDocument = .false
  state = self~snapshot(wholeDocument)
  answer = .array~new
  do node over model~nodes~allItems
    if node~parent == .nil then iterate
    if state[node]~state == 'LOCKED' then answer~append(state[node])
  end
  return answer~sortWith(.GraphRankOrder~new)
::method senseBoost private
  expose model
  use strict arg sense,active
  /* Bounded contextual re-ranking; no concept invention, no hard exclusion.
     A sense can receive one boost only, regardless of overlapping topics. */
  membership = model~topicsFor(sense~concept)
  best = 0
  do ranked over active
    if membership~hasIndex(ranked~node) then best = max(best,membership[ranked~node])
  end
  return 1 + 2*best
::method senses
  use strict arg lexeme
  if lexeme~senses~items <= 1 then return lexeme~senses
  active = self~active
  if active~items == 0 then return lexeme~senses
  answer = .array~new
  total = 0
  do sense over lexeme~senses
    w = sense~probability * self~senseBoost(sense,active)
    total += w
    answer~append(.array~of(sense~concept,w))
  end
  ranked = .array~new
  do pair over answer
    ranked~append(.SenseHypothesis~new(pair[1],pair[2]/total))
  end
  return ranked~sortWith(.GraphSenseOrder~new)
::method wordScore
  expose model
  use strict arg wordText
  /* Relative semantic prior (1 means neutral); Phonom can use it as
     supplementary evidence, not an absolute next-token probability. */
  lexeme = model~lexeme(wordText)
  if lexeme~senses~items == 0 then return 1
  active = self~active
  if active~items == 0 then return 1
  answer = 1
  do sense over lexeme~senses
    answer += sense~probability * (self~senseBoost(sense,active)-1)
  end
  return answer

::requires 'TopicFollower.cls'
