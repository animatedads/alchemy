/* RexxOS Grid resident interface: read-only candidate admission, no effects.
 * Grid provides service naming, zone admission, idempotent call routing, state
 * replication/failover. This service does not open network listeners, write the
 * database, publish content or grant institutional authority.
 */
::class CmsPublisherGridService public
::method init
  expose examined
  examined=0
::attribute state get
  expose examined
  return examined
::attribute state set
  expose examined
  use strict arg snapshot
  if \datatype(snapshot,'W') | snapshot<0 then raise syntax 93.900 additional('INVALID_GRID_STATE')
  examined=snapshot
::method effects
  use strict arg request
  return 'NONE'
::method handle
  expose examined
  use strict arg request, world
  examined+=1
  select
    when request=='status' then return 'CANDIDATE_SERVICE READ_ONLY 'examined
    when request=='check' then do
      source=value('PUBLISHER_FIXTURE',,'ENVIRONMENT')
      if source=='' | \SysFileExists(source) then return 'REFUSED NO_FIXTURE'
      call stream source,'C','OPEN READ'
      bytes=charin(source,1,chars(source))
      call stream source,'C','CLOSE'
      signal on syntax name denied
      admitted=.CmsPublisherCandidateGate~new~admit(bytes)
      return 'CANDIDATE_OK 'admitted['pages']~items 'UNREVIEWED'
    end
    otherwise return 'REFUSED NOT_AUTHORISED'
  end
  denied:
    return 'REFUSED INVALID_CANDIDATE'
::requires 'CmsPublisherCandidateGate.cls'
