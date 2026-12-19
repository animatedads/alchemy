/* A verified generation carries exact geoMaterial bytes and a detached
   geoRoutes directory. Both fields MUST be bound by the estate envelope. */
::class DnsGeoGenerationCompiler public
::method init
  expose mode key crypto clock material bundle cachedZone lower builds reuses
  use strict arg mode='UNSIGNED',key=.nil,crypto=.nil,clock=.nil
  if wordpos(mode,'UNSIGNED NSEC NSEC3')=0 then raise syntax 88.900 array('Invalid view mode')
  if mode<>'UNSIGNED' then if length(key)<>68 | crypto==.nil | clock==.nil then raise syntax 88.900 array('Signed configuration required')
  material=.nil; bundle=.nil; cachedZone=''; lower=-1; builds=0; reuses=0
::method compile
  expose mode key crypto clock material bundle cachedZone lower builds reuses
  numeric digits 20
  use strict arg zone,verified
  zone=translate(zone)
  signal on syntax name invalid
  data=verified['geoMaterial']; routes=verified['geoRoutes']
  if data==.nil | routes==.nil then return .nil
  if length(data)>16777216 then return .nil
  bounds=.array~of(0,0)
  if mode<>'UNSIGNED' then do
    bounds=clock~bounds
    if bounds==.nil then return .nil
    if bounds~class\==.Array | bounds~items<>2 | bounds~size<>2 then return .nil
    if \datatype(bounds[1],'W') | \datatype(bounds[2],'W') then return .nil
    if bounds[1]<0 | bounds[2]<bounds[1] | bounds[2]>=4294967296 then return .nil
  end
  if bundle<>.nil & data==material & zone==cachedZone then do
    valid=.true
    if mode<>'UNSIGNED' then valid=(bounds[1]>=lower & bounds[2]<bundle~expiry)
    if valid then do
      next=bundle~bind(routes)
      reuses+=1
      return next
    end
  end
  candidate=.DnsGeoBundle~new(zone,data,mode,key,crypto,bounds)
  next=candidate~bind(routes)
  material=data; cachedZone=zone; bundle=candidate; lower=bounds[1]; builds+=1
  return next
invalid:
  return .nil
::method stats
  expose builds reuses
  return .array~of(builds,reuses)

::class DnsGeoBundle
::method init
  expose table views horizon risk
  use strict arg zone,data,mode,key,crypto,bounds
  lines=data~makeArray
  if lines~items<3 then signal invalid
  if strip(lines[1])\=='DNSGEO1' then signal invalid
  prefixes=.array~new; views=.directory~new; records=.nil; id=''; horizon=.nil; risk=.array~new
  do i=2 to lines~items
    line=strip(lines[i])
    if line='' | left(line,1)='#' then iterate
    if records<>.nil then do
      if line=='END' then do
        if mode=='UNSIGNED' then snap=.DnsSnapshot~new(zone,records)
        else do
          snap=.DnsSecSnapshot~new(zone,records,mode,key,crypto,bounds[1],bounds[2])
          if horizon==.nil then horizon=snap~expiry
          else horizon=min(horizon,snap~expiry)
        end
        views[id]=snap
        do r over snap~amplification
          risk~append(r~copy)
        end
        records=.nil
      end
      else records~append(line)
    end
    else do
      select
        when left(line,7)=='PREFIX ' then prefixes~append(substr(line,8))
        when left(line,5)=='VIEW ' then do
          id=substr(line,6)
          if id='' | length(id)>64 | verify(id,'ABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789_-')>0 then signal invalid
          if views~hasIndex(id) | views~items>=256 then signal invalid
          records=.array~new
        end
        otherwise signal invalid
      end
    end
  end
  if records<>.nil | views~items=0 then signal invalid
  table=.DnsGeoTable~new(prefixes)
  return
invalid:
  raise syntax 88.900 array('Invalid DNSGEO1 material')
::method bind
  expose table views horizon risk
  use strict arg routes
  if routes~class\==.Directory then signal invalid
  required=table~labels
  if routes~items<>required~items then signal invalid
  bound=.directory~new
  do tag over required~allIndexes
    if \routes~hasIndex(tag) then signal invalid
    id=routes[tag]
    if \views~hasIndex(id) then signal invalid
    bound[tag]=views[id]
  end
  return .DnsGeoSnapshot~new(table,bound,horizon,risk)
invalid:
  raise syntax 88.900 array('Invalid deployment routes')
::method expiry
  expose horizon
  return horizon

::class DnsGeoSnapshot public
::method init
  expose table routes horizon risk
  use strict arg table,routes,horizon,risk
::method answer unguarded
  use strict arg packet,tcp=.false
  /* No source-less fallback. */
  return .nil
::method answerFrom unguarded
  expose table
  use strict arg packet,tcp,family,address
  return self~selectAnswer(packet,tcp,table~lookup(family,address))
::method answerRaw unguarded
  expose table
  use strict arg packet,tcp,family,raw
  return self~selectAnswer(packet,tcp,table~lookupRaw(family,raw))
::method selectAnswer private unguarded
  expose routes
  use strict arg packet,tcp,tag
  if tag==.nil then return .nil
  if tag=='BLOCK' then do
    q=.DnsWire~parse(packet,.true)
    if q==.nil then return .nil
    code=q['code']; opt=''; ar=0
    if code=0 & \q['badVersion'] then code=5
    if q['edns'] then do
      opt=.DnsWire~opt(q['badVersion']+0,q['do']); ar=1
    end
    return .DnsWire~header(q['id'],q['baseFlags']+code,q['qd'],0,0,ar)||q['question']||opt
  end
  return routes[tag]~answer(packet,tcp)
::method expiry unguarded
  expose horizon
  return horizon
::method amplification unguarded
  expose risk
  outputRows=.array~new
  do r over risk; outputRows~append(r~copy); end
  return outputRows
::requires 'DnsGeoTable.cls'
::requires 'DnsSnapshot.cls'
::requires 'DnsSecSnapshot.cls'
