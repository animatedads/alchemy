/* check_reload.rex - a process that did not make the index reads it.                                         */
/* Architecture: Tom Dyer.  Code: Claude (Opus 5.6).  usage: rexx tests/check_reload.rex <index file>          */
parse arg file
tx = .TextExtender~new
ix = .TextIndex~load(file, tx~language)
if ix == .nil then do
  say 'FAIL reload:' .TextIndex~lastReason
  exit 1
end
found = ix~search(tx~argument('"mouse"'))~items
if found = 1 then say 'PASS reload: another process finds' found 'text with mouse in' ix~items
else say 'FAIL reload: found' found 'and should find 1'
exit found \= 1
::requires 'TextExtender.cls'
