/* Architecture: Tom Dyer. Coding: ChatGPT.
 * Exact warrant matching at the Reasoned Thought admission seam.
 * Trusted host supplies grants; this is not authentication or a security sandbox.
 * Record: warrant, ground, source, source text, kind, class, target,
 *         undercut ground, binding, note (all exact strings).
 */
::class EvidenceAdmissionAudit public
::method init
  expose grants
  use strict arg trusted
  grants = .array~new
  if \trusted~isA(.Array) then raise syntax 93.900 array('grant array required')
  do row over trusted
    if \self~valid(row) then raise syntax 93.900 array('invalid trusted grant')
    if self~repeated(grants,row) then raise syntax 93.900 array('duplicate trusted warrant or ground')
    grants~append(self~snapshot(row))
  end
::method audit
  expose grants
  use strict arg proposals
  report = .directory~new
  report['approved'] = .false
  report['records'] = .array~new
  report['status'] = 'INVALID_BATCH'
  if \proposals~isA(.Array) then return report
  if proposals~items = 0 then return report
  accepted = .array~new
  do row over proposals
    if \self~valid(row) then do
      report['status'] = 'INVALID_RECORD'
      return report
    end
    if self~repeated(accepted,row) then do
      report['status'] = 'DUPLICATE_RECORD'
      return report
    end
    found = .false
    do grant over grants
      if self~matches(grant,row) then do
        found = .true
        leave
      end
    end
    if \found then do
      report['status'] = 'WARRANT_MISMATCH'
      return report
    end
    accepted~append(self~snapshot(grant))
  end
  report['approved'] = .true
  report['status'] = 'MATCHED_TRUSTED_GRANTS'
  report['records'] = accepted
  return report
::method valid private
  use strict arg row
  if \row~isA(.Array) then return .false
  if row~items \= 10 then return .false
  do n=1 to 10
    if \row~hasIndex(n) then return .false
    if \row[n]~isA(.String) then return .false
  end
  do n over .array~of(1,2,3,7,9)
    if row[n]~strip == '' then return .false
  end
  if row[9]~strip~upper == 'GENERAL' then return .false
  if \(.array~of('SUPPORT','REBUT','UNDERCUT')~hasItem(row[5])) then return .false
  if \(.array~of('STYLOMETRIC','TESTIMONY','DOCUMENTARY','PROVENANCE')~hasItem(row[6])) then return .false
  if row[5] == 'UNDERCUT' then return row[8]~strip \== ''
  return row[8] == ''
::method repeated private
  use strict arg rows,row
  do prior over rows
    if prior[1] == row[1] | prior[2] == row[2] then return .true
  end
  return .false
::method matches private
  use strict arg a,b
  do n=1 to 10
    if a[n] \== b[n] then return .false
  end
  return .true
::method snapshot private
  use strict arg row
  copy = .array~new
  do n=1 to 10
    copy~append(row[n])
  end
  return copy
