/* Reopen a FILE database from a separate interpreter process. */
parse arg root
if root = '' then exit 2
engine = .FileDatabaseEngine~new(root)
port = .NoSQLColumnarSQLPort~new(engine)
a = port~manifest('OBS')
b = port~manifest('OBS2')
if a == .nil | b == .nil then do
  say 'FAIL manifest missing after process restart'
  exit 1
end
if a['generation'] \= 1 | a['rowCount'] \= 5 | b['generation'] \= 2 | b['rowCount'] \= 5 then do
  say 'FAIL manifest changed after process restart'
  exit 1
end
last = .NoSQLColumnarCodec~decode(port~read('OBS2',2,'A',3))
old = .NoSQLColumnarCodec~decode(port~read('OBS2',1,'A',3))
if last[1] \== 'station-5' | old[1] \== 'station-5' then do
  say 'FAIL retained segment mismatch'
  exit 1
end
say 'PASS FILE SQLPort separate-process reopen and retained generations'
exit 0
::requires "../src/NoSQLServerColumnar.cls"
