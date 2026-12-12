/* Architecture: Tom Dyer. Qualification: ChatGPT. Local dev5 probe oracle. */
parse arg managerPath node1Path node2Path node3Path
if node3Path = '' then exit 2
m = readRows(managerPath); n1 = readRows(node1Path)
n2 = readRows(node2Path); n3 = readRows(node3Path)
if m == .nil | n1 == .nil | n2 == .nil | n3 == .nil then exit 2
checks = 0; failures = 0
call check oracle(m,n1,n2,n3), 'correct promotion, exact values, two unique commits, healthy peaks'
/* Mutations of actual evidence: no successful-looking summary can hide a fault. */
a = n3~copy
call check a~remove(findRow(a,' COMMIT P1 round=1 ')) \== .nil, 'control located P1 commit'
call check \oracle(m,n1,n2,a), 'missing commit rejected'
a = n3~copy; a~append(a[findRow(a,' COMMIT P1 round=1 ')])
call check \oracle(m,n1,n2,a), 'duplicate commit rejected'
a = n1~copy; a~append('00:00:00 Node1 COMMIT P1 round=1 epoch=1 from=Node1')
call check \oracle(m,a,n2,n3), 'fenced old live commit rejected'
a = m~copy; a[findRow(a,'PROBE_RESULT ')] = 'PROBE_RESULT 12 11'
call check \oracle(a,n1,n2,n3), 'wrong ordered values rejected'
a = n3~copy; a~remove(findRow(a,' COMPUTED P1 round=1 '))
call check \oracle(m,n1,n2,a), 'promotion without work rejected'
a = n2~copy; a~remove(findRow(a,' PEAK '))
call check \oracle(m,n1,a,n3), 'missing survivor peak rejected'
a = n3~copy; a[findRow(a,' PEAK ')] = '00:00:00 Node3 PEAK resident=2 maxobj=1'
call check \oracle(m,n1,n2,a), 'survivor cap violation rejected'
a = m~copy; a~append('PROBE_DIGEST 38')
call check \oracle(a,n1,n2,n3), 'duplicate final result rejected'
say 'ORACLE SUMMARY' checks-failures'/'checks
exit failures > 0
check:
  use strict arg ok, label
  checks += 1
  if ok then say 'PASS' label
  else do; failures += 1; say 'FAIL' label; end
  return
readRows: procedure
  use strict arg path
  if \SysFileExists(path) then return .nil
  s = .stream~new(path); s~open('READ'); a = s~arrayin; s~close
  return a
findRow: procedure
  use strict arg rows, token
  do i over rows~allIndexes
    if pos(token,rows[i]) > 0 then return i
  end
  return 0
countRows: procedure
  use strict arg rows, token, exact=0
  n = 0
  do line over rows
    if exact then do; if line == token then n += 1; end
    else if pos(token,line) > 0 then n += 1
  end
  return n
peakOK: procedure
  use strict arg rows, cap
  if countRows(rows,' PEAK ') \= 1 then return 0
  parse value rows[findRow(rows,' PEAK ')] with . 'resident=' used 'maxobj=' limit
  if \datatype(strip(used),'W') | \datatype(strip(limit),'W') then return 0
  return used >= 0 & used <= cap & limit = cap & countRows(rows,' STOP') = 1
oracle: procedure
  use strict arg m,n1,n2,n3
  if countRows(m,'PROBE_RESULT ',0) \= 1 | countRows(m,'PROBE_RESULT 11 12',1) \= 1 then return 0
  if countRows(m,'PROBE_DIGEST ',0) \= 1 | countRows(m,'PROBE_DIGEST 38',1) \= 1 then return 0
  if countRows(m,' FENCED Node1 ') \= 1 | countRows(m,' PROMOTE P1 to=Node3 epoch=2 ') \= 1 then return 0
  if findRow(m,' FENCED Node1 ') >= findRow(m,' PROMOTE P1 to=Node3 epoch=2 ') then return 0
  if countRows(m,' PLAN P1 round=1 exec=Node3 ') \= 1 | countRows(m,' PLAN P1 round=1 exec=Node1 ') \= 0 then return 0
  if countRows(n1,' COMMIT ') \= 0 | countRows(n2,' COMMIT ') \= 1 | countRows(n3,' COMMIT ') \= 1 then return 0
  if countRows(n2,' COMMIT P2 round=1 epoch=1 from=Node2') \= 1 then return 0
  if countRows(n3,' COMMIT P1 round=1 epoch=2 from=Node3') \= 1 then return 0
  if countRows(n3,' PROMOTED ') \= 1 | countRows(n3,' COMPUTED P1 round=1 ') \= 1 then return 0
  if findRow(n3,' PROMOTED ') >= findRow(n3,' COMPUTED P1 round=1 ') then return 0
  if findRow(n3,' COMPUTED P1 round=1 ') >= findRow(n3,' COMMIT P1 round=1 ') then return 0
  if \peakOK(n2,2) | \peakOK(n3,1) then return 0
  return 1
