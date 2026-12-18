/* Architecture: Tom Dyer. Coding: ChatGPT.
 * Host-owned, in-memory warrant lifecycle; no authentication or persistence.
 * Trusted bindings: [warrant ID, exact proposition text, revision token].
 * Live claims: [target ID, exact proposition text, revision token].
 * A revision token must identify the host's complete proposition policy.
 */
::class WarrantLifecycle public
::method init
  expose gate ledger
  use strict arg grants, bindings
  gate = .EvidenceAdmissionAudit~new(grants)
  if \self~validTriples(bindings) then raise syntax 93.900 array('invalid warrant bindings')
  if bindings~items \= grants~items then raise syntax 93.900 array('incomplete warrant bindings')
  ledger = .array~new
  do row over grants
    bound = self~findTriple(bindings,row[1])
    if bound == .nil then raise syntax 93.900 array('missing warrant binding')
    ledger~append(.array~of(row[1],bound[2],bound[3],.false,.false))
  end
::method consume
  expose gate ledger
  use strict arg proposals, liveClaims
  answer = .directory~new
  answer['approved'] = .false
  answer['records'] = .array~new
  answer['status'] = 'INVALID_LIVE_CLAIMS'
  if \self~validTriples(liveClaims) then return answer
  matched = gate~audit(proposals)
  if \matched['approved'] then do
    answer['status'] = matched['status']
    return answer
  end
  pending = .array~new
  do row over matched['records']
    entry = self~findTriple(ledger,row[1])
    if entry[5] then do
      answer['status'] = 'WITHDRAWN'
      return answer
    end
    if entry[4] then do
      answer['status'] = 'ALREADY_CONSUMED'
      return answer
    end
    live = self~findTriple(liveClaims,row[7])
    if live == .nil then do
      answer['status'] = 'CLAIM_NOT_PRESENT'
      return answer
    end
    if live[2] \== entry[2] | live[3] \== entry[3] then do
      answer['status'] = 'CLAIM_REVISION_MISMATCH'
      return answer
    end
    pending~append(entry)
  end
  /* No ledger mutation until every record has passed. */
  do entry over pending
    entry[4] = .true
  end
  answer['approved'] = .true
  answer['status'] = 'CONSUMED'
  answer['records'] = matched['records']
  return answer
::method withdraw
  expose ledger
  use strict arg id
  entry = self~findTriple(ledger,id)
  if entry == .nil then return 'UNKNOWN_WARRANT'
  if entry[5] then return 'ALREADY_WITHDRAWN'
  entry[5] = .true
  return 'WITHDRAWN'
::method withdrawBatch
  expose ledger
  use strict arg ids
  answer = .directory~new
  answer['approved'] = .false
  answer['records'] = .array~new
  answer['status'] = 'INVALID_IDS'
  if \ids~isA(.Array) then return answer
  if ids~items = 0 then return answer
  pending = .array~new
  seen = .array~new
  do n=1 to ids~items
    if \ids~hasIndex(n) then return answer
    id = ids[n]
    if \id~isA(.String) then return answer
    if id~strip == '' then return answer
    do prior over seen
      if prior == id then do
        answer['status'] = 'DUPLICATE_WARRANT'
        return answer
      end
    end
    seen~append(id)
    entry = self~findTriple(ledger,id)
    if entry == .nil then do
      answer['status'] = 'UNKNOWN_WARRANT'
      return answer
    end
    pending~append(entry)
  end
  /* Validate the complete batch before changing any entry. */
  records = .array~new
  do entry over pending
    entry[5] = .true
    records~append(.array~of(entry[1],entry[2],entry[3],entry[4],entry[5]))
  end
  answer['approved'] = .true
  answer['status'] = 'WITHDRAWN'
  answer['records'] = records
  return answer
::method inspect
  expose ledger
  use strict arg id
  entry = self~findTriple(ledger,id)
  if entry == .nil then return .nil
  return .array~of(entry[1],entry[2],entry[3],entry[4],entry[5])
::method validTriples private
  use strict arg rows
  if \rows~isA(.Array) then return .false
  seen = .array~new
  do row over rows
    if \row~isA(.Array) then return .false
    if row~items \= 3 then return .false
    do n=1 to 3
      if \row~hasIndex(n) then return .false
      if \row[n]~isA(.String) then return .false
      if row[n]~strip == '' then return .false
    end
    if self~findTriple(seen,row[1]) \== .nil then return .false
    seen~append(row)
  end
  return .true
::method findTriple private
  use strict arg rows,id
  do row over rows
    if row[1] == id then return row
  end
  return .nil
::requires 'EvidenceAdmissionAudit.cls'
