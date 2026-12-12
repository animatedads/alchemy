/* Alchemy Location Grid service v0.1-dev3 — architectural authority: Tom Dyer.
   Coding: ChatGPT GPT-6. Synthetic geometry only; the Grid owns failover. */
::class LocationGridService public
::method init
  expose entries
  entries=.array~new
::attribute state get
  expose entries
  s=entries~items
  do i=1 to entries~items
    s=s || ' ' || entries[i]
  end
  return s
::attribute state set
  expose entries
  use strict arg encoded
  entries=.array~new
  parse var encoded count rest
  if \datatype(count,'W') | count < 0 | count > 10000 then raise syntax 40.1 array ('bad location state count')
  if words(rest) \== count then raise syntax 40.1 array ('bad location state length')
  do i=1 to count
    entry=word(rest,i)
    if self~validRecord(entry) \== .true then raise syntax 40.1 array ('bad location state record')
    entries~append(entry)
  end
::method effects
  use strict arg request
  return 'NONE'
::method validToken private
  use strict arg token
  if token == '' then return .false
  return verify(token,'ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789._:-') == 0
::method validRecord private
  use strict arg record
  parts=record~makeArray('|')
  if parts~items \== 11 then return .false
  do i=1 to 11
    if i=6 | i=7 then iterate
    if \self~validToken(parts[i]) then return .false
  end
  if parts[2] \== 'EPSG:4326' then return .false
  do i=3 to 6
    if \datatype(parts[i],'N') then return .false
  end
  if parts[3] > parts[5] | parts[4] > parts[6] then return .false
  if parts[3] < -180 | parts[5] > 180 | parts[4] < -90 | parts[6] > 90 then return .false
  if parts[7] \== '-' & \datatype(parts[7],'W') then return .false
  if parts[8] \== '-' & \datatype(parts[8],'W') then return .false
  if parts[7] \== '-' & parts[8] \== '-' then if parts[7] >= parts[8] then return .false
  return .true
::method handle
  expose entries
  use strict arg request, world
  verb=translate(word(request,1))
  select
    when verb == 'ZONE' then do
      if words(request) \== 12 then return 'REFUSED BAD_ARITY'
      record=word(request,2)
      do k=3 to 12; record=record || '|' || word(request,k); end
      if \self~validRecord(record) then return 'REFUSED INVALID_RECORD'
      parts=record~makeArray('|')
      do i=1 to entries~items
        old=entries[i]~makeArray('|')
        if old[1] == parts[1] then return 'REFUSED DUPLICATE_ID'
      end
      entries~append(record)
      return 'ADDED' parts[1]
    end
    when verb == 'AT' then do
      if words(request) \== 5 then return 'REFUSED BAD_ARITY'
      crs=word(request,2)
      if crs \== 'EPSG:4326' then return 'UNSUPPORTED_CRS'
      x=word(request,3); y=word(request,4); at=word(request,5)
      if \datatype(x,'N') | \datatype(y,'N') then return 'REFUSED BAD_COORDINATE'
      if x < -180 | x > 180 | y < -90 | y > 90 then return 'REFUSED BAD_COORDINATE'
      if at == '?' then return 'UNKNOWN_TIME'
      if \datatype(at,'W') then return 'REFUSED BAD_TIME'
      result='FOUND'; n=0
      do i=1 to entries~items
        p=entries[i]~makeArray('|')
        if p[7] \== '-' & at < p[7] then iterate
        if p[8] \== '-' & at >= p[8] then iterate
        if x >= p[3] & x <= p[5] & y >= p[4] & y <= p[6] then do
          n+=1
          result=result || ' ' || p[1] || '@' || p[9] || ':' || p[10]
        end
      end
      if n=0 then return 'NOT_FOUND'
      return result
    end
    when verb == 'COUNT' then do
      if words(request) \== 1 then return 'REFUSED BAD_ARITY'
      return 'COUNT' entries~items
    end
    otherwise return 'REFUSED UNKNOWN_INTENTION'
  end
