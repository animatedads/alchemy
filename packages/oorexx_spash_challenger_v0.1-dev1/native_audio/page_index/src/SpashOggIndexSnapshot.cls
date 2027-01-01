/* Immutable, source-version-bound structural Ogg page waypoint sidecar.
 * Architecture: Tom Dyer. Implementation: ChatGPT GPT-6.
 * Same MediaByteSource protocol as Media Object Access. NO codec seek claim.
 * Storage Fabric is responsible for durable atomic publication and source digest.
 */
::options digits 30
::class SpashOggIndexSnapshot public
::attribute sourceIdentity get
::attribute sourceSize get
::attribute trackCount get
::attribute waypointCount get
::attribute indexStatus get

/* Serialization is pure ooRexx and reads no original-source bytes. */
::method encode class
  use strict arg index
  lf='0a'x
  identity=index~sourceIdentity
  if identity=='' then raise syntax 88.900 array('snapshot needs a source identity')
  keys=index~trackKeys
  body='OGGWAY|1'||lf||'IDENTITY|'||c2x(identity)||lf|| -
       'SIZE|'||index~sourceSize||lf|| -
       'TRACKS|'||keys~items||lf|| -
       'POINTS|'||index~waypointCount||lf
  do i=1 to keys~items
    key=keys[i];points=index~pageWaypoints(key)
    body=body||'T|'||key||'|'||points~items||lf
    do j=1 to points~items
      p=points[j]
      body=body||'P|'||p~group||'|'||p~serial||'|'|| -
        p~sequence||'|'||p~granule||'|'||p~byteOffset||'|'|| -
        p~byteLength||'|'||p~flags||lf
      if body~length>16777216 then -
        raise syntax 88.900 array('Ogg sidecar exceeded bounded size')
    end
  end
  return body||'END'||lf

::method init
  expose source sourceIdentity sourceSize trackCount waypointCount indexStatus keys points
  use strict arg manifest,byteSource,maxPoints=1000000
  if manifest=='' | manifest~length>16777216 | -
     \datatype(maxPoints,'W') | maxPoints<1 | maxPoints>1000000 then -
    raise syntax 88.900 array('invalid Ogg sidecar size or waypoint budget')
  source=byteSource
  sourceIdentity=byteSource~sourceIdentity
  sourceSize=byteSource~sizeBytes
  if sourceIdentity=='' | \datatype(sourceSize,'W') | sourceSize<27 then -
    raise syntax 88.900 array('Ogg sidecar needs immutable source metadata')
  keys=.array~new;points=.directory~new
  rest=manifest
  parse var rest line '0a'x rest
  if line<>'OGGWAY|1' then raise syntax 88.900 array('unsupported Ogg sidecar version')
  parse var rest line '0a'x rest
  if line<>'IDENTITY|'||c2x(sourceIdentity) then -
    raise syntax 88.900 array('Ogg sidecar source identity mismatch')
  parse var rest line '0a'x rest
  if line<>'SIZE|'||sourceSize then raise syntax 88.900 array('Ogg sidecar source size mismatch')
  parse var rest line '0a'x rest
  parse var line 'TRACKS|' trackCount
  if \datatype(trackCount,'W') | trackCount<1 | trackCount>4096 then -
    raise syntax 88.900 array('Ogg sidecar track count out of bounds')
  parse var rest line '0a'x rest
  parse var line 'POINTS|' waypointCount
  if \datatype(waypointCount,'W') | waypointCount<0 | waypointCount>maxPoints then -
    raise syntax 88.900 array('Ogg sidecar waypoint count out of bounds')
  total=0;seen=.directory~new
  do i=1 to trackCount
    parse var rest line '0a'x rest
    parse var line 'T|' key '|' n
    if key=='' | \datatype(n,'W') | n<0 | n>maxPoints | seen[key]<>.nil then -
      raise syntax 88.900 array('invalid or duplicate Ogg sidecar track')
    seen[key]=1;keys~append(key)
    if total+n>maxPoints then raise syntax 88.900 array('Ogg sidecar point budget exceeded')
    groupKey=''; serialKey=''
    parse var key groupKey '/' serialKey
    if \datatype(groupKey,'W') | groupKey<1 | -
       \datatype(serialKey,'W') | serialKey<0 | serialKey>4294967295 then -
      raise syntax 88.900 array('Ogg sidecar track key malformed')
    arr=.array~new; priorG=.nil; priorPos=.nil; priorSeq=.nil
    do j=1 to n
      parse var rest line '0a'x rest
      parse var line 'P|' g '|' serial '|' seq '|' granule '|' pos '|' length '|' flags
      do value over .array~of(g,serial,seq,granule,pos,length,flags)
        if \datatype(value,'W') then -
          raise syntax 88.900 array('Ogg sidecar nonintegral waypoint',i,j)
      end
      if g<>groupKey | serial<>serialKey | -
         seq<0 | seq>4294967295 | granule<0 | -
         pos<0 | length<27 | length>65307 | pos+length>sourceSize | -
         flags<0 | flags>7 then -
        raise syntax 88.900 array('Ogg sidecar waypoint out of bounds',i,j)
      if priorG<>.nil then do
        if granule<priorG | pos<=priorPos | seq<=priorSeq then -
          raise syntax 88.900 array('Ogg sidecar waypoints not ordered',i,j)
      end
      arr~append(.SpashOggPageWaypoint~new(key,serial,g,seq,granule,pos,length,flags))
      priorG=granule;priorPos=pos;priorSeq=seq
    end
    points[key]=arr;total=total+n
  end
  parse var rest line '0a'x rest
  if line<>'END' | rest<>'' | total<>waypointCount then -
    raise syntax 88.900 array('Ogg sidecar truncated/trailing data or incorrect count')
  indexStatus='STRUCTURAL_WAYPOINT_ONLY'
  self~assertSource

::method assertSource
  expose source sourceIdentity sourceSize
  if source~sourceIdentity<>sourceIdentity | source~sizeBytes<>sourceSize then -
    raise syntax 88.900 array('Ogg sidecar source version changed')
  return self

::method trackKeys
  expose keys
  self~assertSource
  return keys~copy

::method pageAtOrBefore
  expose points
  use strict arg key,granule
  self~assertSource
  if \datatype(granule,'W') | granule<0 then -
    raise syntax 88.900 array('Ogg sidecar granule must be nonnegative integer')
  arr=points[key]
  if arr==.nil then raise syntax 88.900 array('unknown Ogg sidecar track')
  lo=1;hi=arr~items;found=0
  do while lo<=hi
    mid=(lo+hi)%2
    if arr[mid]~granule<=granule then do
      found=mid;lo=mid+1
    end
    else hi=mid-1
  end
  if found=0 then return .nil
  return arr[found]
::requires 'SpashOggPageIndex.cls'
