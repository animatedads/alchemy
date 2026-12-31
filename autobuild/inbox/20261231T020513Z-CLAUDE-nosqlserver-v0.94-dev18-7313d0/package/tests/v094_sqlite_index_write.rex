/* v094_sqlite_index_write.rex - UPDATE and DELETE by an index change what they change by a scan.              */
/* Architecture: Tom Dyer.  Code: Claude (Opus 5.6), 29 Dec 2026.                                             */
/* usage: rexx v094_sqlite_index_write.rex <folder> [seed]      two databases, the same statements to both     */
parse arg work seed .
if seed == "" then seed = 1
call random 1, 2, seed
.local~used = 0
.local~bad = 0
one = .Eager~create(work"/one.sqlite")
two = .ScanOnly~create(work"/two.sqlite")
.local~sql = .array~of(.NoSQLServerDB2Personality~new(one, "TOM"), .NoSQLServerDB2Personality~new(two, "TOM"))
call both "CREATE TABLE T (ID INTEGER PRIMARY KEY, NAME VARCHAR(20), QTY INTEGER, PRICE DECIMAL, CODE VARCHAR(9) UNIQUE)"
do i = 0 to 19
  v = ""
  do j = 1 to 15
    n = i * 15 + j
    v = v",("n",'n"random(1, 60)"',"random(1, 40)","random(1, 80) / 4",'C"n"')"
  end
  call both "INSERT INTO T (ID,NAME,QTY,PRICE,CODE) VALUES" v~substr(2)
end
call both "CREATE INDEX IXN ON T (NAME)"
call both "CREATE INDEX IXQ ON T (QTY)"
call both "CREATE INDEX IXP ON T (PRICE)"
do step = 1 to 60
  if random(1, 4) = 1 then do      /* in a transaction, where the second statement must see the first */
    tx = .array~new
    do s over .sql
      tx~append(s~transaction)
    end
    do random(2, 3)
      q = statement()
      do t over tx
        x = t~execute(q)
      end
    end
    kept = random(1, 3) > 1
    do t over tx
      if kept then x = t~commit
      else x = t~rollback
    end
  end
  else call both statement()
  call same step
end
r = one~changedSince("T", 0)
r2 = two~changedSince("T", 0)
if r["rowids"]~makeString("L", " ") \== r2["rowids"]~makeString("L", " ") | r["rowids"]~items < 300 then call wrong "the journals differ"
if .used < 40 then call wrong "an index was used only" .used "times"
if .bad = 0 then say "NOSQLSERVER V0.94 SQLITE INDEX WRITE: OK, an index used" .used "times"
exit .bad > 0
statement: procedure
  from = random(1, 300)
  price = random(1, 20)
  w = random(1, 7)
  select
    when w = 1 then where = "NAME = 'n"random(1, 60)"'"
    when w = 2 then where = "QTY =" random(1, 40)
    when w = 3 then where = "PRICE BETWEEN" price "AND" price + 0.5
    when w = 4 then where = "CODE = 'C"random(1, 300)"'"
    when w = 5 then where = "ID BETWEEN" from "AND" from + random(0, 9)
    when w = 6 then where = "QTY > 36 AND NAME LIKE 'n1%'"
    otherwise where = "ID IN ("random(1, 300)"," random(1, 300)") OR NAME = 'n"random(1, 60)"'"
  end
  if random(1, 4) = 1 then return "DELETE FROM T WHERE" where
  set = word("QTY=5 QTY=33 NAME='n7' NAME='n12' PRICE=4.25 PRICE=NULL", random(1, 6))
  return "UPDATE T SET" set "WHERE" where
both:
  parse arg q
  a = .sql[1]~execute(q)
  b = .sql[2]~execute(q)
  if a~status \== b~status | a~affectedRows \= b~affectedRows then call wrong q "gave" a~status a~message a~affectedRows "and by a scan" b~status b~message b~affectedRows
  return
same: procedure
  parse arg step
  a = dump(.sql[1])
  b = dump(.sql[2])
  if a \== b then call wrong "after step" step "the tables differ"
  return
dump: procedure
  use arg s
  out = .MutableBuffer~new
  do row over s~execute("SELECT * FROM T")~rows
    do name over "ID NAME QTY PRICE CODE"~subWords
      v = row[name]
      if v == .nil then v = "?"
      out~append(v, ";")
    end
  end
  return out~string
wrong: procedure
  parse arg text
  .local~bad = .bad + 1
  if .bad <= 5 then say "FAIL" text
  return
::class Eager subclass SQLiteWritableDatabaseEngine
::method candidateLimit
  use arg estimate
  return 999999
::method rowidPlan
  use arg t, predicate
  plan = self~rowidPlan:super(t, predicate)
  if plan \== .nil then .local~used = .used + 1
  return plan
::class ScanOnly subclass SQLiteWritableDatabaseEngine
::method rowidPlan
  return .nil
::requires "NoSQLServerDB2Personality.cls"
::requires "NoSQLServerSQLiteWritable.cls"
