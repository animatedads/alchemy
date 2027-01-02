/* v094_provider_rowids.rex - the index path of a registered function (dev9), with a provider made here.       */
/* Architecture: Tom Dyer.  Code: Claude (Opus 5.6), 28 Dec 2026.  usage: rexx v094_provider_rowids.rex <db>   */
parse arg db
fails = 0
e = .SQLiteWritableDatabaseEngine~create(db)
s = .NoSQLServerSQL~new(e)
r = s~execute("CREATE TABLE T (ID INTEGER PRIMARY KEY, N VARCHAR(20))")
big = 9007199254740993      /* more than a double or 9 digits can hold */
do id over .array~of(5, 3, 20, 100, big)
  r = s~execute("INSERT INTO T (ID,N) VALUES ("id",'x"id"')")
end
p = .Probe~new
.SQLFunctionRegistry~register("PROBE", p, 2, 2)
path = "SQLITE_NATIVE_PROVIDER_ROWIDS"
scan = "SQLITE_NATIVE_SCAN"
/* the provider names more than fits, twice, in no order, and one row that is not there */
p~answer = .array~of(big, 100, 5, 3, 5, 777)
call look "PROBE(N, 'a') = 1", path, "3 5" big
call look "1 = PROBE(N, 'a')", path, "3 5" big
call look "PROBE(N, 'a') = 1 AND ID > 4", path, "5" big
call look "ID > 4 AND PROBE(N, 'a') = 1", path, "5" big
call look "0 < PROBE(N, 'a')", path, "3 5" big
if p~operator \== ">" then call wrong "0 < f must be told as f > 0, not" p~operator
if p~column \== "N" | p~table \== "T" | p~argument \== "a" then call wrong "told" p~table p~column p~argument
/* where a row could be right for another reason, all are read */
call look "PROBE(N, 'a') = 1 OR ID = 20", scan, "3 5 20" big
call look "NOT (PROBE(N, 'a') = 1)", scan, "20 100"
call look "PROBE(N, N) = 1", scan, "3 5" big
/* two providers' answers: the smaller one is read */
.SQLFunctionRegistry~register("OTHER", .Other~new, 2, 2)
r = look("PROBE(N, 'a') = 1 AND OTHER(N, 'a') = 1", path, "3")
if r~rowsScanned \= 1 then call wrong "the smaller answer must be read, not" r~rowsScanned "rows"
/* no answer, an error in the provider, a provider without the method: a scan, and the right rows */
p~answer = .nil
call look "PROBE(N, 'a') = 1", scan, "3 5" big
p~answer = "raise"
call look "PROBE(N, 'a') = 1", scan, "3 5" big
.SQLFunctionRegistry~register("PLAIN", .Plain~new, 2, 2)
call look "PLAIN(N, 'a') = 1", scan, "3 5 20 100" big
/* nothing named, nothing read */
p~answer = .array~new
call look "PROBE(N, 'a') = 1", path, ""
/* not while a transaction is collected */
p~answer = .array~of(3)
asked = p~asked
t = e~transaction
x = t~execute("INSERT INTO T (ID,N) VALUES (7,'x7')")
x = t~execute("SELECT ID FROM T WHERE PROBE(N, 'a') = 1")
x = t~commit
if x~status \== "COMMITTED" then call wrong "commit" x~status x~message
if p~asked \= asked then call wrong "a provider was asked inside a transaction"
if fails = 0 then say "NOSQLSERVER V0.94 PROVIDER ROWIDS: OK"
exit fails > 0
look:
  use arg where, how, want
  r = s~execute("SELECT ID FROM T WHERE" where)
  got = ""
  do row over r~rows; got = got row["ID"]; end
  if r~status \== "SUCCESS" | got~strip \== want~strip | r~accessPath \== how then call wrong where "gave" r~status r~message r~accessPath":" got~strip "and should give" how":" want
  return r
wrong:
  parse arg text
  fails += 1
  say "FAIL" text
  return
::class Plain
::method sqlFunction
  use arg name, values, references
  return 1
::class Probe
::attribute answer
::attribute asked
::attribute table
::attribute column
::attribute operator
::attribute argument
::method init
  self~asked = 0
  self~answer = .nil
::method sqlFunction
  use arg name, values, references
  return (wordpos(values[1], "x3 x5 x9007199254740993") > 0)~string
::method sqlRowids
  use arg name, engine, table, column, values, operator, wanted
  self~asked += 1
  self~table = table
  self~column = column
  self~operator = operator
  self~argument = values[2]
  if self~answer == "raise" then raise syntax 93.900 array("a provider's error")
  return self~answer
::class Other
::method sqlFunction
  use arg name, values, references
  return (values[1] == "x3")~string
::method sqlRowids
  return .array~of(3)
::options digits 20
::requires "NoSQLServerSQLiteWritable.cls"
