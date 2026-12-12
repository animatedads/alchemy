/* Offline native ooRexx candidate stage. No application server.
 * Every generated record remains CANDIDATE_UNREVIEWED. */
signal on syntax name failed
parse arg action source builder output
if (action\='stage' & action\='stage-publisher') | source='' | builder='' | output='' then do
  say 'USAGE: rexx native/publisher_stage.rex stage input.json /site-root /private/unused-stage-dir'
  exit 64
end
packet=.CmsPublisherNativeStage~new~stage(source,builder,output)
say 'STAGED' packet['pages']~items 'PAGES' packet['state'] 'NO_PUBLICATION'
exit 0
failed:
 say 'STAGE_DENIED' condition('C') condition('D')
 exit 2
::requires 'CmsPublisherNativeStage.cls'
