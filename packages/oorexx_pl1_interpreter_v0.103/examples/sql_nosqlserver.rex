#!/usr/bin/env rexx
/* sql_nosqlserver.rex - run a PL/I program with EXEC SQL on a NoSQLServer     */
/* database. usage: rexx sql_nosqlserver.rex FOLDER FILE.pli [SETUP.sql]       */
/* SETUP.sql: statements, one a line, that are carried out first.              */
/* REXX_PATH holds src and examples of this package, src of NoSQLServer and    */
/* the folder of AlchemyObject.cls. Architecture: Tom Dyer. Code: Claude       */
/* (Opus 5.6).                                                                 */
parse arg folder file setup
if file == "" then do
  say "usage: rexx sql_nosqlserver.rex FOLDER FILE.pli [SETUP.sql]"
  exit 2
end
e = .PlEngine~new
e~dialect = .PlDialectEnterpriseZos~new
e~sqlHost = .PlSqlNoSQLServer~new(.FileDatabaseEngine~new(folder))
if setup \== "" then do q over .stream~new(setup~strip)~arrayIn
  if q~strip == "" then iterate
  r = e~sqlHost~sqlDoor~execute(q)
  if r~status \== "SUCCESS" then do
    .error~say("setup:" q":" r~message)
    exit 2
  end
end
source = .stream~new(file)
text = source~charIn(1, source~chars)
source~close
r = e~run(text)
say r["output"]
do q over r["sql"]
  .error~say("sql: line" q[1]", SQLCODE" q[3]", rows" q[4]":" q[2])
end
if r["outcome"] == "RETURN" then exit 0
.error~say(r["outcome"] r["code"] "line" r["line"]":" r["what"])
exit 1
::requires "PlEngine.cls"
::requires "PlSqlNoSQLServer.cls"
