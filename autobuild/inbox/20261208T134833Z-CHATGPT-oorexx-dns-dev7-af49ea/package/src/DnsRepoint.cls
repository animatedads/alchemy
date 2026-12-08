/* Attach this handler ONLY behind the estate Security Manager's authorised
   action ingress. No caller-supplied grant flag, local password or UPDATE.
   The authority adapter MUST atomically enforce the complete fence, actor
   permissions, allowed deployment transition and durable quorum commit. */
::class DnsRepoint public
::method init
  expose authority nudge
  use strict arg authority,nudge
  if authority==.nil | nudge==.nil then raise syntax 88.900 array('Estate control adapters required')
::method repoint
  expose authority nudge
  use strict arg zone,tag,target,epoch,revision,digest
  numeric digits 20
  signal on syntax name invalid
  if zone=='' | tag=='BLOCK' | tag=='' | target=='' then return 'INVALID_REQUEST'
  if \datatype(epoch,'W') | \datatype(revision,'W') then return 'INVALID_REQUEST'
  if epoch<0 | revision<0 | length(digest)<>64 | verify(translate(digest),'0123456789ABCDEF')>0 then return 'INVALID_REQUEST'
  /* The adapter's return is a durable commit status, never an optimistic
     local pointer change. Failed CAS must not produce a nudge. */
  receipt=authority~commitRoute(zone,tag,target,epoch,revision,translate(digest))
  if receipt\=='COMMITTED' then return receipt
  signal on syntax name missedNudge
  if nudge~publish(zone) then return 'COMMITTED_NUDGED'
missedNudge:
  return 'COMMITTED_NUDGE_PENDING'
invalid:
  return 'COMMIT_STATUS_UNKNOWN'
::method planRoute class
  use strict arg current,tag,target,epoch,revision,digest,compiler
  /* Pure planner for use inside the authenticated authority transaction.
     The authority, not this planner, verifies and commits current/revision. */
  if current['epoch']\==epoch | current['revision']\==revision | translate(current['digest'])\==translate(digest) then return .array~of('STALE',.nil)
  if tag=='BLOCK' | \current['geoRoutes']~hasIndex(tag) then return .array~of('INVALID_ROUTE',.nil)
  if current['geoRoutes'][tag]==target then return .array~of('UNCHANGED',.nil)
  candidate=.directory~new
  candidate['zone']=current['zone']
  candidate['geoMaterial']=current['geoMaterial']
  routes=current['geoRoutes']~copy
  routes[tag]=target
  candidate['geoRoutes']=routes
  if compiler~compile(current['zone'],candidate)==.nil then return .array~of('INVALID_ROUTE',.nil)
  /* Never return old proof or generation identity as proof of changed data. */
  return .array~of('PREPARED',candidate)

/* Preparing an unanticipated A/AAAA/CNAME destination is deliberately a
   different command. The estate signing job must qualify the material before
   a commit. This helper operates on ordinary records, not signed bytes. */
::class DnsRecordRepoint public
::method prepare class
  numeric digits 20
  use strict arg zone,records,owner,typ,targets
  signal on syntax name invalid
  typ=.DnsTypes~code(typ); wire=.DnsWire~encodeName(owner)
  if wire==.nil | typ==.nil then return .nil
  if wordpos(typ,'1 5 28')=0 | targets~class\==.Array then return .nil
  if targets~items<1 | (typ=5 & targets~items<>1) then return .nil
  outputRows=.array~new; ttl=.nil; soa=0
  do line over records
    if strip(line)=='' | left(strip(line),1)=='#' then do; outputRows~append(line); iterate; end
    parse var line n t l hx .
    t=.DnsTypes~code(t)
    if t==typ & .DnsWire~encodeName(n)==wire then do
      if ttl==.nil then ttl=l
      else if ttl<>l then return .nil
      iterate
    end
    if t=6 then do
      r=x2c(hx); if length(r)<20 then return .nil
      serial=(c2d(substr(r,length(r)-19,4))+1)//4294967296
      hx=c2x(left(r,length(r)-20)||d2c(serial,4)||right(r,16))
      line=n t l hx; soa+=1
    end
    outputRows~append(line)
  end
  if ttl==.nil | soa<>1 then return .nil
  do target over targets
    select
      when typ=1 then raw=.DnsRdata~ipv4(target)
      when typ=28 then raw=.DnsRdata~ipv6(target)
      otherwise raw=.DnsWire~encodeName(target)
    end
    if raw==.nil then return .nil
    outputRows~append(owner typ ttl c2x(raw))
  end
  validated=.DnsSnapshot~new(zone,outputRows)
  return outputRows
invalid:
  return .nil
::requires 'DnsTypes.cls'
::requires 'DnsRdata.cls'
::requires 'DnsWire.cls'
::requires 'DnsSnapshot.cls'

/* Other code and monitors hold only a credential-bound SecuredIngress.
   Never hand the monitor the handler or commit adapter itself. */
::class DnsRepointClient public
::method init
  expose ingress
  use strict arg ingress
  if ingress==.nil then raise syntax 88.900 array('Bound estate ingress required')
::method repoint
  expose ingress
  use strict arg zone,tag,target,epoch,revision,digest
  fields=.directory~new
  fields['zone']=zone~string; fields['policy']=tag~string; fields['target']=target~string
  fields['epoch']=epoch~string; fields['revision']=revision~string; fields['digest']=digest~string
  return ingress~invoke('DNS.REPOINT',fields)
