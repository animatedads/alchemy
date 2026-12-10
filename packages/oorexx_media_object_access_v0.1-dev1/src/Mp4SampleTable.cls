/* MP4 flat-file sample table, independent of codecs and FFmpeg.
 * Reads only ISO BMFF metadata via bounded absolute MediaByteSource reads.
 * Byte offsets, DTS and PTS remain exact integers (ooRexx digits 30).
 * No compressed payload read, decoder inference or whole-file transfer.
 * Version: 0.1-dev2 source increment (not a qualified decoder seek).
 */
::options digits 30

::class Mp4SampleTableBuild public
::constant VERSION '0.1-dev2'
::constant API 'media.mp4.sample-map/0.1'
::constant MAX_SAMPLES 2000000

::class MediaMp4Sample public
::attribute ordinal get
::attribute byteOffset get
::attribute sizeBytes get
::attribute chunkOrdinal get
::attribute descriptionIndex get
::attribute decodeTicks get
::attribute presentationTicks get
::attribute mediaPresentationTicks get
::attribute presentationVisible get
::attribute durationTicks get
::attribute syncCandidate get
::method init
  expose ordinal byteOffset sizeBytes chunkOrdinal descriptionIndex decodeTicks presentationTicks mediaPresentationTicks presentationVisible durationTicks syncCandidate
  use strict arg ord,offset,bytes,chunk,description
  ordinal=ord; byteOffset=offset; sizeBytes=bytes
  chunkOrdinal=chunk; descriptionIndex=description
  decodeTicks=0; presentationTicks=0; mediaPresentationTicks=0; durationTicks=0
  presentationVisible=.true; syncCandidate=.false
::method assignClock
  expose decodeTicks presentationTicks mediaPresentationTicks durationTicks
  use strict arg dts,duration
  decodeTicks=dts; mediaPresentationTicks=dts
  presentationTicks=dts; durationTicks=duration
  return self
::method addCompositionOffset
  expose presentationTicks mediaPresentationTicks
  use strict arg offset
  mediaPresentationTicks=mediaPresentationTicks+offset
  presentationTicks=mediaPresentationTicks
  return self
::method hideFromPresentation
  expose presentationVisible
  presentationVisible=.false
  return self
::method setMoviePresentation
  expose presentationTicks presentationVisible
  use strict arg movieTicks
  presentationTicks=movieTicks; presentationVisible=.true
  return self
::method markSyncCandidate
  expose syncCandidate
  syncCandidate=.true
  return self

::class MediaMp4SeekPlan public
::attribute target get
::attribute anchor get
::attribute status get
::attribute sourceIdentity get
::attribute timeScale get
::attribute requestedTicks get
::method init
  expose target anchor status sourceIdentity timeScale requestedTicks
  use strict arg sample,randomAccess,identity,scale,ticks
  target=sample; anchor=randomAccess; sourceIdentity=identity
  timeScale=scale; requestedTicks=ticks
  status='UNVERIFIED_DECODER_PREROLL'
  if anchor==.nil then status='NO_VERIFIED_RANDOM_ACCESS'
/* Never claim an exact decoded frame based only on container flags. */
::method canDecodeExactly
  return .false

/* Physical spans of compressed sample bytes in decode order.
 * Merging only adjacent spans avoids pulling unrelated interleaved tracks.
 * The plan is metadata, NOT an instruction to download from the start.
 */
::class MediaMp4ByteRange public
::attribute offset get
::attribute length get
::attribute endOffset get
::attribute firstSample get
::attribute lastSample get
::method init
  expose offset length endOffset firstSample lastSample
  use strict arg sample
  offset=sample~byteOffset; length=sample~sizeBytes
  endOffset=offset+length
  firstSample=sample~ordinal; lastSample=sample~ordinal
::method canExtend
  expose endOffset lastSample
  use strict arg sample
  return sample~byteOffset=endOffset & sample~ordinal=lastSample+1
::method append
  expose length endOffset lastSample
  use strict arg sample
  if \self~canExtend(sample) then raise syntax 88.900 array('noncontiguous MP4 byte span')
  length=length+sample~sizeBytes
  endOffset=endOffset+sample~sizeBytes
  lastSample=sample~ordinal

::class MediaMp4SampleTable public
::attribute sampleCount get
::attribute presentationCount get
::attribute timeScale get
::attribute trackId get
::attribute sourceIdentity get
::attribute sourceSize get
::attribute indexStatus get
::attribute hasCompositionOffsets get
::attribute hasSyncTable get
::method init
  expose source sourceIdentity sourceSize trackId timeScale samples presented syncOrdinals sampleCount presentationCount -
         indexStatus hasCompositionOffsets hasSyncTable
  use strict arg stblAtom,id,scale,editAtom=.nil,movieScale=0
  if stblAtom~kind<>'stbl' then raise syntax 88.900 array('MP4 sample table expected stbl')
  if datatype(scale,'W')=0 | scale<1 then raise syntax 88.900 array('invalid MP4 media timescale')
  source=stblAtom~source; sourceIdentity=source~sourceIdentity
  sourceSize=source~sizeBytes
  trackId=id; timeScale=scale
  samples=.array~new; presented=.array~new; syncOrdinals=.array~new
  sampleCount=0; presentationCount=0; indexStatus='BUILDING'
  hasCompositionOffsets=.false; hasSyncTable=.false
  boxes=.directory~new
  children=stblAtom~children
  do i=1 to children~items
    atom=children[i]
    key=atom~kind
    if boxes~hasIndex(key) then raise syntax 88.900 array('duplicate MP4 sample-table atom',key)
    boxes[key]=atom
  end
  if \boxes~hasIndex('stts') | \boxes~hasIndex('stsc') then -
    raise syntax 88.900 array('incomplete flat MP4 sample tables')
  if (boxes~hasIndex('stsz') & boxes~hasIndex('stz2')) | -
     (\boxes~hasIndex('stsz') & \boxes~hasIndex('stz2')) then -
    raise syntax 88.900 array('MP4 requires exactly one stsz/stz2 sample-size table')
  if (boxes~hasIndex('stco') & boxes~hasIndex('co64')) | -
     (\boxes~hasIndex('stco') & \boxes~hasIndex('co64')) then -
    raise syntax 88.900 array('MP4 requires exactly one chunk-offset table')
  if \boxes~hasIndex('stsd') then raise syntax 88.900 array('MP4 missing sample descriptions')
  stsd=.Mp4BoxReader~new(boxes['stsd'])
  stsd~requireBytes(8)
  descriptions=stsd~unsigned(4,4)
  if descriptions<1 then raise syntax 88.900 array('MP4 has no sample descriptions')

  if boxes~hasIndex('stsz') then self~readSampleSizes(boxes['stsz'])
  else self~readSampleSizes(boxes['stz2'])
  self~mapChunkOffsets(boxes,descriptions)
  self~mapDecodeTime(boxes['stts'])
  if boxes~hasIndex('ctts') then self~mapComposition(boxes['ctts'])
  if boxes~hasIndex('stss') then self~mapSyncCandidates(boxes['stss'])
  else self~markImplicitSync
  if editAtom<>.nil then do
    timeline=.MediaMp4EditTimeline~new(editAtom,movieScale,timeScale)
    ignored=timeline~applyToSamples(samples)
  end
  self~sortPresentation
  if source~sourceIdentity<>sourceIdentity | source~sizeBytes<>sourceSize then -
    raise syntax 88.900 array('MP4 source identity or size changed during metadata index construction')
  indexStatus='CANDIDATE_ONLY'
::method readSampleSizes private
  expose sampleCount
  use strict arg atom
  b=.Mp4BoxReader~new(atom)
  b~requireBytes(12)
  if b~version<>0 then -
    raise syntax 88.900 array('unsupported MP4 sample-size table version',atom~kind,b~version)
  sampleCount=b~unsigned(8,4)
  if sampleCount<1 | sampleCount>.Mp4SampleTableBuild~MAX_SAMPLES then -
    raise syntax 88.900 array('MP4 sample count exceeds safe bound',sampleCount)
  sizes=.array~new
  select
    when atom~kind='stsz' then do
      fixed=b~unsigned(4,4)
      if fixed=0 then b~requireBytes(12+sampleCount*4)
      do i=1 to sampleCount
        sz=fixed
        if fixed=0 then sz=b~unsigned(12+(i-1)*4,4)
        if sz<1 then raise syntax 88.900 array('zero-sized MP4 sample unsupported',i)
        sizes~append(sz)
      end
    end
    when atom~kind='stz2' then do
      /* ISO BMFF CompactSampleSizeBox:
       * version/flags(4), reserved(3), field_size(1), sample_count(4),
       * then 4-bit packed / 8-bit / 16-bit unsigned sample sizes.
       * A 4-bit table packs the first sample in the HIGH nibble. */
      fieldBytes=b~unsigned(7,1)
      if fieldBytes<>4 & fieldBytes<>8 & fieldBytes<>16 then -
        raise syntax 88.900 array('unsupported stz2 sample size width',fieldBytes)
      select
        when fieldBytes=4 then required=12+(sampleCount+1)%2
        when fieldBytes=8 then required=12+sampleCount
        otherwise required=12+sampleCount*2
      end
      b~requireBytes(required)
      do i=1 to sampleCount
        select
          when fieldBytes=4 then do
            octet=b~unsigned(12+(i-1)%2,1)
            if i//2=1 then sz=octet%16
            else sz=octet//16
          end
          when fieldBytes=8 then sz=b~unsigned(12+i-1,1)
          otherwise sz=b~unsigned(12+(i-1)*2,2)
        end
        if sz<1 then raise syntax 88.900 array('zero-sized stz2 sample unsupported',i)
        sizes~append(sz)
      end
    end
    otherwise raise syntax 88.900 array('unsupported MP4 sample-size atom',atom~kind)
  end
  self~setSizes(sizes)
::method setSizes private
  expose sampleSizes
  use strict arg sizes
  sampleSizes=sizes

::method mapChunkOffsets private
  expose source sampleSizes samples sampleCount
  use strict arg boxes,descriptions
  stsc=.Mp4BoxReader~new(boxes['stsc'])
  stsc~requireBytes(8)
  if stsc~version<>0 then raise syntax 88.900 array('unsupported stsc version')
  entryCount=stsc~unsigned(4,4)
  if entryCount<1 then raise syntax 88.900 array('MP4 has no sample-to-chunk entries')
  stsc~requireBytes(8+entryCount*12)
  runEntries=.array~new
  prevFirst=0
  do i=1 to entryCount
    off=8+(i-1)*12
    first=stsc~unsigned(off,4)
    per=stsc~unsigned(off+4,4)
    desc=stsc~unsigned(off+8,4)
    if first<=prevFirst | (i=1 & first<>1) | per<1 | desc<1 | desc>descriptions then -
      raise syntax 88.900 array('invalid sample-to-chunk run',i,first,per,desc)
    runEntries~append(.array~of(first,per,desc))
    prevFirst=first
  end
  if boxes~hasIndex('co64') then do
    chunks=.Mp4BoxReader~new(boxes['co64'])
    width=8
  end
  else do
    chunks=.Mp4BoxReader~new(boxes['stco'])
    width=4
  end
  chunks~requireBytes(8)
  if chunks~version<>0 then raise syntax 88.900 array('unsupported chunk-offset version')
  chunkCount=chunks~unsigned(4,4)
  chunks~requireBytes(8+width*chunkCount)
  lastRun=runEntries[entryCount]
  if chunkCount<1 | lastRun[1]>chunkCount then -
    raise syntax 88.900 array('invalid MP4 chunk table count')
  sampleOrdinal=1
  run=1
  do chunk=1 to chunkCount
    do while run<entryCount
      next=runEntries[run+1]
      if next[1]>chunk then leave
      run+=1
    end
    entry=runEntries[run]; per=entry[2]; desc=entry[3]
    byte=chunks~unsigned(8+(chunk-1)*width,width)
    do j=1 to per
      if sampleOrdinal>sampleCount then -
        raise syntax 88.900 array('chunk runs exceed declared sample count',chunk)
      length=sampleSizes[sampleOrdinal]
      if byte+length>source~sizeBytes then -
        raise syntax 88.900 array('sample extends beyond source',sampleOrdinal,byte,length)
      samples~append(.MediaMp4Sample~new(sampleOrdinal,byte,length,chunk,desc))
      byte=byte+length
      sampleOrdinal+=1
    end
  end
  if sampleOrdinal<>sampleCount+1 then -
    raise syntax 88.900 array('chunk runs do not cover sample count',sampleOrdinal,sampleCount)
::method mapDecodeTime private
  expose samples sampleCount
  use strict arg atom
  b=.Mp4BoxReader~new(atom)
  b~requireBytes(8)
  if b~version<>0 then raise syntax 88.900 array('unsupported stts version')
  runs=b~unsigned(4,4)
  b~requireBytes(8+runs*8)
  ordinal=1; dts=0
  do i=1 to runs
    off=8+(i-1)*8
    count=b~unsigned(off,4)
    delta=b~unsigned(off+4,4)
    if count<1 then raise syntax 88.900 array('zero-length stts run',i)
    do j=1 to count
      if ordinal>sampleCount then raise syntax 88.900 array('stts exceeds sample count',ordinal)
      samples[ordinal]~assignClock(dts,delta)
      dts=dts+delta; ordinal+=1
    end
  end
  if ordinal<>sampleCount+1 then raise syntax 88.900 array('stts does not cover sample count')
::method mapComposition private
  expose samples sampleCount hasCompositionOffsets
  use strict arg atom
  b=.Mp4BoxReader~new(atom)
  b~requireBytes(8)
  ver=b~version
  if ver<>0 & ver<>1 then raise syntax 88.900 array('unsupported ctts version',ver)
  runs=b~unsigned(4,4)
  b~requireBytes(8+runs*8)
  ordinal=1
  do i=1 to runs
    off=8+(i-1)*8
    count=b~unsigned(off,4)
    shift=b~unsigned(off+4,4)
    if ver=1 then shift=b~signed32(off+4)
    if count<1 then raise syntax 88.900 array('zero-length ctts run',i)
    do j=1 to count
      if ordinal>sampleCount then raise syntax 88.900 array('ctts exceeds sample count')
      samples[ordinal]~addCompositionOffset(shift)
      ordinal+=1
    end
  end
  if ordinal<>sampleCount+1 then raise syntax 88.900 array('ctts does not cover sample count')
  hasCompositionOffsets=.true
/* ISO BMFF: absent stss means every sample is a sync sample. Still
 * only a candidate for codec-dependent random access / open-GOP decoding.
 * Keep the persisted source-bound index faithful to this convention. */
::method markImplicitSync private
  expose samples sampleCount syncOrdinals hasSyncTable
  hasSyncTable=.false
  do i=1 to sampleCount
    samples[i]~markSyncCandidate
    syncOrdinals~append(i)
  end
::method mapSyncCandidates private
  expose samples sampleCount syncOrdinals hasSyncTable
  use strict arg atom
  b=.Mp4BoxReader~new(atom)
  b~requireBytes(8)
  if b~version<>0 then raise syntax 88.900 array('unsupported stss version')
  count=b~unsigned(4,4)
  b~requireBytes(8+count*4)
  previous=0
  do i=1 to count
    ordinal=b~unsigned(8+(i-1)*4,4)
    if ordinal<=previous | ordinal>sampleCount then -
      raise syntax 88.900 array('invalid sync sample ordinal',ordinal)
    samples[ordinal]~markSyncCandidate
    syncOrdinals~append(ordinal)
    previous=ordinal
  end
  hasSyncTable=.true
::method sortPresentation private
  expose samples sampleCount presented presentationCount
  presented=.array~new
  do i=1 to sampleCount
    if samples[i]~presentationVisible then presented~append(samples[i])
  end
  presentationCount=presented~items
  width=1
  do while width<presentationCount
    merged=.array~new
    start=1
    do while start<=presentationCount
      mid=min(start+width,presentationCount+1)
      stop=min(start+2*width,presentationCount+1)
      a=start; b=mid
      do while a<mid | b<stop
        if b>=stop then do
          merged~append(presented[a]); a+=1
        end
        else if a>=mid then do
          merged~append(presented[b]); b+=1
        end
        else do
          left=presented[a]; right=presented[b]
          if left~presentationTicks<=right~presentationTicks then do
            merged~append(left); a+=1
          end
          else do
            merged~append(right); b+=1
          end
        end
      end
      start=stop
    end
    presented=merged
    width=width*2
  end
::method assertSource
  expose source sourceIdentity sourceSize
  if source~sourceIdentity<>sourceIdentity | source~sizeBytes<>sourceSize then -
    raise syntax 88.900 array('MP4 source identity or size changed after indexing')
  return self
/* Publish only at resident MU after a complete metadata-map build.
 * The sidecar stores edited presentation order and exact byte/sample clocks.
 * Storage Fabric supplies the immutable identity and atomic publication. */
::method exportIndexText
  expose sourceIdentity source sampleCount presentationCount trackId timeScale -
         samples presented indexStatus
  self~assertSource
  if indexStatus<>'CANDIDATE_ONLY' then -
    raise syntax 88.900 array('MP4 sample map not complete')
  eol='0a'x
  result='M4SIDX|1'||eol||'IDENTITY|'||c2x(sourceIdentity)||eol|| -
         'SIZE|'||source~sizeBytes||eol||'TRACK|'||trackId||eol|| -
         'TIMESCALE|'||timeScale||eol||'SAMPLES|'||sampleCount||eol|| -
         'VISIBLE|'||presentationCount||eol
  do sample over samples
    visible=0; sync=0
    if sample~presentationVisible then visible=1
    if sample~syncCandidate then sync=1
    result=result||'S|'||sample~ordinal||'|'||sample~byteOffset||'|'|| -
      sample~sizeBytes||'|'||sample~chunkOrdinal||'|'|| -
      sample~descriptionIndex||'|'||sample~decodeTicks||'|'|| -
      sample~durationTicks||'|'||sample~mediaPresentationTicks||'|'|| -
      sample~presentationTicks||'|'||visible||'|'||sync||eol
  end
  do sample over presented
    result=result||'V|'||sample~ordinal||eol
  end
  return result||'END'||eol
::method sample
  expose samples sampleCount
  use strict arg ordinal
  self~assertSource
  if datatype(ordinal,'W')=0 | ordinal<1 | ordinal>sampleCount then -
    raise syntax 88.900 array('MP4 sample index outside table',ordinal)
  return samples[ordinal]
::method atOrAfter
  expose presented presentationCount
  use strict arg pts
  self~assertSource
  if datatype(pts,'W')=0 then raise syntax 88.900 array('presentation time must be integer ticks')
  lo=1; hi=presentationCount; found=0
  do while lo<=hi
    mid=(lo+hi)%2
    if presented[mid]~presentationTicks>=pts then do
      found=mid; hi=mid-1
    end
    else lo=mid+1
  end
  if found=0 then return .nil
  return presented[found]
::method priorSyncCandidate
  expose syncOrdinals samples
  use strict arg ordinal
  lo=1; hi=syncOrdinals~items; found=0
  do while lo<=hi
    mid=(lo+hi)%2
    if syncOrdinals[mid]<=ordinal then do
      found=mid; lo=mid+1
    end
    else hi=mid-1
  end
  if found=0 then return .nil
  return samples[syncOrdinals[found]]
::method rangesForPlan
  expose samples sampleCount sourceIdentity
  use strict arg plan,budget=4194304,maxSamples=512
  self~assertSource
  if plan==.nil then raise syntax 88.900 array('MP4 seek plan must not be nil')
  if plan~sourceIdentity<>sourceIdentity then -
    raise syntax 88.900 array('MP4 seek plan is not bound to this source')
  if datatype(budget,'W')=0 | datatype(maxSamples,'W')=0 | -
     budget<1 | maxSamples<1 | budget>16777216 | maxSamples>4096 then -
    raise syntax 88.900 array('invalid MP4 byte plan budget')
  if plan~anchor==.nil then raise syntax 88.900 array('no decoder random-access candidate')
  first=plan~anchor~ordinal
  last=plan~target~ordinal
  if first<1 | last>sampleCount | last<first then -
    raise syntax 88.900 array('MP4 plan sample interval invalid',first,last)
  if last-first+1>maxSamples then -
    raise syntax 88.900 array('MP4 seek exceeds bounded sample window',first,last)
  ranges=.array~new
  consumed=0
  do i=first to last
    sample=samples[i]
    consumed=consumed+sample~sizeBytes
    if consumed>budget then -
      raise syntax 88.900 array('MP4 seek exceeds byte budget',consumed,budget)
    prior=.nil
    if ranges~items>0 then prior=ranges[ranges~items]
    if prior<>.nil then do
      if prior~canExtend(sample) then do
        prior~append(sample)
        iterate
      end
    end
    ranges~append(.MediaMp4ByteRange~new(sample))
  end
  return ranges
::method planTime
  expose sourceIdentity timeScale
  use strict arg ticks
  self~assertSource
  target=self~atOrAfter(ticks)
  if target==.nil then return .nil
  anchor=self~priorSyncCandidate(target~ordinal)
  return .MediaMp4SeekPlan~new(target,anchor,sourceIdentity,timeScale,ticks)

::requires 'Mp4EditList.cls'
::requires 'Mp4EditList.cls'
::requires 'Mp4BoxReader.cls'
