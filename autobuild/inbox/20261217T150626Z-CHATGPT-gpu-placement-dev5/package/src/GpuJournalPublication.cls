/* Native, no-shell publication. The caller owns the journal directory and guards. */
::class GpuJournalPublication public
::method write class
  use strict arg path, bytes
  if path~class \== .String | bytes~class \== .String then raise syntax 88.900 array('journal publication requires strings')
  if path == '' | pos('00'x, path) > 0 then raise syntax 88.900 array('invalid journal path')
  options = .AtomicFileOptions~new
  options~durability = 'FULL'
  options~noFollow = .true
  options~preserveMode = .false
  options~mode = 384
  result = .AtomicFile~new~replace(path, bytes, options)
  if \result~ok | \result~published | \result~durabilityAchieved | \result~fileSynced | \result~parentSynced then raise syntax 88.900 array('journal publication not durable: ' || result~errorStage || ': ' || result~errorMessage)
  if result~durabilityRequested \== 'FULL' | result~bytes \= length(bytes) | result~mode \= 384 then raise syntax 88.900 array('journal publication evidence mismatch')
  return result
::requires 'AtomicFile.cls'
