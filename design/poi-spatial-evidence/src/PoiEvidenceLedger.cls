/* POI Spatial Evidence Workbench — ooRexx dev3, local model.
 * Renderer-neutral, no external library dependency.
 * Unqualified time labels never imply an overlap, contact or identity.
 */
::class PoiEvidenceLedger public
::method records
  expose records
  return records~copy
::method init
  expose records
  records = .array~new
::method append
  expose records
  use strict arg record
  if \record~isA(.PoiEvidenceRecord) then
    raise syntax 93.900 array ('PoiEvidenceRecord required')
  do existing over records
    if existing~recordId == record~recordId then return 0
  end
  records~append(record)
  return records~items
::method forSubject
  expose records
  use strict arg subjectId
  rows = .array~new
  do i = 1 to records~items
    r = records[i]
    if r~subjectId == subjectId then rows~append(r)
  end
  return rows

::class PoiEvidenceRecord public
::attribute recordId get
::attribute subjectId get
::attribute placeId get
::attribute timeExpression get
::attribute timeResolution get
::attribute evidenceRef get
::attribute assertionStatus get
::attribute methodRunRef get
::method init
  expose recordId subjectId placeId timeExpression timeResolution evidenceRef assertionStatus methodRunRef
  use strict arg recordId, subjectId, placeId, timeExpression, timeResolution, evidenceRef, assertionStatus, methodRunRef


::method candidateWith
  use strict arg other
  if \other~isA(.PoiEvidenceRecord) then return .false
  /* Legacy labels are not independently resolved time bounds.
     Never infer contact or a relationship from matching strings. */
  return .false


::class PoiMethodRun public
::attribute runId get
::attribute mode get
::attribute toolName get
::attribute toolVersion get
::attribute configDigest get
::attribute inputDigest get
::attribute outputDigest get
::attribute calibrationRef get
::method init
  expose runId mode toolName toolVersion configDigest inputDigest outputDigest calibrationRef
  use strict arg runId, mode, toolName, toolVersion, configDigest, inputDigest, outputDigest, calibrationRef
  if mode \== 'HUMAN' & mode \== 'AUTOMATED' then
    raise syntax 93.900 array ('Method mode must be HUMAN or AUTOMATED')

::method provenanceComplete
  if self~runId == '' | self~toolName == '' | self~toolVersion == '' then return .false
  if self~mode == 'AUTOMATED' then do
    if self~configDigest == '' | self~calibrationRef == '' then return .false
  end
  return self~inputDigest \== '' & self~outputDigest \== ''
