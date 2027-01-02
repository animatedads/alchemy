/* v094_decimal_keys.rex - one number is one key, however it is written (dev11; one row at a time: dev12).    */
/* Architecture: Tom Dyer.  Code: Claude (Opus 5.6), 29 Dec 2026.  usage: rexx v094_decimal_keys.rex <folder>  */
parse arg work
s = .NoSQLServerSQL~new(.FileDatabaseEngine~new(work))
fails = 0
n = 0
type = ""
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
/* one row at a time goes by the primary key cache: INSERT, UPDATE and DELETE */
kind = "one row"
do type over .array~of("DECIMAL", "INTEGER")
  do pair over .array~of("7 007", "7 +7", "0 -0", "-3 -03", "9007199254740993 09007199254740993", "7 7.00", "1E0 1", "0.1 .10", "-2.50 -2.5", "100 1E2", "1234567890123456789012345678901234567890123 1234567890123456789012345678901234567890123.0", "7E-50 70E-51")
    parse var pair one two
    if type == "INTEGER" then if pair~verify(" +-0123456789") > 0 then iterate
    n += 1
    t = "S"n
    call run "CREATE TABLE" t "(K" type "PRIMARY KEY, Z INTEGER)", "SUCCESS"
    call run "INSERT INTO" t "(K,Z) VALUES ("one",1)", "SUCCESS"
    call run "INSERT INTO" t "(K,Z) VALUES ("two",2)", "NOTEXECUTED"
    call run "INSERT INTO" t "(K,Z) VALUES (55,3)", "SUCCESS"
    call run "UPDATE" t "SET K =" two "WHERE Z = 3", "NOTEXECUTED"
    call run "UPDATE" t "SET K =" two "WHERE K = 55", "NOTEXECUTED"
    call run "UPDATE" t "SET Z = 9 WHERE K =" two, "SUCCESS", 1
    call run "UPDATE" t "SET K =" two "WHERE K =" one, "SUCCESS", 1
    call run "DELETE FROM" t "WHERE K =" one, "SUCCESS", 1
    call run "INSERT INTO" t "(K,Z) VALUES ("two",4)", "SUCCESS"
  end
  do pair over .array~of("7 70", "7 -7", "9007199254740993 9007199254740992", "1234567890123456789012345678901234567890123 1234567890123456789012345678901234567890124", "0.1 0.01", "1 1.0000000000000000000000000000000000001")
    parse var pair one two
    if type == "INTEGER" then if pair~verify(" +-0123456789") > 0 then iterate
    n += 1
    t = "S"n
    call run "CREATE TABLE" t "(K" type "PRIMARY KEY, Z INTEGER)", "SUCCESS"
    call run "INSERT INTO" t "(K,Z) VALUES ("one",1)", "SUCCESS"
    call run "INSERT INTO" t "(K,Z) VALUES ("two",2)", "SUCCESS"
    call run "INSERT INTO" t "(K,Z) VALUES (5,3),(6,4)", "SUCCESS"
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
  parse arg q, expected, rows
  r = s~execute(q)
  if r~status == expected then if rows == "" | r~affectedRows = rows then return
  fails += 1
  say "FAIL" kind type":" q "gave" r~status r~message r~affectedRows "rows and should give" expected rows
  return
::requires "NoSQLServer.cls"
