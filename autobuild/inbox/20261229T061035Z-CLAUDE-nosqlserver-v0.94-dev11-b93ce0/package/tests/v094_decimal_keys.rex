/* v094_decimal_keys.rex - one number is one key, however it is written (dev11).                              */
/* Architecture: Tom Dyer.  Code: Claude (Opus 5.6), 29 Dec 2026.  usage: rexx v094_decimal_keys.rex <folder>  */
parse arg work
s = .NoSQLServerSQL~new(.FileDatabaseEngine~new(work))
fails = 0
n = 0
do kind over .array~of("PRIMARY KEY", "UNIQUE")
  /* pairs that are one number: refused in one INSERT, beside a row that is there, and by UPDATE */
  do pair over .array~of("7 7.00", "1E0 1", "0.1 0.10", "100 1E2", "0 0.000", "-2.50 -2.5", "007 7")
    parse var pair one two
    call try kind, one, two, "NOTEXECUTED"
  end
  /* and pairs that are two */
  do pair over .array~of("7 7.01", "10 100", "0.1 0.01", "2.5 -2.5", "1 1.000000001")
    parse var pair one two
    call try kind, one, two, "SUCCESS"
  end
end
if fails = 0 then say "NOSQLSERVER V0.94 DECIMAL KEYS: OK"
exit fails > 0
try:
  use arg kind, one, two, want
  n += 1
  t = "T"n
  call run "CREATE TABLE" t "(K DECIMAL" kind", Z INTEGER)", "SUCCESS"
  call run "INSERT INTO" t "(K,Z) VALUES ("one",1),("two",2)", want
  t = "U"n
  call run "CREATE TABLE" t "(K DECIMAL" kind", Z INTEGER)", "SUCCESS"
  call run "INSERT INTO" t "(K,Z) VALUES ("one",1),(55,2)", "SUCCESS"
  /* the UPDATE first: a row wrongly taken by the INSERT would hide it */
  if want == "NOTEXECUTED" then call run "UPDATE" t "SET K =" two "WHERE Z = 2", want
  call run "INSERT INTO" t "(K,Z) VALUES ("two",3),(66,4)", want
  return
run:
  parse arg q, expected
  r = s~execute(q)
  if r~status == expected then return
  fails += 1
  say "FAIL" kind":" q "gave" r~status r~message "and should give" expected
  return
::requires "NoSQLServer.cls"
