/* v0.94-dev1: scalar functions that another package provides.  Architecture: Tom Dyer.  Code: Claude (Opus 5.6). */
parse arg root
if root = "" then do
  say "usage: v094_sql_function_registry.rex DATABASE_ROOT"
  exit 2
end
sql = .NoSQLServerSQL~new(.FileDatabaseEngine~new(root))
call good "CREATE TABLE t (id INTEGER PRIMARY KEY, word VARCHAR(40))"
call good "INSERT INTO t (id,word) VALUES (1,'abc')"
call good "INSERT INTO t (id,word) VALUES (2,'cba')"
call good "INSERT INTO t (id,word) VALUES (3,NULL)"
call refused "SELECT id FROM t WHERE MIRROR(word) = 'cba'", "Unsupported SQL function: MIRROR"
p = .Mirror~new
.SQLFunctionRegistry~register("MIRROR", p, 1, 2)
.SQLFunctionRegistry~register("OTHER.MIRROR", p, 1)
call gives "SELECT id FROM t WHERE MIRROR(word) = 'cba'", "1"
call same p~last, "word", "the column a value came from"
call gives "SELECT id FROM t WHERE mirror('cba') = word", "1"
call same p~last, "", "a literal has no column"
call gives "SELECT a.id AS id FROM t a WHERE OTHER.MIRROR(a.word) = 'abc'", "2"
call same p~last, "word", "one table: its alias is gone by then"
call gives "SELECT a.id AS id FROM t a JOIN t b ON MIRROR(a.word) = b.word ORDER BY id", "1 2"
call same p~last, "a.word", "two tables: the alias is there"
call gives "SELECT id FROM t WHERE NOT MIRROR(word, 'x') = 'xcba' AND id < 3 ORDER BY id", "2"
r = sql~execute("SELECT id, MIRROR(UPPER(word)) AS m FROM t ORDER BY m DESC, id")
call same r~rows[1]["m"], "CBA", "in the select list, over a built-in"
r = sql~execute("SELECT id, MIRROR(word) AS m FROM t WHERE id = 3")
call same r~rows[1]["m"] == .nil, 1, "NULL goes in and comes out"
call refused "SELECT id FROM t WHERE MIRROR() = 'a'", "MIRROR requires 1 to 2 arguments, not 0"
call refused "SELECT id FROM t WHERE OTHER.MIRROR(word,'a') = 'a'", "OTHER.MIRROR requires 1 arguments, not 2"
call refused "SELECT id FROM t WHERE MIRROR('boom') = 'a'", "the provider says no"
call good "UPDATE t SET word='z' WHERE MIRROR(word) = 'cba'"
call gives "SELECT id FROM t WHERE word = 'z'", "1"
call same taken("UPPER", p), "1", "a built-in cannot be taken"
call same taken("no good", p), "1", "a name is a name"
call same taken("FINE", .Object~new), "1", "a provider has sqlFunction"
.SQLFunctionRegistry~unregister("mirror")
call refused "SELECT id FROM t WHERE MIRROR(word) = 'cba'", "Unsupported SQL function: MIRROR"
say "NOSQLSERVER V0.94 SQL FUNCTION REGISTRY: OK"
exit 0

good:
  parse arg q
  r = sql~execute(q)
  if r~status \= .Error~SUCCESS then call wrong q r~message
  return
refused:
  use arg q, why
  r = sql~execute(q)
  if r~status = .Error~SUCCESS then call wrong "answered:" q
  if r~message~pos(why) = 0 then call wrong q "->" r~message
  return
gives:
  use arg q, want
  r = sql~execute(q)
  if r~status \= .Error~SUCCESS then call wrong q r~message
  got = ""
  do row over r~rows
    got = got row["id"]
  end
  if got~strip \== want then call wrong q "gave" got
  return
same:
  use arg is, want, what
  if is~string \== want~string then call wrong what "-" is
  return
wrong:
  parse arg text
  say "FAIL" text
  exit 1

::routine taken
  use arg name, provider
  signal on syntax
  .SQLFunctionRegistry~register(name, provider, 1)
  return 0
syntax:
  return 1

::class Mirror
::attribute last
::method sqlFunction
  use strict arg name, values, references
  self~last = ""
  if references[1] \== .nil then self~last = references[1]
  if values[1] == .nil then return .nil
  if values[1] == "boom" then raise syntax 93.900 additional("the provider says no")
  extra = ""
  if values~items > 1 then extra = values[2]
  return extra || values[1]~reverse

::requires "NoSQLServer.cls"
