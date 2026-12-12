/* JDORFX / BSF850 qualification evidence witness for RTO2 Grid MI.
   Architecture: Tom Dyer. ooRexx implementation: ChatGPT GPT-6.
   Administrative ledger only: no Java launch, no system command and no
   authority to promote unverified evidence to production admission.
   The estate owns failover, duplicate request IDs, zoning, and journal.
*/
::class JdorfxBsfEvidenceService public
::method module_version class
  return "0.1-dev2"
::method module_lastChanged class
  return "2026-12-12"
::method init
  expose count native bsf jdorfx
  count = 0
  native = 'UNSEEN'
  bsf = 'UNSEEN'
  jdorfx = 'UNSEEN'
::attribute state get
  expose count native bsf jdorfx
  return count || '|' || native || '|' || bsf || '|' || jdorfx
::attribute state set
  expose count native bsf jdorfx
  use strict arg snapshot
  parsed = snapshot~makeArray('|')
  if parsed~items \= 4 then raise syntax 93.900 array('BAD_QUALIFICATION_SNAPSHOT')
  value = parsed[1]
  if value~length == 0 then raise syntax 93.900 array('BAD_QUALIFICATION_COUNTER')
  if verify(value, '0123456789') \= 0 then raise syntax 93.900 array('BAD_QUALIFICATION_COUNTER')
  if value~length > 1 & value~left(1) == '0' then raise syntax 93.900 array('NONCANONICAL_COUNTER')
  do i=2 to 4
    entry = parsed[i]
    if entry == 'UNSEEN' then iterate
    parse var entry level ':' digest
    if wordpos(level,'SOURCE_PRESENT LOCAL_PASS NOT_RUN FAIL') == 0 then,
      raise syntax 93.900 array('BAD_QUALIFICATION_LEVEL')
    if \self~validDigest(digest) then raise syntax 93.900 array('BAD_QUALIFICATION_DIGEST')
  end
  count = value + 0
  native = parsed[2]
  bsf = parsed[3]
  jdorfx = parsed[4]
::method effects
  use strict arg request
  return 'NONE'
::method handle
  expose count native bsf jdorfx
  use strict arg request, world
  count += 1
  parts = request~strip~makeArray(' ')
  if parts~items == 0 then return 'DENIED EMPTY_REQUEST'
  verb = parts[1]~upper
  select
    when verb == 'STATUS' then do
      if parts~items \= 1 then return 'DENIED REQUEST_SHAPE'
      /* Never promote a self-asserted level to a trusted acceptance. */
      return 'BLOCKED production admission: UNVERIFIED_EXTERNAL_EVIDENCE'
    end
    when verb == 'REPORT' then do
      if parts~items \= 1 then return 'DENIED REQUEST_SHAPE'
      return 'REPORT count=' || count || ' native=' || native || ' bsf=' || bsf || ' jdorfx=' || jdorfx || ' CLAIM_ONLY'
    end
    when verb == 'CHECK' then do
      if parts~items \= 2 then return 'DENIED REQUEST_SHAPE'
      gate = parts[2]~lower
      if \self~validGate(gate) then return 'DENIED UNKNOWN_GATE'
      return 'CHECK' gate self~entry(gate) 'CLAIM_ONLY'
    end
    when verb == 'RECORD' then do
      if parts~items \= 4 then return 'DENIED REQUEST_SHAPE'
      gate = parts[2]~lower
      level = parts[3]~upper
      digest = parts[4]~lower
      if \self~validGate(gate) then return 'DENIED UNKNOWN_GATE'
      if level == 'FIELD_PASS' then return 'DENIED AUTHORITY_REQUIRED'
      if wordpos(level,'SOURCE_PRESENT LOCAL_PASS NOT_RUN FAIL') == 0 then return 'DENIED BAD_LEVEL'
      if \self~validDigest(digest) then return 'DENIED BAD_DIGEST'
      previous = self~entry(gate)
      candidate = level || ':' || digest
      if previous == candidate then return 'DUPLICATE' gate 'CLAIM_ONLY'
      if previous \== 'UNSEEN' then return 'DENIED CONFLICT'
      select
        when gate == 'native' then native = candidate
        when gate == 'bsf' then bsf = candidate
        when gate == 'jdorfx' then jdorfx = candidate
      end
      return 'RECORDED' gate level 'CLAIM_ONLY'
    end
    otherwise return 'DENIED UNKNOWN_VERB'
  end
::method validGate private
  use strict arg gate
  return wordpos(gate,'native bsf jdorfx') > 0
::method validDigest private
  use strict arg digest
  return digest~length == 64 & verify(digest,'0123456789abcdef') == 0
::method entry private
  expose native bsf jdorfx
  use strict arg gate
  select
    when gate == 'native' then return native
    when gate == 'bsf' then return bsf
    when gate == 'jdorfx' then return jdorfx
    otherwise return 'UNSEEN'
  end
