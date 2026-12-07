/* Native semantic evidence companion for Structured Utterance v0.3.
   No generation-intent assertions, source mutation or automatic serialization.
   Caller owns authorization to inspect the source. */
::class TopicUtteranceBridge public
::attribute model get
::method init
  expose model
  use strict arg model
  if \model~isA(.GraphTopicModel) then raise syntax 93.900 array('GraphTopicModel required')
::method analyseInternal
  use strict arg utterance
  return self~analyse(utterance,.true)
::method analysePublic
  use strict arg utterance
  return self~analyse(utterance,.false)
::method analyse private
  expose model
  use strict arg utterance,internal
  if utterance == .nil then return .StructuredUtteranceResult~failure('TOPIC_UTTERANCE_REQUIRED')
  if \utterance~isA(.StructuredUtterance) then return .StructuredUtteranceResult~failure('TOPIC_UTTERANCE_REQUIRED')
  if \utterance~sealed then return .StructuredUtteranceResult~failure('UTTERANCE_NOT_SEALED')
  validation = utterance~validate
  if \validation~ok then return validation
  /* Every analysis gets a new session. Public analysis cannot consume
     private context left in a previous run. */
  session = model~session
  evidence = .array~new
  blocked = .set~new
  if \internal then do useEdge over utterance~informationUses
    /* Conservative: exclude the realised segments of all target acts where
       a documented information dependency exists, even public-looking text. */
    act = utterance~actById(useEdge~targetActId)
    do sid over act~segmentIds
      blocked~put(sid)
    end
  end
  ordinal = 0
  skipped = 0
  do segment over utterance~segments
    ordinal += 1
    if internal then do
      caption = session~observeCaption(segment~segmentId,segment~text)
      evidence~append(.TopicSegmentEvidence~new(ordinal,segment,caption,session~snapshot))
    end
    else do
      if segment~privacyClass \== .StructuredUtteranceConstant~PRIVACY_PUBLIC |,
         segment~retentionClass \== .StructuredUtteranceConstant~RETAIN |,
         segment~dataRole \== .StructuredUtteranceConstant~DATA_NONE |,
         segment~lineage~items > 0 | blocked~hasIndex(segment~segmentId) then do
        skipped += 1
        /* Do not let omitted private words become evidence, and do not
           stitch phrases or local context across a protected gap.
           Retain prior public-only document ranks by using a fresh window:
           a gap is represented by cleared recent observations, not fake words. */
        session~resetLocal
        iterate
      end
      caption = session~observeCaption(ordinal,segment~text)
      evidence~append(.TopicSegmentEvidence~new(ordinal,.nil,caption,session~snapshot))
    end
  end
  source = .nil
  mode = 'PUBLIC_ONLY'
  if internal then do
    source = utterance
    mode = 'FULL_INTERNAL'
  end
  return .StructuredUtteranceResult~success(.TopicUtteranceEvidence~new(mode,source,evidence,session~snapshot,session~snapshot(.true),skipped))

::class TopicSegmentEvidence public
::attribute ordinal get
::attribute segment get
::attribute caption get
::attribute localRanks get
::method init
  expose ordinal segment caption localRanks
  use strict arg ordinal,segment,caption,localRanks
::method observations
  expose caption
  return caption~copy
::method string
  expose caption
  return caption~string

::class TopicUtteranceEvidence public
::attribute mode get
::attribute utterance get
::attribute skipped get
::attribute localRanks get
::attribute documentRanks get
::method init
  expose mode utterance evidence localRanks documentRanks skipped
  use strict arg mode,utterance,evidence,localRanks,documentRanks,skipped
::method segments
  expose evidence
  return evidence~copy

::requires 'GraphTopicFollower.cls'
::requires 'StructuredUtterance.cls'
