/* Called only after the independent byte-hash preflight in audit_bzip2.sh.
   No publication and no article text in the output. */
numeric digits 20
src=.KnowledgeSource~new('enwiki',value('WIKI_SNAPSHOT',,'ENVIRONMENT'),value('WIKI_BZIP2_SHA256',,'ENVIRONMENT'),value('WIKI_SOURCE_URL',,'ENVIRONMENT'),'CC-BY-SA-4.0','BZIP2_SHA256')
budget=value('WIKI_MAX_QUARANTINED',,'ENVIRONMENT')
if budget == '' then budget=0
r=.WikiExportReader~new(.WikiPipeInput~new,src,65536,8388608,16777216,64,value('WIKI_MAX_BYTES',,'ENVIRONMENT'),budget)
eligible=0
redirects=0
unavailable=0
missing=0
ledger=.Array~new
deleted=0
external=0
other=0
do forever
  a=r~next
  if a==.nil then leave
  select
    when \a~available then do
      unavailable+=1
      select
        when a~availabilityReason == 'MISSING_TEXT' then missing+=1
        when a~availabilityReason == 'BYTE_MISMATCH' then ledger~append(.Array~of(a~reference~pageId,a~reference~revisionId,a~declaredBytes,a~decodedBytes,a~textSha1))
        when a~availabilityReason == 'DELETED' then deleted+=1
        when a~availabilityReason == 'EXTERNAL' then external+=1
        otherwise nop
      end
    end
    when a~redirectTarget \== '' then redirects+=1
    when a~eligible then eligible+=1
    otherwise other+=1
  end
end
if \r~complete then exit 1
say 'snapshot='src~snapshot 'sha256='src~digest 'digest_kind='src~digestKind
say 'pages='r~pages 'eligible='eligible 'redirects='redirects 'unavailable='unavailable 'other='other
say 'missing_text='missing 'deleted='deleted 'external='external
say 'byte_mismatch='r~quarantined 'quarantine_budget='r~quarantineBudget
do q over ledger
  say 'quarantined_page='q[1] 'revision='q[2] 'declared='q[3] 'decoded='q[4] 'sha1='q[5]
end
say 'bytes='r~bytesRead 'lexical_peak='r~peakBuffer
exit 0
::requires 'WikiExport.cls'
