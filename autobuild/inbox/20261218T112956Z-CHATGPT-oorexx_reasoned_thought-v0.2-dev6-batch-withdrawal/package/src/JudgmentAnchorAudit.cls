/* JudgmentAnchorAudit/0.1 -- a purely structural, source-excerpt binding gate.
 * Architecture: Tom Dyer. Implementation: ChatGPT GPT-6.
 * Does not authenticate its inputs, decide veracity or apply legal standards.
 * A source excerpt's absence is NEVER evidence of a real-world non-event.
 */
::class JudgmentAnchorAudit public
::method init
  expose paragraphs bindings sourceUri sourceDigest
  use strict arg uri = 'UNSPECIFIED', digest = 'UNVERIFIED'
  sourceUri=uri; sourceDigest=digest
  paragraphs=.directory~new; bindings=.directory~new
::method paragraph
  expose paragraphs
  use strict arg paragraphId, excerpt
  if paragraphId='' | excerpt='' then raise syntax 93.900 array('EMPTY_PARAGRAPH_OR_EXCERPT')
  if paragraphs~hasIndex(paragraphId) then raise syntax 93.900 array('DUPLICATE_PARAGRAPH:' || paragraphId)
  paragraphs[paragraphId] = excerpt
  return self
::method quoteCheck
  expose paragraphs
  use strict arg paragraphId, anchor
  if paragraphId='' | anchor='' then return 'INVALID_ANCHOR'
  if \paragraphs~hasIndex(paragraphId) then return 'SOURCE_PARAGRAPH_NOT_SUPPLIED'
  if pos(anchor,paragraphs[paragraphId])=0 then return 'ANCHOR_NOT_IN_SUPPLIED_EXCERPT'
  return 'EXCERPT_MATCH_ONLY'
::method bind
  expose bindings
  use strict arg bindingId, ledgerNodeId, paragraphId, anchor
  if bindingId='' | ledgerNodeId='' | paragraphId='' | anchor='' then -
    raise syntax 93.900 array('EMPTY_BINDING_FIELD')
  if bindings~hasIndex(bindingId) then raise syntax 93.900 array('DUPLICATE_BINDING:' || bindingId)
  item=.directory~new
  item['nodeId']=ledgerNodeId; item['paragraphId']=paragraphId; item['anchor']=anchor
  bindings[bindingId]=item
  return self
::method auditLedger
  expose bindings sourceUri sourceDigest
  use strict arg ledger
  out=.directory~new
  out['sourceUri']=sourceUri; out['sourceDigestDeclared']=sourceDigest
  out['sourceAuthenticated']=.false
  out['validatedTruth']=.false
  out['judgmentOutcomeDetermined']=.false
  out['scope']='SUPPLIED_EXCERPT_BINDING_ONLY'
  details=.array~new
  out['details']=details
  ok=0; bad=0; unknown=0
  keys=bindings~allIndexes; keys~sort
  do k over keys
    b=bindings[k]
    n=ledger~node(b['nodeId'])
    status=''
    /* A paragraph used for binding must be among the node's declared cites.
     * Citation lists are exact comma-separated tokens; no fuzzy ranges. */
    matched=.false
    cites=n['cite']~space(0)
    do c over cites~makeArray('2c'x)
      if c=b['paragraphId'] then matched=.true
    end
    if \matched then status='CITATION_NOT_DECLARED_FOR_NODE'
    else status=self~quoteCheck(b['paragraphId'],b['anchor'])
    item=.directory~new
    item['id']=k; item['nodeId']=b['nodeId']
    item['paragraphId']=b['paragraphId']; item['status']=status
    item['actor']=n['actor']; item['kind']=n['kind']
    /* No claim of semantic support: an anchor match proves ONLY an excerpt match. */
    item['semanticWarrantValidated']=.false
    item['sourceAuthenticated']=.false
    details~append(item)
    select
      when status='EXCERPT_MATCH_ONLY' then ok+=1
      when status='SOURCE_PARAGRAPH_NOT_SUPPLIED' then unknown+=1
      otherwise bad+=1
    end
  end
  out['matched']=ok; out['rejected']=bad; out['unresolved']=unknown
  if bad>0 then out['classification']='BINDING_REJECTED'
  else if unknown>0 then out['classification']='INCOMPLETE_SOURCE_SNAPSHOT'
  else if keys~items=0 then out['classification']='NO_BINDINGS'
  else out['classification']='EXCERPT_BOUND_NOT_AUTHENTICATED'
  return out
