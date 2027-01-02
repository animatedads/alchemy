/* PlSlim.cls - in place of PlSql.cls, PlCics.cls and PlDli.cls, for a host      */
/* that has no database, no CICS region and no hierarchical database to give and  */
/* little memory: take this file and leave out those three. Never both: the names */
/* of the classes are the same. Nothing in this package requires this file.       */
/* A program with EXEC SQL, EXEC CICS, EXEC DLI or CALL PLITDLI is read, and       */
/* refused by name when it comes to such a statement.                                        */
/* Architecture: Tom Dyer. Code: Claude (Opus 5.6). Asked for by the Bench chat.  */
::options digits 80 novalue error
::requires "PlRuntime.cls"

::class PlSqlReader public mixinclass Object
::method module_version
  return "0.121"
::method module_lastChanged
  return "2027-01-02"
::attribute sqlCursors
::method sqlStart
  self~sqlCursors = .directory~new
::method sqlStmt
  use arg text
  n = self~node("EXEC")
  n~lang = "SQL"
  n~verb = text~space(1)~upper~word(1)
  return n

::class PlCicsReader public mixinclass Object
::method cicsStmt
  use arg text
  n = self~node("EXEC")
  n~lang = "CICS"
  n~verb = text~space(1)~upper~word(1)
  return n

::class PlDliReader public mixinclass Object
::method dliStmt
  use arg text
  n = self~node("EXEC")
  n~lang = "DLI"
  n~verb = text~space(1)~upper~word(1)
  return n

::class PlSql public mixinclass Object
::attribute sqlHost unguarded
::attribute sqlCursors unguarded
::attribute sqlLog unguarded
::method sqlBegin
  use arg cursors
  self~sqlCursors = cursors
  self~sqlLog = .array~new

::class PlCics public mixinclass Object
::attribute cicsHost unguarded
::attribute cicsArea unguarded
::method cicsBegin
  nop
::method cicsArgs
  return .nil
::method xEXEC
  use arg s, f
  if s~lang == "SQL" then self~refuse("SQL", "EXEC SQL" s~verb": this program needs a database, and this interpreter was put together without EXEC SQL")
  if s~lang == "DLI" then self~refuse("DLI", "EXEC DLI" s~verb": this program needs hierarchical databases, and this interpreter was put together without DL/I")
  self~refuse("CICS", "EXEC CICS" (s~verb == "$EIB")~?("is in this program", s~verb)": this program needs CICS, and this interpreter was put together without it")

::class PlDli public mixinclass Object
::attribute dliHost unguarded
::attribute dliLog unguarded
::method dliSent
  return .array~new
::method dliBegin
  self~dliLog = .array~new
::method dliArgs
  return .nil
::method dliCall
  use arg name
  self~refuse("DLI", "CALL" name": this program needs hierarchical databases, and this interpreter was put together without DL/I")

/* what a host would make of a text: here only the word that it cannot be had */
::class PlSlimHost public
::attribute problem
::method init
  expose problem
  problem = "this interpreter was put together without it"
::class PlSqlAnswers public subclass PlSlimHost
::class PlDliDatabases public subclass PlSlimHost
::class PlCicsRegion public subclass PlSlimHost
/* DFHRESP(name) is a number to the program; it never gets to compare it */
::method condCode
  return 0
::method member class
  use arg name, text = .nil
  return text
