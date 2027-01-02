/* v094_sqlite_index_path.rex - a search by an index finds what a scan finds, in the same order.              */
/* Architecture: Tom Dyer.  Code: Claude (Opus 5.6), 29 Dec 2026.                                             */
/* usage: rexx v094_sqlite_index_path.rex <file.sqlite> <where.txt>   made by v094_make_index_db.py            */
parse arg db wheres .
sql = .NoSQLServerSQL~new(.Eager~new(db))
plain = .NoSQLServerSQL~new(.ScanOnly~new(db))
f = .Stream~new(wheres)
all = f~charIn(1, f~chars)
f~close
n = 0
wrong = 0
errors = 0
paths = .table~new
do line over all~makeArray("0A"x)
  parse var line table where
  if where == "" then iterate
  n += 1
  q = "SELECT * FROM" table "WHERE" where
  one = sql~execute(q)
  two = plain~execute(q)
  if one~accessPath == .nil then path = "none"
  else path = one~accessPath
  if paths~hasIndex(path) then paths[path] = paths[path] + 1
  else paths[path] = 1
  if two~status \== "SUCCESS" then do      /* a value that does not fit its column: the scan stops at it, an index need not meet it */
    errors += 1
    iterate
  end
  if show(one) == show(two) then iterate
  wrong += 1
  if wrong <= 3 then say "WRONG" q~left(200) "--" path one~status one~message~left(100) one~rows~items "rows; scan" two~rows~items
end
line = ""
do p over paths~allIndexes~sort; line = line p paths[p]; end
say n "searches," wrong "wrong," errors "where the scan reports an error;" line
exit wrong > 0
show: procedure
  use arg r
  if r~status \== "SUCCESS" then return r~status r~message
  out = .MutableBuffer~new
  do row over r~rows
    do name over row~values~allIndexes~sort
      v = row~values[name]
      if v == .nil then out~append(name, "?", "00"x)
      else out~append(name, "=", v~string, "00"x)
    end
    out~append("01"x)
  end
  return out~string
/* takes an index wherever one can serve, however many rows that gives */
::class Eager subclass SQLiteDatabaseEngine
::method candidateLimit
  use arg estimate
  return 999999
/* reads every row and nothing else */
::class ScanOnly subclass SQLiteDatabaseEngine
::method selectWhere
  use arg tableName, predicate
  rs = .DatabaseResult~new(.DatabaseOperationType~SELECT)
  t = self~table(tableName)
  signal on syntax
  do row over t~readRows
    if predicate == .nil then rs~rows~append(row)
    else if predicate~evaluate(row, t~definition) == .true then rs~rows~append(row)
  end
  rs~accessPath = "PLAIN"
  return rs
syntax:
  return rs~fail(.Error~STORAGEERROR, condition("O")~message~string)
::requires "NoSQLServer.cls"
