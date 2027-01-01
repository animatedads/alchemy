/* PlSqlNoSQLServer.cls - EXEC SQL of a PL/I program answered by NoSQLServer,  */
/* in the same process. An example of a sqlHost (src/PlSql.cls); nothing of    */
/* the interpreter needs it, and NoSQLServer is not in this package.           */
/* Architecture: Tom Dyer. Code: Claude (Opus 5.6).                            */
/*   e~sqlHost = .PlSqlNoSQLServer~new(.FileDatabaseEngine~new(folder))        */
/* Tried with NoSQLServer 0.94-dev19. What it does not do:                     */
/* - every statement is published at once. COMMIT is answered with 0; ROLLBACK */
/*   cannot be done and gets no answer, which the interpreter refuses.         */
/* - WHERE CURRENT OF gets no answer: NoSQLServer has no cursors.              */
/* - a result has its columns by name and in no order; the order is taken from  */
/*   the select list, or from the table for SELECT *.                          */
/* The SQLCODEs are mine: -803 a key that is there already, -204 no such table, */
/* -104 what it cannot read, -84 what it does not support, -901 anything else.  */
::options novalue error
::requires "NoSQLServer.cls"

::class PlSqlNoSQLServer public
::method module_version
  return "0.98"
::method module_lastChanged
  return "2027-01-01"
::attribute sqlDoor
::attribute engine
::method init
  expose sqlDoor engine
  use arg engine
  sqlDoor = .NoSQLServerSQL~new(engine)

::method sql
  expose sqlDoor engine
  use arg text, values, info
  a = .directory~new
  a["CODE"] = 0
  a["ROWS"] = .array~new
  verb = info["VERB"]
  if verb == "COMMIT" then return a
  if verb == "ROLLBACK" then return .nil
  if info["CURSOR"] \== "" & verb \== "SELECT" then return .nil
  q = info["LITERAL"]
  p = q~upper~lastPos(" FOR UPDATE")
  if p > 0 then q = q~left(p)
  r = sqlDoor~execute(q)
  if r~status \== "SUCCESS" then do
    a["MESSAGE"] = r~message
    select
      when r~error == "NOTFOUND" then a["CODE"] = -204
      when r~error == "SQLPARSEERROR" then a["CODE"] = -104
      when r~error == "SQLUNSUPPORTED" then a["CODE"] = -84
      when r~message~upper~pos("PRIMARY KEY") > 0 | r~message~upper~pos("UNIQUE") > 0 then do
        a["CODE"] = -803
        a["STATE"] = "23505"
      end
      otherwise a["CODE"] = -901
    end
    return a
  end
  if r~operationType \== "SELECT" then do
    a["COUNT"] = r~affectedRows
    if "UPDATE DELETE"~wordPos(verb) > 0 & r~affectedRows = 0 then a["CODE"] = 100
    return a
  end
  do row over r~rows
    out = .array~new
    do nm over self~columns(q)
      if \row~values~hasIndex(nm) then return .nil
      out~append(row[nm])
    end
    a["ROWS"]~append(out)
  end
  a["COUNT"] = a["ROWS"]~items
  return a

/* the names of the columns in the order of the statement */
::method columns
  expose engine
  use arg q
  out = .array~new
  up = q~upper
  depth = 0
  part = ""
  i = up~pos("SELECT ") + 7
  do while i <= q~length
    c = q~subchar(i)
    if c == "(" then depth = depth + 1
    if c == ")" then depth = depth - 1
    if depth = 0 & up~substr(i, 6) == " FROM " then leave
    if depth = 0 & c == "," then do
      out~append(self~columnName(part))
      part = ""
    end
    else part = part || c
    i = i + 1
  end
  if part~strip \== "*" then do
    out~append(self~columnName(part))
    return out
  end
  table = q~substr(i + 6)~word(1)
  do col over engine~tableMetadata(table)~columns
    out~append(col~name)
  end
  return out

::method columnName
  use arg part
  part = part~strip
  if part~words > 1 then if part~pos("(") = 0 | part~upper~wordPos("AS") > 0 then return part~word(part~words)
  return part
