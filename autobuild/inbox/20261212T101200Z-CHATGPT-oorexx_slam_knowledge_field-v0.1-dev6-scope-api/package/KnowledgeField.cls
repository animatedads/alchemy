/* Architecture: Tom Dyer. Implementation: ChatGPT.
   Native, read-only evidence objects. A field is not a Boston Concept. */
::class KnowledgeSource public
::attribute wiki get
::attribute snapshot get
::attribute digest get
::attribute sourceUrl get
::attribute license get
::attribute digestKind get
::method init
  expose wiki snapshot digest sourceUrl license digestKind
  use strict arg wiki, snapshot, digest, sourceUrl, license, digestKind="XML_SHA256"
  if digestKind \== "XML_SHA256" & digestKind \== "BZIP2_SHA256" then raise syntax 93.900 array("Unknown digest kind")
  if wiki \== 'enwiki' then raise syntax 93.900 array('Only enwiki is admitted by this importer')
  if snapshot~length \= 10 | snapshot~substr(5,1) \== '-' | snapshot~substr(8,1) \== '-' then raise syntax 93.900 array('Invalid snapshot date')
  if snapshot~changeStr('-','')~verify('0123456789') \= 0 then raise syntax 93.900 array('Invalid snapshot date')
  if snapshot~substr(6,2) < 1 | snapshot~substr(6,2) > 12 | snapshot~right(2) < 1 | snapshot~right(2) > 31 then raise syntax 93.900 array('Invalid snapshot date')
  digest = digest~lower
  if digest~length \= 64 | digest~verify('0123456789abcdef') \= 0 then raise syntax 93.900 array('Invalid SHA256 descriptor')
  if sourceUrl~left(28) \== 'https://dumps.wikimedia.org/' then raise syntax 93.900 array('Expected Wikimedia dump URL')
  if license == '' then raise syntax 93.900 array('License required')
  /* Descriptor only. The caller must verify input bytes before admission. */
::method string
  expose wiki snapshot
  return wiki':'snapshot
::method makeString
  return self~string

::class KnowledgeReference public
::attribute source get
::attribute pageId get
::attribute revisionId get
::attribute title get
::attribute section get
::method init
  expose source pageId revisionId title section
  use strict arg source, pageId, revisionId, title, section=''
  if \source~isInstanceOf(.KnowledgeSource) then raise syntax 93.900 array('Native source required')
  if pageId == '' | pageId~verify('0123456789') \= 0 then raise syntax 93.900 array('Invalid page id')
  if revisionId == '' | revisionId~verify('0123456789') \= 0 then raise syntax 93.900 array('Invalid revision id')
  if pageId~strip('L','0') == '' | revisionId~strip('L','0') == '' then raise syntax 93.900 array('Zero identity')
  if pageId~left(1) == '0' | revisionId~left(1) == '0' then raise syntax 93.900 array('Noncanonical identity')
  if title == '' then raise syntax 93.900 array('Title required')
::method id
  expose source pageId revisionId
  return source~wiki':'pageId':'revisionId
::method url
  expose revisionId
  return 'https://en.wikipedia.org/w/index.php?oldid='revisionId
::method withSection
  expose source pageId revisionId title
  use strict arg section
  return .KnowledgeReference~new(source,pageId,revisionId,title,section)
::method string
  expose title section
  if section == '' then return title
  return title' / 'section
::method makeString
  return self~string

::class WikiArticle public
::attribute reference get
::attribute namespace get
::attribute model get
::attribute format get
::attribute content get
::attribute redirectTarget get
::attribute available get
::attribute availabilityReason get
::attribute declaredBytes get
::attribute textSha1 get
::attribute decodedBytes get
::attribute verifiedOriginal get
::method init
  expose reference namespace model format content redirectTarget available availabilityReason declaredBytes textSha1 decodedBytes verifiedOriginal
  use strict arg reference, namespace, model, format, content, redirectTarget='', available=.true, availabilityReason='', declaredBytes='', textSha1='', decodedBytes='', verifiedOriginal=.false 
  if \reference~isInstanceOf(.KnowledgeReference) then raise syntax 93.900 array('Native reference required')
  if namespace == '' | namespace~verify('0123456789') \= 0 then raise syntax 93.900 array('Invalid namespace')
  if namespace~length > 1 & namespace~left(1) == '0' then raise syntax 93.900 array('Noncanonical namespace')
  if available \== .true & available \== .false then raise syntax 93.900 array('Invalid availability')
  if availabilityReason == '' then do
    if available then availabilityReason = 'PRESENT'
    else availabilityReason = 'UNAVAILABLE'
  end
  if availabilityReason \== 'PRESENT' & availabilityReason \== 'UNAVAILABLE' & availabilityReason \== 'DELETED' & availabilityReason \== 'EXTERNAL' & availabilityReason \== 'MISSING_TEXT' & availabilityReason \== 'BYTE_MISMATCH' & availabilityReason \== 'OUT_OF_SCOPE' then raise syntax 93.900 array('Invalid availability reason')
  if available \== (availabilityReason == 'PRESENT') then raise syntax 93.900 array('Inconsistent availability reason')
  if verifiedOriginal \== .true & verifiedOriginal \== .false then raise syntax 93.900 array('Invalid original verification flag')
  if verifiedOriginal & (\available | namespace \== '0') then raise syntax 93.900 array('Inconsistent original verification')
  if \available & content \== '' then raise syntax 93.900 array('Unavailable article contains content')
  if decodedBytes == '' then decodedBytes = content~length
  if decodedBytes~verify('0123456789') \= 0 then raise syntax 93.900 array('Invalid decoded length')
::method eligible
  expose namespace model format redirectTarget available content
  return namespace == '0' & model == 'wikitext' & format == 'text/x-wiki' & redirectTarget == '' & available & content~translate('   ','090A0D'x)~strip \== ''
::method string
  expose reference
  return reference~string
::method makeString
  return self~string

::class KnowledgeEntityRef public
::attribute qid get
::attribute label get
::attribute resolvedQid get
::attribute role get
::method init
  expose qid label resolvedQid role
  use strict arg qid, label='', resolvedQid='', role='UNKNOWN'
  if wordpos(role,"UNKNOWN INDIVIDUAL CLASS") = 0 | role~words \= 1 then raise syntax 93.900 array("Invalid world role")
  if resolvedQid \== "" then do
    if resolvedQid~left(1) \== "Q" | resolvedQid~length < 2 then raise syntax 93.900 array("Invalid resolved QID")
    if resolvedQid~substr(2)~verify("0123456789") \= 0 | resolvedQid~substr(2,1) == "0" then raise syntax 93.900 array("Invalid resolved QID")
  end
  if qid~left(1) \== 'Q' | qid~length < 2 then raise syntax 93.900 array('Invalid Wikidata QID')
  if qid~substr(2)~verify('0123456789') \= 0 | qid~substr(2,1) == '0' then raise syntax 93.900 array('Invalid Wikidata QID')
::method string
  expose qid label
  if label == '' then return qid
  return label
::method makeString
  return self~string

::class KnowledgeConceptLink public
::attribute name get
::attribute oewn get
::attribute reference get
::attribute concept get
::attribute status get
::method init
  expose name oewn reference concept status
  use strict arg reference, name, oewn='', store=.nil
  if \reference~isInstanceOf(.KnowledgeReference) then raise syntax 93.900 array('Native reference required')
  if name == '' then raise syntax 93.900 array('Concept name required')
  if oewn \== '' then do
    if oewn~length \= 10 | oewn~substr(9,1) \== '-' then raise syntax 93.900 array('Invalid OEWN id')
    if oewn~left(8)~verify('0123456789') \= 0 | oewn~right(1)~verify('nvars') \= 0 then raise syntax 93.900 array('Invalid OEWN id')
  end
  concept = .nil
  status = 'UNRESOLVED'
  if store == .nil then return
  named = store~concept(name)
  if oewn == '' then do
    if named == .nil then return
    if named~oewn \== '' then do
      status = 'CONFLICT'
      return
    end
    concept = named
  end
  else do
    mapped = store~concept('oewn:'oewn)
    if named \== .nil then do
      if named~oewn \== oewn then do
        status = 'CONFLICT'
        return
      end
    end
    if mapped \== .nil then do
      if mapped~id \== name then do
        status = 'CONFLICT'
        return
      end
    end
    if named == .nil | mapped == .nil then return
    if named \== mapped then do
      status = 'CONFLICT'
      return
    end
    concept = mapped
  end
  status = 'RESOLVED'
::method resolve
  expose name oewn reference
  use strict arg store
  return .KnowledgeConceptLink~new(reference,name,oewn,store)
::method string
  expose name
  return name
::method makeString
  return self~string

::class KnowledgeField public
::attribute id get
::attribute label get
::method init
  expose id label links references entities
  use strict arg id, label
  if id == '' | label == '' then raise syntax 93.900 array('Field identity required')
  links = .Array~new
  references = .Array~new
  entities = .Array~new
::method addReference
  expose references
  use strict arg ref
  if \ref~isInstanceOf(.KnowledgeReference) then raise syntax 93.900 array('Native reference required')
  references~append(ref)
  return self
::method addConcept
  expose links
  use strict arg link
  if \link~isInstanceOf(.KnowledgeConceptLink) then raise syntax 93.900 array('Native link required')
  links~append(link)
  return self
::method addEntity
  expose entities
  use strict arg entity
  if \entity~isInstanceOf(.KnowledgeEntityRef) then raise syntax 93.900 array('Native entity required')
  entities~append(entity)
  return self
::method references
  expose references
  return references~copy
::method concepts
  expose links
  return links~copy
::method entities
  expose entities
  return entities~copy
::method string
  expose label
  return label
::method makeString
  return self~string

/* A measured lexical affinity, not a calibrated posterior. The background
   and field must use the SAME tokenizer, vocabulary and count units. */
::class KnowledgeLexicalWeight public
::attribute field get
::attribute form get
::attribute count get
::attribute total get
::attribute backgroundCount get
::attribute backgroundTotal get
::attribute vocabularySize get
::attribute alpha get
::attribute likelihood get
::attribute backgroundLikelihood get
::attribute lift get
::method init
  expose field form count total backgroundCount backgroundTotal vocabularySize alpha likelihood backgroundLikelihood lift
  numeric digits 20
  use strict arg field, form, count, total, backgroundCount, backgroundTotal, vocabularySize, alpha=1
  if \field~isInstanceOf(.KnowledgeField) then raise syntax 93.900 array('Native field required')
  if form~strip == '' then raise syntax 93.900 array('Form required')
  do n over .Array~of(count,total,backgroundCount,backgroundTotal,vocabularySize)
    if \n~datatype('W') | n < 0 then raise syntax 93.900 array('Nonnegative integral count required')
  end
  if count > total | backgroundCount > backgroundTotal | vocabularySize < 2 | total = 0 | backgroundTotal = 0 then raise syntax 93.900 array('Invalid count distribution')
  if \alpha~datatype('N') | alpha <= 0 then raise syntax 93.900 array('Positive smoothing required')
  likelihood = (count+alpha)/(total+alpha*vocabularySize)
  backgroundLikelihood = (backgroundCount+alpha)/(backgroundTotal+alpha*vocabularySize)
  lift = likelihood/backgroundLikelihood
::method string
  expose form
  return form
::method makeString
  return self~string
