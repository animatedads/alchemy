parse arg root
if root == '' then exit 2
if SysMkDir(root) \= 0 then exit 2
path = root || '/test with space'
bytes = '00'x || 'journal' || '0a'x || 'ff'x
receipt = .GpuJournalPublication~write(path, bytes)
call check receipt~ok & receipt~published & receipt~fileSynced & receipt~parentSynced, 'FULL native publication'
call check receipt~provider == 'rxatomicnative', 'estate native provider'
call check charin(path, 1, length(bytes)) == bytes, 'binary readback'
call stream path, 'c', 'close'
receipt = .GpuJournalPublication~write(path, 'new')
call check receipt~replacedExisting & receipt~mode = 384, 'replace with owner-only permissions'
call check chars(path) = 3 & charin(path, 1, 3) == 'new', 'no trailing bytes'
call stream path, 'c', 'close'
call check refused(root || '/missing/record', 'x'), 'missing parent fails closed'
call check refused(path || '00'x || 'suffix', 'x'), 'NUL path fails closed'
call check charin(path, 1, 3) == 'new', 'failed publication leaves previous record'
call stream path, 'c', 'close'
call SysFileDelete path
call SysRmDir root
say 'GPU_NATIVE_JOURNAL_PASS 8'
exit 0
check: procedure
  use strict arg ok, label
  if \ok then do
    say 'FAIL' label
    exit 1
  end
  say 'PASS' label
  return
refused: procedure
  use strict arg path, bytes
  signal on syntax name rejected
  .GpuJournalPublication~write(path, bytes)
  return .false
rejected:
  return .true
::requires 'GpuJournalPublication.cls'
