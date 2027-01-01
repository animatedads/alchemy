/* SPASH Ogg page waypoint catalogue, NOT a decoder random-access index.
 * Architecture: Tom Dyer. Coding: ChatGPT GPT-6.
 * ooRexx MediaByteSource protocol: sizeBytes, sourceIdentity, readAt(offset,count).
 * Reads only 27-byte headers and lacing tables, never the compressed payload.
 * The caller owns source immutability, residency and authorization. CRC is not checked.
 */
::options digits 30

::class SpashOggPageWaypoint public
::attribute trackKey get
::attribute serial get
::attribute group get
::attribute sequence get
::attribute granule get
::attribute byteOffset get
::attribute byteLength get
::attribute flags get
::method init
  expose trackKey serial group sequence granule byteOffset byteLength flags
  use strict arg key,s,g,q,t,pos,length,headerFlags
  trackKey=key; serial=s; group=g; sequence=q
  granule=t; byteOffset=pos; byteLength=length; flags=headerFlags

::class SpashOggPageIndex public
::attribute sourceIdentity get
::attribute sourceSize get
::attribute headerBytesRead get
::attribute scannedPages get
::attribute trackCount get
::attribute groupCount get
::attribute waypointCount get

::method init
  expose sourceIdentity sourceSize headerBytesRead scannedPages trackCount groupCount waypointCount waypoints entries active seen lastSequence lastGranule countByTrack
  use strict arg identity,bytes
  if identity=='' | \datatype(bytes,'W') | bytes<27 then -
    raise syntax 88.900 array('Ogg index requires immutable identity and source size')
  sourceIdentity=identity; sourceSize=bytes
  headerBytesRead=0; scannedPages=0; trackCount=0; groupCount=0; waypointCount=0
  waypoints=.directory~new; entries=.array~new
  active=.directory~new; seen=.directory~new
  lastSequence=.directory~new; lastGranule=.directory~new; countByTrack=.directory~new

::method scan class
  use strict arg byteSource,stride=64,maxPages=1000000,maxHeaderBytes=16777216
  if \datatype(stride,'W') | stride<1 | stride>65536 | -
     \datatype(maxPages,'W') | maxPages<1 | maxPages>10000000 | -
     \datatype(maxHeaderBytes,'W') | maxHeaderBytes<1024 | maxHeaderBytes>134217728 then -
    raise syntax 88.900 array('invalid Ogg sparse scan limits')
  indexObject=self~new(byteSource~sourceIdentity,byteSource~sizeBytes)
  indexObject~scanPages(byteSource,stride,maxPages,maxHeaderBytes)
  return indexObject

::method scanPages private
  expose sourceIdentity sourceSize headerBytesRead scannedPages trackCount groupCount waypointCount waypoints entries active seen lastSequence lastGranule countByTrack
  use strict arg src,stride,maxPages,maxHeaderBytes
  pos=0; activeCount=0
  do while pos<sourceSize
    if scannedPages>=maxPages then raise syntax 88.900 array('Ogg page count budget exceeded')
    if sourceSize-pos<27 then raise syntax 88.900 array('truncated Ogg page header')
    if headerBytesRead+27>maxHeaderBytes then -
      raise syntax 88.900 array('Ogg metadata budget exceeded')
    h=src~readAt(pos,27)
    if h~length<>27 then raise syntax 88.900 array('short Ogg page header')
    headerBytesRead=headerBytesRead+27
    if substr(h,1,4)<>'OggS' | substr(h,5,1)<>'00'x then -
      raise syntax 88.900 array('invalid Ogg magic/version')
    flags=c2d(substr(h,6,1))
    if flags>7 then raise syntax 88.900 array('reserved Ogg header flags set')
    granule=self~little(substr(h,7,8))
    if granule>=9223372036854775808 then granule=granule-18446744073709551616
    serial=self~little(substr(h,15,4))
    sequence=self~little(substr(h,19,4))
    n=c2d(substr(h,27,1))
    if headerBytesRead+n>maxHeaderBytes then -
      raise syntax 88.900 array('Ogg metadata budget exceeded')
    lace=src~readAt(pos+27,n)
    if lace~length<>n then raise syntax 88.900 array('short Ogg lacing table')
    headerBytesRead=headerBytesRead+n
    payload=0
    do j=1 to n
      payload=payload+c2d(substr(lace,j,1))
    end
    pageSize=27+n+payload
    if pos+pageSize>sourceSize then -
      raise syntax 88.900 array('Ogg page payload beyond file end')
    isBos=bitand(substr(h,6,1),'02'x)<>'00'x
    isEos=bitand(substr(h,6,1),'04'x)<>'00'x
    skey=serial~string
    if isBos then do
      if active[skey]<>.nil then -
        raise syntax 88.900 array('duplicate Ogg BOS for active serial')
      if sequence<>0 then raise syntax 88.900 array('Ogg BOS sequence is not zero')
      if activeCount=0 then groupCount=groupCount+1
      key=groupCount'/'skey
      if seen[key]<>.nil then raise syntax 88.900 array('duplicate Ogg serial in link group')
      active[skey]=key
      seen[key]=1
      waypoints[key]=.array~new
      countByTrack[key]=0
      entries~append(key); trackCount=trackCount+1; activeCount=activeCount+1
    end
    else do
      key=active[skey]
      if key==.nil then raise syntax 88.900 array('Ogg page lacks active BOS serial')
      prev=lastSequence[key]
      if prev==.nil | sequence<>((prev+1)//4294967296) then -
        raise syntax 88.900 array('Ogg sequence discontinuity')
    end
    prevGranule=lastGranule[key]
    if granule>=0 then do
      if prevGranule<>.nil then do
        if granule<prevGranule then -
          raise syntax 88.900 array('nonmonotone Ogg granule in logical stream')
      end
      lastGranule[key]=granule
    end
    countByTrack[key]=countByTrack[key]+1
    if granule>=0 & (isBos | isEos | countByTrack[key]//stride=0) then do
      point=.SpashOggPageWaypoint~new(key,serial,groupCount,sequence,granule,pos,pageSize,flags)
      waypoints[key]~append(point); waypointCount=waypointCount+1
    end
    lastSequence[key]=sequence
    if isEos then do
      dummy=active~remove(skey)
      activeCount=activeCount-1
    end
    scannedPages=scannedPages+1
    pos=pos+pageSize
  end
  if pos<>sourceSize then raise syntax 88.900 array('Ogg page coverage incomplete')
  if activeCount<>0 then raise syntax 88.900 array('unclosed Ogg logical stream')
  if scannedPages=0 then raise syntax 88.900 array('no Ogg pages')
  if sourceIdentity<>src~sourceIdentity | sourceSize<>src~sizeBytes then -
    raise syntax 88.900 array('Ogg source identity changed during indexing')
  return self

::method little private
  use strict arg b
  if b=='' then return 0
  return x2d(c2x(reverse(b)))

::method trackKeys
  expose entries
  return entries~copy

::method pageWaypoints
  expose waypoints
  use strict arg key
  if waypoints[key]==.nil then raise syntax 88.900 array('unknown Ogg logical track key')
  return waypoints[key]~copy

/* Candidate page waypoint only. It is NOT sufficient to begin decoding:
 * codec-specific granule timebase, pre-roll and packet continuation must be
 * handled by the native decoder with independently checked output samples.
 */
::method pageAtOrBefore
  expose waypoints
  use strict arg key,requestedGranule
  if \datatype(requestedGranule,'W') | requestedGranule<0 then -
    raise syntax 88.900 array('Ogg granule request must be nonnegative integer')
  points=waypoints[key]
  if points==.nil then raise syntax 88.900 array('unknown Ogg logical track key')
  lo=1; hi=points~items; found=0
  do while lo<=hi
    mid=(lo+hi)%2
    if points[mid]~granule<=requestedGranule then do
      found=mid; lo=mid+1
    end
    else hi=mid-1
  end
  if found=0 then return .nil
  return points[found]
