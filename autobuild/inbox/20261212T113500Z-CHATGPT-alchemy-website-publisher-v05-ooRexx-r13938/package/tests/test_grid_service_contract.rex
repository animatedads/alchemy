/* Local ooRexx contract test for a RexxOS Grid resident service; not a grid run. */
parse arg fixture
if fixture=='' then exit 64
call value 'PUBLISHER_FIXTURE',fixture,'ENVIRONMENT'
s=.CmsPublisherGridService~new
if s~effects('check')\='NONE' then raise syntax 93.900 additional('EFFECTS_NOT_NONE')
if s~handle('check',.nil)\='CANDIDATE_OK 9 UNREVIEWED' then raise syntax 93.900 additional('CANDIDATE_REFUSED')
if s~handle('publish',.nil)\='REFUSED NOT_AUTHORISED' then raise syntax 93.900 additional('PUBLISH_NOT_REFUSED')
saved=s~state
copy=.CmsPublisherGridService~new
copy~state=saved
if copy~state\=saved then raise syntax 93.900 additional('FAILOVER_STATE')
if copy~handle('status',.nil)\='CANDIDATE_SERVICE READ_ONLY 3' then raise syntax 93.900 additional('RESTART_CONTRACT')
say 'PASS ooRexx Grid resident contract (read-only no effects, state replay)'
::requires 'CmsPublisherGridService.cls'
