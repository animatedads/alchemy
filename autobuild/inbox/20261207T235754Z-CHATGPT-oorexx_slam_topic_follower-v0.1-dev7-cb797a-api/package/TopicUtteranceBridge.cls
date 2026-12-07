/* Native semantic evidence companion for Structured Utterance v0.3.
   No generation-intent assertions, source mutation or automatic serialization.
   Caller owns authorization to inspect the source. */
::class TopicUtteranceBridge public
::attribute model get
::attribute localWindow get
::method init
  expose model localWindow
  use strict arg model,localWindow = 48
  if \model~isA(.GraphTopicModel) then raise syntax 93.900 array('GraphTopicModel required')
  if \datatype(localWindow,'W') | localWindow < 1 | localWindow > 10000 then raise syntax 93.900 array('invalid content window')
::method analyseInternal
  use strict arg utterance
  return self~analyse(utterance,.true)
::method analysePublic
  use strict arg utterance
  return self~analyse(utterance,.false)
::method analyse private
  expose model localWindow
  use strict arg utterance,internal
  if utterance == .nil then return .StructuredUtteranceResult~failure('TOPIC_UTTERANCE_REQUIRED')
  if \utterance~isA(.StructuredUtterance) then return .StructuredUtteranceResult~failure('TOPIC_UTTERANCE_REQUIRED')
  if \utterance~sealed then return .StructuredUtteranceResult~failure('UTTERANCE_NOT_SEALED')
  validation = utterance~validate
  if \validation~ok then return validation
  /* Every analysis gets a new session. Public analysis cannot consume
     private context left in a previous run. */
  session = model~session(localWindow)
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
  run = .TopicUtteranceRun~new
  observations = .array~new
  do segment over utterance~segments
    ordinal += 1
    if \internal then do
      if segment~privacyClass \== .StructuredUtteranceConstant~PRIVACY_PUBLIC |,
         segment~retentionClass \== .StructuredUtteranceConstant~RETAIN |,
         segment~dataRole \== .StructuredUtteranceConstant~DATA_NONE |,
         segment~lineage~items > 0 | blocked~hasIndex(segment~segmentId) then do
        skipped += 1
        run~finish(session,evidence,observations)
        run = .TopicUtteranceRun~new
        /* A withheld segment is a hard lexical and local-context boundary. */
        session~resetLocal
        iterate
      end
    end
    ref = .nil
    stamp = ordinal
    if internal then do
      ref = segment
      stamp = segment~segmentId
    end
    run~add(ordinal,ref,stamp,segment~separatorBefore,segment~text)
  end
  run~finish(session,evidence,observations)
  source = .nil
  mode = 'PUBLIC_ONLY'
  if internal then do
    source = utterance
    mode = 'FULL_INTERNAL'
  end
  return .StructuredUtteranceResult~success(.TopicUtteranceEvidence~new(mode,source,evidence,session~snapshot,session~snapshot(.true),skipped,observations))

/* A single lexical observation may span multiple segments. Its offset is
   first-segment-relative; the run coordinate is separate. All slice offsets
   are one-based. Separators are preserved in the observation surface, not
   falsely attributed to a source segment's text. */
::class TopicSegmentSlice public
::attribute ordinal get
::attribute segment get
::attribute offset get
::attribute length get
::attribute observationOffset get
::attribute text get
::method init
  expose ordinal segment offset length observationOffset text
  use strict arg ordinal,segment,offset,length,observationOffset,text
::method string
  expose text
  return text

::class TopicSpanObservation subclass GraphObservation public
::attribute runOffset get
::method init
  expose slices runOffset
  use strict arg surface,lexeme,senses,votes,runOffset,slices
  self~init:super(surface,lexeme,senses,votes,slices[1]~offset)
::method slices
  expose slices
  return slices~copy

/* Internal scratch coordinate map. Original utterance/segment objects
   stay native. Only a contiguous permitted lexical run is presented to
   the existing scanner as exact surface bytes; no canonical flattened
   text is retained by this map after the bridge returns. */
::class TopicUtteranceRun
::method init
  expose frames text pending first
  frames = .array~new
  text = ''
  pending = 1
  first = 1
::method add
  expose frames text
  use strict arg ordinal,ref,stamp,sep,source
  /* separatorBefore is validated whitespace by Structured Utterance. */
  text ||= sep
  start = text~length + 1
  text ||= source
  frame = .directory~new
  frame['ordinal'] = ordinal
  frame['segment'] = ref
  frame['sep'] = sep
  frame['start'] = start
  frame['end'] = text~length
  caption = .GraphCaption~new
  caption~stamp = stamp
  caption~source = source
  frame['caption'] = caption
  frames~append(frame)
::method makeObservation
  expose frames text pending first
  use strict arg session,surface,lexeme,senses,votes,runOffset
  finish = runOffset + surface~length - 1
  /* Complete earlier segment snapshots BEFORE registering a phrase that
     ends beyond them. No look-ahead in topic weights at segment boundaries. */
  do while pending <= frames~items
    if frames[pending]['end'] >= finish then leave
    frames[pending]['ranks'] = session~snapshot
    pending += 1
  end
  do while first <= frames~items
    if frames[first]['end'] >= runOffset then leave
    first += 1
  end
  slices = .array~new
  owners = .array~new
  do i = first to frames~items
    f = frames[i]
    if f['start'] > finish then leave
    lo = max(runOffset,f['start'])
    hi = min(finish,f['end'])
    if hi < lo then iterate
    count = hi-lo+1
    slices~append(.TopicSegmentSlice~new(f['ordinal'],f['segment'],lo-f['start']+1,count,lo-runOffset+1,text~substr(lo,count)))
    owners~append(f)
  end
  if slices~items == 0 then raise syntax 93.900 array('scanner emitted an observation without segment provenance')
  o = .TopicSpanObservation~new(surface,lexeme,senses,votes,runOffset,slices)
  do f over owners
    f['caption']~append(o)
  end
  return o
::method finish
  expose frames text pending
  use strict arg session,evidence,observations
  if frames~items == 0 then return
  caption = session~observeCaption('',text,self)
  do o over caption
    observations~append(o)
  end
  do while pending <= frames~items
    frames[pending]['ranks'] = session~snapshot
    pending += 1
  end
  do f over frames
    evidence~append(.TopicSegmentEvidence~new(f['ordinal'],f['segment'],f['caption'],f['ranks'],f['sep']))
  end

::class TopicSegmentEvidence public
::attribute ordinal get
::attribute segment get
::attribute caption get
::attribute localRanks get
::attribute separatorBefore get
::method init
  expose ordinal segment caption localRanks separatorBefore
  use strict arg ordinal,segment,caption,localRanks,separatorBefore = ''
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
  expose mode utterance evidence localRanks documentRanks skipped observations
  use strict arg mode,utterance,evidence,localRanks,documentRanks,skipped,observations = .nil
  if observations == .nil then observations = .array~new
::method segments
  expose evidence
  return evidence~copy

::method observations
  expose observations
  return observations~copy

::requires 'GraphTopicFollower.cls'
::requires 'StructuredUtterance.cls'
