/* Architecture Tom Dyer; implementation ChatGPT.
 * Offline, strict, unprotected journal checkpoint builder. A candidate is
 * never installed by this class. Host must hold exclusive store ownership
 * throughout both passes and verify every recovery consumer before activation.
 * No receipt expiry or eviction; no traffic log migration.
 */
::class QueueJournalCompactor public
::method init
  expose codec
  use strict arg codec

::method stage
  expose codec
  use strict arg store, destination
  numeric digits 30
  if \store~usesStreamingJournalReplay then raise syntax 88.900 array('COMPACTION_REQUIRES_STRICT_UNPROTECTED_MI_STORE')
  source = store~journalPath
  if \destination~endsWith('.compact-candidate') then raise syntax 88.900 array('COMPACTION_REQUIRES_CANDIDATE_PATH')
  if .stream~new(destination)~query('exists') <> '' then raise syntax 88.900 array('COMPACTION_CANDIDATE_EXISTS')
  if .stream~new(source)~query('exists') = '' then raise syntax 88.900 array('COMPACTION_SOURCE_MISSING')
  index = .QueueJournalCheckpointIndex~new(codec)
  cursor = .QueueMiJournalCursor~new(source,.nil,65536)
  originalBytes = cursor~expectedBytes
  ordinal = 0
  signal on syntax name failed
  do forever
    line = cursor~nextLine
    if line == .nil then leave
    ordinal += 1
    index~scan(.QueueRecordCodec~decode(line),ordinal)
  end
  sourceRows = ordinal
  ignore = cursor~close
  cursor = .QueueMiJournalCursor~new(source,.nil,65536)
  if cursor~expectedBytes <> originalBytes then raise syntax 88.900 array('COMPACTION_SOURCE_CHANGED')
  output = .stream~new(destination)
  if output~open('write append') <> 'READY:' then raise syntax 88.900 array('COMPACTION_CANDIDATE_OPEN_FAILED')
  ordinal = 0
  written = 0
  do forever
    line = cursor~nextLine
    if line == .nil then leave
    ordinal += 1
    row = .QueueRecordCodec~decode(line)
    replacement = index~rewrite(row,ordinal)
    if replacement == .nil then iterate
    if output~lineOut(replacement) <> 0 then raise syntax 88.900 array('COMPACTION_CANDIDATE_WRITE_FAILED')
    written += 1
  end
  if ordinal <> sourceRows then raise syntax 88.900 array('COMPACTION_SOURCE_CHANGED')
  if output~lineOut(.QueueRecordCodec~encode('QFSEQUENCE',.array~of(index~highSequence))) <> 0 then raise syntax 88.900 array('COMPACTION_CANDIDATE_WRITE_FAILED')
  written += 1
  if output~close <> 'READY:' then raise syntax 88.900 array('COMPACTION_CANDIDATE_CLOSE_FAILED')
  ignore = cursor~close
  signal off syntax
  report = .directory~new
  report['sourceBytes'] = originalBytes
  report['candidateBytes'] = .stream~new(destination)~query('size')
  report['sourceRows'] = sourceRows
  report['candidateRows'] = written
  report['sequence'] = index~highSequence
  report['status'] = 'STAGED_NOT_ACTIVATED'
  return report
failed:
  signal off syntax
  detail = condition('D')
  if symbol('CURSOR') = 'VAR' then ignore = cursor~close
  if symbol('OUTPUT') = 'VAR' then ignore = output~close
  raise syntax 88.900 array(detail)

::class QueueJournalCheckpointIndex
::attribute highSequence get
::method init
  expose codec packages owners retained interests revisions highSequence
  use strict arg codec
  packages = .table~new
  owners = .table~new
  retained = .table~new
  interests = .table~new
  revisions = .table~new
  highSequence = 0

::method scan
  expose codec
  use strict arg row, ordinal
  if row == .nil then raise syntax 88.900 array('COMPACTION_INVALID_RECORD')
  if row[1] == 'UOWCOMMIT' then do
    if row~items <> 2 then raise syntax 88.900 array('COMPACTION_INVALID_UOW')
    operations = codec~decode(row[2])
    if \operations~isA(.Array) then raise syntax 88.900 array('COMPACTION_INVALID_UOW')
    do i=1 to operations~items
      self~scanOperation(operations[i],ordinal||':'||i,.true)
    end
  end
  else self~scanOperation(row,ordinal||':0',.false)

::method scanOperation private
  expose codec packages owners retained interests revisions highSequence
  use strict arg row, position, nested
  numeric digits 30
  if row == .nil then raise syntax 88.900 array('COMPACTION_INVALID_OPERATION')
  if \row~isA(.Array) | row~items = 0 then raise syntax 88.900 array('COMPACTION_INVALID_OPERATION')
  tag = row[1]
  select
    when tag == 'PPUT' | tag == 'PSTATE' then do
      if row~items < 21 then raise syntax 88.900 array('COMPACTION_INVALID_PACKAGE')
      if \datatype(row[19],'W') | row[19] < 0 then raise syntax 88.900 array('COMPACTION_INVALID_SEQUENCE')
      highSequence = max(highSequence,row[19])
      queueKey = row[2]~translate
      bucket = packages[queueKey]
      if bucket == .nil then do
        bucket = .table~new
        packages[queueKey] = bucket
      end
      priorOwner = owners[row[3]]
      if priorOwner \== .nil then if priorOwner \== queueKey then raise syntax 88.900 array('COMPACTION_PACKAGE_ID_COLLISION')
      owners[row[3]] = queueKey
      bucket[row[3]] = position
    end
    when tag == 'PREMOVE' then do
      if row~items <> 3 then raise syntax 88.900 array('COMPACTION_INVALID_REMOVE')
      queueKey = row[2]~translate
      priorOwner = owners[row[3]]
      if priorOwner \== .nil then if priorOwner \== queueKey then raise syntax 88.900 array('COMPACTION_PACKAGE_REMOVE_WRONG_QUEUE')
      bucket = packages[queueKey]
      if bucket \== .nil then do
        ignore = bucket~remove(row[3])
        if bucket~items = 0 then ignore = packages~remove(queueKey)
      end
      ignore = owners~remove(row[3])
    end
    when tag == 'QDELETE' then do
      if row~items <> 2 then raise syntax 88.900 array('COMPACTION_INVALID_QUEUE_DELETE')
      bucket = packages~remove(row[2]~translate)
      if bucket \== .nil then do id over bucket~allIndexes
        ignore = owners~remove(id)
      end
    end
    when tag == 'TRANSFERACCEPT' then do
      if nested | row~items <> 5 then raise syntax 88.900 array('COMPACTION_INVALID_TRANSFER')
      packageRow = codec~decode(row[3])
      if packageRow == .nil then raise syntax 88.900 array('COMPACTION_INVALID_TRANSFER')
      if packageRow[1] <> 'PPUT' then raise syntax 88.900 array('COMPACTION_INVALID_TRANSFER')
      self~scanOperation(packageRow,position,.true)
    end
    when tag == 'TRANSFERRECEIPT' then do
      if nested | row~items <> 6 then raise syntax 88.900 array('COMPACTION_INVALID_RECEIPT')
    end
    when tag == 'QFSEQUENCE' then do
      if nested | row~items <> 2 then raise syntax 88.900 array('COMPACTION_INVALID_SEQUENCE')
      if \datatype(row[2],'W') | row[2] < 0 then raise syntax 88.900 array('COMPACTION_INVALID_SEQUENCE')
      highSequence = max(highSequence,row[2])
    end
    when tag == 'TOPICRETAIN' then do
      if row~items <> 13 then raise syntax 88.900 array('COMPACTION_INVALID_RETAIN')
      bucket = retained[row[2]~translate]
      if bucket == .nil then do
        bucket = .table~new
        retained[row[2]~translate] = bucket
      end
      bucket[row[3]] = position
    end
    when tag == 'TOPICCLEAR' then do
      if row~items <> 3 then raise syntax 88.900 array('COMPACTION_INVALID_RETAIN_CLEAR')
      bucket = retained[row[2]~translate]
      if bucket \== .nil then ignore = bucket~remove(row[3])
    end
    when tag == 'TOPICDELETE' then do
      if row~items <> 2 then raise syntax 88.900 array('COMPACTION_INVALID_TOPIC_DELETE')
      ignore = retained~remove(row[2]~translate)
    end
    when tag == 'DTINTEREST' | tag == 'DTTXREV' then do
      if tag == 'DTINTEREST' & row~items <> 7 then raise syntax 88.900 array('COMPACTION_INVALID_INTEREST')
      if tag == 'DTTXREV' & row~items <> 4 then raise syntax 88.900 array('COMPACTION_INVALID_REVISION')
      key = row[2]~translate || '|' || row[3]~translate
      if tag == 'DTINTEREST' then interests[key] = position
      else revisions[key] = position
    end
    /* Preserve all definitions, ACL, trigger/route and publication receipt
       records verbatim, including their original UOW boundary. */
    when wordpos(tag,'QCREATE ACLALLOW ACLREVOKE QBACKOUT MDEADLETTER TREGISTER TDEREGISTER RREGISTER RDEREGISTER TOPICCREATE TOPICALLOW TOPICREVOKE SUBCREATE SUBDELETE CHDEFINE CHDELETE CHSTATE RCDEFINE RCDELETE RCSTATE RQDEFINE RQDELETE RQALLOW RQREVOKE DTPEER DTPEERDELETE DTPUBRECEIPT') > 0 then nop
    otherwise raise syntax 88.900 array('COMPACTION_UNKNOWN_OPERATION:'||tag)
  end

::method rewrite
  expose codec
  use strict arg row, ordinal
  if row[1] == 'UOWCOMMIT' then do
    operations = codec~decode(row[2])
    kept = .array~new
    do i=1 to operations~items
      revised = self~rewriteOperation(operations[i],ordinal||':'||i)
      if revised \== .nil then kept~append(revised)
    end
    if kept~items = 0 then return .nil
    if kept~items = operations~items then return .QueueRecordCodec~encode('UOWCOMMIT',.array~of(row[2]))
    return .QueueRecordCodec~encode('UOWCOMMIT',.array~of(codec~encode(kept)))
  end
  revised = self~rewriteOperation(row,ordinal||':0')
  if revised == .nil then return .nil
  fields = .array~new
  do i=2 to revised~items
    fields~append(revised[i])
  end
  return .QueueRecordCodec~encode(revised[1],fields)

::method rewriteOperation private
  expose codec packages retained interests revisions
  use strict arg row, position
  tag = row[1]
  select
    when tag == 'PPUT' | tag == 'PSTATE' then do
      if \self~isCurrent(packages,row[2]~translate,row[3],position) then return .nil
    end
    when tag == 'TRANSFERACCEPT' then do
      packageRow = codec~decode(row[3])
      if \self~isCurrent(packages,packageRow[2]~translate,packageRow[3],position) then return .array~of('TRANSFERRECEIPT',row[2],packageRow[3],packageRow[2],row[4],row[5])
    end
    when tag == 'TOPICRETAIN' then do
      if \self~isCurrent(retained,row[2]~translate,row[3],position) then return .nil
    end
    when tag == 'DTINTEREST' then do
      if interests[row[2]~translate||'|'||row[3]~translate] \== position then return .nil
    end
    when tag == 'DTTXREV' then do
      if revisions[row[2]~translate||'|'||row[3]~translate] \== position then return .nil
    end
    when tag == 'QFSEQUENCE' | tag == 'PREMOVE' | tag == 'TOPICCLEAR' then return .nil
    /* Obsolete package and retained rows are absent from the checkpoint;
       replay needs no tombstones for records which are no longer present. */
    otherwise nop
  end
  return row

::method isCurrent private
  use strict arg index, group, key, position
  bucket = index[group]
  if bucket == .nil then return .false
  return bucket[key] == position

::requires 'ObjectQueueFabric.cls'
