/* TSqlDialect.cls - T-SQL, the SQL of Microsoft SQL Server, on NoSQLServer.  Part of mssqlshim.
 * Architecture: Tom Dyer.  Code: Claude (Fable 5.2), 31 December 2026.
 *
 * One TSqlSession for one connection.  run(text, parameters) takes a batch and gives an array of TSqlAnswer:
 *   kind ROWS  - columns (TSqlLabel) and rows (arrays in the order of the columns)
 *   kind DONE  - count (.nil when SQL Server gives none), word (SELECT INSERT UPDATE DELETE or "")
 *   kind ERROR - fault (TSqlFault: number, class, state, message)
 *   kind INFO  - fault, a message that is no error (PRINT, a change of database)
 * What SQL Server would do is the measure.  What this server cannot do it refuses with error 50000 and says what. */
::requires "TSqlText.cls"
::requires "TSqlHouse.cls"
::requires "TSqlFunctions.cls"
::requires "TSqlMore.cls"
::options digits 40                                       /* a FLOAT went out with 9 digits until v0.1-dev28 */
::requires "TSqlAnswer.cls"
::requires "TSqlProcedures.cls"
::requires "TSqlRaise.cls"

/* One step of a batch: a statement, a BEGIN ... END block, or an IF with what it runs. */
::class TSqlStep
::attribute kind
::attribute text
::attribute line
::attribute inside
::attribute other
::method init
  expose kind text line inside other
  use arg kind, text, line
  inside = .nil; other = .nil

::class TSqlSession public
::attribute user get
::attribute database get
::attribute house get
::attribute rowCount get
::attribute tranCount get
::attribute spid
::attribute host                                          /* the workstation a client named at login; sp_who says it */
::attribute lockTimeout                                  /* SET LOCK_TIMEOUT, in milliseconds; -1 until it is set (v0.1-dev7) */
/* How long this session waits for the one writer's lock, in seconds.  SET LOCK_TIMEOUT n waits n milliseconds
   (0: not at all).  -1, SQL Server's own, would be for ever: here it is the house's lockSeconds, because a
   statement that waits longer than its client does would run after the client has given up. */
::method lockWait
  expose lockTimeout
  if lockTimeout < 0 then return .nil
  return lockTimeout / 1000
::method init
  expose house user database variables noCount rowCount identity tranCount copy copyDb identityInsert spid lastError currentLine nextError ended scope
  scope = .nil; lastError = 0; currentLine = 1; nextError = 0; ended = .false
  use arg house, user = "sa", database = "master"
  self~lockTimeout = -1
  self~host = ""
  variables = .directory~new; noCount = .false; rowCount = 0; identity = .nil; tranCount = 0; copy = .nil; copyDb = ""; identityInsert = ""; spid = 51
  if \house~exists(database) then database = "master"
  database = house~nameOf(database)
  .TSqlFunctions~install
  .TSqlMore~install

/* The line was cut, or the client went: open work is gone. */
::method close
  expose house tranCount copy
  if copy \== .nil then house~discard(copy)
  copy = .nil; tranCount = 0
  if self~ownTables~items > 0 then do; if house~take(self, self~lockWait) then self~dropOwn(0); end
  house~free(self)

/* A client takes this line out of its pool for another use (v0.1-dev23): open work and temporary tables go, the settings are those of a new line.
   database: the one of the login.  Until then a pooled line of .NET kept all of it. */
::method reset
  expose house tranCount copy copyDb noCount database identityInsert variables rowCount lastError
  use arg home, stays = .false                           /* stays: the open transaction does */
  if \stays then do; if copy \== .nil then house~discard(copy); copy = .nil; copyDb = ""; tranCount = 0; end
  if self~ownTables~items > 0 then if house~take(self, self~lockWait) then self~dropOwn(0)
  if tranCount = 0 then house~free(self); noCount = .false; identityInsert = ""; self~lockTimeout = -1; variables = .directory~new; rowCount = 0; lastError = 0
  if tranCount = 0 then if house~exists(home) then database = house~nameOf(home)
  return .true

/* ---- a batch ---- */
::method run
  expose house tranCount
  use arg text, parameters = (.directory~new), inside = .false        /* inside: a call of sp_executesql, what it makes with # goes at its end */
  answers = .array~new; before = self~ownTables~items
  /* SET LOCK_TIMEOUT alone needs no lock: a session must be able to say how long it waits while another holds it */
  alone = text~translate(" ", "0A0D09"x || ";")~space~upper
  if alone~words = 3 & alone~word(1) == "SET" & alone~word(2) == "LOCK_TIMEOUT" & datatype(alone~word(3), "W") then do
    self~lockTimeout = max(-1, alone~word(3))
    return answers
  end
  if \house~take(self, self~lockWait) then do
    answers~append(.TSqlAnswer~error(.TSqlFault~new(1222, 16, "Lock request time out period exceeded.")))
    return answers
  end
  self~newBatch                                          /* a variable lives for one batch, as in SQL Server (v0.1-dev4: it lived on) */
  self~batch(text, parameters, answers)
  self~dropVariables(0); if inside then self~dropOwn(before)
  if tranCount = 0 then house~free(self)
  return answers

/* After SET NOCOUNT ON a SELECT says no count either: the rows come, "(n rows affected)" does not (v0.1-dev6). */
::method counted
  expose noCount
  use arg answer
  if noCount then answer~count = .nil
  return answer

::method newBatch
  expose variables ended
  ended = .false                                         /* THROW ends the whole batch, also from inside sp_executesql */
  variables = .directory~new

::method batch
  expose variables
  use arg text, parameters, answers
  do name over parameters
    variables[name~upper] = parameters[name]
  end
  statements = self~statements(text, answers)
  if statements == .nil then return
  cursor = 1; line = 1
  lines = .array~new
  do statement over statements
    /* the line of the batch where this statement begins: an error says it, as SQL Server does */
    head = statement~strip("L", " ")
    do while head \== "" & verify(head~left(1), "0A0D09"x || " ") = 0; head = head~substr(2); end
    /* looked for in the text as it was written, where the line ends still are; only the first words, which
       cleaning does not change (a name in brackets or a text in quotes may be written otherwise) */
    stop = verify(head, "'[]" || '"' || "0A0D09"x, "M")
    if stop > 0 then head = head~left(stop - 1)
    if head~length > 30 then head = head~left(30)
    head = head~strip("T")
    if head \== "" then do
      p = text~caselessPos(head, cursor)
      if p > 0 then do
        line = text~left(p - 1)~countStr("0A"x) + 1
        cursor = p + head~length
      end
    end
    lines~append(line)
  end
  steps = self~program(statements, lines, answers)
  if steps == .nil then return
  self~runSteps(steps, answers)

/* Run the steps in order.  Gives .false when the batch must stop. */
::method runSteps
  expose leaving
  use arg steps, answers
  do step over steps
    if \self~runStep(step, answers) then return .false
    if var("leaving") then if leaving \== "" then return .true           /* BREAK or CONTINUE: the rest of this block is passed over */
  end
  return .true

/* Is there word from the client, or is it gone?  Asked before each round of a WHILE: watcher is the connection, .nil in a program. */
::attribute watcher
::method runStep
  expose lastError leaving watcher
  use arg step, answers
  select
    when step~kind == "WHILE" then do forever
      if var("watcher") then if watcher \== .nil then if watcher~wanted then return .false
      truth = self~condition(step~text)
      if truth~isA(.TSqlFault) then do; truth~line = step~line; lastError = truth~number; answers~append(.TSqlAnswer~error(truth)); return .false; end
      lastError = 0; if \truth then return .true
      leaving = ""; if \self~runStep(step~inside, answers) then do; leaving = ""; return .false; end
      last = leaving; leaving = ""; if last == "BREAK" then return .true
    end
    when step~kind == "BREAK" | step~kind == "CONTINUE" then do; leaving = step~kind; return .true; end
    when step~kind == "BLOCK" then return self~runSteps(step~inside, answers)
    when step~kind == "IF" then do
      truth = self~condition(step~text)
      if truth~isA(.TSqlFault) then do
        truth~line = step~line
        lastError = truth~number
        answers~append(.TSqlAnswer~error(truth))
        return .false
      end
      lastError = 0                                      /* the IF is a statement too: @@ERROR after it is 0 */
      if truth then return self~runStep(step~inside, answers)
      if step~other \== .nil then return self~runStep(step~other, answers)
      return .true
    end
    otherwise return self~one(step~text, answers, step~line)
  end

/* BEGIN ... END and IF ... ELSE (v0.1-dev9).  The whole batch is read before any of it runs: a block that
 * does not close, or an ELSE without an IF, stops the batch with nothing done, as SQL Server does. */
::method program
  use arg pieces, lines, answers
  signal on syntax
  steps = .array~new
  at = 1
  do while at <= pieces~items
    at = self~nextStep(pieces, lines, at, steps)
  end
  return steps
syntax:
  answers~append(.TSqlAnswer~error(self~faultOf(condition("O"))))
  return .nil

/* Read one step from piece number at, add it to the list, and give the number of the piece after it. */
::method nextStep private
  expose loops
  if \var("loops") then loops = 0
  use arg pieces, lines, at, list
  piece = pieces[at]
  upper = .TSqlText~mask(piece)~upper
  first = upper~word(1)
  if first~left(3) == "IF(" then first = "IF"; if first~left(6) == "WHILE(" then first = "WHILE"
  select
    when upper == "BEGIN" then do
      block = .TSqlStep~new("BLOCK", "", lines[at])
      inside = .array~new
      at += 1
      do forever
        if at > pieces~items then self~fail(102, 15, "Incorrect syntax near 'BEGIN'.")
        if pieces[at]~upper == "END" then leave
        at = self~nextStep(pieces, lines, at, inside)
      end
      if inside~items = 0 then self~fail(102, 15, "Incorrect syntax near 'END'.")
      block~inside = inside
      list~append(block)
      return at + 1
    end
    when upper == "END" then self~fail(102, 15, "Incorrect syntax near 'END'.")
    when upper == "ELSE" then self~fail(156, 15, "Incorrect syntax near the keyword 'ELSE'.")
    when first == "WHILE" then do
      step = .TSqlStep~new("WHILE", piece~strip~substr(6)~strip, lines[at]); if at >= pieces~items | step~text == "" then self~fail(102, 15, "Incorrect syntax near 'WHILE'.")
      one = .array~new; loops += 1; signal on syntax name over; at = self~nextStep(pieces, lines, at + 1, one); signal off syntax; loops -= 1; step~inside = one[1]; list~append(step); return at
    end
    when upper == "BREAK" | upper == "CONTINUE" then do
      if loops = 0 then self~fail(word("135 136", 1 + (upper == "CONTINUE")), 15, "Cannot use a" upper "statement outside the scope of a WHILE statement.")
      list~append(.TSqlStep~new(upper, "", lines[at])); return at + 1
    end
    when first == "IF" then do
      step = .TSqlStep~new("IF", piece~strip~substr(3)~strip, lines[at])
      if at >= pieces~items then self~fail(102, 15, "Incorrect syntax near 'IF'.")
      one = .array~new
      at = self~nextStep(pieces, lines, at + 1, one)
      step~inside = one[1]
      if at <= pieces~items then if pieces[at]~upper == "ELSE" then do
        if at >= pieces~items then self~fail(102, 15, "Incorrect syntax near 'ELSE'.")
        two = .array~new
        at = self~nextStep(pieces, lines, at + 1, two)
        step~other = two[1]
      end
      list~append(step)
      return at
    end
    otherwise do
      list~append(.TSqlStep~new("ONE", piece, lines[at]))
      return at + 1
    end
  end
over:
  loops -= 1; raise syntax 93.900 array(self~faultOf(condition("O")))

/* One statement.  Gives .false when the batch must stop. */
::method one
  expose lastError currentLine nextError ended
  use arg statement, answers, line = 1
  currentLine = line; nextError = 0
  fault = self~guarded(statement, answers)
  if fault == .nil then do
    /* @@ERROR of the next statement.  EXEC leaves what the last statement inside it left; a DECLARE that gives no
       value is no statement that runs. */
    first = statement~word(1)~upper
    if first \== "EXEC" & first \== "EXECUTE" then if first \== "DECLARE" | statement~pos("=") > 0 then lastError = nextError
    return \ended
  end
  fault~line = line
  lastError = fault~number
  answers~append(.TSqlAnswer~error(fault))
  /* SQL Server ends the statement and goes on with the batch after these; after all others the batch ends */
  return wordPos(fault~number, "2627 2601 515 547 2628 8152 8115 245 8134 544") > 0

::method guarded
  use arg statement, answers
  signal on syntax
  self~perform(statement, answers)
  return .nil
syntax:
  fault = self~faultOf(condition("O")); fault~message = self~ownText(fault~message); return fault

::method faultOf
  use arg co
  add = co~additional
  if add \== .nil then if add~items > 0 then do
    if add[1]~isA(.TSqlFault) then return add[1]
    inner = .TSqlFault~fromText(add[1]~string)
    if inner \== .nil then return inner
  end
  return .TSqlFault~new(50000, 16, "Fault inside this server:" co~message "(" || co~program~substr(co~program~lastPos("/") + 1) "line" co~position || ")")

::method fail
  use arg number, class, message
  raise syntax 93.900 array(.TSqlFault~new(number, class, message))

::method refuse
  use arg what
  raise syntax 93.900 array(.TSqlFault~new(50000, 16, "Not supported by this server:" what))

/* The statements of a batch.  They are parted by ; and by a word that begins a statement. */
::method statements
  use arg text, answers
  signal on syntax
  clean = .TSqlText~clean(text)
  list = .array~new
  do piece over .TSqlText~split(clean, ";")
    if piece = "" then iterate
    self~partByWords(piece, list)
  end
  return list
syntax:
  co = condition("O")
  add = co~additional
  if add \== .nil then if add~items > 0 then if add[1]~isA(.TSqlFault) then do
    answers~append(.TSqlAnswer~error(add[1])); return .nil
  end
  answers~append(.TSqlAnswer~error(.TSqlFault~new(50000, 16, "Fault inside this server:" co~message "(" || co~program~substr(co~program~lastPos("/") + 1) "line" co~position || ")"))); return .nil

::method partByWords
  use arg piece, list
  starters = "SELECT INSERT UPDATE DELETE MERGE DECLARE SET CREATE DROP ALTER TRUNCATE USE PRINT EXEC EXECUTE BEGIN COMMIT ROLLBACK SAVE IF WHILE BREAK CONTINUE GO RAISERROR THROW"
  masked = .TSqlText~mask(piece)~upper
  depth = 0
  cases = 0                                             /* CASE ... END is not a block */
  start = 1
  n = masked~length
  letters = "ABCDEFGHIJKLMNOPQRSTUVWXYZ"
  nameChars = letters || "0123456789_#@$"
  i = 1
  do while i <= n
    c = masked~subChar(i)
    if c == "(" then depth += 1
    else if c == ")" then depth -= 1
    else if depth = 0 & pos(c, letters) > 0 then do
      before = " "
      if i > 1 then before = masked~subChar(i - 1)
      e = verify(masked, nameChars, "N", i)
      if e = 0 then e = n + 1
      if pos(before, nameChars || ".") > 0 then do; i = e; iterate; end
      w = masked~substr(i, e - i)
      block = .false
      select
        when w == "CASE" then cases += 1
        when w == "END" then do
          if cases > 0 then cases -= 1
          else block = .true
        end
        when w == "ELSE" then block = (cases = 0)
        when w == "BEGIN" then do
          after = masked~substr(e)~strip~word(1)
          if after == "TRY" | after == "CATCH" then self~refuse("TRY ... CATCH.")
          block = (wordPos(after, "TRAN TRANSACTION DISTRIBUTED") = 0)
        end
        otherwise nop
      end
      if block then do
        head = piece~substr(start, i - start)~strip
        if head \== "" then list~append(head)
        list~append(w)
        start = e
      end
      else if i > start & before == " " then if wordPos(w, starters) > 0 then
        if self~begins(masked~substr(start, i - start)~strip, w, masked~substr(e)~strip) then do
          list~append(piece~substr(start, i - start)~strip)
          start = i
        end
      i = e
      iterate
    end
    i += 1
  end
  last = piece~substr(start)~strip
  if last \= "" & last~upper \== "GO" then list~append(last)

/* Does this word begin a new statement, with this text before it and this text after it? */
::method begins
  use arg before, w, after
  if before = "" then return .false
  first = before~word(1)
  lastWord = before~word(before~words)
  if first == "GO" then return .true
  if first == "MERGE" & wordPos(w, "SELECT INSERT UPDATE DELETE SET") > 0 then return .false                 /* its own words; it ends with a semicolon */
  if w == "MERGE" then return wordPos(lastWord, "INNER LEFT RIGHT FULL") = 0
  if (first == "CREATE" | first == "ALTER") & before~subWord(2, 3)~wordPos("VIEW") > 0 then return .false                                        /* a view is the rest of its batch */
  if first == "ALTER" & wordPos(w, "DROP ALTER") > 0 & before~words = 3 then return .false                                                       /* ALTER TABLE T DROP COLUMN C */
  if first == "WHILE" | first~left(6) == "WHILE(" then return before~words > 1 | first \== "WHILE"
  if wordPos(w, "WHILE BREAK CONTINUE") > 0 then return .true                                      /* reserved words (v0.1-dev24) */
  if first == "IF" | first~left(3) == "IF(" then return before~words > 1 | first \== "IF"   /* the condition ends where a statement begins */
  select
    when first == "WITH" & wordPos(w, "SELECT INSERT UPDATE DELETE") > 0 & before~strip("T")~right(1) == ")" & wordPos(lastWord, "EXISTS IN") = 0 & .TSqlText~word(before, "SELECT") = 0 & .TSqlText~word(before, "UPDATE") = 0 & .TSqlText~word(before, "DELETE") = 0 & .TSqlText~word(before, "INSERT") = 0 then return .false
    when w == "SELECT" then do
      if first == "WITH" & .TSqlText~word(before, "INSERT") > 0 & .TSqlText~word(before, "VALUES") = 0 & .TSqlText~word(before, "SELECT") = 0 then return .false
      if first == "INSERT" & .TSqlText~word(before, "VALUES") = 0 & .TSqlText~word(before, "SELECT") = 0 then return .false
      if wordPos(lastWord, "UNION ALL EXCEPT INTERSECT EXISTS IN AS") > 0 then return .false
      if first == "DECLARE" | first == "SET" then return .true
      return .true
    end
    when w == "SET" then do
      if first == "UPDATE" & .TSqlText~word(before, "SET") = 0 then return .false
      return .true
    end
    when w == "BEGIN" then return wordPos(after~word(1), "TRAN TRANSACTION") > 0
    when w == "UPDATE" | w == "DELETE" then return wordPos(lastWord, "ON FOR") = 0
    when w == "INSERT" then return wordPos(lastWord, "FOR") = 0
    when w == "IF" then return wordPos(first, "DROP CREATE") = 0 | before~words > 2      /* DROP TABLE IF EXISTS */
    when w == "DECLARE" | w == "USE" | w == "PRINT" | w == "EXEC" | w == "EXECUTE" | w == "COMMIT" | w == "ROLLBACK" | w == "TRUNCATE" | w == "GO" | w == "SAVE" then return .true
    when w == "CREATE" | w == "DROP" | w == "ALTER" then return \(first == "CREATE" & lastWord == "OR")
    when w == "RAISERROR" then return after~left(1) == "("
    /* THROW is no reserved word: a column may have the name.  With its number after it, it is the statement. */
    when w == "THROW" then return after \== "" & pos(after~left(1), "@0123456789") > 0
    otherwise return .false
  end

/* ---- one statement ---- */
::method perform
  expose noCount rowCount verdict scope
  use arg statement, answers
  scope = .nil                                           /* the tables of the statement, once they are known: see columnNamed */
  statement = self~ownNames(statement)
  upper = .TSqlText~mask(statement)~upper
  first = upper~word(1)
  second = upper~word(2)
  select
    when first == "SELECT" & self~intoAt(upper) > 0 then self~selectInto(statement, upper, answers)
    when first == "SELECT" then do
      other = self~otherDatabase(upper)
      if other == .nil then self~select(statement, answers)
      else self~selectIn(other, statement, answers)
    end
    when first == "INSERT" then self~insert(statement, answers)
    when first == "UPDATE" | first == "DELETE" then do
      made = self~madeTables~items; signal on syntax name over; self~change(self~innerFirst(self~viewsIn(statement)), first, answers); signal off syntax; self~dropMade(made)
    end
    when first == "SET" then self~set(statement, answers)
    when first == "DECLARE" then self~declare(statement)
    when first == "USE" then self~use(statement~word(2), answers)
    when first == "IF" then verdict = self~truthOf(statement~substr(3)~strip)
    when first == "RAISERROR" | first~left(10) == "RAISERROR(" then self~raiseError(statement, answers)
    when first == "THROW" then self~throw(statement, answers)
    when first == "PRINT" then answers~append(.TSqlAnswer~info(0, self~value(statement~substr(6))~string))
    when first == "BEGIN" & wordPos(second, "TRAN TRANSACTION") > 0 then self~begin
    when first == "COMMIT" then self~commit
    when first == "ROLLBACK" then self~rollback
    when first == "SAVE" then self~refuse("SAVE TRANSACTION.")
    when first == "CREATE" & second == "TABLE" then self~createTable(statement)
    when (first == "CREATE" | first == "ALTER") & second == "VIEW" | upper~subWord(1, 4) == "CREATE OR ALTER VIEW" then self~createView(statement, upper)
    when first == "DROP" & second == "VIEW" then self~dropView(statement)
    when first == "CREATE" & second == "OR" then self~refuse(upper~subWord(1, 4) || ".")
    when first == "CREATE" & wordPos(second, "PROCEDURE PROC FUNCTION TRIGGER TYPE SEQUENCE SYNONYM SCHEMA USER LOGIN ROLE") > 0 then self~refuse("CREATE" second || ".")
    when first == "CREATE" & second == "DATABASE" then self~createDatabase(statement~word(3))
    when first == "CREATE" & (second == "INDEX" | upper~wordPos("INDEX") > 0 & upper~wordPos("INDEX") <= 4) then self~createIndex(statement)
    when first == "DROP" & second == "TABLE" then self~dropTable(statement)
    when first == "DROP" & second == "DATABASE" then self~dropDatabase(statement)
    when first == "DROP" & second == "INDEX" then nop
    when first == "TRUNCATE" & second == "TABLE" then self~truncate(statement, answers)
    when first == "EXEC" | first == "EXECUTE" then self~exec(statement, answers)
    /* a procedure may be called without EXEC: sp_who */
    when .TSqlProcedures~known(first~substr(first~lastPos(".") + 1)) then self~exec("EXEC" statement, answers)
    when first == "ALTER" then do
      if second == "TABLE" then self~alterTable(statement); else self~refuse("ALTER" second || ".")
    end
    when first == "WITH" then self~with(statement, answers)
    when first == "MERGE" then self~merge(statement, answers)
    when first == "GO" then nop
    otherwise self~fail(102, 15, "Incorrect syntax near '" || statement~word(1) || "'.")
  end
  return
over:
  c = condition("O"); self~dropMade(made); raise syntax 93.900 array(self~faultText(c))

/* ---- RAISERROR and THROW (v0.1-dev14) ---- */
/* A constant or a variable, as both statements want it: (value or .nil, is it a text). */
::method constant private
  expose variables
  use arg written, near
  numeric digits 40
  text = written~strip
  first = text~left(1)
  if first == "'" then do
    if .TSqlText~mask(text)~pos("'", 2) \= text~length then self~fail(102, 15, "Incorrect syntax near '" || near || "'.")
    return .array~of(self~value(text), .true)
  end
  if text~upper == "NULL" then return .array~of(.nil, .true)
  if datatype(text, "N") then return .array~of(text, .false)
  if first \== "@" | verify(text~upper, "ABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789_@#$") > 0 then self~fail(102, 15, "Incorrect syntax near '" || near || "'.")
  value = self~value(text)
  known = variables[text~upper]
  isText = .false
  if known \== .nil then if known~isA(.TSqlTyped) then return .array~of(value, known~text)
  if value \== .nil then isText = \datatype(value, "N")
  return .array~of(value, isText)

/* A whole number, for the severity, the state and the number of an error. */
::method wholeOf private
  use arg written, near
  numeric digits 40
  v = self~constant(written, near)[1]
  if v == .nil then return 0
  if \datatype(v, "W") then self~fail(102, 15, "Incorrect syntax near '" || near || "'.")
  return v + 0

/* RAISERROR (message | number | @variable, severity, state [, argument ...]) [WITH LOG | NOWAIT | SETERROR]
   Severity 0 to 10 is a message, 11 to 18 an error; the batch goes on after both. */
::method raiseError private
  expose nextError currentLine
  use arg statement, answers
  numeric digits 40
  near = "RAISERROR"
  rest = statement~strip~substr(10)~strip
  if rest~left(1) \== "(" then self~fail(102, 15, "Incorrect syntax near 'RAISERROR'.")
  close = .TSqlText~closing(rest, 1)
  if close = 0 then self~fail(102, 15, "Incorrect syntax near 'RAISERROR'.")
  options = rest~substr(close + 1)~upper~translate(" ", ",")~space
  if options \== "" then do
    if options~word(1) \== "WITH" | options~words < 2 then self~fail(102, 15, "Incorrect syntax near '" || options~word(1) || "'.")
    do n = 2 to options~words
      if wordPos(options~word(n), "LOG NOWAIT SETERROR") = 0 then self~fail(155, 15, "'" || options~word(n) || "' is not a recognized RAISERROR option.")
    end
  end
  parts = .TSqlText~split(rest~substr(2, close - 2))
  if parts~items < 3 then self~fail(102, 15, "Incorrect syntax near ')'.")
  if parts~items > 23 then self~fail(2747, 16, "Too many substitution parameters for RAISERROR. Cannot exceed 20 substitution parameters.")
  what = self~constant(parts[1], near)
  severity = max(0, self~wholeOf(parts[2], near))
  state = self~wholeOf(parts[3], near)
  if state < 0 then state = 1
  state = min(state, 255)
  if \what[2] then do
    /* a number names a message of sys.messages, and there is none here: sp_addmessage is not there */
    if what[1] < 13000 | what[1] = 50000 then self~fail(2732, 16, "Error number" what[1] "is invalid. The number must be from 13000 through 2147483647 and it cannot be 50000.")
    self~fail(18054, 16, "Error" what[1] || ", severity" severity || ", state" state "was raised, but no message with that error number was found in sys.messages. If error is larger than 50000, make sure the user-defined message is added using sp_addmessage.")
  end
  if severity > 18 & wordPos("LOG", options) = 0 then self~fail(2754, 16, "Error severity levels greater than 18 can only be specified by members of the sysadmin role, using the WITH LOG option.")
  if severity > 19 then self~refuse("RAISERROR with a severity above 19, which would close the connection.")
  values = .array~new
  do n = 4 to parts~items; values~append(self~constant(parts[n], near)); end
  message = what[1]
  if message == .nil then message = ""
  message = .TSqlRaise~format(message, values)
  if severity > 10 | wordPos("SETERROR", options) > 0 then nextError = 50000
  if severity <= 10 then do
    a = .TSqlAnswer~info(50000, message)
    if severity < 10 then a~fault~class = severity         /* 10 is told to the client as 0 */
  end
  else a = .TSqlAnswer~error(.TSqlFault~new(50000, severity, message, state))
  a~fault~state = state
  a~fault~line = currentLine
  answers~append(a)

/* THROW number, message, state: severity 16, no % in the message is looked at, and the batch ends. */
::method throw private
  expose nextError currentLine ended
  use arg statement, answers
  numeric digits 40
  rest = statement~strip~substr(6)~strip
  if rest == "" then self~fail(10704, 15, "To rethrow an error, a THROW statement must be used inside a CATCH block. Insert the THROW statement inside a CATCH block, or add error parameters to the THROW statement.")
  parts = .TSqlText~split(rest)
  if parts~items \= 3 then self~fail(102, 15, "Incorrect syntax near 'THROW'.")
  number = self~wholeOf(parts[1], "THROW")
  message = self~constant(parts[2], "THROW")[1]
  if message == .nil then message = ""
  state = self~wholeOf(parts[3], "THROW")
  if number < 50000 | number > 2147483647 then self~fail(35100, 16, "Error number" number "in the THROW statement is outside the valid range. Specify an error number in the valid range of 50000 to 2147483647.")
  if state < 0 | state > 255 then self~fail(220, 16, "Arithmetic overflow error for data type tinyint, value =" state || ".")
  fault = .TSqlFault~new(number, 16, .TSqlRaise~cut(message), state)
  fault~line = currentLine
  answers~append(.TSqlAnswer~error(fault))
  nextError = number
  ended = .true

/* ---- names, the engine, the catalogue ---- */
::method folder
  expose house database copy copyDb
  if copy \== .nil & copyDb == database~upper then return copy
  return house~folder(database)

::method db
  expose house user
  return house~engineOf(self~folder, user)

::method catalog
  expose house
  return house~catalog(self~folder)

/* A SELECT that reads another database: SELECT ... FROM Shop.dbo.Orders while the line is in master.
   It is done when every table after FROM and JOIN is written with three parts and they all name the same
   database; then the statement runs as if the line were in that database.  Tables of two databases in one
   statement stay refused (by tableName).  Gives the name of that database, or .nil. */
::method otherDatabase
  expose house database
  use arg upper
  found = .nil
  words = upper~translate("   ", "(),")
  do i = 1 to words~words - 1
    if wordPos(words~word(i), "FROM JOIN") = 0 then iterate
    name = words~word(i + 1)
    if name == "SELECT" then iterate
    parts = name~makeArray(".")
    if parts~items \= 3 then return .nil
    if found == .nil then found = parts[1]
    else if found \== parts[1] then return .nil
  end
  if found == .nil then return .nil
  if found == database~upper then return .nil
  if \house~exists(found) then self~fail(208, 16, "Invalid object name '" || found || "'.")
  return found

::method selectIn
  expose house database
  use arg other, statement, answers
  home = database
  database = house~nameOf(other)
  signal on syntax
  do prefix over .array~of(other || ".DBO.", other || "..")       /* the name of the database goes; the rest is a statement of that database */
    from = 1
    do forever
      p = .TSqlText~mask(statement)~upper~pos(prefix, from)
      if p = 0 then leave
      before = " "; if p > 1 then before = statement~subChar(p - 1)
      if .TSqlText~nameChar(before) | before == "." then from = p + 1
      else statement = statement~left(p - 1) || statement~substr(p + prefix~length)
    end
  end
  self~select(statement, answers)
  database = home
  return
syntax:
  database = home
  raise propagate

/* dbo.Orders, shop.dbo.Orders and Orders are one table of this database. */
::method tableName
  expose database
  use arg written
  name = written~strip
  parts = name~makeArray(".")
  if parts~items = 3 then do
    if parts[1]~upper \== database~upper then self~refuse("a table of another database (" || name || "). USE that database first.")
    name = parts[3]
  end
  else if parts~items = 2 then name = parts[2]
  return name

::method table
  use arg written
  name = self~tableName(written)
  t = self~catalog[name~upper]
  if t == .nil then if self~views~hasIndex(name~upper) then self~refuse("a change of the view" name || ".")
  if t == .nil then self~fail(208, 16, "Invalid object name '" || written~strip || "'.")
  return t

/* ---- values that the session knows ---- */
::method now
  expose house
  return house~now

/* A statement with every variable and every function of the session put in as a literal, and in upper case
   outside of quotes.  What the engine gets. */
::method ground
  expose variables rowCount identity tranCount database user spid lastError
  use arg text
  text = self~dateParts(text)
  masked = .TSqlText~mask(text)
  out = .MutableBuffer~new
  n = text~length
  i = 1
  do while i <= n
    c = masked~subChar(i)
    if c == "@" then do
      e = verify(masked, "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789_@#$", "N", i)
      if e = 0 then e = n + 1
      name = text~substr(i, e - i)~upper
      select
        when name == "@@ROWCOUNT" then out~append(rowCount)
        when name == "@@IDENTITY" then out~append(.TSqlText~literal(identity))
        when name == "@@TRANCOUNT" then out~append(tranCount)
        when name == "@@SPID" then out~append(spid)
        when name == "@@LOCK_TIMEOUT" then out~append(self~lockTimeout)
        when name == "@@VERSION" then out~append("'" || self~version || "'")
        when name == "@@SERVERNAME" then out~append("'MSSQLSHIM'")
        when name == "@@ERROR" then out~append(lastError)
        when name~left(2) == "@@" then self~refuse(name || ".")
        when variables~hasIndex(name) then do
          if masked~verify("<>=", "M") > 0 | masked~upper~pos("BETWEEN") > 0 then do; v = variables[name]; if v~isA(.TSqlTyped) then if v~label \== .nil then if v~value \== .nil then if wordPos(self~sortOfType(v~label~type), "MOMENT DATE") > 0 then do; out~append("TSQLCAST(" || self~literalOf(v) || ", '" || v~label~type || "', '')"); i = e; iterate; end; end      /* its type is needed in a comparison; dated() takes it off again */
          t = self~literalOf(variables[name]); v = variables[name]
          if masked~pos("/") > 0 then if v~isA(.TSqlTyped) then if v~label \== .nil then if datatype(t, "W") & t~pos(".") = 0 then select case self~sortOfType(v~label~type)      /* 7 / 2 is 3.5 then (v0.1-dev29) */
            when "FLOAT" then t = "TSQLCAST('" || t || "', 'FLOAT', '')"; when "DECIMAL" then t = "TSQLCAST('" || t || "', 'DECIMAL', '38,0')"; otherwise nop; end
          out~append(t)
        end
        otherwise self~fail(137, 15, 'Must declare the scalar variable "' || text~substr(i, e - i) || '".')
      end
      i = e
      iterate
    end
    if c == "~" | c == "'" then do; out~append(text~subChar(i)); i += 1; iterate; end
    out~append(text~subChar(i)~upper)
    i += 1
  end
  g = out~string
  g = self~swap(g, "SCOPE_IDENTITY()", .TSqlText~literal(identity))
  if g~pos("OBJECT_ID(") > 0 then g = self~objectIds(g)
  if g~pos("GETDATE()") > 0 then g = self~swap(g, "GETDATE()", self~clockText("DATETIME"))
  if g~pos("SYSDATETIME()") > 0 then g = self~swap(g, "SYSDATETIME()", self~clockText("DATETIME2"))
  if g~pos("GETUTCDATE()") > 0 then g = self~swap(g, "GETUTCDATE()", self~clockText("DATETIME"))
  if g~pos("SYSUTCDATETIME()") > 0 then g = self~swap(g, "SYSUTCDATETIME()", self~clockText("DATETIME2"))
  if g~pos("CURRENT_TIMESTAMP") > 0 then g = self~swap(g, "CURRENT_TIMESTAMP", self~clockText("DATETIME"))
  g = self~swap(g, "DB_NAME()", "'" || database || "'")
  g = self~swap(g, "SUSER_SNAME()", "'" || user || "'")
  g = self~swap(g, "SUSER_NAME()", "'" || user || "'")
  g = self~swap(g, "ORIGINAL_LOGIN()", "'" || user || "'")
  g = self~swap(g, "SYSTEM_USER", "'" || user || "'")
  g = self~swap(g, "USER_NAME()", "'dbo'")
  g = self~swap(g, "SCHEMA_NAME()", "'dbo'")
  g = self~swap(g, "NEWID()", "'" || self~newId || "'")
  if g~pos("ISNULL(") > 0 then g = self~isNulls(g)
  g = self~swap(g, "ISNULL(", "COALESCE(")
  g = self~swap(g, "COUNT_BIG(", "COUNT(")
  if g~pos("DATALENGTH(") > 0 then g = self~dataLengths(g)
  do w over "SUBSTRING LEFT RIGHT UPPER LOWER LEN REVERSE REPLACE CHARINDEX STUFF ROUND NCHAR POWER EOMONTH"~makeArray(" ")      /* characters are counted, not bytes (v0.1-dev29) */
    if g~pos(w || "(") > 0 then g = self~swap(g, w || "(", "TSQL" || w || "(")
  end
  if g~pos("CHOOSE(") > 0 then g = self~choose(g)
  g = self~swap(g, "CONCAT_WS(", "TSQLCONCATWS(")
  g = self~swap(g, "CONCAT(", "TSQLCONCAT(")                /* NULL counts as an empty text there */
  g = self~swap(g, "DBO.", "")
  if g~pos(" NULL") > 0 then g = self~nullTests(g); if g~pos("~") > 0 then g = self~complements(g)
  g = self~decimalsBeside(g)
  g = self~convert(g)
  g = self~iif(g)
  g = self~casts(g)
  g = self~hints(g)
  if g~pos("AVG(") > 0 then g = self~averages(g)
  g = self~moments(g)
  g = self~dated(g)
  if g~pos("LIKE") > 0 then g = self~blankLikes(g)
  g = self~plus(g)
  g = self~mixed(g)
  g = self~caseAtoms(g)
  g = self~divide(g)
  g = self~bits(g)
  g = self~textual(g)
  return self~whereFunctions(self~innerHaving(self~grouped(g)))

/* Id = 1.0, Id > 1.5, Id IN (1.0, 2): the engine takes the number for a value of the column and refuses it for an INT; what is worked out is compared as numbers (v0.1-dev28) */
::method decimalsBeside private
  use arg text
  if text~pos(".") = 0 then return text; at = 1
  do forever
    m = .TSqlText~mask(text); p = m~pos(".", at); if p = 0 then return text; at = p + 1; if \datatype(m~substr(p + 1, 1), "W") then iterate; s = p; do while s > 1; if verify(m~subChar(s - 1), "0123456789") > 0 then leave; s -= 1; end; if s > 1 then if .TSqlText~nameChar(m~subChar(s - 1)) | m~subChar(s - 1) == "." then iterate
    e = p + 1; do while e <= m~length; if verify(m~subChar(e), "0123456789") > 0 then leave; e += 1; end; if e <= m~length then if .TSqlText~nameChar(m~subChar(e)) then iterate; if s > 1 then if m~subChar(s - 1) == "-" then if pos(m~left(s - 2)~strip("T")~right(1), "=<>(,") > 0 then s -= 1
    before = m~left(s - 1)~strip("T"); after = m~substr(e)~strip("L")~left(1); if after \== "" then if pos(after, "+-*/%") > 0 then iterate
    if pos(before~right(1), "=<>") > 0 & before~right(1) \== "" then do; new = "(" || text~substr(s, e - s) "* 1)"; text = text~left(s - 1) || new || text~substr(e); at = s + new~length; iterate; end
    if before~right(1) \== "(" & before~right(1) \== "," then iterate; d = 0; o = 0; do i = before~length to 1 by -1; c = before~subChar(i); if c == ")" then d += 1; if c == "(" then do; if d = 0 then do; o = i; leave; end; d -= 1; end; end; if o = 0 then iterate
    b = m~left(o - 1)~strip("T"); if b~word(max(1, b~words)) \== "IN" then iterate; b = b~left(b~length - 2)~strip("T"); not = b~word(max(1, b~words)) == "NOT"; if not then b = b~left(b~length - 3)~strip("T"); z = b~length; do while z > 0; if \.TSqlText~nameChar(b~subChar(z)) & b~subChar(z) \== "." then leave; z -= 1; end; if z = b~length then iterate
    close = .TSqlText~closing(text, o); if close = 0 then iterate; name = text~substr(z + 1, b~length - z); text = text~left(z) || "(" || name "* 1)" || text~substr(b~length + 1); at = close + 6
  end

/* an INT column beside a DECIMAL or FLOAT column: N > D.  The engine reads the value of D as an INT and refuses 1.50; with N * 1 numbers are compared (v0.1-dev29) */
::method mixed private
  use strict arg text
  m = .TSqlText~mask(text)~upper; if m~verify("<>=", "M") = 0 then return text; names = "ABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789_#$."; at = 1; outerJoin = wordPos("LEFT", m) + wordPos("RIGHT", m) + wordPos("FULL", m) > 0
  do forever
    p = m~verify("<>=", "M", at); if p = 0 then return text; q = p; do while q <= m~length; if pos(m~subChar(q), "<>=") = 0 then leave; q += 1; end; at = q; op = m~substr(p, q - p)
    b = m~left(p - 1)~strip("T"); if b~right(1) == "!" then b = b~left(b~length - 1)~strip("T"); z = b~length; do while z > 0; if names~pos(m~subChar(z)) = 0 then leave; z -= 1; end; l = b~substr(z + 1)
    y = m~verify(" ", "N", q); if y = 0 then return text; e = m~verify(names, "N", y); if e = 0 then e = m~length + 1; r = m~substr(y, e - y); if l == "" | r == "" then iterate; if \.TSqlText~isName(l) | \.TSqlText~isName(r) | m~substr(e)~strip("L")~left(1) == "(" then iterate
    if op == "=" then do; w = .TSqlText~word(m, "WHERE"); if w = 0 | w > p then if outerJoin | m~word(1) == "UPDATE" then iterate; end
    x = self~sortOf(l, text) self~sortOf(r, text); if x == "INT DECIMAL" | x == "INT FLOAT" then do; text = text~left(z) || "(" || text~substr(z + 1, l~length) "* 1)" || text~substr(z + l~length + 1); at += 6; end; else if x == "DECIMAL INT" | x == "FLOAT INT" then do; text = text~left(y - 1) || "(" || text~substr(y, r~length) "* 1)" || text~substr(e); at = e + 6; end; else iterate
    m = .TSqlText~mask(text)~upper
  end

/* HAVING in a subquery, the innermost first, as havingFor does it for the query itself (v0.1-dev18) */
::method innerHaving
  use arg text
  done = text~length + 1
  do forever
    masked = .TSqlText~mask(text)~upper
    p = masked~left(done - 1)~lastPos("(SELECT ")
    if p = 0 then return text
    done = p
    close = .TSqlText~closing(text, p)
    if close = 0 then return text
    inner = text~substr(p + 1, close - p - 1)
    im = .TSqlText~mask(inner)~upper; if .TSqlText~word(im, "UNION") > 0 then iterate
    if .TSqlText~word(im, "GROUP") > 0 then inner = self~minBeside(inner)
    h = .TSqlText~word(.TSqlText~mask(inner)~upper, "HAVING")
    if h > 0 then do; x = self~havingFor(inner, h); if x == .nil then self~refuse("this HAVING in a subquery."); inner = x; end
    text = text~left(p) || inner || text~substr(close)
  end

/* SELECT SUM(N) + ID ... GROUP BY ID within the statement: the engine gives NULL for it, and the right sum for SUM(N) + MIN(ID) (v0.1-dev21) */
::method minBeside
  use arg inner
  f = .TSqlText~word(.TSqlText~mask(inner)~upper, "FROM"); if f = 0 then return inner
  list = .array~new
  do x over .TSqlText~split(inner~substr(7, f - 7))
    m = .TSqlText~mask(x)~upper; a = self~lastAs(m); tail = ""; if a > 0 then do; tail = x~substr(a); x = x~left(a - 1); end
    bare = self~withoutSums(x); if bare == x | .TSqlText~word(m, "CASE") > 0 then do; list~append(x || tail); iterate; end
    s = self~splitTerms(x, .array~new, .nil); y = s[1][1]
    do k = 1 to s[2]~items; w = s[2][k]; if w~pos("(") = 0 then w = "MIN(" || w || ")"; y ||= w || s[1][k + 1]; end
    list~append(y || tail)
  end
  return "SELECT" list~makeString("L", ", ") inner~substr(f)

::method version
  return "Microsoft SQL Server 2019 (RTM) - 15.0.2000.5 (X64) Ganger (mssqlshim 0.1-dev34) on NoSQLServer (a lookalike; not a product of Microsoft)"

::method literalOf
  use arg value
  if value == .nil then return "NULL"
  if value~isA(.TSqlTyped) then do
    if value~value == .nil then return "NULL"
    if value~text then return "'" || value~value~changeStr("'", "''") || "'"
    return value~value
  end
  return .TSqlText~literal(value)

/* A word or a call outside of quotes, whole, swapped for another text. */
::method swap
  use arg text, what, with
  from = 1
  do forever
    masked = .TSqlText~mask(text)
    p = masked~pos(what, from)
    if p = 0 then return text
    before = " "
    if p > 1 then before = masked~subChar(p - 1)
    after = masked~subChar(p + what~length)
    whole = \.TSqlText~nameChar(before) | what~right(1) == "."
    if what~right(1) == "." then whole = \.TSqlText~nameChar(before) | before == "."
    if what~right(1) \== "(" & what~right(1) \== ")" & what~right(1) \== "." & after \== "" then if .TSqlText~nameChar(after) then whole = .false
    if whole then do
      text = text~left(p - 1) || with || text~substr(p + what~length)
      from = p + with~length
    end
    else from = p + 1
  end

::method newId
  hex = ""
  do 32; hex ||= "0123456789ABCDEF"~subChar(random(1, 16)); end
  return hex~left(8) || "-" || hex~substr(9, 4) || "-4" || hex~substr(14, 3) || "-A" || hex~substr(18, 3) || "-" || hex~substr(21, 12)

/* DATEADD(day, 1, D): the part of the date is a word of T-SQL, not a column and not a text (v0.1-dev18).  A date written as a text
   in DATEADD is a DATETIME, a column or variable of type DATE stays a DATE. */
::method dateParts
  use arg text
  if text~caselessPos("DATE") = 0 then return text
  do f over .array~of("DATEADD", "DATEDIFF", "DATEPART", "DATENAME")
    from = 1
    do forever
      masked = .TSqlText~mask(text)~upper
      p = masked~pos(f, from)
      if p = 0 then leave
      from = p + f~length
      if p > 1 then if .TSqlText~nameChar(masked~subChar(p - 1)) then iterate
      open = masked~verify(" ", "N", from)
      if open = 0 then leave
      if masked~subChar(open) \== "(" then iterate
      close = .TSqlText~closing(text, open)
      if close = 0 then iterate
      parts = .TSqlText~split(text~substr(open + 1, close - open - 1))
      if parts~items < 2 then iterate
      if \.TSqlText~isName(parts[1]~strip) then iterate
      parts[1] = "'" || parts[1]~strip~lower || "'"
      if f == "DATEADD" & parts~items = 3 then do
        d = parts[3]~strip
        if d~length = 12 & d~left(1) == "'" & d~substr(6, 1) == "-" & d~right(1) == "'" then parts[3] = d~left(11) "00:00:00.000'"
      end
      text = text~left(p - 1) || f || "(" || parts~makeString("L", ", ") || ")" || text~substr(close + 1)
    end
  end
  return text

/* CONVERT(type, value [, style]) is CAST(value AS type); with a style, and with TRY_ before it, this package works it out (v0.1-dev29). */
::method convert
  use arg text
  do forever
    masked = .TSqlText~mask(text); p = 0; from = 1
    do forever
      q = masked~pos("CONVERT(", from); if q = 0 then leave; tried = .false; p = q; if q > 4 then if masked~substr(q - 4, 4) == "TRY_" then do; tried = .true; p = q - 4; end
      if p = 1 then leave; if \.TSqlText~nameChar(masked~subChar(p - 1)) then leave; from = q + 1; p = 0
    end
    if p = 0 then return text
    open = masked~pos("(", p); close = .TSqlText~closing(text, open); if close = 0 then self~fail(102, 15, "Incorrect syntax near 'CONVERT'.")
    parts = .TSqlText~split(text~substr(open + 1, close - open - 1)); if parts~items < 2 | parts~items > 3 then self~fail(102, 15, "Incorrect syntax near 'CONVERT'.")
    type = parts[1]~space(0); arguments = ""; if type~pos("(") > 0 then parse var type type "(" arguments ")"; v = parts[2]~strip; style = ""; if parts~items = 3 then style = parts[3]~strip
    select
      when tried then do; if style == "" then style = "''"; new = "TSQLTRY(" || v || ", '" || type || "', '" || arguments || "'," style || ")"; end
      when style == "" then new = "CAST(" || v "AS" parts[1] || ")"
      when v~left(1) == "'" & wordPos(type, "VARCHAR NVARCHAR CHAR NCHAR") > 0 & self~clockType(v) == "" then new = "CAST(" || v "AS" parts[1] || ")"      /* a text stays as it is */
      otherwise new = "TSQLCONVERT(" || v || ", '" || type || "', '" || arguments || "'," style || ")"
    end
    text = text~left(p - 1) || new || text~substr(close + 1)
  end

/* GETDATE() and its kin as a text.  Which texts were given out is remembered: such a text is a moment and no VARCHAR.  Until v0.1-dev29 the clock was asked
   a second time to know it, and a millisecond between the two lost it. */
::method clockText private
  expose clocks
  use strict arg type
  if \var("clocks") then clocks = .directory~new; if clocks~items > 2000 then clocks = .directory~new; t = self~now; if type == "DATETIME" then t = t~left(23); clocks["'" || t || "'"] = type; return "'" || t || "'"
::method clockType private                 /* of a text in quotes: DATETIME, DATETIME2, or "" */
  expose clocks
  use strict arg e
  if \var("clocks") then return ""; if clocks[e] == .nil then return ""; return clocks[e]

/* The name of a call that stands in this text, from a place on: .nil, or its place, its closing parenthesis and its arguments. */
::method callOf private
  use strict arg text, name, from = 1
  masked = .TSqlText~mask(text)
  do forever
    p = masked~pos(name || "(", from); if p = 0 then return .nil; from = p + 1; if p > 1 then if .TSqlText~nameChar(masked~subChar(p - 1)) then iterate
    close = .TSqlText~closing(text, p + name~length); if close = 0 then return .nil
    return .array~of(p, close, .TSqlText~split(text~substr(p + name~length + 1, close - p - name~length - 1)))
  end

/* CHOOSE(i, a, b) is CASE i WHEN 1 THEN a WHEN 2 THEN b END. */
::method choose private
  use strict arg text
  do forever
    c = self~callOf(text, "CHOOSE"); if c == .nil then return text; a = c[3]; if a~items < 2 then self~fail(174, 15, "The choose function requires 2 to 255 argument(s).")
    new = "CASE"; do i = 2 to a~items; new = new "WHEN" a[1]~strip "=" (i - 1) "THEN" a[i]~strip; end; text = text~left(c[1] - 1) || new "END" || text~substr(c[2] + 1)
  end

/* DATALENGTH(x): bytes.  Two for a character of N'...', NVARCHAR and NCHAR; a number and a date have the size of their type. */
::method dataLengths private
  use strict arg text
  do forever
    c = self~callOf(text, "DATALENGTH"); if c == .nil then return text; a = c[3][1]~strip; if a~left(2) == "N'" then do; a = a~substr(2); n = 2; end; else n = self~bytes(a, text)
    new = "TSQLDATALENGTH(" || a || "," n || ")"; text = text~left(c[1] - 1) || new || text~substr(c[2] + 1)
  end
::method bytes private                     /* 1 or 2 for a character; below 0: the size of the whole value */
  use strict arg e, statement
  e = e~strip; if e~left(5) == "TSQLN" then return 2; if datatype(e, "N") then do; if verify(e~strip("L", "-"), "0123456789") = 0 then return -4; return -5; end
  type = ""; p = e~pos("("); if p > 1 then do
    f = e~left(p - 1); inner = e~substr(p + 1, e~length - p - 1); parts = .TSqlText~split(inner)
    select
      when f == "CAST" then do; type = inner~substr(inner~upper~lastPos(" AS ") + 4)~strip; end
      when f == "CONVERT" then type = parts[1]~strip
      when wordPos(f, "NCHAR FORMAT QUOTENAME") > 0 then return 2
      when wordPos(f, "LEN CHARINDEX YEAR MONTH DAY DATEPART DATEDIFF ASCII UNICODE PATINDEX") > 0 then return -4
      when wordPos(f, "UPPER LOWER LTRIM RTRIM TRIM SUBSTRING REPLACE LEFT RIGHT REVERSE REPLICATE STUFF COALESCE NULLIF MAX MIN") > 0 then return self~bytes(parts[1], statement)
      otherwise return 1
    end
  end
  else do; if e~left(1) == "'" then do; if self~clockType(e) \== "" then return -8; return 1; end; col = self~columnNamed(e, statement); if col == .nil then return 1; l = .TSqlLabel~from("", col); type = l~type; if type == "DECIMAL" then type = type || "(" || l~precision || ")"; end
  parse var type type "(" size ")"; type = type~strip; if size == "" then size = 18; parse var size size ","
  select case type
    when "NVARCHAR", "NCHAR", "NTEXT" then return 2
    when "INT", "INTEGER", "REAL", "SMALLDATETIME", "SMALLMONEY" then return -4
    when "BIGINT", "FLOAT", "DATETIME", "MONEY" then return -8
    when "SMALLINT" then return -2
    when "TINYINT", "BIT" then return -1
    when "DATE" then return -3
    when "TIME" then return -5
    when "DATETIME2" then return -8
    when "UNIQUEIDENTIFIER" then return -16
    when "DECIMAL", "NUMERIC", "DEC" then return 0 - (5 + 4 * (size > 9) + 4 * (size > 19) + 4 * (size > 28))
    otherwise return 1
  end

/* INT, DECIMAL, FLOAT, TEXT, MOMENT (a DATETIME), DATE (another date), or "" for what cannot be told (v0.1-dev29).  A FLOAT or a DECIMAL can hold a whole number: 7 / 2 is then 3.5. */
::method sortOf private
  expose variables
  use strict arg e, statement
  e = e~strip; do while e \== "" & pos(e~left(1), "+-") > 0; e = e~substr(2)~strip; end; if e == "" then return ""
  if datatype(e, "N") then do; if verify(e, "0123456789") = 0 then return "INT"; if e~pos("E") > 0 then return "FLOAT"; return "DECIMAL"; end
  m = .TSqlText~mask(e); if e~left(1) == "'" then if m~pos("'", 2) = e~length then do; select case self~clockType(e); when "DATETIME" then return "MOMENT"; when "DATETIME2" then return "DATE"; otherwise nop; end; return "TEXT"; end
  if e~left(1) == "(" then if .TSqlText~closing(e, 1) = e~length then return self~sortOf(e~substr(2, e~length - 2), statement)
  if e~left(1) == "@" & verify(e, "ABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789_@#$") = 0 then do; v = variables[e]; if v \== .nil then if v~isA(.TSqlTyped) then if v~label \== .nil then return self~sortOfType(v~label~type); return ""; end
  if .TSqlText~isName(e) then do; if e~pos(" ") > 0 then return ""; col = self~columnNamed(e, statement); if col == .nil then return ""; return self~sortOfType(.TSqlLabel~from("", col)~type); end
  w = m~word(1); if w == "SELECT" | w == "NOT" | w == "DISTINCT" then do; if w == "DISTINCT" then return self~sortOf(e~substr(9), statement); return ""; end
  if w == "CASE" then do                                 /* the values behind THEN and ELSE */
    all = .array~new; d = 0; k = 1; at = 0; do while k <= m~length; if .TSqlText~nameChar(m~subChar(k)) then do; z = k; do while z <= m~length; if \.TSqlText~nameChar(m~subChar(z)) then leave; z += 1; end; x = m~substr(k, z - k); if x == "CASE" then d += 1
        if d = 1 & at > 0 & wordPos(x, "WHEN ELSE END") > 0 then do; all~append(e~substr(at, k - at)); at = 0; end; if x == "END" then do; d -= 1; if d = 0 then leave; end; if d = 1 & wordPos(x, "THEN ELSE") > 0 then at = z; k = z; iterate; end; if m~subChar(k) == "(" then k = max(k, .TSqlText~closing(e, k)); k += 1; end
    if k + 3 > e~length then return self~most(all, statement)
  end
  all = .array~new; at = 1; k = 1; do while k <= m~length; c = m~subChar(k); if c == "(" then k = max(k, .TSqlText~closing(e, k)); else if c == "C" & m~substr(k, 5) == "CASE " then do; d = 0; z = k; do while z <= m~length; if .TSqlText~nameChar(m~subChar(z)) then do; q = z; do while q <= m~length; if \.TSqlText~nameChar(m~subChar(q)) then leave; q += 1; end; x = m~substr(z, q - z); if x == "CASE" then d += 1; if x == "END" then d -= 1; z = q; if d = 0 then leave; iterate; end; z += 1; end; k = z - 1; end; else if pos(c, "<>=") > 0 then return ""; else if pos(c, "+-*/%&|^") > 0 & m~substr(at, k - at) \= "" then do; all~append(e~substr(at, k - at)); at = k + 1; end; k += 1; end
  if all~items > 0 then do; all~append(e~substr(at)); return self~most(all, statement); end
  p = e~pos("("); if p < 2 then return ""; f = e~left(p - 1)~strip; if \.TSqlText~isName(f) then return ""; parts = .TSqlText~split(e~substr(p + 1, e~length - p - 1))
  select
    when f == "TSQLCAST" & parts~items >= 3 then return self~sortOfType(parts[parts~items - 1]~strip~strip("B", "'")); when (f == "TSQLCONVERT" | f == "TSQLTRY") & parts~items >= 4 then return self~sortOfType(parts[parts~items - 2]~strip~strip("B", "'"))
    when wordPos(f, "TSQLWHOLE TSQLDIV TSQLLEN LEN TSQLDATALENGTH CHARINDEX TSQLCHARINDEX YEAR MONTH DAY DATEPART DATEDIFF ASCII UNICODE PATINDEX ISDATE ISNUMERIC COUNT COUNT_BIG DIFFERENCE TSQLAND TSQLOR TSQLXOR") > 0 then return "INT"
    when wordPos(f, "TSQLDIVF SQRT EXP LOG LOG10 PI SIN COS TAN COT ASIN ACOS ATAN ATN2") > 0 then return "FLOAT"
    when f == "CAST" then do; x = e~substr(p + 1, e~length - p - 1); k = x~lastPos(" AS "); return self~sortOfType(x~substr(k + 4)~word(1)~translate(" ", "(")~word(1)); end; when f == "CONVERT" then return self~sortOfType(parts[1]~translate(" ", "(")~word(1))      /* as written */
    when f == "TSQLDIVN" then return "DECIMAL"; when wordPos(f, "IIF CHOOSE") > 0 then do; parts~delete(1); return self~most(parts, statement); end; when wordPos(f, "ISNULL COALESCE TSQLMOD GREATEST LEAST") > 0 then return self~most(parts, statement)
    when wordPos(f, "SUM AVG MIN MAX NULLIF TSQLNULLIF ABS SIGN FLOOR CEILING ROUND POWER TSQLROUND TSQLPOWER SQUARE DEGREES RADIANS") > 0 then do; x = self~sortOf(parts[1], statement); if f == "SQUARE" then return "FLOAT"; return x; end
    when f == "DATEADD" & parts~items = 3 then do; x = self~sortOf(parts[3], statement); if x == "TEXT" then return "MOMENT"; return x; end
    when f == "TSQLPLUS" | f == "TSQLMINUS" | f == "DATETIMEFROMPARTS" then return "MOMENT"; when wordPos(f, "TSQLEOMONTH DATEFROMPARTS TIMEFROMPARTS") > 0 then return "DATE"
    otherwise if self~kindOf(e, statement) == "TEXT" then return "TEXT"; return ""
  end
::method sortOfType private
  use strict arg type
  select
    when wordPos(type, "INT INTEGER BIGINT SMALLINT TINYINT BIT") > 0 then return "INT"; when wordPos(type, "DECIMAL NUMERIC DEC MONEY SMALLMONEY") > 0 then return "DECIMAL"; when type == "FLOAT" | type == "REAL" then return "FLOAT"
    when wordPos(type, "CHAR VARCHAR NCHAR NVARCHAR") > 0 then return "TEXT"; when type == "DATETIME" | type == "SMALLDATETIME" then return "MOMENT"; when wordPos(type, "DATE DATETIME2 TIME") > 0 then return "DATE"; otherwise return ""
  end
::method most private                      /* FLOAT before DECIMAL before INT */
  use strict arg all, statement
  seen = ""; do x over all; seen = seen self~sortOf(x, statement); end; do t over "MOMENT DATE FLOAT DECIMAL INT TEXT"~makeArray(" "); if wordPos(t, seen) > 0 then return t; end; return ""

/* AVG of whole numbers is a whole number in T-SQL; the engine gives its fraction (v0.1-dev29).  AVG(...) OVER has its own way. */
::method averages private
  use strict arg text
  from = 1
  do forever
    c = self~callOf(text, "AVG", from); if c == .nil then return text; from = c[1] + 1; if text~substr(c[2] + 1)~strip("L")~left(4) == "OVER" then iterate
    if self~sortOf(c[3][1], text) \== "INT" then iterate; text = text~left(c[1] - 1) || "TSQLWHOLE(" || text~substr(c[1], c[2] - c[1] + 1) || ")" || text~substr(c[2] + 1); from = c[1] + 11
  end

/* d + 1, d - 1, d2 - d1 with values of type DATETIME: days (v0.1-dev29).  DATE and DATETIME2 take no number, as in SQL Server. */
::method moments private
  use strict arg text
  from = 1
  do forever
    m = .TSqlText~mask(text); p = m~verify("+-", "M", from); if p = 0 then return text; from = p + 1; o = m~subChar(p); before = m~left(p - 1)~strip("T")~right(1); if before == "" then iterate; if \.TSqlText~nameChar(before) & before \== ")" & before \== "'" then iterate
    ls = self~atomBefore(m, p - 1); rs = p + 1; do while m~subChar(rs) == " "; rs += 1; end; if m~subChar(rs) == "'" then re = m~pos("'", rs + 1); else re = self~atomAfter(m, rs); if ls = 0 | re = 0 then iterate; l = text~substr(ls, p - ls)~strip; a = self~sortOf(l, text); if a \== "MOMENT" & a \== "DATE" & o == "-" then iterate
    do forever; x = m~substr(re + 1)~strip("L"); if x == "" then leave; if pos(x~left(1), "*/%") = 0 then leave; z = self~atomAfter(m, m~pos(x~left(1), re + 1) + 1); if z = 0 then leave; re = z; end; r = text~substr(rs, re - rs + 1)~strip; b = self~sortOf(r, text)
    number = wordPos(b, "INT DECIMAL FLOAT") > 0; if a == "DATE" & number | b == "DATE" & wordPos(a, "INT DECIMAL FLOAT") > 0 then self~fail(206, 16, "Operand type clash: date is incompatible with int")
    select; when a == "MOMENT" & number then do; if o == "-" then r = "0 - (" || r || ")"; new = "TSQLPLUS(" || l || "," r || ")"; end; when a == "MOMENT" & b == "MOMENT" & o == "-" then new = "TSQLMINUS(" || l || "," r || ")"; when b == "MOMENT" & o == "+" & wordPos(a, "INT DECIMAL FLOAT") > 0 then new = "TSQLPLUS(" || r || "," l || ")"; otherwise iterate; end
    text = text~left(ls - 1) || new || text~substr(re + 1); from = ls
  end

/* ISNULL(a, b) has the type of a: b is cut to its length, or to a whole number (v0.1-dev30).  COALESCE does not do so. */
::method isNulls private
  use strict arg text
  from = 1
  do forever
    c = self~callOf(text, "ISNULL", from); if c == .nil then return text; from = c[1] + 1; if c[3]~items \= 2 then self~fail(174, 15, "The isnull function requires 2 argument(s)."); a = c[3][1]~strip; b = c[3][2]~strip; x = self~sortOf(a, text); y = self~sortOf(b, text); new = ""
    if x == "INT" & y \== "INT" & y \== "" then new = "CAST(" || b "AS INT)"
    if x == "TEXT" then do
      n = 0; if .TSqlText~isName(a) then do; col = self~columnNamed(a, text); if col \== .nil then n = .TSqlLabel~from("", col)~length; end
      else if a~left(5) == "CAST(" then do; k = a~lastPos(" AS "); parse value a~substr(k + 4) with t "(" n ")"; if \datatype(n, "W") then n = 0; end
      if datatype(n, "W") then if n > 0 then do; if b~left(1) == "'" & .TSqlText~mask(b)~pos("'", 2) = b~length then if b~length - 2 <= n then iterate; if y == "TEXT" then new = "LEFT(" || b || "," n || ")"; end
    end
    if new \== "" then text = text~left(c[1] - 1) || "ISNULL(" || a || "," new || ")" || text~substr(c[2] + 1)
  end

/* C LIKE 'x' with a CHAR(5): the blanks at the end of the left side do not count, unless the pattern has such (v0.1-dev30).  They count with NCHAR and NVARCHAR. */
::method blankLikes private
  use strict arg text
  from = 1
  do forever
    m = .TSqlText~mask(text)~upper; p = self~wordAt(m, "LIKE", from); if p = 0 then return text; from = p + 4; q = m~verify(" ", "N", p + 4); if q = 0 then return text; if m~subChar(q) \== "'" then iterate; e = m~pos("'", q + 1); pattern = text~substr(q + 1, e - q - 1); if pattern == "" then iterate; if pos(pattern~right(1), " %_]") > 0 then iterate
    b = m~left(p - 1)~strip("T"); not = b~word(max(1, b~words)) == "NOT"; if not then b = b~left(b~length - 3)~strip("T"); s = self~atomBefore(m, b~length); if s = 0 then iterate; name = text~substr(s, b~length - s + 1)~strip; if \.TSqlText~isName(name) then iterate; col = self~columnNamed(name, text); if col == .nil then iterate; type = .TSqlLabel~from("", col)~type; if type \== "CHAR" & type \== "VARCHAR" then iterate
    new = "RTRIM(UPPER(" || name || "))"; text = text~left(s - 1) || new || text~substr(b~length + 1, q - b~length) || pattern~upper || text~substr(e); from = e + new~length - name~length
  end

/* ---- dates in comparisons (v0.1-dev30) ----
   The engine keeps a date as a text of one form.  WHERE T = '2026-05-06' found nothing in a DATETIME until v0.1-dev29, and '05/06/2026' was compared by its
   characters.  Now a text beside a date gets the form of its type, and two dates of different types are compared as DATETIME2. */
::method dateType private                  /* DATETIME, SMALLDATETIME, DATETIME2, DATE, TIME or "" */
  use strict arg e, statement
  e = e~strip; do while e~left(1) == "("; if .TSqlText~closing(e, 1) \= e~length then leave; e = e~substr(2, e~length - 2)~strip; end; x = self~sortOf(e, statement); if x \== "MOMENT" & x \== "DATE" then return ""; if self~clockType(e) \== "" then return self~clockType(e)
  if .TSqlText~isName(e) then return .TSqlLabel~from("", self~columnNamed(e, statement))~type
  p = e~pos("("); if p > 1 then do; f = e~left(p - 1)~strip; parts = .TSqlText~split(e~substr(p + 1, e~length - p - 1)); if f == "TSQLCAST" then return parts[2]~strip~strip("B", "'"); if f == "TSQLEOMONTH" | f == "DATEFROMPARTS" then return "DATE"; if f == "TIMEFROMPARTS" then return "TIME"
    if f == "DATEADD" then do; t = self~dateType(parts[3], statement); if t == "" then t = "DATETIME"; return t; end; if wordPos(f, "MIN MAX COALESCE NULLIF") > 0 then do k over parts; t = self~dateType(k, statement); if t \== "" then return t; end; end
  if x == "MOMENT" then return "DATETIME"; return ""
::method dated private
  use strict arg text
  if text~pos("'") = 0 & text~verify("<>=", "M") = 0 then return text; at = 1
  do forever                               /* a = b */
    m = .TSqlText~mask(text); p = m~verify("<>=", "M", at); if p = 0 then leave; q = p; do while q <= m~length; if pos(m~subChar(q), "<>=") = 0 then leave; q += 1; end; at = q; op = m~substr(p, q - p); z = p; if z > 1 then if m~subChar(z - 1) == "!" then z -= 1; s = self~atomBefore(m, z - 1); if s = 0 then iterate
    r = m~verify(" ", "N", q); if r = 0 then leave; if m~subChar(r) == "'" then e = m~pos("'", r + 1); else e = self~atomAfter(m, r); if e = 0 then iterate; left = text~substr(s, z - s)~strip; right = text~substr(r, e - r + 1); a = self~dateType(left, text); b = self~dateType(right, text); if a == "" & b == "" then iterate
    if op == "=" & m~word(1)~upper == "UPDATE" then do; w = .TSqlText~word(m~upper, "WHERE"); if w = 0 | w > p then iterate; end
    if a \== "" & right~left(1) == "'" & b == "" then right = self~dateLiteral(right, a); else if b \== "" & left~left(1) == "'" & a == "" then left = self~dateLiteral(left, b)
    else if a \== "" & b \== "" & a \== b then do; left = self~asMoment(left); right = self~asMoment(right); end; else iterate
    head = text~left(s - 1) || left text~substr(z, q - z) right; at = head~length + 1; text = head || text~substr(e + 1)
  end
  do w over .array~of("BETWEEN", "IN")
    at = 1; do forever
      m = .TSqlText~mask(text)~upper; p = self~wordAt(m, w, at); if p = 0 then leave; at = p + w~length; b = m~left(p - 1)~strip("T"); if b~word(max(1, b~words)) == "NOT" then b = b~left(b~length - 3)~strip("T"); s = self~atomBefore(m, b~length); if s = 0 then iterate; left = text~substr(s, b~length - s + 1)~strip; t = self~dateType(left, text); if t == "" then iterate
      if w == "IN" then do; o = m~verify(" ", "N", at); if o = 0 then iterate; if m~subChar(o) \== "(" then iterate; e = .TSqlText~closing(text, o); if e = 0 then iterate; inner = text~substr(o + 1, e - o - 1); if inner~strip~word(1) == "SELECT" then iterate; new = .array~new; do x over .TSqlText~split(inner); x = x~strip; if x~left(1) == "'" then x = self~dateLiteral(x, t); new~append(x); end; text = text~left(o) || new~makeString("L", ", ") || text~substr(e); iterate; end
      r = m~verify(" ", "N", at); if r = 0 then iterate; a = self~andBehind(m, r); if a = 0 then iterate; low = text~substr(r, a - r)~strip; h = m~verify(" ", "N", a + 3); if h = 0 then iterate; if m~subChar(h) == "'" then e = m~pos("'", h + 1); else e = self~atomAfter(m, h); if e = 0 then iterate; high = text~substr(h, e - h + 1)
      x = self~dateType(low, text); y = self~dateType(high, text); if x == "" & low~left(1) == "'" then do; low = self~dateLiteral(low, t); x = t; end; if y == "" & high~left(1) == "'" then do; high = self~dateLiteral(high, t); y = t; end
      if x \== t & x \== "" | y \== t & y \== "" then do; left = self~asMoment(left); low = self~asMoment(low); high = self~asMoment(high); end
      head = text~left(s - 1) || left; rest = text~substr(b~length + 1, p + w~length - b~length - 1); text = head || rest low "AND" high || text~substr(e + 1); at = head~length + rest~length + 1
    end
  end
  at = 1; do forever                       /* a constant is a literal again: the engine finds its rows faster */
    c = self~callOf(text, "TSQLCAST", at); if c == .nil then return text; at = c[1] + 1; x = c[3][1]~strip; if c[3]~items \= 3 then iterate; t = c[3][2]~strip~strip("B", "'"); if wordPos(self~sortOfType(t), "MOMENT DATE") = 0 | x~left(1) \== "'" then iterate; if .TSqlText~mask(x)~pos("'", 2) \= x~length then iterate
    behind = text~substr(c[2] + 1)~strip("L")~left(1); before = text~left(c[1] - 1)~strip("T")~right(1); if before == "" then iterate; if pos(before, "<>=") = 0 then iterate; if behind \== "" then if pos(behind, "<>=+-") > 0 then iterate
    text = text~left(c[1] - 1) || self~dateLiteral(x, t) || text~substr(c[2] + 1)
  end
::method dateLiteral private
  use strict arg literal, type
  return "'" || .TSqlFunctions~moment(literal~substr(2, literal~length - 2)~changeStr("''", "'"), type) || "'"
::method asMoment private
  use strict arg e
  if e~left(1) == "'" then return self~dateLiteral(e, "DATETIME2"); if e~left(9) == "TSQLCAST(" then do; l = .TSqlText~split(e~substr(10, e~length - 10)); if l~items = 3 then if l[1]~strip~left(1) == "'" then return self~dateLiteral("'" || .TSqlFunctions~moment(l[1]~strip~strip("B", "'"), l[2]~strip~strip("B", "'")) || "'", "DATETIME2"); end; return "TSQLCAST(" || e || ", 'DATETIME2', '')"

/* ---- texts without case and without the blanks at their end (v0.1-dev32) ----
   The engine compares so in =, <>, <, > and in IN with a column on its left.  BETWEEN, IN with something worked out on its left, CASE V WHEN 'B' and NULLIF went by the
   characters until v0.1-dev31: V BETWEEN 'A' AND 'B' did not find 'b'.  They are written out with = and < here. */
::method textual private
  use strict arg text
  m = .TSqlText~mask(text)~upper; if m~pos("NULLIF(") > 0 then do
    from = 1; do forever; c = self~callOf(text, "NULLIF", from); if c == .nil then leave; from = c[1] + 1; if c[3]~items = 2 then if self~isTextual(c[3][1], text) then do; text = text~left(c[1] - 1) || "TSQL" || text~substr(c[1]); from += 4; end; end; end
  if m~pos("CASE ") > 0 then text = self~simpleCases(text)
  do w over .array~of("BETWEEN", "IN")
    at = 1; do forever
      m = .TSqlText~mask(text)~upper; p = self~wordAt(m, w, at); if p = 0 then leave; at = p + w~length; b = m~left(p - 1)~strip("T"); not = b~word(max(1, b~words)) == "NOT"; if not then b = b~left(b~length - 3)~strip("T")
      s = self~operandBefore(m, b~length); if s = 0 then iterate; left = text~substr(s, b~length - s + 1)~strip; if w == "BETWEEN" then do
        a = self~andBehind(m, at); if a = 0 then iterate; low = text~substr(at, a - at)~strip; e = self~operandAfter(m, a + 3); if e = 0 then iterate; high = text~substr(a + 3, e - a - 2)~strip
        if \self~isTextual(left, text) then if \(low~left(1) == "'" & self~sortOf(left, text) == "") then iterate; if self~dateType(left, text) \== "" | self~clockType(left) \== "" then iterate
        if not then new = "(" || left "<" low "OR" left ">" high || ")"; else new = "(" || left ">=" low "AND" left "<=" high || ")"; text = text~left(s - 1) || new || text~substr(e + 1); at = s + left~length + 1; iterate; end
      if .TSqlText~isName(left) then iterate; if \self~isTextual(left, text) then iterate; o = m~verify(" ", "N", at); if o = 0 then iterate; if m~subChar(o) \== "(" then iterate; e = .TSqlText~closing(text, o); if e = 0 then iterate; inner = text~substr(o + 1, e - o - 1)
      if .TSqlText~mask(inner)~upper~word(1) == "SELECT" then do
        im = .TSqlText~mask(inner)~upper; f = .TSqlText~word(im, "FROM"); how = 7; if im~word(2) == "DISTINCT" then how = im~wordIndex(3); if f = 0 | .TSqlText~word(im, "UNION") + .TSqlText~word(im, "GROUP") + .TSqlText~word(im, "TOP") + .TSqlText~word(im, "ORDER") > 0 then iterate; item = inner~substr(how, f - how)~strip; if item~left(6) == "UPPER(" | item == "*" then iterate; q = .TSqlText~mask(item)~upper; if q~pos(" ") > 0 | self~callsIn(item) then iterate
        new = "UPPER(RTRIM(" || left || "))" copies("NOT ", not) || "IN (" || inner~left(how - 1) "UPPER(RTRIM(" || item || ")) " || inner~substr(f) || ")"; text = text~left(s - 1) || new || text~substr(e + 1); at = s + left~length + 20; iterate; end
      l = .array~new; do x over .TSqlText~split(inner); l~append(left word("= <>", 1 + not) x~strip); end; if not then new = "(" || l~makeString("L", " AND ") || ")"; else new = "(" || l~makeString("L", " OR ") || ")"; text = text~left(s - 1) || new || text~substr(e + 1); at = s + left~length + 1
    end
  end
  return text
::method isTextual private
  use strict arg e, statement
  e = e~strip; if self~kindOf(e, statement) == "TEXT" then return .true; return self~sortOf(e, statement) == "TEXT"
::method operandBefore private             /* a || b || c too */
  use strict arg m, e
  s = self~atomBefore(m, e); do while s > 1; b = m~left(s - 1)~strip("T"); if b~right(2) \== "||" then leave; z = self~atomBefore(m, b~length - 2); if z = 0 then leave; s = z; end; return s
::method operandAfter private
  use strict arg m, at
  do forever
    q = m~verify(" ", "N", at); if q = 0 then return 0; if m~subChar(q) == "'" then e = m~pos("'", q + 1); else e = self~atomAfter(m, q); if e = 0 then return 0; x = m~substr(e + 1)~strip("L"); if x == "" then return e
    if x~left(2) == "||" then do; at = m~pos("||", e + 1) + 2; iterate; end; if pos(x~left(1), "+-*/%") = 0 then return e; at = m~verify(" ", "N", e + 1) + 1
  end
::method simpleCases private               /* CASE V WHEN 'B' THEN ... -> CASE WHEN V = 'B' THEN ... */
  use strict arg text
  at = 1
  do forever
    m = .TSqlText~mask(text)~upper; p = self~wordAt(m, "CASE", at); if p = 0 then return text; at = p + 4; rest = m~substr(p + 4)~strip("L"); if rest~word(1) == "WHEN" then iterate
    w = self~wordAt(m, "WHEN", p + 4); if w = 0 then return text; v = text~substr(p + 4, w - p - 4)~strip; if \self~isTextual(v, text) then iterate; d = 1; i = p + 4; places = .array~new
    do while i <= m~length & d > 0; c = m~subChar(i); if \.TSqlText~nameChar(c) then do; i += 1; iterate; end; e = i; do while e <= m~length; if \.TSqlText~nameChar(m~subChar(e)) then leave; e += 1; end; x = m~substr(i, e - i); if x == "CASE" then d += 1; if x == "END" then d -= 1; if x == "WHEN" & d = 1 then places~append(e); i = e; end
    do k = places~items to 1 by -1; text = text~left(places[k] - 1) v "=" || text~substr(places[k]); end; text = text~left(p + 3) || " " || text~substr(w)
  end

/* TOP n PERCENT and TOP n WITH TIES: the query without TOP, and then the rows that are wanted (v0.1-dev32) */
::method topOf private
  expose rowCount
  use strict arg head, n, body, percent, ties, answers
  m = .TSqlText~mask(body)~upper; f = .TSqlText~word(m, "FROM"); if f = 0 then self~refuse("TOP with PERCENT or WITH TIES without FROM."); list = body~left(f - 1)~strip; items = .TSqlText~split(list); if .TSqlText~mask(list)~pos("@") > 0 & .TSqlText~mask(list)~pos("=") > 0 then self~refuse("TOP with PERCENT or WITH TIES that sets a variable.")
  more = .array~new; spots = .array~new
  if ties then do
    o = .TSqlText~word(m, "ORDER"); if o = 0 then self~fail(1062, 15, "The TOP N WITH TIES clause is not allowed without a corresponding ORDER BY clause.")
    do k over .TSqlText~split(body~substr(o)~subWord(3)); k = k~strip; if wordPos(k~word(k~words)~upper, "ASC DESC") > 0 then k = k~subWord(1, k~words - 1)~strip; if datatype(k, "W") then do; spots~append(k + 0); iterate; end
      hit = 0; if .TSqlText~mask(list)~pos("*") = 0 then do i = 1 to items~items while hit = 0; x = items[i]~strip; xm = .TSqlText~mask(x)~upper; a = self~lastAs(xm); label = ""; if a > 0 then do; label = x~substr(a + 4)~strip; x = x~left(a - 1)~strip; end; else do; a = self~bareAlias(x, .TSqlText~mask(x)); if a > 0 then do; label = x~substr(a)~strip; x = x~left(a - 1)~strip; end; end
        if k~upper == label~upper | k~space(0)~upper == x~space(0)~upper | (.TSqlText~isName(x) & label == "" & x~upper~substr(x~lastPos(".") + 1) == k~upper) then hit = i; end
      if hit = 0 then do; if head \== "SELECT" then self~fail(145, 15, "ORDER BY items must appear in the select list if SELECT DISTINCT is specified."); more~append(k "AS ZQTIE" || (more~items + 1)); hit = 0 - more~items; end; spots~append(hit); end
  end
  sink = .array~new; add = ""; if more~items > 0 then add = "," more~makeString("L", ", "); self~select(head list || add body~substr(f), sink); a = sink[sink~last]; if a~kind \== "ROWS" then do; do x over sink; answers~append(x); end; return; end
  rows = a~rows; columns = a~columns; width = columns~items - more~items; if percent then do; if n < 0 | n > 100 then self~fail(1031, 15, "Percent values must be between 0 and 100."); last = rows~items * n / 100; if last \= trunc(last) then last = trunc(last) + 1; last = last + 0; end; else last = min(n, rows~items)
  if ties & last > 0 then do while last < rows~items
    same = .true; do k over spots; if k < 0 then k = width - k; x = rows[last][k]; y = rows[last + 1][k]; if x == .nil | y == .nil then do; if x \== y then same = .false; iterate; end; if columns[k]~isText then do; if x~string~upper~strip("T") \== y~string~upper~strip("T") then same = .false; end; else if x \= y then same = .false; end
    if \same then leave; last += 1
  end
  out = .array~new; do i = 1 to last; out~append(rows[i]~section(1, width)); end; rowCount = out~items; answers~append(self~counted(.TSqlAnswer~table(columns~section(1, width), out)))

/* the AND of a BETWEEN, at its own level of parentheses */
::method andBehind private
  use strict arg m, at
  a = self~wordAt(m, "AND", at); do while a > 0; x = m~substr(at, a - at); if x~countStr("(") = x~countStr(")") then return a; if x~countStr("(") < x~countStr(")") then return 0; a = self~wordAt(m, "AND", a + 3); end; return 0

/* a & b, a | b, a ^ b, as strong as + and -, from the left (v0.1-dev29) */
::method bits private
  use strict arg text
  do forever
    m = .TSqlText~mask(text); p = 0; do until p = 0; p = m~verify("&|^", "M", p + 1); if p = 0 then leave; if m~subChar(p) == "|" & (m~subChar(p + 1) == "|" | m~substr(max(1, p - 1), 1) == "|") then iterate; leave; end; if p = 0 then return text
    ls = self~atomBefore(m, p - 1); if ls = 0 then self~fail(102, 15, "Incorrect syntax near '" || m~subChar(p) || "'.")
    do forever; b = m~left(ls - 1)~strip("T"); if b == "" then leave; if pos(b~right(1), "+-*") = 0 then leave; z = b~left(b~length - 1)~strip("T"); q = z~right(1); if q == "" then do; ls = b~length; leave; end; if \.TSqlText~nameChar(q) & q \== ")" & q \== "'" then do; ls = b~length; leave; end; if .TSqlText~nameChar(q) then if wordPos(z~translate(" ", "(,")~word(z~translate(" ", "(,")~words), "SELECT WHERE WHEN THEN ELSE AND OR BY ON") > 0 then do; ls = b~length; leave; end; ls = self~atomBefore(m, b~length - 1); end
    re = self~atomAfter(m, p + 1); if re = 0 then self~fail(102, 15, "Incorrect syntax near '" || m~subChar(p) || "'."); do forever; x = m~substr(re + 1)~strip("L"); if x~left(1) \== "*" then leave; re = self~atomAfter(m, m~pos("*", re + 1) + 1); end
    text = text~left(ls - 1) || word("TSQLAND TSQLOR TSQLXOR", pos(m~subChar(p), "&|^")) || "(" || text~substr(ls, p - ls)~strip || "," text~substr(p + 1, re - p)~strip || ")" || text~substr(re + 1)
  end

/* IIF(condition, a, b) is CASE WHEN condition THEN a ELSE b END. */
::method iif
  use arg text
  do forever
    masked = .TSqlText~mask(text)
    p = masked~pos("IIF(")
    if p = 0 then return text
    if p > 1 then if .TSqlText~nameChar(masked~subChar(p - 1)) then return text
    close = .TSqlText~closing(text, p + 3)
    parts = .TSqlText~split(text~substr(p + 4, close - p - 4))
    if parts~items \= 3 then self~fail(102, 15, "Incorrect syntax near 'IIF'.")
    text = text~left(p - 1) || "CASE WHEN" parts[1] "THEN" parts[2] "ELSE" parts[3] "END" || text~substr(close + 1)
  end

/* CAST(value AS type) is worked out by this package (TSQLCAST in TSqlFunctions): the engine casts to VARCHAR only. */
::method casts
  use arg text
  from = 1
  do forever
    masked = .TSqlText~mask(text)
    p = 0
    do forever
      q = masked~pos("CAST(", from)
      if q = 0 then leave
      before = " "
      if q > 1 then before = masked~subChar(q - 1)
      if \.TSqlText~nameChar(before) then do; p = q; leave; end
      if q > 4 then if masked~substr(q - 4, 4) == "TRY_" then if q = 5 then do; p = 1; leave; end; else if \.TSqlText~nameChar(masked~subChar(q - 5)) then do; p = q - 4; leave; end
      from = q + 1
    end
    if p = 0 then return text
    tried = masked~subChar(p) == "T"; word = 4 + 4 * tried
    close = .TSqlText~closing(text, p + word)
    if close = 0 then self~fail(102, 15, "Incorrect syntax near 'CAST'.")
    inner = text~substr(p + word + 1, close - p - word - 1)
    im = .TSqlText~mask(inner)
    a = 0; f = 1
    do forever
      x = .TSqlText~word(im, "AS", f)
      if x = 0 then leave
      a = x; f = x + 2
    end
    if a = 0 then self~fail(102, 15, "Incorrect syntax near 'CAST'.")
    type = inner~substr(a + 2)~space(0)
    arguments = ""
    if type~pos("(") > 0 then parse var type type "(" arguments ")"
    v = inner~left(a - 1)~strip; call = "TSQLCAST"; style = ""
    from3 = self~sortOf(self~casts(v), text); numbers = wordPos(from3, "INT DECIMAL FLOAT") > 0
    if from3 == "TEXT" & wordPos(type, "INT INTEGER BIGINT SMALLINT TINYINT") > 0 then arguments = "TEXT"                   /* '1.5' is no INT, and 1.5 is cut (v0.1-dev30) */
    else if numbers & wordPos(type, "VARCHAR NVARCHAR CHAR NCHAR") > 0 & datatype(arguments, "W") then arguments = arguments || "," || from3      /* a number too long for its text: *, or error 8115 */
    if tried then do; call = "TSQLTRY"; style = ", ''"; end
    else if wordPos(type, "VARCHAR NVARCHAR CHAR NCHAR") > 0 then if self~sortOf(self~casts(v), text) == "MOMENT" then do; call = "TSQLCONVERT"; style = ", 0"; end      /* May  6 2026  7:08AM (v0.1-dev29) */
    text = text~left(p - 1) || call || "(" || v || ", '" || type || "', '" || arguments || "'" || style || ")" || text~substr(close + 1)
    from = p + call~length
  end

/* WITH (NOLOCK) and its kin say nothing here. */
::method hints
  use arg text
  do forever
    masked = .TSqlText~mask(text)
    p = masked~pos(" WITH (")
    if p = 0 then return text
    close = masked~pos(")", p)
    inner = masked~substr(p + 7, close - p - 7)~translate(" ", ",")
    known = .true
    do w over inner~makeArray(" ")
      if wordPos(w, "NOLOCK READUNCOMMITTED READCOMMITTED ROWLOCK UPDLOCK HOLDLOCK TABLOCK TABLOCKX READPAST XLOCK PAGLOCK REPEATABLEREAD SERIALIZABLE") = 0 then known = .false
    end
    if \known then return text
    text = text~left(p - 1) || text~substr(close + 1)
  end

/* a + b (v0.1-dev17).  Two texts are joined; a text and a number are added, the text being read as a number, and one that
   is none is error 245.  Where the kind of one side cannot be told, a text on the other side joins, as it always did here. */
::method plus
  use arg text
  from = 1
  last = 0; chainStart = 0; chainKind = ""               /* a + b + c: what stands left of the second + is one value */
  do forever
    masked = .TSqlText~mask(text)
    p = masked~pos("+", from)
    if p = 0 then return text
    from = p + 1
    ls = self~atomBefore(masked, p - 1)
    rs = p + 1
    do while masked~subChar(rs) == " "; rs += 1; end
    if masked~subChar(rs) == "'" then re = masked~pos("'", rs + 1)
    else re = self~atomAfter(masked, rs)
    if ls = 0 | re = 0 then iterate
    a = masked~substr(ls, p - ls)~strip
    if a~right(1) == "E" & datatype(a~left(a~length - 1), "N") then iterate          /* 1.5E+3 */
    if ls = last then do; start = chainStart; left = chainKind; end
    else do
      start = ls
      before = masked~left(ls - 1)~strip("T")~right(1)
      if before \== "" & pos(before, "*/%-") > 0 then left = "NUMBER"
      else left = self~kindOf(text~substr(ls, p - ls), masked)
    end
    next = masked~substr(re + 1)~strip("L")~left(1)
    if next \== " " & pos(next, "*/%") > 0 then right = "NUMBER"
    else right = self~kindOf(text~substr(rs, re - rs + 1), masked)
    l = text~substr(start, p - start)~strip
    r = text~substr(rs, re - rs + 1)
    joiner = "+"
    select
      when left == "TEXT" & right == "INT" then do; l = "TSQLCAST(" || l || ", 'INT', '')"; kind = "INT"; end
      when left == "INT" & right == "TEXT" then do; r = "TSQLCAST(" || r || ", 'INT', '')"; kind = "INT"; end
      when left == "TEXT" & right == "NUMBER" then do; if start \= ls then l = "(" || l || ")"; kind = "NUMBER"; end
      when left == "NUMBER" & right == "TEXT" then kind = "NUMBER"
      when left == "TEXT" | right == "TEXT" then do; joiner = "||"; kind = "TEXT"; end
      when left == "" | right == "" then kind = ""
      when left == "INT" & right == "INT" then kind = "INT"
      otherwise kind = "NUMBER"
    end
    head = text~left(start - 1) || l joiner || " "
    last = head~length + 1
    chainStart = start; chainKind = kind
    text = head || r || text~substr(re + 1)
    from = last
    if r~left(9) == "TSQLCAST(" & right == "TEXT" then from = last + r~length
  end

/* TEXT, INT, NUMBER, or "" for what cannot be told: a date, a CASE, a function that is not in the lists. */
::method kindOf
  use arg atom, statement
  t = atom~strip
  if t~pos("||") > 0 then if .TSqlText~split(t, "|")~items > 1 then return "TEXT"      /* a || b (v0.1-dev31) */
  if t~left(1) == "-" then t = t~substr(2)~strip
  if t~left(1) == "'" then return "TEXT"
  if datatype(t, "N") then do
    if verify(t, "0123456789") = 0 then return "INT"
    return "NUMBER"
  end
  p = t~pos("(")
  if p = 1 then return self~kindOfSum(t~substr(2, t~length - 2), statement)
  if p > 1 then do
    f = t~left(p - 1)~strip~upper
    parts = .TSqlText~split(t~substr(p + 1, t~length - p - 1))
    select
      when wordPos(f, "TSQLSUBSTRING TSQLLEFT TSQLRIGHT TSQLUPPER TSQLLOWER TSQLREVERSE TSQLREPLACE TSQLSTUFF TSQLNCHAR FORMAT QUOTENAME TRANSLATE SOUNDEX STRING_ESCAPE PARSENAME UPPER LOWER LTRIM RTRIM TRIM SUBSTR SUBSTRING REPLACE LEFT RIGHT CONCAT TSQLCONCAT TSQLCONCATWS DATENAME REPLICATE SPACE STR REVERSE STUFF CHAR NCHAR") > 0 then return "TEXT"
      when f == "TSQLCAST" & parts~items >= 3 then return self~kindOfType(parts[parts~items - 1]~strip~strip("B", "'"))
      when (f == "TSQLCONVERT" | f == "TSQLTRY") & parts~items >= 4 then return self~kindOfType(parts[parts~items - 2]~strip~strip("B", "'"))
      when wordPos(f, "TSQLWHOLE TSQLLEN TSQLDATALENGTH TSQLCHARINDEX UNICODE PATINDEX ISDATE DIFFERENCE TSQLAND TSQLOR TSQLXOR LEN LENGTH DATALENGTH CHARINDEX YEAR MONTH DAY DATEPART DATEDIFF ASCII ISNUMERIC COUNT SIGN") > 0 then return "INT"
      when wordPos(f, "TSQLDIV TSQLDIVN TSQLDIVF TSQLMOD ABS ROUND TSQLROUND TSQLPOWER FLOOR CEILING POWER SQRT EXP LOG LOG10 PI SQUARE") > 0 then return "NUMBER"
      when wordPos(f, "COALESCE ISNULL NULLIF TSQLNULLIF MIN MAX") > 0 then return self~kindOf(parts[1], statement)
      when f == "SUM" | f == "AVG" then return "NUMBER"
      when f == "STRING_AGG" then return "TEXT"
      otherwise return ""
    end
  end
  col = self~columnNamed(t, statement)
  if col == .nil then return ""
  return self~kindOfType(.TSqlLabel~from("", col)~type)

::method kindOfType
  use arg type
  select
    when wordPos(type, "CHAR VARCHAR NCHAR NVARCHAR") > 0 then return "TEXT"
    when wordPos(type, "INT BIGINT SMALLINT TINYINT BIT") > 0 then return "INT"
    when wordPos(type, "DECIMAL NUMERIC MONEY SMALLMONEY FLOAT REAL") > 0 then return "NUMBER"
    otherwise return ""
  end

/* What stands in parentheses. */
::method kindOfSum
  use arg inner, statement
  masked = .TSqlText~mask(inner)
  if masked~word(1)~upper == "SELECT" then return ""
  depth = 0
  do i = 1 to masked~length
    c = masked~subChar(i)
    if c == "(" then depth += 1
    else if c == ")" then depth -= 1
    else if depth = 0 then do
      if pos(c, "*/%") > 0 then return "NUMBER"
      if pos(c, "<>=,") > 0 then return ""
      if c == "-" then if masked~left(i - 1) \= "" then return "NUMBER"
    end
  end
  kinds = .array~new
  do part over .TSqlText~split(inner, "+")
    do piece over .TSqlText~split(part, "|"); if piece \= "" then kinds~append(self~kindOf(piece, statement)); end
  end
  if kinds~items = 0 then return ""
  kind = kinds[1]
  do i = 2 to kinds~items
    k = kinds[i]
    select
      when kind == k then nop
      when kind == "" | k == "" then if kind == "TEXT" | k == "TEXT" then kind = "TEXT"; else kind = ""
      when kind == "NUMBER" | k == "NUMBER" then kind = "NUMBER"
      otherwise kind = "INT"
    end
  end
  return kind

/* The column of this name: of the tables that the statement at work reads, or of a table that this text names. */
::method columnNamed
  expose scope
  use arg name, statement
  if scope \== .nil then do
    col = self~columnOrNil(name, scope)
    if col \== .nil then return col
  end
  bare = name~substr(name~lastPos(".") + 1)
  c = self~catalog
  do key over c
    if .TSqlText~word(statement, key) > 0 | statement~pos(" " || key || " ") > 0 | statement~pos("." || key) > 0 then do
      col = c[key]~column(bare)
      if col \== .nil then return col
    end
  end
  return .nil

::method lastName
  use arg text
  s = text~length
  do while s >= 1
    if \.TSqlText~nameChar(text~subChar(s)) & text~subChar(s) \== "." then leave
    s -= 1
  end
  return text~substr(s + 1)

::method firstName
  use arg text
  e = verify(text, "ABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789_#$.", "N")
  if e = 0 then return text
  if text~subChar(e) == "(" then return ""
  return text~left(e - 1)

/* Is there a + - * / outside of the calls of this clause? */
::method signsBeside
  use arg text
  masked = .TSqlText~mask(text)
  do until p = 0                                         /* the calls go, from the inside out */
    p = 0; q = masked~pos(")")
    if q > 0 then do
      p = masked~left(q)~lastPos("(")
      if p > 0 then do
        inner = masked~substr(p + 1, q - p - 1)
        name = ""; if p > 1 then name = self~lastName(masked~left(p - 1))
        keep = ""
        if name~left(7) == "TSQLDIV" | name == "TSQLMOD" then keep = " + "
        else if \.TSqlText~nameChar(masked~subChar(max(1, p - 1))) then keep = inner
        masked = masked~left(p - 1) || keep || masked~substr(q + 1)
      end
    end
  end
  bare = masked~space(0)~changeStr("=-", "=")~changeStr(">-", ">")~changeStr("<-", "<")
  return bare~verify("+-*", "M") > 0

/* SUM(a) * 2 + 1: the engine takes no parentheses around a sum, and without them its order is wrong.  So the sums are asked
   for alone and the rest is worked out afterwards.  Gives the pieces between the sums and the sums; .nil when the engine
   can do it, which is with one sign at most. */
::method sumsApart
  use arg text, sources = .nil, terms = (.array~new)
  masked = .TSqlText~mask(text)
  pieces = .array~new; sums = .array~new
  start = 1; i = 1
  do forever
    at = 0
    do f over .array~of("SUM", "COUNT", "AVG", "MIN", "MAX")
      p = masked~pos(f || "(", i)
      do while p > 1
        if \.TSqlText~nameChar(masked~subChar(p - 1)) then leave
        p = masked~pos(f || "(", p + 1)
      end
      if p > 0 then if at = 0 | p < at then at = p
    end
    if at = 0 then leave
    close = .TSqlText~closing(text, masked~pos("(", at))
    if close = 0 then return .nil
    pieces~append(text~substr(start, at - start)); sums~append(text~substr(at, close - at + 1))
    start = close + 1; i = start
  end
  if sums~items = 0 then return .nil
  pieces~append(text~substr(start))
  rest = .TSqlText~mask(pieces~makeString("L", " "))
  /* a column beside a sum, SUM(N) + Id: the engine took it for NULL, without a word.  It is asked for alone too (v0.1-dev18) */
  if rest~pos("SELECT ") = 0 then if self~namesOutside(rest, sources)~items > 0 then do
    wanted = .array~new; between = .array~new; open = ""; plain = ""
    do t over terms; plain = plain self~bareName(t); end
    do k = 1 to pieces~items
      do forever
        n = self~namesOutside(pieces[k], sources)
        if n~items = 0 then leave
        between~append(open || pieces[k]~left(n[1][2] - 1)); if wordPos(self~bareName(n[1][1]), plain) > 0 then wanted~append("MIN(" || n[1][1] || ")"); else wanted~append(n[1][1])
        pieces[k] = pieces[k]~substr(n[1][2] + n[1][1]~length)
      end
      if k < pieces~items then do; between~append(pieces[k]); wanted~append(sums[k]); end
      else between~append(pieces[k])
    end
    return .array~of(between, wanted)
  end
  signs = 0
  do c over .array~of("+", "-", "*", "||", "TSQLDIV", "TSQLMOD("); signs += rest~countStr(c); end
  if self~callsIn(rest) | .TSqlText~word(rest, "CASE") > 0 then signs = 2          /* CAST(SUM(N) AS FLOAT), DATEDIFF(day, MIN(D), MAX(D)), CASE WHEN SUM(N) > 5 (v0.1-dev18) */
  if signs < 2 | rest~pos("SELECT ") > 0 then return .nil
  return .array~of(pieces, sums)

/* does this piece of SQL call a function? */
::method callsIn
  use arg text
  masked = .TSqlText~mask(text)~upper; p = masked~pos("(")
  do while p > 0
    if p > 1 then if .TSqlText~nameChar(masked~subChar(p - 1)) then if wordPos(self~lastName(masked~left(p - 1)), "IN AND OR NOT THEN ELSE WHEN AS DECIMAL VARCHAR CHAR") = 0 then return .true
    p = masked~pos("(", p + 1)
  end
  return .false

/* the terms of GROUP BY */
::method groupTerms
  use arg tail
  masked = .TSqlText~mask(tail)~upper
  g = .TSqlText~word(masked, "GROUP")
  if g = 0 then return .array~new
  stop = masked~length + 1
  do w over .array~of("HAVING", "ORDER", "OFFSET", "FETCH")
    p = .TSqlText~word(masked, w, g)
    if p > 0 & p < stop then stop = p
  end
  out = .array~new
  do t over .TSqlText~split(tail~substr(g, stop - g)~subWord(3)); out~append(self~ground(t~strip)); end
  return out

/* In a query with GROUP BY, an item that is worked out from its columns alone (v0.1-dev18).  The engine gave the text of CASE back
   as the answer, and refused YEAR(D).  The columns are asked for and the rest is worked out here.  YEAR(D) with GROUP BY YEAR(D) is
   the same for every row of its group, so it is worked out from MIN(D). */
::method groupedApart
  use arg text, sources, terms
  if terms~items = 0 | sources == .nil | .TSqlText~isName(text) | .TSqlText~mask(text)~upper~pos("SELECT ") > 0 then return .nil
  if self~withoutSums(text) \== text then return .nil       /* COUNT(Id) is of the whole group, never of one value (wrong in v0.1-dev18) */
  names = self~namesOutside(text, sources)
  if names~items = 0 then return .nil
  plain = ""; same = .false
  do t over terms
    t = t~strip~upper; plain = plain t~substr(t~lastPos(".") + 1)
    if t == text~strip~upper then same = .true
  end
  one = self~bareName(names[1][1]); all = .true; single = .true
  do n over names
    name = self~bareName(n[1])
    if name \== one then single = .false
    if wordPos(name, plain) = 0 then all = .false
  end
  if \all & \(same & single) then return .nil
  pieces = .array~new; wanted = .array~new; from = 1
  do n over names
    pieces~append(text~substr(from, n[2] - from)); from = n[2] + n[1]~length
    wanted~append("MIN(" || n[1] || ")")
  end
  pieces~append(text~substr(from))
  return .array~of(pieces, wanted)

::method bareName
  use arg name
  return name~substr(name~lastPos(".") + 1)~upper

/* The names of columns in a piece of SQL: .Array of .Array(name, its place).  Not functions, words of SQL, numbers and quoted texts. */
::method namesOutside
  use arg text, sources = .nil
  masked = .TSqlText~mask(text)~upper; out = .array~new; i = 1
  do while i <= masked~length
    c = masked~subChar(i)
    if c == "'" then do; i = masked~pos("'", i + 1); if i = 0 then leave; i += 1; iterate; end
    if \.TSqlText~nameChar(c) then do; i += 1; iterate; end
    e = i
    do while e <= masked~length
      if \.TSqlText~nameChar(masked~subChar(e)) & masked~subChar(e) \== "." then leave
      e += 1
    end
    w = masked~substr(i, e - i)
    call = masked~substr(e)~strip("L")~left(1) == "("
    if \call & pos(w~left(1), "0123456789") = 0 & wordPos(w, "AND OR NOT NULL IS IN LIKE BETWEEN ESCAPE AS CASE WHEN THEN ELSE END VARCHAR CHAR INTEGER DECIMAL TRUE FALSE DISTINCT CURRENT DATE TIME TIMESTAMP DOUBLE FLOAT REAL BIGINT SMALLINT DECFLOAT") = 0 then do
      if sources == .nil then known = .true; else known = self~columnOrNil(w, sources) \== .nil
      if known then out~append(.array~of(text~substr(i, e - i), i))
    end
    i = e
  end
  return out

/* text without its SUM(...), COUNT(...), AVG, MIN and MAX */
::method withoutSums
  use arg text
  do f over .array~of("SUM", "COUNT", "AVG", "MIN", "MAX")
    from = 1
    do forever
      masked = .TSqlText~mask(text)~upper
      p = masked~pos(f || "(", from)
      if p = 0 then leave
      if p > 1 then if .TSqlText~nameChar(masked~subChar(p - 1)) then do; from = p + 1; iterate; end
      close = .TSqlText~closing(text, p + f~length)
      if close = 0 then return text
      text = text~left(p - 1) || "0" || text~substr(close + 1)
    end
  end
  return text

/* HAVING (v0.1-dev18).  A condition without a sum goes to WHERE, where it means the same, since its columns are those of GROUP BY;
   the engine gave no row for HAVING Id = 1, without a word.  Arithmetic on sums is the engine's from NoSQLServer v0.94-dev20. */
::method havingFor
  use arg tail, h
  masked = .TSqlText~mask(tail)~upper
  stop = masked~length + 1
  do w over .array~of("ORDER", "OFFSET", "FETCH")
    p = .TSqlText~word(masked, w, h)
    if p > 0 & p < stop then stop = p
  end
  having = tail~substr(h + 6, stop - h - 6)~strip
  rest = tail~substr(stop)
  m = .TSqlText~mask(having)~upper
  if m~pos("SELECT") > 0 then do
    if self~signsBeside(having) then self~refuse("arithmetic in HAVING (" || having || "). Put the plain sum on one side and a number on the other.")
    return tail
  end
  g = .TSqlText~word(masked, "GROUP")
  grouped = ""; worked = .array~new
  if g > 0 then do t over .TSqlText~split(tail~substr(g, h - g)~subWord(3))
    t = t~strip~upper
    if t~verify("(+-*/", "M") > 0 then worked~append(t); else grouped = grouped t~substr(t~lastPos(".") + 1)
  end
  pieces = .array~new
  if .TSqlText~word(m, "OR") > 0 | .TSqlText~word(m, "BETWEEN") > 0 then pieces~append(having)
  else do
    left = having
    do forever
      p = .TSqlText~word(.TSqlText~mask(left)~upper, "AND")
      if p = 0 then leave
      pieces~append(left~left(p - 1)~strip); left = left~substr(p + 3)~strip
    end
    pieces~append(left)
  end
  stays = .array~new; goes = .array~new
  do c over pieces
    bare = self~withoutSums(c); names = self~namesOutside(bare)
    left = bare
    do t over worked; left = left~caselessChangeStr(t, "0"); end        /* GROUP BY YEAR(D) HAVING YEAR(D) = 2026 */
    do n over self~namesOutside(left)
      name = n[1]~upper; name = name~substr(name~lastPos(".") + 1)
      if wordPos(name, grouped) = 0 then self~fail(8121, 16, "Column '" || n[1] || "' is invalid in the HAVING clause because it is not contained in either an aggregate function or the GROUP BY clause.")
    end
    if bare == c then do; if names~items > 0 then goes~append("(" || c || ")"); else stays~append(c); iterate; end
    if names~items > 0 then return .nil                     /* worked out here: groupsHere */
    if self~signsBeside(c) then if .TSqlText~mask(c)~upper~pos("TSQLDIV") + .TSqlText~mask(c)~upper~pos("TSQLMOD(") > 0 | \self~engineOrders then return .nil
    stays~append(c)
  end
  head = tail~left(h - 1)
  if goes~items > 0 then do
    w = .TSqlText~word(masked, "WHERE"); by = tail~substr(g, h - g); head = tail~left(g - 1)~strip("T"); more = goes~makeString("L", " AND ")
    if w > 0 & w < g then head = tail~left(w + 4) "(" || head~substr(w + 5)~strip || ") AND" more by
    else head = head "WHERE" more by
  end
  if stays~items = 0 then return head || rest
  return head "HAVING" stays~makeString("L", " AND ") rest

::method engineOrders                      /* NoSQLServer v0.94-dev20 or later? */
  build = .context~package~findClass("NoSQLServerBuild")
  if build == .nil then return .false
  parse value build~release with major "." minor "-dev" n
  if \minor~datatype("W") then return .false
  if major > 0 | minor > 94 then return .true
  return minor = 94 & n~datatype("W") & n >= 20

::method sumsTogether
  use arg apart, i, values
  pieces = apart[1]
  text = pieces[1]
  do k = 1 to apart[2]~items
    name = "C" || i
    if i~left(1) == "S" then name = i || "X" || k
    else if k > 1 then name = "G" || i || "X" || k
    v = values[name]
    next = pieces[k + 1]
    if next~strip("L")~upper~abbrev("IS ") then do         /* SUM(N) IS NULL: the engine asks for a column there */
      parse upper var next . w1 w2 .
      no = w1 == "NOT"; if no then drop = 3; else drop = 2
      if word(w1 w2, drop - 1)~left(4) == "NULL" then do
        if (v == .nil) \== no then v = "1 = 1"; else v = "1 = 0"
        text ||= v || " " || next~substr(next~upper~pos("NULL") + 4); iterate
      end
    end
    if v == .nil then do
      if \self~callsIn(pieces~makeString("L", "")) & .TSqlText~word(.TSqlText~mask(pieces~makeString("L", " "))~upper, "CASE") = 0 then return .nil
      v = "NULL"
    end
    else if \datatype(v, "N") then v = .TSqlText~literal(v)
    else if v < 0 then v = "(0 -" abs(v) || ")"
    text ||= v || pieces[k + 1]
  end
  return self~value(text)

/* The order of arithmetic, written out in parentheses: 2 * a + 1 - b becomes ((2 * a) + 1) - b (v0.1-dev17).
   NoSQLServer v0.94-dev19 works out a sum in a SELECT list and in the SET of an UPDATE without * before +, and from the
   right: 2 * 3 + 1 gave 8 and 10 - 3 - 1 gave 8.  In WHERE it is right; there the parentheses do no harm. */
::method grouped
  use arg text
  if text~verify("+-*|", "M") = 0 then return text
  do round = 1 to 2
    signs = "*"; if round = 2 then signs = "+-|"
    from = 1
    do forever
      masked = .TSqlText~mask(text)
      p = masked~verify(signs, "M", from)
      if p = 0 then leave
      width = 1; if masked~subChar(p) == "|" then width = 2
      from = p + width
      ls = self~atomBefore(masked, p - 1)
      if ls = 0 then iterate
      a = masked~substr(ls, p - ls)~strip
      if wordPos(a, "SELECT DISTINCT WHERE AND OR NOT WHEN THEN ELSE CASE END SET BY ON IN LIKE BETWEEN HAVING VALUES LIMIT FIRST NEXT ALL") > 0 then iterate      /* a sign, no sum */
      if a~right(1) == "E" & datatype(a~left(a~length - 1), "N") then iterate        /* 1.5E-3 */
      rs = p + width
      do while masked~subChar(rs) == " "; rs += 1; end
      if masked~subChar(rs) == "'" then re = masked~pos("'", rs + 1)
      else re = self~atomAfter(masked, rs)
      if re = 0 then iterate
      if masked~substr(rs, re - rs + 1)~strip == "CASE" then iterate
      before = masked~left(ls - 1)~strip("T")~right(1)
      after = masked~substr(re + 1)~strip("L")~left(1)
      alone = .true
      if before \== "" then if pos(before, "+-*|") > 0 then alone = .false
      if after \== " " then if pos(after, "+-*|") > 0 then alone = .false
      if alone then iterate
      if round = 2 & (after == " " | pos(after, "+-*|") = 0) then iterate            /* the last sum of a chain needs none */
      text = text~left(ls - 1) || "(" || text~substr(ls, re - ls + 1) || ")" || text~substr(re + 1)
      from = re + 3
    end
  end
  return text

/* is this place in a WHERE or an ON? */
::method clauseAt
  use arg masked, place
  clause = .array~of("SELECT"); cases = .array~new; depth = 1; i = 1
  do while i < place
    c = masked~subChar(i)
    if c == "(" then do; depth += 1; clause[depth] = clause[depth - 1]; end
    else if c == ")" then depth = max(1, depth - 1)
    else if .TSqlText~nameChar(c) then do
      e = i; do while e <= masked~length; if \.TSqlText~nameChar(masked~subChar(e)) then leave; e += 1; end
      w = masked~substr(i, e - i); if wordPos(w, "SELECT WHERE ON HAVING SET GROUP ORDER FROM JOIN") > 0 then clause[depth] = w
      else if w == "CASE" then do; cases~append(clause[depth]); clause[depth] = w; end
      else if w == "WHEN" then clause[depth] = "WHERE"
      else if (w == "THEN" | w == "ELSE" | w == "END") & cases~items > 0 then do; clause[depth] = w; if w == "END" then do; clause[depth] = cases~lastItem; ignore = cases~delete(cases~last); end; end
      i = e; iterate
    end
    i += 1
  end
  return wordPos(clause[depth], "WHERE ON") > 0

/* a CROSS JOIN b is a JOIN b ON 1 = 1 for the engine (v0.1-dev20) */
/* FROM A P, A Q WHERE P.ID = Q.ID: for two tables behind a comma that are the same one, NoSQLServer up to v0.94-dev20 takes the columns of both for
   those of one of them, and gives wrong rows without an error.  With JOIN ... ON 1 = 1 it is right. */
::method commaJoins
  use arg text
  do once = 1 to 1                         /* in a subquery the database does it right */
    masked = .TSqlText~mask(text)~upper; f = .TSqlText~word(masked, "FROM"); if f = 0 then return text
    depth = 0; ends = .array~new; open = f + 4; i = f + 4; names = .array~new; twice = .false
    do while i <= masked~length + 1
      c = masked~substr(i, 1); if c == "(" then depth += 1; if c == ")" then do; depth -= 1; if depth < 0 then leave; end
      if depth = 0 & (c == "," | .TSqlText~nameChar(c)) then do
        if c == "," then do; ends~append(i); i += 1; iterate; end
        e = i; do while .TSqlText~nameChar(masked~substr(e, 1)) | masked~substr(e, 1) == "." | masked~substr(e, 1) == "/"; e += 1; end; w = masked~substr(i, e - i); if wordPos(w, "WHERE GROUP ORDER HAVING UNION EXCEPT INTERSECT OFFSET FETCH LIMIT SET FOR OPTIMIZE") > 0 then leave
        before = masked~substr(f + 4, i - f - 4)~strip; if before == "" | before~right(1) == "," | before~word(max(1, before~words)) == "JOIN" then do; w = w~substr(max(w~lastPos("."), w~lastPos("/")) + 1); if names~hasItem(w) then twice = .true; names~append(w); end; i = e; iterate
      end
      i += 1
    end
    if \twice | ends~items = 0 then iterate; ends~append(min(i, text~length + 1))
    do k = ends~items - 1 to 1 by -1         /* A P, A Q -> A P JOIN A Q ON 1 = 1 */
      one = text~substr(ends[k] + 1, ends[k + 1] - ends[k] - 1); m = masked~substr(ends[k] + 1, one~length); j = one~length + 1; do w over .array~of("JOIN", "INNER", "LEFT", "RIGHT", "FULL", "CROSS"); x = .TSqlText~word(m, w); if x > 0 & x < j then j = x; end
      text = text~left(ends[k] - 1) "JOIN" one~left(j - 1)~strip "ON 1 = 1" one~substr(j) || text~substr(ends[k + 1])
    end
  end
  return text

::method crossJoins
  use arg tail
  do forever
    masked = .TSqlText~mask(tail)~upper; p = .TSqlText~word(masked, "CROSS")
    if p = 0 then return tail
    after = tail~substr(p + 5)~strip("L")
    if after~word(1)~upper \== "JOIN" then self~refuse("CROSS" after~word(1) || ".")
    q = tail~length - after~length + 5; stop = tail~length + 1
    do w over .array~of("JOIN", "INNER", "LEFT", "RIGHT", "FULL", "CROSS", "WHERE", "GROUP", "ORDER", "HAVING", "OFFSET")
      x = .TSqlText~word(masked, w, q); if x > 0 & x < stop then stop = x
    end
    x = masked~pos(",", q); if x > 0 & x < stop then self~refuse("CROSS JOIN beside a comma.")
    tail = tail~left(p - 1) || "JOIN" tail~substr(q, stop - q)~strip "ON 1 = 1" tail~substr(stop)
  end

/* COALESCE and NULLIF in WHERE and ON: the engine has them in a list of SELECT only, so there they are functions of this package (v0.1-dev20) */
::method whereFunctions
  use arg text
  masked = .TSqlText~mask(text)~upper
  p = masked~pos(" IS ")                                  /* f(x) IS NULL: the engine asks for a column there */
  do while p > 0
    tell = masked~substr(p + 4)~strip("L"); no = tell~word(1) == "NOT"; if no then tell = tell~substr(4)~strip("L")
    b = masked~left(p)~strip("T")
    if tell~left(4) == "NULL" & b~right(1) == ")" & \.TSqlText~nameChar((tell || " ")~subChar(5)) then do
      s = self~atomBefore(masked, b~length); stop = masked~length - tell~length + 5
      if s > 0 & self~clauseAt(masked, s) then do
        text = text~left(s - 1) || "TSQLISNULL(" || text~substr(s, b~length - s + 1) || ") =" (\no) || text~substr(stop); masked = .TSqlText~mask(text)~upper
      end
    end
    p = masked~pos(" IS ", p + 1)
  end
  if masked~pos("COALESCE(") + masked~pos("NULLIF(") = 0 then return text
  clause = .array~of("SELECT"); cases = .array~new; depth = 1; i = 1; out = .MutableBuffer~new
  do while i <= masked~length
    c = masked~subChar(i)
    if c == "(" then do; depth += 1; clause[depth] = clause[depth - 1]; end
    else if c == ")" then depth = max(1, depth - 1)
    else if .TSqlText~nameChar(c) then do
      e = i; do while e <= masked~length; if \.TSqlText~nameChar(masked~subChar(e)) then leave; e += 1; end
      w = masked~substr(i, e - i); new = text~substr(i, e - i)
      if wordPos(w, "SELECT WHERE ON HAVING SET GROUP ORDER FROM JOIN") > 0 then clause[depth] = w
      else if w == "CASE" then cases~append(clause[depth])                 /* the condition behind WHEN is one, too (v0.1-dev24) */
      else if w == "WHEN" then clause[depth] = "WHERE"
      else if (w == "THEN" | w == "ELSE" | w == "END") & cases~items > 0 then do; clause[depth] = cases~lastItem; if w == "END" then ignore = cases~delete(cases~last); end
      else if wordPos(w, "COALESCE NULLIF") > 0 & masked~subChar(e) == "(" & wordPos(clause[depth], "WHERE ON") > 0 then new = "TSQL" || w
      out~append(new); i = e; iterate
    end
    out~append(text~subChar(i)); i += 1
  end
  return out~string

/* CASE ... END beside a sign gets parentheses, so that it is one operand (v0.1-dev19): M + N * CASE ... END was (M + N) * CASE. */
::method caseAtoms
  use arg text
  from = 1
  do forever
    masked = .TSqlText~mask(text)~upper
    s = self~wordAt(masked, "CASE", from)
    if s = 0 then return text
    from = s + 4; depth = 1; i = from; e = 0
    do while e = 0
      c = self~wordAt(masked, "CASE", i); x = self~wordAt(masked, "END", i)
      if x = 0 then return text                              /* not closed: the engine says so */
      if c > 0 & c < x then do; depth += 1; i = c + 4; iterate; end
      depth -= 1; i = x + 3; if depth = 0 then e = x + 2
    end
    before = masked~left(s - 1)~strip("T")~right(1); after = masked~substr(e + 1)~strip("L")~left(1)
    if pos(before, "+-*/%|") = 0 | before == "" then if pos(after, "+-*/%|") = 0 then iterate
    text = text~left(s - 1) || "(" || text~substr(s, e - s + 1) || ")" || text~substr(e + 1); from = s + 5
  end

/* where a word stands, in parentheses or not; 0: nowhere */
::method wordAt
  use arg masked, word, from
  p = masked~pos(word, from)
  do while p > 0
    good = .true; if p > 1 then if .TSqlText~nameChar(masked~subChar(p - 1)) then good = .false
    if good then if p + word~length > masked~length then return p; else if \.TSqlText~nameChar(masked~subChar(p + word~length)) then return p
    p = masked~pos(word, p + 1)
  end
  return 0

/* a / b and a % b are worked out by this package, from the left: two whole numbers give a whole number, and a zero below is error 8134.
   What stands before the sign, joined by *, goes as a whole: 3 * 5 / 2 is 7, 6 * 7 % 4 is 2 (v0.1-dev29).  TSQLDIVN is for DECIMAL and MONEY, TSQLDIVF for FLOAT: whole values are not cut there. */
::method divide
  use arg text
  do forever
    masked = .TSqlText~mask(text)
    p = masked~verify("/%", "M")
    if p = 0 then return text
    ls = self~atomBefore(masked, p - 1)
    do forever                                           /* a chain of * to the left */
      before = masked~left(max(0, ls - 1))~strip("T")
      if before~right(1) \== "*" then leave
      ls = self~atomBefore(masked, before~length - 1)
    end
    re = self~atomAfter(masked, p + 1); what = "a division"; if masked~subChar(p) == "%" then what = "%"
    if ls = 0 | re = 0 then self~refuse(what "whose two sides this server cannot find.")
    l = text~substr(ls, p - ls)~strip; r = text~substr(p + 1, re - p)~strip; call = "TSQLMOD"
    if what \== "%" then select case self~most(.array~of(l, r), text); when "FLOAT" then call = "TSQLDIVF"; when "DECIMAL" then call = "TSQLDIVN"; otherwise call = "TSQLDIV"; end
    text = text~left(ls - 1) || call || "(" || l || "," r || ")" || text~substr(re + 1)
  end

/* Where the operand begins that ends at or before a position: a name, a number, a call, a group in parentheses. */
::method atomBefore
  use arg masked, end
  do while end >= 1
    if masked~subChar(end) \== " " then leave
    end -= 1
  end
  if end < 1 then return 0
  s = end
  c = masked~subChar(s)
  if c == ")" then do
    depth = 0
    do while s >= 1
      ch = masked~subChar(s)
      if ch == ")" then depth += 1
      else if ch == "(" then do; depth -= 1; if depth = 0 then leave; end
      s -= 1
    end
    if s < 1 then return 0
    do while s > 1
      if \.TSqlText~nameChar(masked~subChar(s - 1)) then leave
      s -= 1
    end
    return s
  end
  if c == "'" then do
    s -= 1
    do while s >= 1
      if masked~subChar(s) == "'" then leave
      s -= 1
    end
    return s
  end
  do while s >= 1
    ch = masked~subChar(s)
    if \.TSqlText~nameChar(ch) & ch \== "." then leave
    s -= 1
  end
  if s = end then return 0
  return s + 1

::method atomAfter
  use arg masked, start
  n = masked~length
  do while start <= n
    if masked~subChar(start) \== " " then leave
    start += 1
  end
  if start > n then return 0
  e = start
  if masked~subChar(e) == "-" then e += 1
  do while e <= n
    ch = masked~subChar(e)
    if \.TSqlText~nameChar(ch) & ch \== "." then leave
    e += 1
  end
  if e <= n then if masked~subChar(e) == "(" then do
    depth = 0
    do while e <= n
      ch = masked~subChar(e)
      if ch == "(" then depth += 1
      else if ch == ")" then do; depth -= 1; if depth = 0 then return e; end
      e += 1
    end
    return 0
  end
  if e = start then return 0
  return e - 1

/* The value of one expression. */
::method value
  use arg expression
  g = self~ground(expression~strip)
  if g~left(1) == "'" & .TSqlText~mask(g)~pos("'", 2) = g~length then return g~substr(2, g~length - 2)~changeStr("''", "'")
  if datatype(g, "N") then return g
  if g == "NULL" then return .nil
  r = self~db~execute("SELECT" g "AS C1 FROM SYSIBM.SYSDUMMY1")
  if r~status \== .Error~SUCCESS then self~engineFault(r, expression)
  if r~rows~items = 0 then return .nil
  return r~rows[1]~values["C1"]

/* ---- SET, DECLARE, USE, IF, EXEC ---- */
::method set
  expose noCount variables identityInsert
  use arg statement, answers
  rest = statement~substr(4)~strip
  if rest~left(1) == "@" then do
    parse var rest name "=" expression
    name = name~strip~upper; sign = name~right(1)
    if pos(sign, "+-*/%") > 0 then do; name = name~left(name~length - 1)~strip; expression = name sign "(" || expression~strip || ")"; end      /* SET @i += 1 (v0.1-dev24) */
    if \variables~hasIndex(name) then self~fail(137, 15, 'Must declare the scalar variable "' || name~lower || '".')
    variables[name] = self~typedLike(variables[name], self~value(expression))
    return
  end
  upper = rest~upper
  if upper~word(1) == "NOCOUNT" then do; noCount = (upper~word(2) == "ON"); return; end
  if upper~word(1) == "IDENTITY_INSERT" then do
    t = self~table(rest~word(2))
    if upper~word(3) == "ON" then identityInsert = t~name~upper
    else identityInsert = ""
    return
  end
  if upper~word(1) == "LOCK_TIMEOUT" then do
    n = rest~word(2)
    if \datatype(n, "W") then self~fail(102, 15, "Incorrect syntax near '" || n || "'.")
    if n < -1 then n = -1
    self~lockTimeout = n
    return
  end
  if upper~word(1) == "ROWCOUNT" then if rest~word(2) \= 0 then self~refuse("SET ROWCOUNT with a number other than 0.")
  /* ANSI_NULLS, QUOTED_IDENTIFIER, XACT_ABORT, DATEFORMAT, LANGUAGE, TRANSACTION ISOLATION LEVEL, LOCK_TIMEOUT ... are taken and change nothing */

::method typedLike
  use arg old, value
  if old \== .nil then if old~isA(.TSqlTyped) then return .TSqlTyped~new(self~fitted(value, old~label), old~text, old~label)
  return value

/* A value as its declared type holds it: 'abc' in a VARCHAR(2) is 'ab', 1.005 in a DECIMAL(5,2) is 1.01, 'x' in an INT is an error. */
::method fitted private
  use arg value, label
  if value == .nil | label == .nil then return value
  return .TSqlFunctions~new~cast(value, label~cast, label~castArguments)

::method declare
  expose variables
  use arg statement
  do item over .TSqlText~split(statement~substr(8))
    parse var item name type
    value = .nil
    masked = .TSqlText~mask(type)
    p = masked~pos("=")
    if p > 0 then do
      value = self~value(type~substr(p + 1))
      type = type~left(p - 1)
    end
    if name~left(1) \== "@" then self~fail(102, 15, "Incorrect syntax near '" || name || "'.")
    type = type~strip~upper
    if type~word(1) == "AS" then type = type~subWord(2)
    if type~word(1) == "TABLE" | type~left(6) == "TABLE(" then do; self~declareTable(name, masked, item); iterate; end
    base = type
    if base~pos("(") > 0 then base = base~left(base~pos("(") - 1)
    label = .TSqlLabel~ofType(type)
    if label \== .nil then variables[name~upper] = .TSqlTyped~new(self~fitted(value, label), , label)
    else variables[name~upper] = .TSqlTyped~new(value, wordPos(base~strip, "CHAR VARCHAR NCHAR NVARCHAR DATETIME DATETIME2 DATE TIME UNIQUEIDENTIFIER TEXT NTEXT SYSNAME") > 0)
  end

::method use
  expose house database
  use arg name, answers
  name = name~strip
  if \house~exists(name) then self~fail(911, 16, "Database '" || name || "' does not exist. Make sure that the name is entered correctly.")
  if self~inTransaction then self~refuse("USE inside a transaction.")
  database = house~nameOf(name)
  answers~append(.TSqlAnswer~info(5701, "Changed database context to '" || database || "'."))

::method inTransaction
  expose tranCount
  return tranCount > 0

/* The condition of an IF: .true, .false, or the fault it raised. */
::method condition
  expose verdict
  use arg text
  /* by way of perform, like every statement: a subclass that checks rights there must see the tables of a condition too (v0.1-dev16) */
  fault = self~guarded("IF" text, .array~new)
  if fault \== .nil then return fault
  return verdict

::method truthOf private
  use arg text
  t = self~truth(text); return t \== .nil & t == .true

/* .true, .false, or .nil for unknown, with AND, OR, NOT and parentheses (v0.1-dev24) */
::method truth private
  use arg text
  rest = text~strip; upper = .TSqlText~mask(rest)~upper; if rest == "" then self~fail(102, 15, "Incorrect syntax near 'IF'.")
  do op over .array~of("OR", "AND")
    from = 1
    do forever
      p = .TSqlText~word(upper, op, from); if p = 0 then leave
      if op == "AND" then do; b = .TSqlText~word(upper, "BETWEEN", from); if b > 0 & b < p then do; from = p + 3; iterate; end; end      /* x BETWEEN 1 AND 2 */
      left = self~truth(rest~left(p - 1)); stop = op == "OR"
      if left \== .nil then if left == stop then return stop
      right = self~truth(rest~substr(p + op~length)); if right \== .nil then if right == stop then return stop
      if left == .nil | right == .nil then return .nil; return \stop
    end
  end
  if upper~word(1) == "NOT" | upper~left(4) == "NOT(" then do; t = self~truth(rest~substr(4)); if t == .nil then return .nil; return \t; end
  if rest~left(1) == "(" then if .TSqlText~closing(rest, 1) = rest~length then if upper~substr(2)~word(1) \== "SELECT" then return self~truth(rest~substr(2, rest~length - 2))
  negate = .false
  if upper~left(6) == "EXISTS" then do
    p = rest~pos("(")
    close = 0
    if p > 0 then close = .TSqlText~closing(rest, p)
    if close = 0 then self~fail(102, 15, "Incorrect syntax near 'EXISTS'.")
    if rest~substr(close + 1)~strip \== "" then self~refuse("this IF condition:" text)
    inner = .array~new
    self~select(rest~substr(p + 1, close - p - 1), inner)
    truth = inner[1]~rows~items > 0
    if negate then return \truth
    return truth
  end
  do op over .array~of("BETWEEN", "IN", "LIKE")
    p = .TSqlText~word(upper, op); if p = 0 then iterate; left = rest~left(p - 1)~strip; right = rest~substr(p + op~length)~strip; not = left~word(left~words)~upper == "NOT"; if not then left = left~subWord(1, left~words - 1)
    select
      when op == "BETWEEN" then do; q = .TSqlText~word(.TSqlText~mask(right)~upper, "AND"); if q = 0 then self~fail(102, 15, "Incorrect syntax near 'BETWEEN'."); t = self~truth(left ">=" right~left(q - 1) "AND" left "<=" right~substr(q + 3)); end
      when op == "IN" & right~left(1) == "(" & .TSqlText~mask(right)~upper~substr(2)~word(1) \== "SELECT" then do
        t = .false; do x over .TSqlText~split(right~substr(2, right~length - 2)); u = self~truth(left "=" x); if u == .nil then t = .nil; else if u then do; t = .true; leave; end; end
      end
      when op == "IN" & right~left(1) == "(" then do
        a = self~value(left); sink = .array~new; self~select(right~substr(2, .TSqlText~closing(right, 1) - 2), sink); if sink[1]~columns~items \= 1 then self~fail(116, 16, "Only one expression can be specified in the select list when the subquery is not introduced with EXISTS.")
        t = .false; do x over sink[1]~rows; if a == .nil | x[1] == .nil then do; t = .nil; iterate; end; x = x[1]~string; if datatype(a, "N") & datatype(x, "N") then u = a = x; else u = a~string~upper~strip("T") == x~upper~strip("T"); if u then do; t = .true; leave; end; end
      end
      when op == "LIKE" & .TSqlText~word(upper, "ESCAPE") = 0 then do       /* without case, which the engine does for a column only */
        a = self~value(left); b = self~value(right); if a == .nil | b == .nil then return .nil
        t = self~value("CASE WHEN '" || a~string~upper~changeStr("'", "''") || "' LIKE '" || b~string~upper~changeStr("'", "''") || "' THEN 1 ELSE 0 END") = 1
      end
      otherwise do; t = self~value("CASE WHEN" left op right "THEN 1 WHEN NOT (" || left op right || ") THEN 0 END"); if t \== .nil then t = t = 1; end
    end
    if t == .nil then return .nil; if not then return \t; return t
  end
  n = upper~words
  if n >= 3 then do                                     /* x IS NULL, x IS NOT NULL */
    tail = upper~subWord(n - 2)~space
    cutAt = 0
    if upper~word(n) == "NULL" & upper~word(n - 1) == "IS" then do; cutAt = n - 1; wantNull = .true; end
    else if n >= 4 & tail == "IS NOT NULL" then do; cutAt = n - 2; wantNull = .false; end
    if cutAt > 0 then do
      side = rest~left(rest~wordIndex(cutAt) - 1)~strip
      if side~upper~left(10) == "OBJECT_ID(" then do
        close = .TSqlText~closing(side, 10)
        if close \= side~length then self~refuse("this IF condition:" text)
        parts = .TSqlText~split(side~substr(11, close - 11))
        n = parts[1]~strip; if n~left(1)~upper == "N" & n~subChar(2) == "'" then n = n~substr(2); n = n~strip("B", "'")
        if n~pos("#") > 0 then isNull = self~ownEngineName(n~substr(n~pos("#"))) == ""; else isNull = \self~catalog~hasIndex(self~tableName(n)~upper) & \self~views~hasIndex(self~tableName(n)~upper)
      end
      else isNull = (self~value(side) == .nil)
      truth = (isNull = wantNull)
      if negate then return \truth
      return truth
    end
  end
  /* one comparison */
  masked = .TSqlText~mask(rest)
  depth = 0; at = 0; op = ""
  do i = 1 to masked~length
    c = masked~subChar(i)
    if c == "(" then depth += 1
    else if c == ")" then depth -= 1
    else if depth = 0 & pos(c, "=<>!") > 0 then do
      at = i; op = c
      two = masked~substr(i, 2)
      if wordPos(two, "<> != <= >= !< !>") > 0 then op = two
      leave
    end
  end
  if at < 2 then self~refuse("this IF condition:" text || ". Use EXISTS (SELECT ...), OBJECT_ID(...) IS [NOT] NULL, x IS [NOT] NULL or one comparison.")
  left = rest~left(at - 1)~strip
  right = rest~substr(at + op~length)~strip
  if right == "" then self~fail(102, 15, "Incorrect syntax near '" || op || "'.")
  if wordPos(self~sortWith(left~upper, .nil), "MOMENT DATE") + wordPos(self~sortWith(right~upper, .nil), "MOMENT DATE") > 0 then do      /* dates are compared as dates (v0.1-dev30) */
    how = op; if op == "!<" then how = ">="; if op == "!>" then how = "<="; t = self~value("CASE WHEN" left how right "THEN 1 WHEN NOT (" || left how right || ") THEN 0 END"); if t == .nil then return .nil; return t = 1
  end
  a = self~value(left)
  b = self~value(right)
  if a == .nil | b == .nil then return .nil             /* unknown: not true, and NOT does not make it true */
  if self~isText(left) & self~isText(right) then do
    x = a~string~strip("T")~upper; y = b~string~strip("T")~upper
    order = 0
    if x >> y then order = 1
    else if x << y then order = -1
  end
  else do
    if \datatype(a, "N") | \datatype(b, "N") then do
      bad = a; if datatype(a, "N") then bad = b
      self~fail(245, 16, "Conversion failed when converting the varchar value '" || bad || "' to data type int.")
    end
    order = 0
    if a > b then order = 1
    else if a < b then order = -1
  end
  select
    when op == "=" then truth = (order = 0)
    when op == "<>" | op == "!=" then truth = (order \= 0)
    when op == "<" then truth = (order < 0)
    when op == ">" then truth = (order > 0)
    when op == "<=" | op == "!>" then truth = (order <= 0)
    otherwise truth = (order >= 0)
  end
  if negate then return \truth
  return truth

/* Is this side of a comparison a text: a quoted literal, or a variable declared with a text type? */
::method isText private
  expose variables
  use arg side
  if side~left(1) == "'" then return .true
  old = variables[side~upper]
  if old == .nil then return .false
  if \old~isA(.TSqlTyped) then return .false
  return old~text

::method exec
  expose variables lastError
  use arg statement, answers
  rest = statement~subWord(2)
  name = rest~word(1)~upper
  if name~pos(".") > 0 then name = name~substr(name~lastPos(".") + 1)
  if .TSqlProcedures~known(name) then do
    self~procedure(name, statement~substr(statement~wordIndex(2) + statement~word(2)~length), answers)
    lastError = 0
    return
  end
  if name \== "SP_EXECUTESQL" then self~fail(2812, 16, "Could not find stored procedure '" || rest~word(1) || "'.")
  parts = .TSqlText~split(rest~subWord(2))
  if parts~items = 0 | parts[1] = "" then self~fail(201, 16, "Procedure or function 'sp_executesql' expects parameter '@statement', which was not supplied.")
  text = self~value(parts[1])
  saved = variables~copy
  if parts~items >= 2 then do
    names = .array~new
    do d over .TSqlText~split(self~value(parts[2]))
      names~append(d~word(1)~upper)
      base = d~word(2)~upper
      if base~pos("(") > 0 then base = base~left(base~pos("(") - 1)
      variables[d~word(1)~upper] = .TSqlTyped~new(.nil, wordPos(base, "CHAR VARCHAR NCHAR NVARCHAR DATETIME DATETIME2 DATE TIME UNIQUEIDENTIFIER TEXT NTEXT SYSNAME") > 0)
      variables[d~word(1)~upper]~declare(d~subWord(2))
    end
    do i = 3 to parts~items
      item = parts[i]
      masked = .TSqlText~mask(item)
      p = masked~pos("=")
      if item~left(1) == "@" & p > 0 then do; n = item~left(p - 1)~strip~upper; v = self~valueIn(item~substr(p + 1), saved); end
      else do; n = names[i - 2]; v = self~valueIn(item, saved); end
      if n == .nil then self~fail(8178, 16, "The parameterized query expects a parameter which was not supplied.")
      variables[n] = self~typedLike(variables[n], v)
    end
  end
  tables = self~ownTables~items; lists = self~tableVariables~items
  self~batch(text, .directory~new, answers)
  self~dropVariables(lists); self~dropOwn(tables); variables = saved

/* sp_who, sp_tables, sp_columns, sp_helpdb: the parameters by position or by name, then the answer (v0.1-dev10). */
::method procedure private
  expose house database
  use arg name, text, answers
  order = .TSqlProcedures~parameters(name)
  given = .directory~new
  if text~strip \== "" then do
    at = 0
    do item over .TSqlText~split(text~strip)
      at += 1
      if item == "" then self~fail(102, 15, "Incorrect syntax near ','.")
      p = .TSqlText~mask(item)~pos("=")
      if item~left(1) == "@" & p > 0 then do
        key = item~substr(2, p - 2)~strip~upper
        item = item~substr(p + 1)~strip
        if wordPos(key, order) = 0 then self~fail(8145, 16, "@" || key~lower "is not a parameter for procedure" name~lower || ".")
      end
      else do
        if at > order~words then self~fail(8144, 16, "Procedure or function" name~lower "has too many arguments specified.")
        key = order~word(at)
      end
      /* a name may stand without quotes: sp_columns Orders */
      if .TSqlText~isName(item) & item~upper \== "NULL" then given[key] = item
      else given[key] = self~value(item)
    end
  end
  select
    when name == "SP_WHO" then answers~append(self~counted(.TSqlProcedures~who(self, given["LOGINAME"])))
    when name == "SP_HELPDB" then do
      if given["DBNAME"] \== .nil then if \house~exists(given["DBNAME"]) then self~fail(15010, 16, "The database '" || given["DBNAME"] || "' does not exist. Supply a valid database name. To see available databases, use sys.databases.")
      do a over .TSqlProcedures~helpdb(house, given["DBNAME"]); answers~append(self~counted(a)); end
    end
    otherwise do
      if name == "SP_COLUMNS" & given["TABLE_NAME"] == .nil then self~fail(201, 16, "Procedure or function 'sp_columns' expects parameter '@table_name', which was not supplied.")
      q = given["TABLE_QUALIFIER"]
      if q \== .nil then if q \== "" & q~caselessCompare(database) \= 0 then self~fail(15250, 16, "The database name component of the object qualifier must be the name of the current database.")
      if name == "SP_TABLES" then do
        usePattern = .true
        if given["FUSEPATTERN"] \== .nil then usePattern = (given["FUSEPATTERN"] \= 0)
        answers~append(self~counted(.TSqlProcedures~tables(database, self~catalog, given["TABLE_NAME"], given["TABLE_OWNER"], given["TABLE_TYPE"], usePattern)))
      end
      else answers~append(self~counted(.TSqlProcedures~columns(database, self~catalog, given["TABLE_NAME"], given["TABLE_OWNER"], given["COLUMN_NAME"])))
    end
  end

::method valueIn
  expose variables
  use arg expression, scope
  mine = variables
  variables = scope
  v = self~value(expression)
  variables = mine
  return v

/* ---- transactions ---- */
::method begin
  expose house tranCount copy copyDb database
  if tranCount = 0 then do
    copy = house~copyFor(database)
    copyDb = database~upper
  end
  tranCount += 1

::method commit
  expose house tranCount copy copyDb
  if tranCount = 0 then self~fail(3902, 16, "The COMMIT TRANSACTION request has no corresponding BEGIN TRANSACTION.")
  tranCount -= 1
  if tranCount = 0 then do
    house~publish(copyDb, copy)
    copy = .nil; copyDb = ""
  end

::method rollback
  expose house tranCount copy copyDb
  if tranCount = 0 then self~fail(3903, 16, "The ROLLBACK TRANSACTION request has no corresponding BEGIN TRANSACTION.")
  held = self~holdVariables
  house~discard(copy)
  copy = .nil; copyDb = ""; tranCount = 0
  self~putVariables(held)

/* For the wire: the transaction requests of a client are the same three. */
::method transaction
  expose house tranCount
  use arg what
  answers = .array~new
  if \house~take(self, self~lockWait) then do
    answers~append(.TSqlAnswer~error(.TSqlFault~new(1222, 16, "Lock request time out period exceeded.")))
    return answers
  end
  self~one(what, answers)
  if tranCount = 0 then house~free(self)
  return answers

/* ---- databases ---- */
::method createDatabase
  expose house
  use arg name
  if name = "" | verify(name~upper, "ABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789_") > 0 then self~fail(102, 15, "Incorrect syntax near '" || name || "'.")
  if house~exists(name) then self~fail(1801, 16, "Database '" || name || "' already exists. Choose a different database name.")
  house~create(name)

::method dropDatabase
  expose house database
  use arg statement
  name = statement~word(statement~words)
  ifExists = statement~upper~wordPos("EXISTS") > 0
  if \house~exists(name) then do
    if ifExists then return
    self~fail(3701, 11, "Cannot drop the database '" || name || "', because it does not exist or you do not have permission.")
  end
  if name~upper == "MASTER" then self~fail(3708, 16, "Cannot drop the database 'master' because it is a system database.")
  if name~upper == database~upper then self~fail(3702, 16, 'Cannot drop database "' || name || '" because it is currently in use.')
  house~drop(name)

/* ---- CREATE TABLE ---- */
::method createTable
  expose house
  use arg statement
  p = statement~pos("(")
  if p = 0 then self~fail(102, 15, "Incorrect syntax near '" || statement~word(statement~words) || "'.")
  written = statement~left(p - 1)~subWord(3)~strip
  name = self~tableName(written)
  if name = "" then self~fail(102, 15, "Incorrect syntax near '('.")
  if self~catalog~hasIndex(name~upper) then self~fail(2714, 16, "There is already an object named '" || name || "' in the database.")
  close = .TSqlText~closing(statement, p)
  if close = 0 then self~fail(102, 15, "Incorrect syntax near '('.")
  t = .TSqlTable~new(name)
  ddl = .array~new
  keys = .array~new
  do item over .TSqlText~split(statement~substr(p + 1, close - p - 1))
    if item = "" then iterate
    upper = .TSqlText~mask(item)~upper
    first = upper~word(1)
    if first == "CONSTRAINT" then do; cname = item~word(2); item = item~subWord(3); upper = upper~subWord(3); first = upper~word(1); end
    else cname = ""
    select
      when first == "PRIMARY" then keys~append("PRIMARY KEY (" || self~keyColumns(item) || ")")
      when first == "UNIQUE" then do
        if cname == "" then cname = "UQ_" || name || "_" || (keys~items + 1)
        keys~append("CONSTRAINT" cname~upper "UNIQUE (" || self~keyColumns(item) || ")")
      end
      when first == "FOREIGN" then self~refuse("FOREIGN KEY (it would not be enforced as SQL Server enforces it).")
      when first == "CHECK" then self~refuse("CHECK constraints.")
      when first == "INDEX" then nop
      otherwise do
        col = self~columnOf(item, t, keys, name)
        t~columns~append(col)
        ddl~append(col~name~upper self~engineType(col) || self~notNull(col))
      end
    end
  end
  if t~columns~items = 0 then self~fail(102, 15, "Incorrect syntax near ')'.")
  do k over keys
    ddl~append(k~upper)
    /* kept in the catalogue too: the engine tells Ann from ann in a key, SQL Server's usual collation does not (v0.1-dev8) */
    ku = k~upper
    one = .array~new
    if ku~left(7) == "PRIMARY" then one~append("P"); else one~append("U")
    inside = ku~substr(ku~pos("(") + 1); inside = inside~left(inside~lastPos(")") - 1)
    do c over inside~makeArray(","); one~append(c~strip); end
    t~keys~append(one)
  end
  r = self~db~execute("CREATE TABLE" name~upper "(" || ddl~makeString("L", ", ") || ")")
  if r~status \== .Error~SUCCESS then self~engineFault(r, name)
  self~catalog[name~upper] = t; if name~upper~abbrev("ZQP") | name~upper~abbrev("ZQV") then t~system = .true
  house~saveCatalog(self~folder)

::method notNull
  use arg col
  if col~nullable then return ""
  return " NOT NULL"

::method keyColumns
  use arg item
  p = item~pos("(")
  close = .TSqlText~closing(item, p)
  if p = 0 | close = 0 then self~fail(102, 15, "Incorrect syntax near 'KEY'.")
  names = .array~new
  do c over .TSqlText~split(item~substr(p + 1, close - p - 1))
    names~append(c~word(1)~upper)                       /* ASC and DESC say nothing here */
  end
  return names~makeString("L", ", ")

::method columnOf
  use arg item, t, keys, tableName
  name = item~word(1)
  rest = item~subWord(2)
  upper = .TSqlText~mask(rest)~upper
  type = upper~word(1)
  arguments = ""
  p = type~pos("(")
  if p > 0 then do
    q = upper~pos(")")
    arguments = upper~substr(upper~pos("(") + 1, q - upper~pos("(") - 1)~space(0)
    type = type~left(p - 1)
    after = rest~substr(q + 1)
  end
  else do
    after = rest~subWord(2)
    if after~strip~left(1) == "(" then do
      q = after~pos(")")
      arguments = after~substr(after~pos("(") + 1, q - after~pos("(") - 1)~space(0)~upper
      after = after~substr(q + 1)
    end
  end
  col = .TSqlColumn~new(name, type)
  select
    when type == "INT" | type == "INTEGER" then col~type = "INT"
    when type == "BIGINT" | type == "SMALLINT" | type == "TINYINT" | type == "BIT" then nop
    when type == "DECIMAL" | type == "NUMERIC" | type == "DEC" then do
      col~type = "DECIMAL"; col~precision = 18; col~scale = 0
      if arguments \== "" then do
        parse var arguments pp "," ss
        col~precision = pp; if ss \== "" then col~scale = ss
      end
    end
    when type == "MONEY" then do; col~type = "MONEY"; col~precision = 19; col~scale = 4; end
    when type == "SMALLMONEY" then do; col~type = "MONEY"; col~precision = 10; col~scale = 4; end
    when type == "FLOAT" | type == "REAL" then col~type = "FLOAT"
    when type == "CHAR" | type == "NCHAR" | type == "VARCHAR" | type == "NVARCHAR" then do
      col~length = 1
      if arguments == "MAX" then col~length = -1
      else if arguments \== "" then col~length = arguments
      if type~right(4) == "CHAR" & type~pos("VAR") = 0 & col~length = -1 then self~fail(102, 15, "Incorrect syntax near 'MAX'.")
    end
    when type == "TEXT" then do; col~type = "VARCHAR"; col~length = -1; end
    when type == "NTEXT" | type == "SYSNAME" | type == "XML" then do; col~type = "NVARCHAR"; col~length = -1; if type == "SYSNAME" then col~length = 128; end
    when type == "DATETIME" | type == "SMALLDATETIME" then do; col~type = "DATETIME"; if type == "SMALLDATETIME" then col~precision = 16; end      /* 16: to the minute */
    when type == "DATETIME2" | type == "DATE" | type == "TIME" | type == "UNIQUEIDENTIFIER" then nop
    otherwise self~refuse("the type" type "of column" name || ".")
  end
  words = .TSqlText~mask(after)~upper
  if words~wordPos("IDENTITY") > 0 | words~pos("IDENTITY(") > 0 then do
    if wordPos(col~type, "INT BIGINT SMALLINT TINYINT DECIMAL") = 0 then self~fail(2749, 16, "Identity column '" || name || "' must be of data type int, bigint, smallint, tinyint, or decimal or numeric with a scale of 0, and constrained to be nonnullable.")
    if t~identityColumn \== .nil then self~fail(2744, 16, "Multiple identity columns specified for table '" || tableName || "'. Only one identity column per table is allowed.")
    col~identity = .true; col~nullable = .false
    p = words~pos("IDENTITY(")
    if p > 0 then do
      parse value words~substr(p + 9) with seed "," step ")" .
      t~nextIdentity = seed~strip; t~increment = step~strip
    end
  end
  if words~pos("NOT NULL") > 0 then col~nullable = .false
  if words~pos("PRIMARY KEY") > 0 then do; col~nullable = .false; keys~append("PRIMARY KEY (" || name~upper || ")"); end
  else if words~wordPos("UNIQUE") > 0 then keys~append("CONSTRAINT UQ_" || tableName~upper || "_" || name~upper "UNIQUE (" || name~upper || ")")
  p = .TSqlText~word(words, "DEFAULT")
  if p > 0 then do
    d = after~substr(p + 7)~strip
    du = .TSqlText~mask(d)~upper
    cut = 0
    do w over .array~of("NOT NULL", "NULL", "PRIMARY KEY", "UNIQUE", "IDENTITY", "CONSTRAINT", "COLLATE", "REFERENCES", "CHECK")
      q = .TSqlText~word(du, w)
      if q > 0 & (cut = 0 | q < cut) then cut = q
    end
    if cut > 0 then d = d~left(cut - 1)~strip
    do while d~left(1) == "(" & .TSqlText~closing(d, 1) = d~length; d = d~substr(2, d~length - 2)~strip; end
    col~default = d
  end
  if words~wordPos("REFERENCES") > 0 then self~refuse("REFERENCES (it would not be enforced as SQL Server enforces it).")
  if words~wordPos("CHECK") > 0 then self~refuse("CHECK constraints.")
  return col

::method engineType
  use arg col
  select
    when col~type == "INT" then return "INTEGER"
    when col~type == "BIGINT" then return "BIGINT"
    when col~type == "SMALLINT" | col~type == "TINYINT" | col~type == "BIT" then return "SMALLINT"
    when col~type == "DECIMAL" | col~type == "MONEY" then return "DECIMAL(" || col~precision || "," || col~scale || ")"
    when col~type == "FLOAT" then return "DECIMAL"
    when col~type == "CHAR" | col~type == "NCHAR" then return "CHAR(" || col~length || ")"
    when col~type == "VARCHAR" | col~type == "NVARCHAR" then do
      if col~length = -1 then return "VARCHAR"
      return "VARCHAR(" || col~length || ")"
    end
    when col~type == "DATETIME" then return "VARCHAR(23)"
    when col~type == "DATETIME2" then return "VARCHAR(27)"
    when col~type == "DATE" then return "VARCHAR(10)"
    when col~type == "TIME" then return "VARCHAR(16)"
    when col~type == "UNIQUEIDENTIFIER" then return "CHAR(36)"
    otherwise return "VARCHAR"
  end

::method createIndex
  use arg statement
  upper = statement~upper
  if upper~wordPos("UNIQUE") > 0 then self~refuse("CREATE UNIQUE INDEX (write UNIQUE in CREATE TABLE; that one is enforced).")
  p = upper~wordPos("ON")
  if p = 0 then self~fail(102, 15, "Incorrect syntax near 'INDEX'.")
  rest = statement~subWord(p + 1)
  written = rest~left(rest~pos("(") - 1)
  ignore = self~table(written)
  /* an index changes no answer; the engine finds its own way to the rows */

::method dropTable
  expose house
  use arg statement
  rest = statement~subWord(3)
  ifExists = .false
  if rest~upper~left(9) == "IF EXISTS" then do; ifExists = .true; rest = rest~subWord(3); end
  do written over .TSqlText~split(rest)
    name = self~tableName(written)
    t = self~catalog[name~upper]
    if t == .nil then do
      if ifExists then iterate
      self~fail(3701, 11, "Cannot drop the table '" || written || "', because it does not exist or you do not have permission.")
    end
    r = self~db~execute("DROP TABLE" name~upper)
    if r~status \== .Error~SUCCESS then self~engineFault(r, name)
    self~catalog~remove(name~upper)
    house~saveCatalog(self~folder)
  end

::method truncate
  expose house rowCount
  use arg statement, answers
  t = self~table(statement~subWord(3))
  r = self~db~execute("DELETE FROM" t~name~upper)
  if r~status \== .Error~SUCCESS then self~engineFault(r, t~name)
  if t~identityColumn \== .nil then do; t~nextIdentity = 1; house~saveCatalog(self~folder); end

/* ---- what the engine refused, in the words and numbers of SQL Server ---- */
::method engineFault
  expose database
  use arg r, about = "", t = .nil
  m = r~message~string
  u = m~upper
  inner = .TSqlFault~fromText(m)
  if inner \== .nil then raise syntax 93.900 array(inner)
  select
    when u~pos("TABLE NOT FOUND") > 0 then do
      name = m~substr(m~lastPos(":") + 1)~strip
      if t \== .nil then name = t~name
      else do
        known = self~catalog[name~upper]
        if known \== .nil then name = known~name
        else if name~upper~left(4) == "SYS_" | name~upper~left(19) == "INFORMATION_SCHEMA_" then name = name~changeStr("_", ".", 1)~lower
      end
      self~fail(208, 16, "Invalid object name '" || name~lower || "'.")
    end
    when u~pos("PRIMARY KEY CONSTRAINT FAILED") > 0 then do
      name = about; if t \== .nil then name = t~name
      self~fail(2627, 14, "Violation of PRIMARY KEY constraint 'PK_" || name || "'. Cannot insert duplicate key in object 'dbo." || name || "'.")
    end
    when u~pos("UNIQUE CONSTRAINT FAILED") > 0 then do
      name = about; if t \== .nil then name = t~name
      self~fail(2627, 14, "Violation of UNIQUE KEY constraint. Cannot insert duplicate key in object 'dbo." || name || "'.")
    end
    when u~pos("NOT NULL CONSTRAINT FAILED") > 0 then do
      c = m~substr(m~lastPos(":") + 1)~strip~strip("T", ".")
      name = about
      if t \== .nil then do
        name = t~name
        col = t~column(c); if col \== .nil then c = col~name
      end
      self~fail(515, 16, "Cannot insert the value NULL into column '" || c || "', table '" || database || ".dbo." || name || "'; column does not allow nulls. " || r~operationType~string~word(1)~upper "fails.")
    end
    when u~pos("VALUE TOO LONG FOR COLUMN") > 0 then do
      c = m~substr(m~pos("column") + 7)
      c = c~left(c~pos(":") - 1)~strip
      name = about
      if t \== .nil then do
        name = t~name
        col = t~column(c); if col \== .nil then c = col~name
      end
      self~fail(2628, 16, "String or binary data would be truncated in table '" || database || ".dbo." || name || "', column '" || c || "'.")
    end
    when u~pos("VALUE OUT OF RANGE FOR COLUMN") > 0 then self~fail(8115, 16, "Arithmetic overflow error converting numeric to data type numeric.")
    when u~pos("UNKNOWN COLUMN") > 0 | u~pos("UNKNOWN OR AMBIGUOUS") > 0 then do
      c = m~substr(m~lastPos(":") + 1)~strip~strip("T", ".")
      z = c~space(0)~pos("/0")
      if z > 0 then if verify(c~space(0)~substr(z + 2, 1), "0123456789.") > 0 | c~space(0)~length = z + 1 then self~fail(8134, 16, "Divide by zero error encountered.")
      if m~pos(":") = 0 then c = about
      if c~verify("(+-*/|", "M") > 0 then do              /* the engine names the whole expression; SQL Server the function or the column (v0.1-dev29) */
        x = .TSqlText~mask(c)~upper; p = x~pos("("); do while p > 1; w = self~lastName(x~left(p - 1)); if w \== "" then if \.SQLFunctionRegistry~has(w) & wordPos(w, "UPPER LOWER LTRIM RTRIM TRIM LENGTH SUBSTR LEFT RIGHT COALESCE NULLIF CONCAT CAST SUM COUNT AVG MIN MAX STRING_AGG VALUES IN AND OR NOT EXISTS ON BY THEN WHEN ELSE OVER CASE SELECT LIKE BETWEEN") = 0 then self~fail(195, 15, "'" || w~lower || "' is not a recognized built-in function name."); p = x~pos("(", p + 1); end
        do n over self~namesOutside(c); w = n[1]~substr(n[1]~lastPos(".") + 1)~upper; seen = .false; do t over self~catalog~allItems; if t~column(w) \== .nil then seen = .true; end; if \seen then do; c = w; leave; end; end
      end
      self~fail(207, 16, "Invalid column name '" || c~lower || "'.")
    end
    when u~pos("INVALID INTEGER") > 0 | u~pos("INVALID DECIMAL") > 0 | u~pos("NOT A VALID") > 0 then self~fail(245, 16, "Conversion failed when converting a value to a number (" || m || ").")
    when u~pos("DIVI") > 0 & u~pos("ZERO") > 0 then self~fail(8134, 16, "Divide by zero error encountered.")
    when u~pos("UNSUPPORTED PREDICATE OPERATOR") > 0 | u~pos("NOT IMPLEMENTED") > 0 | u~pos("UNEXPECTED PREDICATE TOKEN") > 0 then self~refuse("arithmetic in this place (" || m || ").")
    when r~error == .Error~SQLUNSUPPORTED then self~refuse(m)
    when u~pos("UNSUPPORTED SQL FUNCTION:") > 0 then self~fail(195, 15, "'" || m~substr(u~pos("FUNCTION:") + 9)~strip~strip("T", ".")~lower || "' is not a recognized built-in function name.")
    when u~pos("ARGUMENTS, NOT") > 0 & u~pos(" REQUIRES ") > 0 then do; parse var m w . n . ","; self~fail(174, 15, "The" w~upper~changeStr("TSQL", "")~lower "function requires" n "argument(s)."); end
    when r~error == .Error~SQLPARSEERROR then self~fail(102, 15, "Incorrect syntax (" || m || ").")
    otherwise self~fail(50000, 16, m)
  end

/* ---- INSERT ---- */
::method insert
  expose house rowCount identity identityInsert noCount
  use arg statement, answers
  rest = statement~subWord(2)
  if rest~upper~word(1) == "INTO" then rest = rest~subWord(2)
  masked = .TSqlText~mask(rest)~upper
  /* the table, then perhaps (columns) */
  e = verify(masked, "ABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789_#$.", "N")
  if e = 0 then self~fail(102, 15, "Incorrect syntax near '" || rest || "'.")
  t = self~table(rest~left(e - 1))
  rest = rest~substr(e)~strip
  names = .array~new
  if rest~left(1) == "(" then do
    close = .TSqlText~closing(rest, 1)
    do n over .TSqlText~split(rest~substr(2, close - 2))
      col = t~column(n)
      if col == .nil then self~fail(207, 16, "Invalid column name '" || n || "'.")
      names~append(col)
    end
    rest = rest~substr(close + 1)~strip
    given = .true
  end
  else given = .false
  output = .nil
  if rest~upper~word(1) == "OUTPUT" then do
    masked = .TSqlText~mask(rest)~upper
    p = .TSqlText~word(masked, "VALUES"); if p = 0 then p = .TSqlText~word(masked, "SELECT"); if p = 0 then p = .TSqlText~word(masked, "DEFAULT")
    if p = 0 then self~fail(102, 15, "Incorrect syntax near 'OUTPUT'.")
    output = .TSqlText~split(rest~substr(7, p - 7))
    rest = rest~substr(p)
  end
  idc = t~identityColumn
  if \given then do c over t~columns
    if c~identity & identityInsert \== t~name~upper then iterate
    names~append(c)
  end
  first = rest~upper~word(1)
  rows = .array~new                                      /* each row: an array of literals, in the order of names */
  select
    when first == "VALUES" then do
      do group over .TSqlText~split(rest~substr(7))
        if group~left(1) \== "(" | .TSqlText~closing(group, 1) \= group~length then self~fail(102, 15, "Incorrect syntax near 'VALUES'.")
        items = .TSqlText~split(group~substr(2, group~length - 2))
        if items~items \= names~items then do
          if items~items > names~items then self~fail(110, 15, "There are fewer columns in the INSERT statement than values specified in the VALUES clause. The number of values in the VALUES clause must match the number of columns specified in the INSERT statement.")
          self~fail(109, 15, "There are more columns in the INSERT statement than values specified in the VALUES clause. The number of values in the VALUES clause must match the number of columns specified in the INSERT statement.")
        end
        row = .array~new
        do i = 1 to items~items
          if items[i]~upper == "DEFAULT" then row~append(self~defaultOf(names[i]))
          else row~append(self~fitLiteral(names[i], self~ground(items[i])))
        end
        rows~append(row)
      end
    end
    when first == "DEFAULT" then do
      names = .array~new
      rows~append(.array~new)
    end
    when first == "SELECT" then do
      inner = .array~new
      self~select(rest, inner)
      got = inner[1]
      if got~columns~items \= names~items then self~fail(120, 15, "The select list for the INSERT statement contains fewer or more items than the insert list. The number of SELECT values must match the number of INSERT columns.")
      do r over got~rows
        row = .array~new
        do i = 1 to r~items
          row~append(self~fitLiteral(names[i], self~literalFor(names[i], r[i])))
        end
        rows~append(row)
      end
    end
    otherwise self~fail(102, 15, "Incorrect syntax near '" || rest~word(1) || "'.")
  end
  /* identity and defaults for the columns that were not named */
  explicit = .false
  do c over names
    if c~identity then explicit = .true
  end
  if explicit & identityInsert \== t~name~upper then self~fail(544, 16, "Cannot insert explicit value for identity column in table '" || t~name || "' when IDENTITY_INSERT is set to OFF.")
  all = names~copy
  do c over t~columns
    if all~hasItem(c) then iterate
    all~append(c)
  end
  next = t~nextIdentity
  made = .array~new
  groups = .array~new
  fulls = .array~new
  do row over rows
    full = row~copy
    do i = names~items + 1 to all~items
      c = all[i]
      if c~identity then do; full~append(next); made~append(next); next += t~increment; end
      else full~append(self~defaultOf(c))
    end
    if explicit then do i = 1 to names~items
      if names[i]~identity then if datatype(full[i], "W") then do
        made~append(full[i])
        if full[i] >= next then next = full[i] + t~increment
      end
    end
    groups~append("(" || full~makeString("L", ", ") || ")")
    fulls~append(full)
  end
  if rows~items = 0 then do
    rowCount = 0
    if \noCount then answers~append(.TSqlAnswer~done("INSERT", 0))
    return
  end
  cols = .array~new
  do c over all; cols~append(c~name~upper); end
  clash = self~insertClash(t, cols, fulls)               /* Ann and ann in a key: refused before anything is written */
  if clash == .nil then r = self~db~execute("INSERT INTO" t~name~upper "(" || cols~makeString("L", ", ") || ") VALUES" groups~makeString("L", ", "))
  if idc \== .nil & next \= t~nextIdentity then do      /* a number is never given twice, also when the row was refused */
    t~nextIdentity = next
    house~saveCatalog(self~folder)
  end
  if clash \== .nil then do
    rowCount = 0
    self~keyFault(t, clash)
  end
  if r~status \== .Error~SUCCESS then do
    rowCount = 0
    self~engineFault(r, t~name, t)
  end
  rowCount = rows~items
  if made~items > 0 then identity = made[made~items]
  if output \== .nil then do
    simple = idc \== .nil; do o over output; if o~upper~left(9) \== "INSERTED." | \.TSqlText~isName(o~substr(10)) then simple = .false; end
    if \simple then do                                   /* v0.1-dev24: any table, expressions, INTO */
      fresh = .array~new; do full over fulls; l = .array~new; do c over t~columns; l~append(self~plainValue(full[all~index(c)])); end; fresh~append(.array~of(.nil, l)); end
      out = self~outputOf(output~makeString("L", ", "), t, fresh, "INSERT"); rowCount = rows~items; if out \== .nil then answers~append(self~counted(out)); else if \noCount then answers~append(.TSqlAnswer~done("INSERT", rowCount)); return
    end
    list = .array~new
    do o over output
      ou = o~upper
      if ou~left(9) \== "INSERTED." then self~refuse("OUTPUT of anything but INSERTED.column.")
      list~append(o~substr(10))
    end
    self~select("SELECT" list~makeString("L", ", ") "FROM" t~name "WHERE" idc~name "IN (" || made~makeString("L", ", ") || ")", answers)
    return
  end
  if \noCount then answers~append(.TSqlAnswer~done("INSERT", rowCount))

::method defaultOf
  use arg col
  if col~default == "" then return "NULL"
  return self~fitLiteral(col, self~ground(col~default))

/* A value that came out of a SELECT, as a literal for a column. */
::method literalFor
  use arg col, value
  if value == .nil then return "NULL"
  if col~isNumber then if datatype(value, "N") then return value
  return "'" || value~string~changeStr("'", "''") || "'"

/* A literal as the column keeps it: a BIT is 0 or 1, a date has one form, a GUID is upper case. */
::method fitLiteral
  use arg col, literal
  if literal == "NULL" then return literal
  quoted = literal~left(1) == "'" & .TSqlText~mask(literal)~pos("'", 2) = literal~length
  if \quoted & \datatype(literal, "N") then do                     /* an expression: the engine works it out */
    if wordPos(col~type, "DATE DATETIME DATETIME2 TIME") > 0 then return "TSQLCAST(" || literal || ", '" || word("SMALL", 1 + \(col~type == "DATETIME" & col~precision = 16)) || col~type || "', '')"
    x = self~sortOf(literal, ""); if x == "" | (x == "INT" & wordPos(col~type, "INT BIGINT SMALLINT TINYINT") = 0) then return literal
    if wordPos(col~type, "INT BIGINT SMALLINT TINYINT") > 0 then return "TSQLCAST(" || literal || ", '" || col~type || "', '" || copies("TEXT", x == "TEXT") || "')"
    if (col~type == "DECIMAL" | col~type == "MONEY") & x \== "TEXT" then return "TSQLCAST(" || literal || ", 'DECIMAL', '" || col~precision || "," || col~scale || "')"
    return literal
  end
  if quoted then inner = literal~substr(2, literal~length - 2)~changeStr("''", "'")
  else inner = literal
  select
    when col~type == "BIT" then do
      u = inner~upper~strip
      if u == "TRUE" then return 1
      if u == "FALSE" then return 0
      if \datatype(u, "N") then self~fail(245, 16, "Conversion failed when converting the varchar value '" || inner || "' to data type bit.")
      return (u \= 0)
    end
    when wordPos(col~type, "INT BIGINT SMALLINT TINYINT") > 0 then do
      if quoted & inner = "" then inner = 0                /* as SQL Server has it */
      if \datatype(inner~strip, "N") | (quoted & \datatype(inner~strip, "W")) then self~fail(245, 16, "Conversion failed when converting the varchar value '" || inner || "' to data type" col~type~lower || ".")
      v = inner~strip
      numeric digits 40
      if v \= trunc(v) then v = trunc(v)
      max = 2147483647; min = -2147483648
      if col~type == "BIGINT" then do; max = 9223372036854775807; min = -9223372036854775808; end
      if col~type == "SMALLINT" then do; max = 32767; min = -32768; end
      if col~type == "TINYINT" then do; max = 255; min = 0; end
      if v > max | v < min then self~fail(8115, 16, "Arithmetic overflow error converting expression to data type" col~type~lower || ".")
      return v + 0
    end
    when wordPos(col~type, "DECIMAL MONEY FLOAT") > 0 then do
      if \datatype(inner~strip, "N") then self~fail(8114, 16, "Error converting data type varchar to numeric.")
      if col~type == "FLOAT" then return inner~strip; numeric digits 60; return format(inner~strip, , col~scale)~strip      /* 1.25 is 1.3 in a DECIMAL(5,1), and was 1.2 until v0.1-dev29 */
    end
    when col~type == "DATETIME" | col~type == "DATETIME2" | col~type == "DATE" | col~type == "TIME" then return "'" || .TSqlFunctions~moment(inner, word("SMALL", 1 + \(col~type == "DATETIME" & col~precision = 16)) || col~type) || "'"
    when col~type == "UNIQUEIDENTIFIER" then do
      u = inner~strip~upper
      if u~length \= 36 | verify(u, "0123456789ABCDEF-") > 0 then self~fail(8169, 16, "Conversion failed when converting from a character string to uniqueidentifier.")
      return "'" || u || "'"
    end
    otherwise return "'" || inner~changeStr("'", "''") || "'"
  end

/* ---- UPDATE and DELETE ---- */
::method change
  expose rowCount noCount scope
  use arg statement, verb, answers
  upper = .TSqlText~mask(statement)~upper
  top = ""; output = ""
  if upper~word(2) == "TOP" | upper~word(2)~left(4) == "TOP(" then do
    rest = statement~subWord(2)~substr(4)~strip; if rest~left(1) == "(" then do; e = .TSqlText~closing(rest, 1); top = self~value(rest~substr(2, e - 2)); rest = rest~substr(e + 1); end; else do; top = self~value(rest~word(1)); rest = rest~subWord(2); end
    if \datatype(top, "W") then self~fail(1060, 15, "The number of rows provided for a TOP or FETCH clauses row count parameter must be an integer."); if rest~word(1)~upper == "PERCENT" then self~refuse(verb "TOP with PERCENT."); statement = verb rest~strip; upper = .TSqlText~mask(statement)~upper
  end
  o = .TSqlText~word(upper, "OUTPUT")
  if o > 0 then do
    stop = upper~length + 1; do w over .array~of("FROM", "WHERE"); p = .TSqlText~word(upper, w, o); if p > 0 & p < stop then stop = p; end
    output = statement~substr(o + 6, stop - o - 6)~strip; statement = statement~left(o - 1) || statement~substr(stop); upper = .TSqlText~mask(statement)~upper; if output == "" then self~fail(102, 15, "Incorrect syntax near 'OUTPUT'.")
  end
  whole = statement; mine = self~madeTables~items; statement = self~oneTable(statement, verb); if statement == .nil then do; self~joinedChange(whole, verb, answers, top, output); self~dropMade(mine); return; end; upper = .TSqlText~mask(statement)~upper
  w = .TSqlText~word(upper, "WHERE"); if w = 0 then w = upper~length + 1
  if top \== "" | output \== "" | self~wordAt(upper, "CASE", w) > 0 then do        /* row by row (v0.1-dev24) */
    at = 2; if verb == "DELETE" & upper~word(2) == "FROM" then at = 3; name = statement~word(at); if w > upper~length then tail = ""; else tail = statement~substr(w)
    if \(verb == "DELETE" & statement~left(w - 1)~words > at) & .TSqlText~word(upper, "FROM", upper~wordIndex(at)) = 0 then do
      if verb == "UPDATE" then self~table(name); self~joinedChange(statement~left(w - 1)~strip "FROM" name tail, verb, answers, top, output); self~dropMade(mine); return
    end
  end
  if self~masked(statement)~pos("(SELECT ") > 0 & top == "" & output == "" then do        /* what the engine refuses goes row by row (v0.1-dev27) */
    have = answers~items; probe = statement~substr(w); if verb == "UPDATE" then do; z = .TSqlText~word(upper, "SET"); probe = statement~substr(z + 3, w - z - 3) "FROM" statement~word(2) probe; end; else probe = "1 FROM" statement~word(2 + (upper~word(2) == "FROM")) probe; probe = "SELECT" probe
    fault = .true; if self~hidden(probe) == probe then if \self~sumOutside(probe) then fault = self~plainChange(statement, verb, answers); if fault == .nil then return
    at = 2; if verb == "DELETE" & upper~word(2) == "FROM" then at = 3; name = statement~word(at); tail = ""; if w <= upper~length then tail = statement~substr(w)
    if verb == "UPDATE" & upper~word(3) \== "SET" | verb == "DELETE" & statement~left(w - 1)~words > at then raise syntax 93.900 array(fault)
    do while answers~items > have; answers~delete(answers~last); end; self~joinedChange(statement~left(w - 1)~strip "FROM" name tail, verb, answers); self~dropMade(mine); return
  end
  self~plainWork(statement, verb, answers, mine)
::method plainChange private               /* -> .nil: done, or the fault */
  use arg statement, verb, answers
  mine = self~madeTables~items; signal on syntax; self~plainWork(statement, verb, answers, mine); return .nil
syntax: c = condition("O"); self~dropMade(mine); return self~faultText(c)
::method plainWork private
  expose rowCount noCount scope
  use arg statement, verb, answers, mine
  upper = .TSqlText~mask(statement)~upper
  if verb == "DELETE" then do
    rest = statement~subWord(2)
    if rest~upper~word(1) == "FROM" then rest = rest~subWord(2)
    t = self~table(rest~word(1))
    scope = self~sourcesOrNil("FROM" t~name)
    tail = rest~subWord(2)
    if tail \= "" & tail~upper~word(1) \== "WHERE" then self~refuse("DELETE with FROM and a join, or with an alias.")
    sql = "DELETE FROM" t~name~upper self~ground(tail)
  end
  else do
    t = self~table(statement~word(2))
    scope = self~sourcesOrNil("FROM" t~name)
    p = .TSqlText~word(upper, "SET")
    if p = 0 | upper~word(3) \== "SET" then self~refuse("UPDATE with an alias or a hint.")
    w = .TSqlText~word(upper, "WHERE", p)
    f = .TSqlText~word(upper, "FROM", p)
    if f > 0 then self~refuse("UPDATE ... FROM.")
    if w = 0 then do; sets = statement~substr(p + 3); tail = ""; end
    else do; sets = statement~substr(p + 3, w - p - 3); tail = statement~substr(w); end
    list = .array~new
    do item over .TSqlText~split(sets)
      q = .TSqlText~mask(item)~pos("=")
      if q = 0 then self~fail(102, 15, "Incorrect syntax near '" || item || "'.")
      n = item~left(q - 1)~strip; sign = n~right(1); v = item~substr(q + 1)~strip; if pos(sign, "+-*/%") > 0 then do; n = n~left(n~length - 1)~strip; v = n sign "(" || v || ")"; end        /* SET N += 1 */
      col = t~column(n)
      if col == .nil then self~fail(207, 16, "Invalid column name '" || n || "'.")
      if col~identity then self~fail(8102, 16, "Cannot update identity column '" || col~name || "'.")
      if v~upper == "DEFAULT" then v = self~defaultOf(col)
      else v = self~fitLiteral(col, self~ground(v))
      list~append(col~name~upper "=" v)
    end
    sql = "UPDATE" t~name~upper "SET" list~makeString("L", ", ") self~ground(tail)
    clash = self~updateClash(t, list, self~ground(tail))
    if clash \== .nil then do; rowCount = 0; self~keyFault(t, clash); end
  end
  r = self~db~execute(sql)
  if r~status \== .Error~SUCCESS & verb == "UPDATE" then if self~wordAt(upper, "CASE", 1) > 0 then if r~message~string~pos("CASE") > 0 then do        /* N = CASE WHEN M IN (1, 2) ...: the engine has it in SELECT only (v0.1-dev25) */
    self~joinedChange("UPDATE" t~name statement~substr(p, w0(w, statement) - p)~strip "FROM" t~name tail, verb, answers); self~dropMade(mine); return
  end
  if r~status \== .Error~SUCCESS then do; rowCount = 0; self~engineFault(r, t~name, t); end
  rowCount = r~affectedRows
  if \noCount then answers~append(.TSqlAnswer~done(verb, rowCount))

/* UPDATE a SET a.N = 1 FROM dbo.T AS a WHERE a.Id = 2, and DELETE FROM a FROM dbo.T AS a WHERE ...: of one table it is
   UPDATE T SET N = 1 WHERE Id = 2 (v0.1-dev20).  Entity Framework writes them so.  With a second table it is refused as before. */
::method oneTable
  use arg statement, verb
  upper = .TSqlText~mask(statement)~upper; at = 2; if verb == "DELETE" & upper~word(2) == "FROM" then at = 3
  f = .TSqlText~word(upper, "FROM", upper~wordIndex(at)); if f = 0 then return statement
  w = .TSqlText~word(upper, "WHERE", f); if w = 0 then w = statement~length + 1
  from = statement~substr(f + 4, w - f - 4)~strip
  if from~pos(",") > 0 | .TSqlText~word(from~upper, "JOIN") > 0 then return .nil                         /* joinedChange */
  if from~pos("(") > 0 | from~words > 3 | (from~words = 3 & from~word(2)~upper \== "AS") | from = "" then return statement
  if self~masked(statement)~pos("(SELECT ") > 0 then return .nil                                       /* joinedChange (v0.1-dev27) */
  name = from~word(1); alias = from~word(from~words); if from~words = 1 then alias = name~substr(name~lastPos(".") + 1)
  target = statement~word(at)
  if target~upper \== alias~upper & target~upper \== name~upper then return statement
  head = statement~subWord(1, at - 1) name statement~substr(statement~wordIndex(at) + target~length, f - statement~wordIndex(at) - target~length)
  return self~withoutPrefix(head~strip statement~substr(w), alias)

/* a.N becomes N, outside of quotes.  In a subquery a name could mean another table then, so that is refused. */
::method withoutPrefix
  use arg text, alias
  masked = .TSqlText~mask(text)~upper
  if masked~pos("SELECT") > 0 then self~refuse("UPDATE or DELETE ... FROM with a subquery.")
  what = alias~upper || "."; from = 1
  do forever
    p = masked~pos(what, from); if p = 0 then return text
    from = p + 1
    if p > 1 then if .TSqlText~nameChar(masked~subChar(p - 1)) | masked~subChar(p - 1) == "." then iterate
    text = text~left(p - 1) || text~substr(p + what~length); masked = .TSqlText~mask(text)~upper; from = p
  end

/* ---- keys without case ----
   SQL Server's usual collation takes Ann and ann for one value, also in PRIMARY KEY and UNIQUE.  The engine
   compares the characters of a key.  So a key that has a text column is looked at here, before the engine
   writes.  A NULL in a key column is not looked at.  A table made before v0.1-dev8 has no keys in the
   catalogue and stays as it was.                                                                              */
::method textKeys
  use arg t
  list = .array~new
  do k over t~keys
    do i = 2 to k~items
      c = t~column(k[i])
      if c \== .nil then if c~isText then do; list~append(k); leave; end
    end
  end
  return list

::method keyFault
  use arg t, k
  if k[1] == "P" then self~fail(2627, 14, "Violation of PRIMARY KEY constraint 'PK_" || t~name || "'. Cannot insert duplicate key in object 'dbo." || t~name || "'.")
  self~fail(2627, 14, "Violation of UNIQUE KEY constraint. Cannot insert duplicate key in object 'dbo." || t~name || "'.")

/* cols: the names of the columns in capitals; fulls: for each row its values as SQL writes them.  Gives the key that fails, or .nil. */
::method insertClash
  use arg t, cols, fulls
  do k over self~textKeys(t)
    seen = .set~new
    do full over fulls
      parts = .array~new; tuple = ""; hasNull = .false
      do i = 2 to k~items
        at = cols~index(k[i])
        if at == .nil then do; hasNull = .true; leave; end
        v = full[at]
        if v~upper == "NULL" then do; hasNull = .true; leave; end
        parts~append(k[i] "=" v)
        kt = self~keyText(v)
        tuple ||= kt~length || ":" || kt || "00"x
      end
      if hasNull then iterate
      if seen~hasIndex(tuple) then return k
      seen~put(tuple)
      r = self~db~execute("SELECT COUNT(*) AS C1 FROM" t~name~upper "WHERE" parts~makeString("L", " AND "))
      if r~status == .Error~SUCCESS then if r~rows~items > 0 then if r~rows[1]~values["C1"] > 0 then return k
    end
  end
  return .nil

/* A value of a key as it is compared: capitals, no blanks at the end; a text in quotes without its quotes. */
::method keyText
  use arg v
  if v == .nil then return .nil
  v = v~string
  if v~left(1) == "'" & v~right(1) == "'" & v~length >= 2 then v = v~substr(2, v~length - 2)~changeStr("''", "'")
  return v~upper~strip("T")

/* list: "COLUMN = value" of the SET; tail: the WHERE, as the engine gets it.  Gives the key that would fail, or .nil. */
::method updateClash
  use arg t, list, tail
  set = .directory~new
  do item over list
    parse var item name " = " v
    set[name~strip] = v
  end
  do k over self~textKeys(t)
    touched = .false
    do i = 2 to k~items; if set~hasIndex(k[i]) then touched = .true; end
    if \touched then iterate
    was = .array~new; will = .array~new
    do i = 2 to k~items
      was~append(k[i] "AS C" || (i - 1))
      if set~hasIndex(k[i]) then will~append(set[k[i]] "AS C" || (i - 1))
      else will~append(k[i] "AS C" || (i - 1))
    end
    all = self~tuples(self~db~execute("SELECT" was~makeString("L", ", ") "FROM" t~name~upper), k~items - 1, .false)
    old = self~tuples(self~db~execute("SELECT" was~makeString("L", ", ") "FROM" t~name~upper tail), k~items - 1, .false)
    new = self~tuples(self~db~execute("SELECT" will~makeString("L", ", ") "FROM" t~name~upper tail), k~items - 1, .true)
    if all == .nil | old == .nil | new == .nil then iterate          /* the engine will say what is wrong with the statement */
    rest = .bag~new
    do x over all; rest~put(x); end
    do x over old; if rest~hasIndex(x) then rest~remove(x); end
    others = .set~new
    do x over rest; if x \== "" then others~put(self~folded(x)); end
    seen = .set~new
    do x over new
      if x == "" then iterate
      if others~hasIndex(x) | seen~hasIndex(x) then return k
      seen~put(x)
    end
  end
  return .nil

/* The rows of an answer as one text each; "" when a value is NULL.  folded: as a key compares them. */
::method tuples
  use arg r, n, folded
  if r~status \== .Error~SUCCESS then return .nil
  list = .array~new
  do row over r~rows
    tuple = ""
    do i = 1 to n
      v = row~values["C" || i]
      if v == .nil then do; tuple = ""; leave; end
      v = v~string
      if folded then v = v~upper~strip("T")
      tuple ||= v~length || ":" || v || "00"x
    end
    list~append(tuple)
  end
  return list

::method folded
  use arg tuple
  out = ""
  do while tuple \== ""
    parse var tuple n ":" rest
    v = rest~left(n)~upper~strip("T")
    out ||= v~length || ":" || v || "00"x
    tuple = rest~substr(n + 2)
  end
  return out

/* ---- UNION, UNION ALL, EXCEPT, INTERSECT ----
   Each part is asked by itself.  INTERSECT goes first, the rest from the left (until v0.1-dev19 from the right: a UNION ALL b UNION c
   kept what is double in a).  ORDER BY at the end is for the whole, by a name of the first list or a number (v0.1-dev20). */
::method combined
  expose rowCount
  use arg statement, answers
  parts = .array~new; ops = .array~new; text = statement; from = 1
  do forever
    masked = .TSqlText~mask(text)~upper; p = 0; op = ""
    do w over .array~of("UNION", "EXCEPT", "INTERSECT")
      q = .TSqlText~word(masked, w); if q > 0 & (p = 0 | q < p) then do; p = q; op = w; end
    end
    if p = 0 then leave
    parts~append(text~left(p - 1)~strip); text = text~substr(p + op~length)~strip
    if text~word(1)~upper == "ALL" then do
      if op \== "UNION" then self~refuse(op "ALL.")
      op = "UNION ALL"; text = text~subWord(2)
    end
    ops~append(op)
  end
  masked = .TSqlText~mask(text)~upper; order = ""; skip = 0; take = ""
  o = .TSqlText~word(masked, "ORDER")
  if o > 0 then do
    order = text~substr(o); text = text~left(o - 1)~strip
    f = .TSqlText~word(.TSqlText~mask(order)~upper, "OFFSET")
    if f > 0 then do
      paging = self~ground(order~substr(f))~upper~translate("  ", "()"); order = order~left(f - 1)
      skip = paging~word(2); n = wordPos("FETCH", paging); if n > 0 then take = paging~word(n + 2)
      if \datatype(skip, "W") | (take \== "" & \datatype(take, "W")) then self~refuse("OFFSET ... FETCH after UNION with other than numbers.")
    end
  end
  parts~append(text); tables = .array~new
  do part over parts
    if part~left(1) == "(" then if .TSqlText~closing(part, 1) = part~length then part = part~substr(2, part~length - 2)~strip
    if part~word(1)~upper \== "SELECT" then self~fail(102, 15, "Incorrect syntax near '" || part~word(1) || "'.")
    if .TSqlText~word(.TSqlText~mask(part)~upper, "ORDER") > 0 & part \== parts~lastItem then self~fail(156, 15, "Incorrect syntax near the keyword '" || ops[1]~word(1) || "'.")
    got = .array~new; self~select(part, got); tables~append(got[1])
    if got[1]~columns~items \= tables[1]~columns~items then self~fail(205, 16, "All queries combined using a UNION, INTERSECT or EXCEPT operator must have an equal number of expressions in their target lists.")
  end
  columns = self~commonColumns(tables)
  do k = 1 to columns~items; if columns[k]~type \== "DECIMAL" & columns[k]~type \== "MONEY" then iterate; if columns[k]~type == "DECIMAL" then columns[k]~precision = 38; do t over tables; ignore = self~holds(columns[k], t~rows, k); end; end      /* 2 is 2.00 beside a DECIMAL(9,2) (v0.1-dev29) */
  lists = .array~new; do t over tables; lists~append(t~rows); end
  do while ops~hasItem("INTERSECT")
    k = ops~index("INTERSECT"); lists[k] = self~merged("INTERSECT", lists[k], lists[k + 1], columns); lists~delete(k + 1); ops~delete(k)
  end
  rows = lists[1]; do k = 1 to ops~items; rows = self~merged(ops[k], rows, lists[k + 1], columns); end
  if order \== "" then do
    keys = .array~new; at = .array~new
    do item over .TSqlText~split(order~subWord(3))
      down = .false; w = item~word(item~words)~upper
      if w == "ASC" | w == "DESC" then do; down = w == "DESC"; item = item~subWord(1, item~words - 1); end
      item = item~strip; n = 0
      if datatype(item, "W") then n = item
      else do k = 1 to columns~items while n = 0
        if columns[k]~name~upper == self~bareName(item) then n = k
      end
      if n < 1 | n > columns~items then self~fail(104, 16, "ORDER BY items must appear in the select list if the statement contains a UNION, INTERSECT or EXCEPT operator.")
      keys~append(.array~of(down, columns[n]~isText)); at~append(n)
    end
    pairs = .array~new
    do r over rows; extra = .array~new; do n over at; extra~append(r[n]); end; pairs~append(.array~of(r, extra)); end
    pairs~stableSortWith(.TSqlOrder~new(keys)); last = pairs~items; if take \== "" then last = min(last, skip + take)
    rows = .array~new; do k = skip + 1 to last; rows~append(pairs[k][1]); end
  end
  rowCount = rows~items
  answers~append(self~counted(.TSqlAnswer~table(columns, rows)))

/* the type of each column of the whole: of two numbers the wider one; else that of the first part */
::method commonColumns
  use arg tables
  out = .array~new; rank = "BIT TINYINT SMALLINT INT BIGINT DECIMAL MONEY FLOAT"
  do k = 1 to tables[1]~columns~items
    best = tables[1]~columns[k]; name = best~name
    do t over tables
      c = t~columns[k]; x = rank~wordPos(c~type); y = rank~wordPos(best~type)
      if x > y & y > 0 then do; if c~type == "DECIMAL" & best~type == "DECIMAL" then c~scale = max(c~scale, best~scale); best = c; end
      else if x = y & best~type == "DECIMAL" then if c~scale > best~scale then best = c      /* 1.2345 beside a DECIMAL(9,2) lost two places until v0.1-dev28 */
      else if c~isText & best~isText & best~length >= 0 & (c~length < 0 | c~length > best~length) then best = c
    end
    out~append(best~named(name))
  end
  return out

::method merged
  use arg op, left, right, columns
  rows = .array~new
  if op == "UNION ALL" then do; rows~appendAll(left); rows~appendAll(right); return rows; end
  seen = .set~new; there = .set~new
  if op == "UNION" then do; all = left~copy; all~appendAll(right); end
  else do; all = left; do r over right; there~put(self~rowKey(r, columns)); end; end
  do r over all
    key = self~rowKey(r, columns)
    if seen~hasIndex(key) then iterate
    if op == "EXCEPT" then if there~hasIndex(key) then iterate
    if op == "INTERSECT" then if \there~hasIndex(key) then iterate
    seen~put(key); rows~append(r)
  end
  return rows

::method rowKey
  use arg r, columns
  numeric digits 40; key = ""
  do k = 1 to columns~items
    v = r[k]
    if v == .nil then do; key ||= "00"x || "N"; iterate; end
    if columns[k]~isText then v = v~upper~strip("T"); else if datatype(v, "N") then v = bareNumber(v)      /* 2.00 is 2 (v0.1-dev29) */
    key ||= "00"x || "V" || v
  end
  return key

/* ---- groups worked out here (v0.1-dev21) ----
   When the engine cannot do a query with sums (MAX(N * 2), HAVING SUM(N) / 2 = 3, DISTINCT over a worked out sum), it is asked for the
   rows alone: the terms of GROUP BY and what stands in the sums.  The rest is done here.  .nil: this cannot do it either. */
::method groupsHere
  use arg whole, items, sources, terms, distinct, top
  masked = .TSqlText~mask(whole)~upper; stop = masked~length + 1; place = .directory~new
  do w over .array~of("GROUP", "HAVING", "ORDER", "OFFSET")
    p = .TSqlText~word(masked, w); place[w] = p; if p > 0 & p < stop then stop = p
  end
  head = whole~left(stop - 1); wants = .array~new; kinds = .array~new; sums = .false
  do i = 1 to items~items; wants~append(self~ground(items[i][1])); end
  having = 0; if place["HAVING"] > 0 then do
    e = masked~length + 1; if place["ORDER"] > 0 then e = place["ORDER"]
    wants~append("CASE WHEN" whole~substr(place["HAVING"] + 6, e - place["HAVING"] - 6)~strip "THEN 1 ELSE 0 END"); having = wants~items
  end
  keys = .array~new; skip = 0; take = ""
  if place["ORDER"] > 0 then do
    rest = whole~substr(place["ORDER"]); o = .TSqlText~word(.TSqlText~mask(rest)~upper, "OFFSET")
    if o > 0 then do
      paging = rest~substr(o)~upper~translate("  ", "()"); rest = rest~left(o - 1); skip = paging~word(2)
      f = wordPos("FETCH", paging); if f > 0 then take = paging~word(f + 2); if \datatype(skip, "W") | (take \== "" & \datatype(take, "W")) then return .nil
    end
    do item over .TSqlText~split(rest~subWord(3))
      down = .false; w = item~word(item~words)~upper; if w == "ASC" | w == "DESC" then do; down = w == "DESC"; item = item~subWord(1, item~words - 1); end; item = item~strip; n = 0
      if datatype(item, "W") then do; if item < 1 | item > items~items then self~fail(108, 16, "The ORDER BY position number" item "is out of range of the number of items in the select list."); n = item + 0; end
      else do i = 1 to items~items while n = 0
        if items[i][2]~upper == item~upper then n = i; else if wants[i]~space(0)~upper == item~space(0)~upper then n = i
        else if items[i][3] \== .nil & .TSqlText~isName(item) then if items[i][3]~name~upper == self~bareName(item) then n = i
      end
      if n = 0 then do; if distinct then self~fail(145, 15, "ORDER BY items must appear in the select list if SELECT DISTINCT is specified."); wants~append(item); n = wants~items; end
      keys~append(.array~of(down, n))
    end
  end
  asked = .array~new; asks = .directory~new; split = .array~new
  do t over terms; if \asks~hasIndex("G" t~upper) then do; asked~append(t); asks["G" t~upper] = asked~items; end; end; grouped = asked~items; calls = .directory~new
  do i = 1 to wants~items
    if .TSqlText~mask(wants[i])~upper~pos("SELECT ") > 0 then return .nil
    s = self~splitTerms(wants[i], terms, sources); split~append(s)
    do w over s[2]
      if asks~hasIndex("G" w~upper) then iterate
      p = w~pos("("); f = ""; if p > 1 then f = w~left(p - 1)~upper
      if wordPos(f, "SUM COUNT AVG MIN MAX STRING_AGG") = 0 then self~fail(8120, 16, "Column '" || w || "' is invalid in the select list because it is not contained in either an aggregate function or the GROUP BY clause.")
      sums = .true; if calls~hasIndex(w~upper) then iterate
      a = w~substr(p + 1, w~length - p - 1)~strip; single = a~word(1)~upper == "DISTINCT"; if single then a = a~subWord(2)
      if a == "*" then a = "1"; more = .nil
      if f == "STRING_AGG" then do
        l = .TSqlText~split(a); if l~items < 2 then self~fail(174, 15, "The STRING_AGG function requires 2 argument(s)."); a = l[1]; more = .array~of(self~value(l[2]), .array~new)
        do z = 3 to l~items by 2; y = l[z]; if \asks~hasIndex("A" y~upper) then do; asked~append(y); asks["A" y~upper] = asked~items; end; more[2]~append(.array~of(l[z + 1] = 1, asks["A" y~upper], self~kindOf(y, whole) == "TEXT")); end
      end
      if \asks~hasIndex("A" a~upper) then do; asked~append(a); asks["A" a~upper] = asked~items; end
      calls[w~upper] = .array~of(f, single, asks["A" a~upper], self~kindOf(a, whole) == "TEXT", more)
    end
  end
  if \sums & terms~items = 0 then return .nil
  list = .array~new; do k = 1 to asked~items; list~append(asked[k] "AS Q" || k); end
  r = self~db~execute("SELECT" list~makeString("L", ", ") head); if r~status \== .Error~SUCCESS then return .nil
  text = .array~new; do k = 1 to grouped; text~append(self~kindOf(asked[k], whole) == "TEXT"); end
  groups = .directory~new; order = .array~new; if terms~items = 0 then do; groups["."] = .array~new; order~append("."); end
  do row over r~rows
    v = row~values; key = "."
    do k = 1 to grouped; x = v["Q" || k]; if x == .nil then key ||= "N;"; else do; x = x~string; if text[k] then x = x~upper~strip("T"); else if datatype(x, "N") then x = bareNumber(x); key ||= x~length || ":" || x; end; end
    if \groups~hasIndex(key) then do; groups[key] = .array~new; order~append(key); end; groups[key]~append(v)
  end
  pairs = .array~new
  do key over order
    g = groups[key]; known = .directory~new
    do w over calls~allIndexes; known[w] = self~sumOf(calls[w], g); end
    got = .array~new(wants~items); good = .true
    do i over self~havingFirst(wants~items, having)
      values = .directory~new; s = split[i]
      do k = 1 to s[2]~items
        w = s[2][k]~upper; name = "C" || i; if k > 1 then name = "G" || i || "X" || k
        if asks~hasIndex("G" w) then x = g[1]["Q" || asks["G" w]]; else x = known[w]
        if x \== .nil then values[name] = x~string
      end
      if s[2]~items = 0 then x = self~value(wants[i])
      else if s[2]~items = 1 & s[1][1] = "" & s[1][2] = "" then x = values["C" || i]
      else x = self~sumsTogether(s, i, values)
      if x \== .nil then x = x~string; got[i] = x
      if i = having then if x \= 1 then do; good = .false; leave; end
    end
    if \good then iterate
    line = got~section(1, items~items); do while line~size < items~items; line~append(.nil); end
    extra = .array~new; do k over keys; extra~append(got[k[2]]); end; pairs~append(.array~of(line, extra))
  end
  if distinct then do
    fold = .array~new; do i = 1 to items~items; if self~kindOf(wants[i], whole) == "TEXT" then fold~append(i); else if self~loose(wants[i], whole) then fold~append("N" || i); end; seen = .set~new; kept = .array~new
    do p over pairs; key = self~foldedKey(p[1], items~items, fold); if \seen~hasIndex(key) then do; seen~put(key); kept~append(p); end; end; pairs = kept
  end
  if keys~items > 0 then do; l = .array~new; do k over keys; l~append(.array~of(k[1], self~kindOf(wants[k[2]], whole) == "TEXT")); end; pairs~stableSortWith(.TSqlOrder~new(l)); end
  last = pairs~items; if take \== "" then last = min(last, skip + take); if top \== "" then last = min(last, skip + top)
  rows = .array~new; do i = skip + 1 to last; rows~append(pairs[i][1]); end; return rows

::method havingFirst private               /* the numbers 1 to n, that of HAVING before the others */
  use arg n, having
  out = .array~new; if having > 0 then out~append(having); do i = 1 to n; if i \= having then out~append(i); end; return out

/* one sum of one group; call: .Array(name, DISTINCT?, number of the asked item, text?) */
::method sumOf private
  use arg call, group
  numeric digits 40; n = 0; best = .nil; total = 0; seen = .set~new
  if call[1] == "STRING_AGG" then do       /* NULL is left out; WITHIN GROUP sorts */
    l = .array~new; how = .array~new; do o over call[5][2]; how~append(.array~of(o[1], o[3])); end
    do v over group; x = v["Q" || call[3]]; if x == .nil then iterate; y = .array~new; do o over call[5][2]; z = v["Q" || o[2]]; if z \== .nil then z = z~string; y~append(z); end; l~append(.array~of(x~string, y)); end
    if l~items = 0 then return .nil; if how~items > 0 then l~stableSortWith(.TSqlOrder~new(how)); by = call[5][1]; if by == .nil then by = ""; t = .array~new; do x over l; t~append(x[1]); end; return t~makeString("L", by~string)
  end
  do v over group
    x = v["Q" || call[3]]; if x == .nil then iterate; x = x~string
    if call[2] then do; k = x; if call[4] then k = x~upper~strip("T"); else if datatype(x, "N") then k = bareNumber(x); if seen~hasIndex(k) then iterate; seen~put(k); end
    n += 1
    select case call[1]
      when "SUM", "AVG" then do; if \datatype(x, "N") then self~fail(8117, 16, "Operand data type varchar is invalid for" call[1]~lower "operator."); total += x; end
      when "MIN", "MAX" then do
        if best == .nil then do; best = x; iterate; end
        if \call[4] & datatype(x, "N") & datatype(best, "N") then c = sign(x - best); else do; a = x~upper~strip("T"); b = best~upper~strip("T"); c = 0; if a << b then c = -1; if a >> b then c = 1; end
        if c = -1 & call[1] == "MIN" | c = 1 & call[1] == "MAX" then best = x
      end
      otherwise nop
    end
  end
  select case call[1]
    when "COUNT" then return n
    when "MIN", "MAX" then return best
    when "SUM" then do; if n = 0 then return .nil; return total; end
    otherwise if n = 0 then return .nil; return .TSqlFunctions~new~sqlFunction("TSQLDIV", .array~of(total, n), .nil)
  end

/* A piece of SQL taken apart at its sums, at the terms of GROUP BY and at its columns: .Array(what is between, those) */
::method splitTerms private
  use arg text, terms, sources
  masked = .TSqlText~mask(text)~upper; between = .array~new; wanted = .array~new; open = 1; i = 1
  worked = .array~new; do t over terms; if \.TSqlText~isName(t) then worked~append(t); end
  do while i <= masked~length
    c = masked~subChar(i); before = " "; if i > 1 then before = masked~subChar(i - 1); e = 0
    if \.TSqlText~nameChar(before) & before \== "." then do t over worked; if text~substr(i, t~length)~caselessEquals(t) then do; e = i + t~length; leave; end; end
    if e = 0 then do
      if c == "'" then do; i = masked~pos("'", i + 1); if i = 0 then leave; i += 1; iterate; end
      if \.TSqlText~nameChar(c) then do; i += 1; iterate; end
      k = i; do while k <= masked~length; if \.TSqlText~nameChar(masked~subChar(k)) & masked~subChar(k) \== "." then leave; k += 1; end
      w = masked~substr(i, k - i); called = masked~substr(k)~strip("L")~left(1) == "("
      if called & wordPos(w, "SUM COUNT AVG MIN MAX STRING_AGG") > 0 then do; q = masked~pos("(", k); e = .TSqlText~closing(text, q) + 1; if e = 1 then do; i = k; iterate; end; end
      else if \called & self~namesOutside(text~substr(i, k - i), sources)~items > 0 then e = k
      else do; i = k; iterate; end
    end
    between~append(text~substr(open, i - open)); wanted~append(text~substr(i, e - i)~strip); open = e; i = e
  end
  between~append(text~substr(open)); return .array~of(between, wanted)

/* ---- SELECT ---- */
::method select
  expose scope rowCount variables
  use arg statement, answers
  made = self~madeTables; mine = made~items; signal on syntax
  text = self~windows(self~applied(self~innerFirst(self~outerSum(self~viewsIn(self~hidden(statement)))))); have = answers~items
  if \self~isHard(text) then do; self~selectFrom(text, answers); self~dropMade(mine); return; end
  do round = 1 to 60                       /* what the engine refuses goes on in steps (v0.1-dev27) */
    fault = self~plainly(text, answers); if fault == .nil then do; self~dropMade(mine); return; end
    do while answers~items > have; answers~delete(answers~last); end; new = self~related(text); if new == text then raise syntax 93.900 array(fault); text = new
  end
  self~refuse("a statement of so many steps.")
syntax:
  c = condition("O"); self~dropMade(mine); raise syntax 93.900 array(self~faultText(c))
/* ---- FROM E ... (SELECT ... FROM E x ... E.Pay): there E is the table outside (v0.1-dev33) ----
   NoSQLServer finds the table of x under its plain name too and took the row of x.  So the table outside gets a name of its own. */
::method hidden
  use arg text
  full = self~masked(text); if full~pos("(SELECT ") = 0 then return text; masked = self~outsideOf(full); if masked~word(1) \== "SELECT" then return text; f = .TSqlText~word(masked, "FROM"); if f = 0 then return text
  stop = masked~length + 1; do x over .array~of("WHERE", "GROUP", "ORDER", "HAVING", "OFFSET"); p = .TSqlText~word(masked, x, f); if p > 0 & p < stop then stop = p; end
  i = f; expects = .false
  do while i < stop
    c = masked~subChar(i); if c == "'" then do; i = masked~pos("'", i + 1) + 1; if i = 1 then return text; iterate; end; if \.TSqlText~nameChar(c) then do; if c == "," then expects = .true; if c \== " " & c \== "," then expects = .false; i += 1; iterate; end
    e = self~nameEnd(masked, i); w = masked~substr(i, e - i); at = e; first = i; now = expects; expects = wordPos(w, "FROM JOIN") > 0; i = e; if \now then iterate
    k = self~nextName(masked, e); n = w~substr(w~lastPos(".") + 1); if k[1] == "AS" then k = self~nextName(masked, k[2] + 2); named = k[1] \== "" & k[2] < stop & wordPos(k[1], "ON WHERE GROUP ORDER HAVING JOIN INNER LEFT RIGHT FULL CROSS OUTER UNION EXCEPT INTERSECT OFFSET SET FOR WITH") = 0
    if named then do; n = k[1]; first = k[2]; at = first + n~length; i = at; end; if n~left(1) == "@" then iterate      /* with a name of its own, which is that of a table inside: FROM F E ... (SELECT ... FROM E x ...) */
    hit = .false; own = .array~new; p = 1
    do forever       /* each subquery: does it read N, and only under another name? */
      p = full~pos("(SELECT ", p); if p = 0 then leave; z = .TSqlText~closing(text, p); if z = 0 then return text; m = full~substr(p, z - p + 1); if self~wordAt(m, n, 1) > 0 then do; l = self~named(text~substr(p + 1, z - p - 1))[1]; if l~hasIndex(n) then own~append(.array~of(p, z)); else hit = .true; end; p += 1
    end
    if \hit then iterate; new = "ZQO" || n~translate("_", "#"); out = text; z = full~length; changed = .false
    do while z > 0
      p = full~lastPos(n || ".", z); if p = 0 then leave; z = p - 1; q = p; if p > 1 then do; c = full~subChar(p - 1); if c == "." then do; q = full~left(p - 1)~lastPos("DBO."); if q + 4 \= p then iterate; if q > 1 then if full~subChar(q - 1) == "." | .TSqlText~nameChar(full~subChar(q - 1)) then iterate; end; else if .TSqlText~nameChar(c) then iterate; end
      skip = p >= first & p < at; do x over own; if p > x[1] & p < x[2] then skip = .true; end; if skip then iterate
      out = out~left(q - 1) || new || out~substr(p + n~length); changed = .true; if p < at then do; at += new~length - (p - q + n~length); first += new~length - (p - q + n~length); end
    end
    if changed then do; if named then return out~left(first - 1) || new || out~substr(at); return out~left(at - 1) new || out~substr(at); end
  end
  return text
/* SUM(x.N * o.K) of a subquery in WHERE, o being outside: the engine finds no row at all, silently; so it is asked for each row (v0.1-dev33) */
::method outerSum private
  use arg text
  if self~sumOutside(text) then return self~related(text); return text
::method sumOutside private
  use arg text
  if text~word(1)~upper \== "SELECT" then return .false; full = self~masked(text); if full~pos("(SELECT ") = 0 then return .false; masked = self~outsideOf(full); f = .TSqlText~word(masked, "FROM"); if f = 0 then return .false
  stop = masked~length + 1; do x over .array~of("WHERE", "GROUP", "ORDER", "HAVING", "OFFSET"); p = .TSqlText~word(masked, x, f); if p > 0 & p < stop then stop = p; end; if full~substr(f, stop - f)~pos("SELECT ") > 0 then return .false
  outer = self~named(text~substr(f, stop - f))[1]; at = stop
  do forever
    p = full~pos("(SELECT ", at); if p = 0 then return .false; e = .TSqlText~closing(text, p); if e = 0 then return .false; at = e; q = text~substr(p + 1, e - p - 1); m = self~masked(q); do x over self~outerPlaces(q, outer); if self~inSum(m, x[1]) then return .true; end
  end
::method speaksOutside private             /* has a query a name A.N where A is no table of it? */
  use arg query
  seen = self~named(query); m = self~masked(query); i = 1
  do while i <= m~length
    c = m~subChar(i); if c == "'" then do; i = m~pos("'", i + 1) + 1; if i = 1 then leave; iterate; end; if \.TSqlText~nameChar(c) then do; i += 1; iterate; end; e = self~nameEnd(m, i); w = m~substr(i, e - i); at = i; i = e
    if seen[2]~hasIndex(at) | w~pos(".") = 0 | datatype(w, "N") | w~left(1) == "@" | m~substr(e)~strip("L")~left(1) == "(" then iterate; a = w~left(w~lastPos(".") - 1); if \seen[1]~hasIndex(a~substr(a~lastPos(".") + 1)) then return .true
  end
  return .false
/* NULL IS NULL, 5 IS NOT NULL: what stands there when a parameter does, WHERE @p IS NULL OR N = @p; the engine takes a column only (v0.1-dev33) */
::method nullTests private
  use strict arg text
  at = 1
  do forever
    m = .TSqlText~mask(text); p = self~wordAt(m, "IS", at); if p = 0 then return text; at = p + 2; rest = m~substr(p + 2); not = rest~word(1) == "NOT"; if rest~word(1 + not) \== "NULL" then do; z = rest~word(1 + not); if z~left(4) \== "NULL" then iterate; if .TSqlText~nameChar(z~substr(5, 1)) then iterate; end
    e = p + 1 + rest~wordIndex(1 + not) + 4; b = m~left(p - 1)~strip("T"); s = self~atomBefore(m, b~length); if s = 0 then iterate; x = text~substr(s, b~length - s + 1)~strip; do while x~left(1) == "("; if .TSqlText~closing(x, 1) \= x~length then leave; x = x~substr(2, x~length - 2)~strip; end
    b = m~left(s - 1)~strip("T"); unary = .false; c = b~right(1); if c \== "" then if pos(c, "+-*/%&|^~") > 0 then do; if c == "-" then do; z = b~left(b~length - 1)~strip("T"); c = z~right(1); unary = c == ""; if \unary then unary = pos(c, "(,=<>") > 0; if \unary then unary = wordPos(z~translate(" ", "()")~word(z~translate(" ", "()")~words), "WHERE AND OR NOT WHEN ON HAVING") > 0; if unary then b = z; end
      if \unary then do; do while b \== ""; if pos(b~right(1), "+-*/%") = 0 then leave; z = self~atomBefore(m, b~length - 1); if z = 0 then leave; s = z; b = m~left(s - 1)~strip("T"); end; o = m~left(p - 1)~strip("T")~length; text = text~left(s - 1) || "(" || text~substr(s, o - s + 1) || ")" || text~substr(o + 1); at = p + 4; iterate; end      /* N + 5 IS NULL: in brackets the engine knows it */
      s = b~length + 1; end
    select
      when x == "NULL" then v = 1
      when datatype(x, "N") then v = 0
      when x~left(1) == "'" then do; if .TSqlText~mask(x)~pos("'", 2) \= x~length then iterate; v = 0; end
      when x~left(10) == "TSQLCAST('" then do; if .TSqlText~closing(x, 9) \= x~length then iterate; v = 0; end
      otherwise if unary then do; o = m~left(p - 1)~strip("T")~length; text = text~left(s - 1) || " (0 " || text~substr(s, o - s + 1) || ")" || text~substr(o + 1); at = p + 6; iterate; end; else iterate
    end
    new = "(1 =" (v \= not) || ")"; if s > 1 then new = " " || new; text = text~left(s - 1) || new || text~substr(e); at = s + new~length
  end
/* ~N is -1 - N, and ~F of a BIT 1 - F (v0.1-dev33) */
::method complements private
  use strict arg text
  at = 1
  do forever
    m = .TSqlText~mask(text); p = 0; i = at; do while i <= m~length; c = m~subChar(i); if c == "'" then do; i = m~pos("'", i + 1); if i = 0 then return text; end; else if c == "~" then do; p = i; leave; end; i += 1; end; if p = 0 then return text
    q = m~verify(" ", "N", p + 1); if q = 0 then self~fail(102, 15, "Incorrect syntax near '~'."); if m~subChar(q) == "~" then do; at = q; z = text~substr(q); new = self~complements(z); text = text~left(q - 1) || new; m = .TSqlText~mask(text); at = 1; end
    e = self~atomAfter(m, p + 1); if e = 0 then self~fail(102, 15, "Incorrect syntax near '~'."); x = text~substr(p + 1, e - p)~strip; base = "-1"; if .TSqlText~isName(x) then do; col = self~columnNamed(x, text); if col \== .nil then if col~type == "BIT" then base = "1"; end
    new = "(" || base "-" x || ")"; text = text~left(p - 1) || new || text~substr(e + 1); at = p + 1
  end
/* INT + INT beyond 2147483647 is error 8115 (v0.1-dev33).  Only where every part is known to be no wider than INT. */
::method onlyInts private
  use strict arg expression, sources, types = "INT SMALLINT TINYINT BIT", most = 2147483647
  e = expression~upper; m = .TSqlText~mask(e); if m~pos("SELECT") > 0 | m~pos(" OVER") > 0 then return .false; i = 1; any = .false
  do while i <= m~length
    c = m~subChar(i); if c == "'" then return .false; if \.TSqlText~nameChar(c) then do; i += 1; iterate; end; z = self~nameEnd(m, i); w = m~substr(i, z - i); i = z
    if datatype(w, "N") then do; numeric digits 40; if \datatype(w, "W") | w~pos(".") > 0 then return .false; if w > most then return .false; any = .true; iterate; end
    if m~substr(z)~strip("L")~left(1) == "(" then do; if wordPos(w, "SUM MAX MIN ABS COALESCE ISNULL NULLIF COUNT SQUARE") = 0 | w == "SQUARE" then return .false; iterate; end
    if wordPos(w, "CASE WHEN THEN ELSE END NULL") > 0 then iterate; if sources == .nil then return .false; col = self~columnOrNil(w, sources); if col == .nil then return .false; if wordPos(col~type, types) = 0 then return .false; any = .true
  end
  return any
::method plainly private                   /* -> .nil: done, or the fault */
  use arg text, answers
  signal on syntax; self~selectFrom(text, answers); return .nil
syntax: return self~faultText(condition("O"))

::method faultText private
  use arg c
  add = c~additional; if add \== .nil then if add~items > 0 then return add[1]
  return c~message

/* ---- views (v0.1-dev25) ----
   The text is kept in the folder of the database, mssql.views, so a transaction has its own.  A statement that reads a view asks it
   first, and its answer is a table of the statement, like a query of WITH. */
::method views
  expose house
  return house~views(self~folder)
::method viewsIn
  use arg statement
  views = self~views; if views~items = 0 then return statement; known = .directory~new
  do key over views~allIndexes
    used = self~names(statement, key) | self~names(statement, "DBO." || key); if \used then iterate
    v = views[key]; known[key] = self~keepAs(v[2], v[1], v[3]); known["DBO." || key] = known[key]
  end
  return self~withNames(statement, known)
::method createView private
  expose house
  use arg statement, upper
  at = upper~wordPos("VIEW"); may = at = 4 | upper~word(1) == "ALTER"; a = .TSqlText~word(upper, "AS"); if a = 0 then self~fail(102, 15, "Incorrect syntax near the keyword 'VIEW'.")
  rest = statement~substr(statement~wordIndex(at + 1), a - statement~wordIndex(at + 1))~strip; query = statement~substr(a + 2)~strip; names = .array~new
  p = rest~pos("("); w = .TSqlText~word(rest~upper, "WITH"); if w > 0 & (p = 0 | w < p) then rest = rest~left(w - 1)~strip
  if p > 0 then do; do n over .TSqlText~split(rest~substr(p + 1, .TSqlText~closing(rest, p) - p - 1)); names~append(n~strip); end; rest = rest~left(p - 1)~strip; end
  name = self~tableName(rest); key = name~upper; there = self~views~hasIndex(key)
  if self~catalog~hasIndex(key) | (there & \may) then self~fail(2714, 16, "There is already an object named '" || name || "' in the database.")
  if upper~word(1) == "ALTER" & \there then self~fail(208, 16, "Invalid object name '" || rest || "'."); qm = .TSqlText~mask(query)~upper
  if .TSqlText~word(qm, "ORDER") > 0 & .TSqlText~word(qm, "OFFSET") = 0 & qm~wordPos("TOP") = 0 & qm~pos("TOP(") = 0 then self~fail(1033, 15, "The ORDER BY clause is invalid in views, inline functions, derived tables, subqueries, and common table expressions, unless TOP, OFFSET or FOR XML is also specified.")
  if qm~word(1) == "WITH" then self~refuse("WITH in a view."); if qm~word(1) \== "SELECT" then self~fail(102, 15, "Incorrect syntax near '" || query~word(1) || "'."); if qm~pos("@") > 0 then self~fail(137, 15, 'Must declare the scalar variable "' || query~substr(qm~pos("@"))~word(1) || '".')
  was = self~views[key]; if there then house~setView(self~folder, key, .nil)           /* a view that reads itself is then a name that is not there */
  made = self~madeTables~items; signal on syntax; ignore = self~keepAs(query, name, names); signal off syntax; self~dropMade(made); house~setView(self~folder, key, .array~of(name, query, names)); return
syntax:
  c = condition("O"); self~dropMade(made); if there then house~setView(self~folder, key, was); raise syntax 93.900 array(self~faultText(c))
::method dropView private
  expose house
  use arg statement
  rest = statement~subWord(3); optional = rest~upper~left(9) == "IF EXISTS"; if optional then rest = rest~subWord(3)
  do written over .TSqlText~split(rest)
    name = self~tableName(written); if self~views~hasIndex(name~upper) then house~setView(self~folder, name~upper, .nil)
    else if \optional then self~fail(3701, 11, "Cannot drop the view '" || written || "', because it does not exist or you do not have permission.")
  end

/* ---- a subquery that the engine cannot do and that needs nothing of the query around it is worked out first (v0.1-dev26): a sum of something
   worked out, UNION and its sisters, CASE in its WHERE.  Its answer is a table of the statement.  One that needs the outer query stays. ---- */
::method innerFirst
  use arg text
  from = 1
  do forever
    masked = .TSqlText~mask(text)~upper; if masked~pos("(SELECT") = 0 & masked~pos("( SELECT") = 0 then return text; p = 0
    do i = from to masked~length
      if masked~subChar(i) \== "(" then iterate; if masked~substr(i + 1)~strip("L")~left(7) \== "SELECT " then iterate
      b = masked~left(i - 1)~strip("T"); w = b~word(max(1, b~words)); if b == "" | wordPos(w, "FROM JOIN AS USING") > 0 | (b~right(1) == "," & self~behindFrom(b)) then do; i = .TSqlText~closing(text, i); if i = 0 then return text; iterate; end
      p = i; leave
    end
    if p = 0 then return text; close = .TSqlText~closing(text, p); if close = 0 then return text; from = close + 1; query = text~substr(p + 1, close - p - 1)~strip
    if \self~tooHard(.TSqlText~mask(query)~upper) then iterate
    exists = w == "EXISTS"; table = self~keptOrNot(query, exists); if table == .nil then iterate
    if exists then do; k = b~length - 5; new = "(1 =" table || ")"; text = text~left(k - 1) || new || text~substr(close + 1); from = k + new~length; end
    else do; new = "SELECT" table; text = text~left(p) || new || text~substr(close); from = p + new~length + 2; end
  end
::method behindFrom private                /* is the comma at the end of this text one of a FROM? */
  use arg masked
  f = masked~lastPos("FROM "); if f = 0 then return .false; t = masked~substr(f); d = 0; do i = 1 to t~length; c = t~subChar(i); if c == "(" then d += 1; if c == ")" then d -= 1; if d < 0 then return .false; end
  if d \= 0 then return .false; do x over .array~of("WHERE", "GROUP", "ORDER", "HAVING"); if .TSqlText~word(t, x) > 0 then return .false; end; return .true
::method tooHard private
  use arg m
  do x over .array~of("UNION", "EXCEPT", "INTERSECT"); if .TSqlText~word(m, x) > 0 then return .true; end
  p = .TSqlText~word(m, "WHERE"); if p > 0 then if self~wordAt(m, "CASE", p) > 0 then return .true; p = .TSqlText~word(m, "HAVING"); if p > 0 then return .true
  do x over .array~of("SUM", "COUNT", "AVG", "MIN", "MAX", "STRING_AGG")
    p = self~wordAt(m, x, 1); do while p > 0; o = p + x~length; if m~substr(o, 1) == "(" then do; e = .TSqlText~closing(m, o); if e = 0 then return .false; a = m~substr(o + 1, e - o - 1)~strip; if a~word(1) == "DISTINCT" then a = a~subWord(2); if x == "STRING_AGG" | (a \== "*" & \.TSqlText~isName(a)) then return .true; end; p = self~wordAt(m, x, p + 1); end
  end
  return .false
::method keptOrNot private                 /* -> "ZQI1, ZQI2 FROM the table", or for EXISTS 1 or 0, or .nil: it needs the query around it */
  use arg query, exists
  made = self~madeTables~items; signal on syntax; if self~speaksOutside(query) then return .nil; sink = .array~new; self~select(query, sink); a = sink[1]; if exists then return a~rows~items > 0
  names = .array~new; do i = 1 to a~columns~items; names~append("ZQI" || i); end; return names~makeString("L", ", ") "FROM" self~keepRows(a~columns, a~rows, "the subquery", names)
syntax:
  c = condition("O"); self~dropMade(made); return .nil

/* ---- what the engine refused (v0.1-dev27): a subquery that needs the row around it, outside of the forms that the engine has, and a CASE in the condition of a
   CASE.  The rows of FROM go into a table with the columns that are needed; each such subquery is asked once for each different set of values from its row, and
   its answer is one more column: the value, or 1, 0 and NULL for EXISTS, IN, ANY and ALL.  -> the new statement, or the same text ---- */
::method related
  expose turn
  use arg text
  if text~word(1)~upper \== "SELECT" then return text; text = text~strip; full = self~masked(text); masked = self~outsideOf(full); do x over .array~of("UNION", "EXCEPT", "INTERSECT"); if .TSqlText~word(masked, x) > 0 then return text; end
  f = .TSqlText~word(masked, "FROM"); if f = 0 then return text; stop = masked~length + 1; do x over .array~of("WHERE", "GROUP", "ORDER", "HAVING", "OFFSET"); p = .TSqlText~word(masked, x, f); if p > 0 & p < stop then stop = p; end
  from = text~substr(f, stop - f); if full~substr(f, stop - f)~pos("SELECT ") > 0 then return text; group = .TSqlText~word(masked, "GROUP", f); seen = self~named(from); outer = seen[1]; order = seen[3]; if seen[4] then return text
  if var("turn") then turn = turn // 999 + 1; else turn = 1; zx = "ZQX" || turn || "_"; zr = "ZQR" || turn || "_"; zj = "ZQJ" || turn || "_"; lifts = .array~new; ask = .array~new; names = .directory~new; at = 1; new = text; m = full
  do forever
    p = m~pos("(SELECT ", at); if p = 0 then leave; e = .TSqlText~closing(new, p); if e = 0 then return text; query = new~substr(p + 1, e - p - 1)~strip; at = e; before = m~left(p - 1)~strip("T"); w = before~word(max(1, before~words)); w = w~substr(w~lastPos("(") + 1); kind = "VALUE"; sign = ""; start = p; left = ""
    select
      when w == "EXISTS" then do; kind = w; start = before~length - 5; end
      when wordPos(w, "IN ALL ANY SOME") > 0 then do
        kind = w; b = before~left(before~length - w~length)~strip("T"); if kind == "IN" then do; kind = "ANY"; sign = "="; if b~word(max(1, b~words)) == "NOT" then do; kind = "ALL"; sign = "<>"; b = b~left(b~length - 3)~strip("T"); end; end
        else do; i = b~length; do while i > 0; if "<>=!"~pos(b~subChar(i)) = 0 then leave; i -= 1; end; sign = b~substr(i + 1); b = b~left(i)~strip("T"); if sign == "" then iterate; if sign == "!=" then sign = "<>"; end
        start = self~operandAt(b); if start = 0 then iterate; left = new~substr(start, b~length - start + 1)~strip; if left == "" | self~masked(left)~pos("SELECT ") > 0 then iterate
      end
      otherwise nop
    end
    places = self~outerPlaces(query, outer)
    if kind == "VALUE" & places~items = 0 then do; g = self~answerFor(query); if g~columns~items > 1 then self~fail(116, 16, "Only one expression can be specified in the select list when the subquery is not introduced with EXISTS.")
      if g~rows~items > 1 then self~fail(512, 16, "Subquery returned more than 1 value. This is not permitted when the subquery follows =, !=, <, <= , >, >= or when the subquery is used as an expression."); v = .nil; if g~rows~items = 1 then v = g~rows[1][1]
      if v == .nil then stand = "(NULL)"; else if self~isNumber(g~columns[1]) then do; stand = word(v "(" || v || ")", 1 + (v < 0)); if v~string~pos(".") > 0 then stand = "(" || v "* 1)"; end; else stand = "'" || v~string~changeStr("'", "''") || "'"; new = new~left(p - 1) || stand || new~substr(e + 1); m = self~masked(new); at = p + stand~length; iterate; end
    n = zr || lifts~items; other = 0; if left \== "" then do; ask~append(left "AS" zx || ask~items); other = ask~items; end
    do x over places; if names[x[3]] == .nil then do; names[x[3]] = zj || ask~items; ask~append(x[3] "AS" names[x[3]]); end; x~append(names[x[3]]~substr(zj~length + 1) + 1); end
    lifts~append(.array~of(query, places, kind, sign, other)); stand = n; if kind \== "VALUE" then stand = "(" || n "= 1)"; else if group > 0 then do; o = self~outsideOf(m); if (p < .TSqlText~word(o, "FROM") | p > .TSqlText~word(o, "GROUP")) then if \self~inSum(m, p) then stand = "MAX(" || n || ")"; end
    new = new~left(start - 1) || stand || new~substr(e + 1); m = self~masked(new); at = start + stand~length
  end
  if lifts~items = 0 & new \== text then return new
  if lifts~items = 0 then do                 /* CASE in the condition of a CASE: the one within becomes a column */
    at = 1
    do forever
      p = self~wordAt(m, "CASE", at); if p = 0 then leave; if p > .TSqlText~word(self~outsideOf(m), "FROM") then leave; e = self~caseEnd(m, p); if e = 0 then return text; c = self~wordAt(m, "CASE", p + 4); if c = 0 | c > e then do; at = e; iterate; end
      do forever; q = self~wordAt(m, "CASE", c + 4); if q = 0 then leave; if q > self~caseEnd(m, c) then leave; c = q; end
      z = self~caseEnd(m, c); if m~substr(c, z - c + 1)~pos(zx) > 0 then do; at = e; iterate; end       /* that one in the next round */
      ask~append(new~substr(c, z - c + 1) "AS" zx || ask~items); new = new~left(c - 1) || zx || (ask~items - 1) || new~substr(z + 1); m = self~masked(new); at = p
    end
    if ask~items = 0 then return text
  end
  if ask~items = 0 then ask~append("1 AS" zx || "0")
  /* the rest of the statement over the columns of the table */
  masked = self~outsideOf(m); f = .TSqlText~word(masked, "FROM"); stop = f + from~length; head = new~left(f - 1); tail = new~substr(stop); how = "SELECT"; list = head~subWord(2)
  if wordPos(list~word(1)~upper, "DISTINCT ALL") > 0 then do; how = how list~word(1); list = list~subWord(2); end
  if list~word(1)~upper == "TOP" | list~left(4)~upper == "TOP(" then do; rest = list~substr(4)~strip; if rest~left(1) == "(" then do; e = .TSqlText~closing(rest, 1); how = how "TOP" rest~left(e); list = rest~substr(e + 1)~strip; end; else do; how = how "TOP" rest~word(1); list = rest~subWord(2); end; end
  labels = .set~new; items = self~itemsOver(list, outer, order, names, ask, labels)
  mt = self~outsideOf(self~masked(tail)); o = .TSqlText~word(mt, "ORDER"); if o = 0 then o = tail~length + 1; rest = self~overOuter(tail~left(o - 1), outer, names, ask, .set~new) || self~overOuter(tail~substr(o), outer, names, ask, labels)
  first = ""; if tail~strip \== "" then first = self~alone(tail); query = "SELECT" ask~makeString("L", ", ") from; if first \== "" then query = query "WHERE" first
  a = self~answerFor(query); columns = a~columns~copy; rows = .array~new; do r over a~rows; l = .array~new; do i = 1 to ask~items; l[i] = r[i]; end; rows~append(l); end; wide = ask~items; labelled = .array~new; do x over ask; labelled~append(x~word(x~words)); end; k = 0
  do x over lifts
    known = .directory~new; column = .nil
    do r over rows
      key = "K"; do y over x[2]; v = r[y[4]]; if v == .nil then key = key || "N;"; else key = key || v~length || ":" || v; end
      if known[key] == .nil then do
        q = self~withRow(x[1], x[2], r, a~columns)
        g = self~answerFor(q); known[key] = g; if column == .nil then column = g~columns[1]; else if g~rows~items > 0 then column = g~columns[1]
      end
      g = known[key]; r[wide + k + 1] = .nil
      select
        when x[3] == "EXISTS" then r[wide + k + 1] = g~rows~items > 0
        when x[3] == "VALUE" then do; if g~columns~items > 1 then self~fail(116, 16, "Only one expression can be specified in the select list when the subquery is not introduced with EXISTS.")
          if g~rows~items > 1 then self~fail(512, 16, "Subquery returned more than 1 value. This is not permitted when the subquery follows =, !=, <, <= , >, >= or when the subquery is used as an expression."); if g~rows~items = 1 then r[wide + k + 1] = g~rows[1][1]; end
        otherwise r[wide + k + 1] = self~compared(r[x[5]], x[4], x[3] == "ALL", g~rows, self~isNumber(a~columns[x[5]]) & self~isNumber(g~columns[1]))
      end
    end
    if x[3] \== "VALUE" | column == .nil then columns~append(.TSqlLabel~new(zr || k, "INT")); else columns~append(column); labelled~append(zr || k); k += 1
  end
  return how items~makeString("L", ", ") "FROM" self~keepRows(columns, rows, "the query", labelled) rest
::method answerFor private                     /* a query -> its answer; the counts of the session stay */
  expose rowCount
  use arg query
  keep = rowCount; sink = .array~new; self~select(query, sink); rowCount = keep; return sink[1]
::method masked private                    /* upper case, quoted text blanked, and no blank between ( and SELECT */
  use arg text
  return .TSqlText~mask(text)~upper~translate("   ", "090A0D"x)
::method outsideOf private                 /* masked, with blanks for the queries in brackets */
  use arg masked
  p = masked~pos("(SELECT "); do while p > 0; e = .TSqlText~closing(masked, p); if e = 0 then return masked; masked = masked~left(p) || " "~copies(e - p - 1) || masked~substr(e); p = masked~pos("(SELECT ", p + 1); end; return masked
/* In a query with GROUP BY or a sum, NoSQLServer up to v0.94-dev21 takes a name that no table has for NULL, or for a text with this name, without an error:
   the names in the sums, the terms of GROUP BY and the bare names of the list are looked at before (v0.1-dev27) */
::method namesKnown private
  use arg list, tail, sources
  ml = self~outsideOf(self~masked(list)); mt = self~outsideOf(self~masked(tail)); parts = .array~new
  do m over .array~of(ml, mt); at = 1
    do forever
      p = 0; do w over .array~of("SUM", "COUNT", "AVG", "MIN", "MAX", "STRING_AGG"); q = self~wordAt(m, w, at); if q > 0 & (p = 0 | q < p) then if m~substr(q + w~length)~strip("L")~left(1) == "(" then p = q; end
      if p = 0 then leave; o = m~pos("(", p); e = .TSqlText~closing(m, o); if e = 0 then return; parts~append(m~substr(o + 1, e - o - 1)); at = e; end
  end
  group = .TSqlText~word(mt, "GROUP"); if group = 0 & parts~items = 0 then return
  if group > 0 then do
    e = mt~length + 1; do x over .array~of("ORDER", "HAVING", "OFFSET"); p = .TSqlText~word(mt, x, group); if p > 0 & p < e then e = p; end; parts~append(mt~substr(group, e - group)~subWord(3))
    do x over .TSqlText~split(ml); x = x~strip~word(1); if .TSqlText~isName(x) then parts~append(x); end
  end
  do x over parts
    i = 1; do while i <= x~length
      c = x~subChar(i); if c == "'" then do; i = x~pos("'", i + 1) + 1; if i = 1 then leave; iterate; end; if \.TSqlText~nameChar(c) then do; i += 1; iterate; end; e = self~nameEnd(x, i); w = x~substr(i, e - i); i = e
      if w~left(1)~datatype("W") | w~left(1) == "@" | x~substr(e)~strip("L")~left(1) == "(" | x~substr(e, 1) == "'" | wordPos(w, "DISTINCT CASE WHEN THEN ELSE END AND OR NOT NULL IS IN LIKE BETWEEN ESCAPE AS ASC DESC NULLS FIRST LAST ALL INT INTEGER BIGINT SMALLINT TINYINT DECIMAL NUMERIC DEC FLOAT REAL DOUBLE PRECISION CHAR CHARACTER VARCHAR VARYING NCHAR NVARCHAR DATE TIME TIMESTAMP DATETIME DATETIME2 SMALLDATETIME MONEY BIT MAX MIN TRUE FALSE CURRENT_DATE CURRENT_TIME CURRENT_TIMESTAMP CURRENT USER SESSION_USER SYSTEM_USER CONCAT FROM FOR BOTH LEADING TRAILING YEAR YEARS QUARTER MONTH MONTHS WEEK DAY DAYS HOUR HOURS MINUTE MINUTES SECOND SECONDS MILLISECOND MICROSECOND MICROSECONDS NANOSECOND WEEKDAY DAYOFYEAR ISO_WEEK YY YYYY QQ Q MM M DY Y DD D WK WW DW W HH MI N SS S MS MCS NS COLLATE WITHIN GROUP ORDER BY") > 0 then iterate
      if \self~nameThere(w, sources) then self~fail(207, 16, "Invalid column name '" || self~asWritten(w~substr(w~lastPos(".") + 1), list tail) || "'.")
    end
  end
::method nameMissing private               /* 207 with the first name behind WHERE that no table has; nothing, when all are there */
  use arg m, sources, text
  i = .TSqlText~word(m, "WHERE"); if i = 0 then return; i += 5
  do while i <= m~length
    c = m~subChar(i); if c == "'" then do; i = m~pos("'", i + 1) + 1; if i = 1 then return; iterate; end; if \.TSqlText~nameChar(c) then do; i += 1; iterate; end; e = self~nameEnd(m, i); w = m~substr(i, e - i); i = e
    if datatype(w~left(1), "W") | w~left(1) == "@" | m~substr(e)~strip("L")~left(1) == "(" | m~substr(e, 1) == "'" | wordPos(w, "AND OR NOT NULL IS IN LIKE BETWEEN ESCAPE AS CASE WHEN THEN ELSE END EXISTS ORDER BY ASC DESC GROUP HAVING OFFSET ROWS ROW FETCH NEXT FIRST ONLY COLLATE VARCHAR CHAR NVARCHAR NCHAR INT INTEGER BIGINT SMALLINT TINYINT DECIMAL NUMERIC FLOAT REAL DATE TIME DATETIME DATETIME2 MAX YEAR MONTH DAY HOUR MINUTE SECOND ANY ALL SOME") > 0 then iterate
    if \self~nameThere(w, sources) then self~fail(207, 16, "Invalid column name '" || self~asWritten(w~substr(w~lastPos(".") + 1), text) || "'.")
  end
::method asWritten private
  use arg w, text
  p = text~caselessPos(w); if p = 0 then return w; return text~substr(p, w~length)
::method nameThere private
  use arg w, sources
  p = w~lastPos("."); n = w~substr(p + 1); a = ""; if p > 0 then do; a = w~left(p - 1); a = a~substr(a~lastPos(".") + 1); end; mine = .false
  do s over sources; if a \== "" & \s[2]~caselessEquals(a) then iterate; mine = .true; do c over s[1]~columns; if c~name~caselessEquals(n) then return .true; end; end; return \mine
::method isNumber private
  use arg c
  return wordPos(c~type, "TINYINT SMALLINT INT BIGINT NUMERIC DECIMAL FLOAT REAL MONEY SMALLMONEY BIT") > 0
::method compared private                  /* x sign ANY or ALL of the rows -> 1, 0, or .nil: unknown.  Text without regard to case, as the rest of Ganger */
  use arg x, sign, all, rows, number
  numeric digits 40; unknown = .false
  do r over rows
    v = r[1]; if x == .nil | v == .nil then do; unknown = .true; iterate; end
    if number then c = (x > v) - (x < v); else do; l = max(x~length, v~length); one = x~left(l)~upper; two = v~left(l)~upper; c = (one >> two) - (one << two); end
    select case sign; when "=" then t = c = 0; when "<>" then t = c \= 0; when "<" then t = c < 0; when ">" then t = c > 0; when "<=" then t = c <= 0; when ">=" then t = c >= 0; otherwise self~fail(102, 15, "Incorrect syntax near '" || sign || "'."); end
    if t \= all then return t
  end
  if unknown then return .nil; return all
::method operandAt private                 /* where does the term at the end of a masked text begin?  0: not known */
  use arg b
  i = b~length; d = 0; start = i + 1
  do while i > 0
    c = b~subChar(i); if c == ")" then d += 1; else if c == "(" then do; d -= 1; if d < 0 then leave; end
    else if d = 0 & c == "," then leave
    else if d = 0 & (.TSqlText~nameChar(c) | c == ".") then do; z = i; do while z > 1; n = b~subChar(z - 1); if \.TSqlText~nameChar(n) & n \== "." then leave; z -= 1; end; w = b~substr(z, i - z + 1); if w == "END" then return 0; if wordPos(w, "WHERE AND OR NOT WHEN THEN ELSE ON HAVING SELECT DISTINCT CASE BY") > 0 then leave; i = z; end
    if c \== " " then start = i; i -= 1
  end
  return start * (start <= b~length)
::method inSum private                     /* does a place of a masked text stand in a sum? */
  use arg m, p
  d = 0; do i = p - 1 to 1 by -1; c = m~subChar(i); if c == ")" then d += 1; if c == "(" then do; if d > 0 then do; d -= 1; iterate; end; b = m~left(i - 1)~strip("T"); q = b~length; do while q > 0; if \.TSqlText~nameChar(b~subChar(q)) then leave; q -= 1; end; if wordPos(b~substr(q + 1), "SUM COUNT AVG MIN MAX STRING_AGG") > 0 then return .true; end; end; return .false
::method caseEnd private                   /* the place of the last letter of the END of a CASE; 0: it has none */
  use arg m, s
  d = 1; i = s + 4; do forever; c = self~wordAt(m, "CASE", i); x = self~wordAt(m, "END", i); if x = 0 then return 0; if c > 0 & c < x then do; d += 1; i = c + 4; iterate; end; d -= 1; i = x + 3; if d = 0 then return x + 2; end
::method named private                     /* the tables of a text, at all its levels -> .Array(.Directory name -> names of columns, .Set of the places of these names, .Array of the names, is one unknown?) */
  use arg text
  masked = self~masked(text); i = 1; expects = .false; from = .array~of(.false); d = 1; out = .directory~new; spots = .set~new; order = .array~new; lost = .false
  do while i <= masked~length
    c = masked~subChar(i); if c == "'" then do; i = masked~pos("'", i + 1) + 1; if i = 1 then leave; iterate; end
    if \.TSqlText~nameChar(c) then do; if c == "(" then do; d += 1; from[d] = .false; expects = .false; end; else if c == ")" then d = max(1, d - 1); else if c == "," then expects = from[d]; i += 1; iterate; end
    e = self~nameEnd(masked, i); w = masked~substr(i, e - i)
    if expects then do
      spots~put(i); n = w~substr(w~lastPos(".") + 1); k = self~nextName(masked, e); if k[1] == "AS" then do; spots~put(k[2]); k = self~nextName(masked, k[2] + 2); end
      if k[1] \== "" & wordPos(k[1], "ON WHERE GROUP ORDER HAVING JOIN INNER LEFT RIGHT FULL CROSS UNION EXCEPT INTERSECT OFFSET SET FOR WITH") = 0 then do; n = k[1]; spots~put(k[2]); end
      l = self~columnsNamed(text~substr(i, e - i)); if l == .nil then do; lost = .true; l = .array~new; end; if out[n] == .nil then order~append(n); out[n] = l
    end
    expects = wordPos(w, "FROM JOIN") > 0; if w == "FROM" then from[d] = .true; else if wordPos(w, "WHERE GROUP ORDER HAVING UNION EXCEPT INTERSECT SELECT SET") > 0 then from[d] = .false; i = e
  end
  return .array~of(out, spots, order, lost)
::method columnsNamed private              /* the names of the columns of a table or a view of the system, or .nil */
  use arg name
  signal on syntax; l = .array~new; do c over self~answerFor("SELECT TOP 0 * FROM" name)~columns; l~append(c~name); end; return l
syntax: return .nil
::method nameEnd private
  use arg masked, i
  e = i; do while e <= masked~length; c = masked~subChar(e); if \.TSqlText~nameChar(c) & c \== "." then leave; e += 1; end; return e
::method nextName private                  /* -> .Array(the name behind a place or "", its place) */
  use arg masked, at
  p = at; do while p <= masked~length; if masked~subChar(p) \== " " then leave; p += 1; end; if p > masked~length then return .array~of("", 0); return .array~of(masked~substr(p, self~nameEnd(masked, p) - p), p)
::method hasColumn private
  use arg list, n
  do c over list; if c~caselessEquals(n) then return .true; end; return .false
::method columnOfOuter private             /* a name -> ALIAS.NAME of the tables, or "" */
  use arg w, tables
  p = w~lastPos("."); n = w~substr(p + 1); if p > 0 then do; a = w~left(p - 1); a = a~substr(a~lastPos(".") + 1); if tables[a] == .nil then return ""; if self~hasColumn(tables[a], n) then return a || "." || n; return ""; end
  found = ""; do a over tables~allIndexes; if \self~hasColumn(tables[a], n) then iterate; if found \== "" then self~fail(209, 16, "Ambiguous column name '" || n || "'."); found = a || "." || n; end; return found
::method outerPlaces private               /* the names in a subquery that belong to the query around it -> .Array of .Array(place, length, ALIAS.NAME) */
  use arg query, outer
  out = .array~new; seen = self~named(query); masked = self~masked(query); i = 1
  do while i <= masked~length
    c = masked~subChar(i); if c == "'" then do; i = masked~pos("'", i + 1) + 1; if i = 1 then leave; iterate; end; if \.TSqlText~nameChar(c) then do; i += 1; iterate; end; e = self~nameEnd(masked, i); w = masked~substr(i, e - i); at = i; i = e
    if seen[2]~hasIndex(at) | datatype(w, "N") | masked~substr(e)~strip("L")~left(1) == "(" then iterate; b = masked~left(at - 1)~strip("T"); if b~word(max(1, b~words)) == "AS" then iterate
    if w~pos(".") = 0 then do; if seen[4] then iterate; inside = .false; do a over seen[1]~allIndexes; if self~hasColumn(seen[1][a], w) then inside = .true; end; if inside then iterate; end
    else do; a = w~left(w~lastPos(".") - 1); if seen[1]~hasIndex(a~substr(a~lastPos(".") + 1)) then iterate; end
    c = self~columnOfOuter(w, outer); if c \== "" then out~append(.array~of(at, w~length, c))
  end
  return out
::method overOuter private                 /* a text, outside of its subqueries, over the columns of the table; labels stay */
  expose turn
  use arg text, outer, names, ask, labels
  masked = self~outsideOf(self~masked(text)); out = .MutableBuffer~new; i = 1
  do while i <= text~length
    c = masked~subChar(i); if c == "'" then do; e = masked~pos("'", i + 1); if e = 0 then e = text~length; out~append(text~substr(i, e - i + 1)); i = e + 1; iterate; end; if \.TSqlText~nameChar(c) then do; out~append(text~subChar(i)); i += 1; iterate; end
    e = self~nameEnd(masked, i); w = masked~substr(i, e - i); new = text~substr(i, e - i); i = e
    if \datatype(w, "N") & w~left(1) \== "@" & \labels~hasIndex(w) & masked~substr(e)~strip("L")~left(1) \== "(" then do; c = self~columnOfOuter(w, outer); if c \== "" then do; if names[c] == .nil then do; names[c] = "ZQJ" || turn || "_" || ask~items; ask~append(c "AS" names[c]); end; new = names[c]; end; end; out~append(new)
  end
  return out~string
::method alone private                     /* the parts of WHERE between ANDs that need no subquery: fewer rows to ask for */
  use arg tail
  m = self~masked(tail); if m~word(1) \== "WHERE" then return ""; stop = m~length + 1; o = self~outsideOf(m); do x over .array~of("GROUP", "ORDER", "HAVING", "OFFSET"); p = .TSqlText~word(o, x, 1); if p > 0 & p < stop then stop = p; end; s = m~wordIndex(1) + 5
  c = tail~substr(s, stop - s); m = m~substr(s, stop - s); if .TSqlText~word(m, "OR", 1) > 0 | self~wordAt(m, "CASE", 1) > 0 | self~wordAt(m, "BETWEEN", 1) > 0 then return ""; out = ""; at = 1
  do forever; p = .TSqlText~word(m, "AND", at); z = p; if p = 0 then z = m~length + 1; x = c~substr(at, z - at)~strip; k = m~substr(at, z - at); if k~pos("ZQR") = 0 & k~pos("ZQX") = 0 & k~pos("SELECT ") = 0 & x \== "" then do; if out \== "" then out = out "AND "; out = out || x; end; if p = 0 then return out; at = p + 3; end
::method isHard private                    /* may the engine refuse it where related helps? */
  use arg text
  m = self~masked(text); if m~pos("(SELECT ") > 0 then return .true; p = self~wordAt(m, "CASE", 1); if p = 0 then return .false; return self~wordAt(m, "CASE", p + 4) > 0

/* ---- FROM A x CROSS APPLY (SELECT ... x.Id ...) q, and OUTER APPLY (v0.1-dev28): the rows on the left go into a table, and each gets the rows that the query gives for it ---- */
::method applied
  expose turn
  use arg text
  text = text~strip; if text~word(1)~upper \== "SELECT" then return text; masked = self~outsideOf(self~masked(text)); if self~wordAt(masked, "APPLY", 1) = 0 then return text; f = .TSqlText~word(masked, "FROM"); if f = 0 then return text; p = .TSqlText~word(masked, "APPLY", f); if p = 0 then return text
  stop = masked~length + 1; do x over .array~of("WHERE", "GROUP", "ORDER", "HAVING", "OFFSET", "UNION", "EXCEPT", "INTERSECT"); q = .TSqlText~word(masked, x, f); if q > 0 & q < stop then stop = q; end; if stop <= masked~length then if wordPos(masked~substr(stop)~word(1), "UNION EXCEPT INTERSECT") > 0 then return text; if p > stop then return text
  kind = masked~left(p - 1)~strip; kind = kind~word(kind~words); if wordPos(kind, "CROSS OUTER") = 0 then self~fail(102, 15, "Incorrect syntax near 'APPLY'."); from = self~innerTables(text~substr(f, masked~left(p - 1)~strip("T")~length - kind~length - f + 1)~strip("T")); seen = self~named(from); if seen[4] then self~fail(208, 16, "Invalid object name in FROM before APPLY."); outer = seen[1]; order = seen[3]
  if var("turn") then turn = turn // 999 + 1; else turn = 1; zj = "ZQJ" || turn || "_"; names = .directory~new; ask = .array~new; do a over order; do c over outer[a]; names[a || "." || c~upper] = zj || ask~items; ask~append(a || "." || c "AS" zj || ask~items); end; end
  a = self~answerFor("SELECT" ask~makeString("L", ", ") from); columns = a~columns~copy; rows = .array~new; do r over a~rows; l = .array~new; do i = 1 to ask~items; l[i] = r[i]; end; rows~append(l); end; at = p
  do forever
    o = masked~pos("(", at); if o = 0 then self~refuse("APPLY with something else than a query in parentheses."); if masked~substr(at + 5, o - at - 5)~strip \== "" | wordPos(self~masked(text~substr(o + 1))~strip~translate(" ", "(")~word(1), "SELECT VALUES") = 0 then self~refuse("APPLY with something else than a query in parentheses."); e = .TSqlText~closing(text, o); if e = 0 then self~fail(102, 15, "Incorrect syntax near 'APPLY'."); query = text~substr(o + 1, e - o - 1)~strip; if self~masked(query)~left(6) == "VALUES" then do; l = .array~new; do x over .TSqlText~split(query~substr(7)); x = x~strip; l~append("SELECT" x~substr(2, x~length - 2)); end; query = l~makeString("L", " UNION ALL "); end
    k = self~nextName(masked, e + 1); if k[1] == "AS" then k = self~nextName(masked, k[2] + 2); if k[1] == "" then self~fail(102, 15, "Incorrect syntax near ')'."); alias = k[1]; end2 = k[2] + alias~length; given = .array~new; if masked~substr(end2)~strip("L")~left(1) == "(" then do; g = masked~pos("(", end2); z = .TSqlText~closing(text, g); given = .TSqlText~split(text~substr(g + 1, z - g - 1)); end2 = z + 1; end
    places = self~outerPlaces(query, outer); do x over places; x~append(names[x[3]~upper]~substr(zj~length + 1) + 1); end; known = .directory~new; more = .array~new; wide = columns~items; first = .nil
    do r over rows
      key = "K"; do y over places; v = r[y[4]]; if v == .nil then key = key || "N;"; else key = key || v~length || ":" || v; end; if known[key] == .nil then known[key] = self~answerFor(self~withRow(query, places, r, columns)); g = known[key]; if first == .nil then first = g
      do x over g~rows; l = .array~new; do i = 1 to wide; l[i] = r[i]; end; do i = 1 to g~columns~items; l[wide + i] = x[i]; end; more~append(l); end; if g~rows~items = 0 & kind == "OUTER" then do; l = .array~new; do i = 1 to wide; l[i] = r[i]; end; do i = 1 to g~columns~items; l[wide + i] = .nil; end; more~append(l); end
    end
    if first == .nil then first = self~answerFor(self~withRow(query, places, .array~new, columns)); rows = more; if given~items > 0 & given~items \= first~columns~items then self~fail(word("8158 8159", 1 + (given~items > first~columns~items)), 16, "'" || alias || "' has another number of columns than were specified in the column list.")
    l = .array~new; i = 0; do c over first~columns; i += 1; n = c~name; if given~items > 0 then n = given[i]~strip; if n == "" then self~fail(8155, 16, "No column name was specified for column" i "of '" || alias || "'."); l~append(n); names[alias || "." || n~upper] = zj || ask~items; ask~append(n "AS" zj || ask~items); columns~append(c); end; outer[alias] = l; order~append(alias)
    k = self~nextName(masked, end2); if end2 >= stop | masked~substr(end2, max(0, stop - end2))~strip == "" then leave; if wordPos(k[1], "CROSS OUTER") = 0 then self~refuse("a join behind APPLY."); kind = k[1]; k = self~nextName(masked, k[2] + 5); if k[1] \== "APPLY" then self~refuse("a join behind APPLY."); at = k[2]
  end
  labelled = .array~new; do y over ask; labelled~append(y~word(y~words)); end; x = self~howAndList(text~left(f - 1)); labels = .set~new; items = self~itemsOver(x[2], outer, order, names, ask, labels); tail = text~substr(stop); mt = self~outsideOf(self~masked(tail)); o = .TSqlText~word(mt, "ORDER"); if o = 0 then o = tail~length + 1
  /* what a subquery in the rest needs from these tables gets its new name as well */
  table = self~keepRows(columns, rows, "the query", labelled); rest = self~overOuter(tail~left(o - 1), outer, names, ask, .set~new) || self~overOuter(tail~substr(o), outer, names, ask, labels); return x[1] self~innerNamed(items~makeString("L", ", "), outer, names, table) "FROM" table self~innerNamed(rest, outer, names, table)
::method innerNamed private                /* the names of outer tables within the subqueries of a text */
  use arg text, outer, names, table
  at = 1
  do forever
    m = self~masked(text); p = m~pos("(SELECT ", at); if p = 0 then return text; e = .TSqlText~closing(text, p); if e = 0 then return text; query = text~substr(p + 1, e - p - 1); q = query~strip; places = self~outerPlaces(q, outer)
    do i = places~items to 1 by -1; y = places[i]; q = q~left(y[1] - 1) || table || "." || names[y[3]~upper] || q~substr(y[1] + y[2]); end; text = text~left(p) || q || text~substr(e); at = p + q~length + 1
  end
::method withRow private                   /* a subquery with the values of a row in place of the names that belong to it */
  use arg q, places, r, columns
  do i = places~items to 1 by -1; y = places[i]; v = r[y[4]]; number = self~isNumber(columns[y[4]]); if v == .nil then v = "(NULL)"; else if \number then v = "'" || v~string~changeStr("'", "''") || "'"; else if v~string~pos(".") > 0 then v = "(" || v "* 1)"; else if v < 0 then v = "(" || v || ")"; z = y[1] + y[2]
    u = self~masked(q~substr(z))~translate("  ", "()"); if u~subWord(1, 2) == "IS NULL" | u~subWord(1, 3) == "IS NOT NULL" then do; n = 2 + (u~word(2) == "NOT"); v = word("1=0 1=1", 1 + ((v == "(NULL)") \= (n = 3)))~changeStr("=", " = "); z += u~wordIndex(n) + 3; end; q = q~left(y[1] - 1) || v || q~substr(z); end
  return q

/* ---- window functions: F(x) OVER (PARTITION BY ... ORDER BY ...) (v0.1-dev28).  The rows of FROM and WHERE go into a table, with what stands in the windows; each
   window is worked out here and is one more column ---- */
::method windows
  expose turn
  use arg text
  text = text~strip; if text~word(1)~upper \== "SELECT" then return text; masked = self~outsideOf(self~masked(text)); if self~wordAt(masked, "OVER", 1) = 0 then return text; f = .TSqlText~word(masked, "FROM"); if f = 0 then return text
  do x over .array~of("UNION", "EXCEPT", "INTERSECT"); if .TSqlText~word(masked, x) > 0 then return text; end
  stop = masked~length + 1; do x over .array~of("WHERE", "GROUP", "ORDER", "HAVING", "OFFSET"); p = .TSqlText~word(masked, x, f); if p > 0 & p < stop then stop = p; end; rest = .TSqlText~word(masked, "ORDER", f); if rest = 0 then rest = masked~length + 1
  if .TSqlText~word(masked, "GROUP", f) + .TSqlText~word(masked, "HAVING", f) > 0 then self~refuse("a window function beside GROUP BY: put the query with GROUP BY in parentheses behind FROM.")
  from = self~innerTables(text~substr(f, stop - f)); where = text~substr(stop, rest - stop); seen = self~named(from); outer = seen[1]; order = seen[3]; if seen[4] then return text
  if var("turn") then turn = turn // 999 + 1; else turn = 1; zw = "ZQW" || turn || "_"; zx = "ZQX" || turn || "_"; ask = .array~new; names = .directory~new; done = .array~new
  head = self~eachWindow(text~left(f - 1), zw, zx, ask, done); tail = self~eachWindow(text~substr(rest), zw, zx, ask, done); x = self~howAndList(head); labels = .set~new; items = self~itemsOver(x[2], outer, order, names, ask, labels); tail = self~overOuter(tail, outer, names, ask, labels); if ask~items = 0 then ask~append("1 AS" zx || "0")
  a = self~answerFor("SELECT" ask~makeString("L", ", ") from where); columns = a~columns~copy; rows = .array~new; do r over a~rows; l = .array~new; do i = 1 to ask~items; l[i] = r[i]; end; rows~append(l); end
  labelled = .array~new; do y over ask; labelled~append(y~word(y~words)); end; k = 0; do w over done; columns~append(self~oneWindow(w, rows, columns)); labelled~append(zw || k); k += 1; end
  return x[1] items~makeString("L", ", ") "FROM" self~keepRows(columns, rows, "the query", labelled) tail
::method howAndList private                /* SELECT DISTINCT TOP (5) a, b -> .Array("SELECT DISTINCT TOP (5)", "a, b") */
  use arg head
  how = "SELECT"; list = head~subWord(2); if wordPos(list~word(1)~upper, "DISTINCT ALL") > 0 then do; how = how list~word(1); list = list~subWord(2); end
  if list~word(1)~upper == "TOP" | list~left(4)~upper == "TOP(" then do; rest = list~substr(4)~strip; if rest~left(1) == "(" then do; e = .TSqlText~closing(rest, 1); how = how "TOP" rest~left(e); list = rest~substr(e + 1)~strip; end; else do; how = how "TOP" rest~word(1); list = rest~subWord(2); end; end
  return .array~of(how, list)
::method eachWindow private                /* each window of a text -> a name; what it is goes into done as .Directory */
  use arg text, zw, zx, ask, done
  known = "ROW_NUMBER RANK DENSE_RANK NTILE LAG LEAD FIRST_VALUE LAST_VALUE SUM COUNT COUNT_BIG AVG MIN MAX"
  do forever
    m = self~masked(text); o = self~wordAt(m, "OVER", 1); if o = 0 then return text; b = m~left(o - 1)~strip("T"); if b~right(1) \== ")" then self~fail(102, 15, "Incorrect syntax near 'OVER'.")
    d = 0; do i = b~length to 1 by -1; c = b~subChar(i); if c == ")" then d += 1; if c == "(" then do; d -= 1; if d = 0 then leave; end; end; if i < 1 then self~fail(102, 15, "Incorrect syntax near 'OVER'."); s = b~left(i - 1)~strip("T")~length; z = s; do while z > 0; if \.TSqlText~nameChar(m~subChar(z)) then leave; z -= 1; end
    w = .directory~new; w["F"] = m~substr(z + 1, s - z); if wordPos(w["F"], known) = 0 then self~refuse("the window function" w["F"] || "."); if w["F"] == "COUNT_BIG" then w["F"] = "COUNT"
    args = .array~new; inside = text~substr(i + 1, b~length - i - 1)~strip; if inside \== "" then if inside~word(1)~upper == "DISTINCT" then self~fail(10759, 15, "Use of DISTINCT is not allowed with the OVER clause."); else do x over .TSqlText~split(inside); args~append(x~strip); end
    w["STAR"] = .false; w["ARGS"] = .array~new; do x over args; if x == "*" then do; w["STAR"] = .true; iterate; end; if w["ARGS"]~items = 1 & wordPos(w["F"], "LAG LEAD") > 0 & datatype(x, "W") | w["F"] == "NTILE" then do; if \datatype(x, "W") then self~refuse(w["F"] "with something else than a whole number."); w["ARGS"]~append(x + 0); iterate; end; ask~append(x "AS" zx || ask~items); w["ARGS"]~append(ask~items); end
    p = m~pos("(", o); if p = 0 then self~fail(102, 15, "Incorrect syntax near 'OVER'."); if m~substr(o + 4, p - o - 4)~strip \== "" then self~fail(102, 15, "Incorrect syntax near 'OVER'."); e = .TSqlText~closing(text, p); if e = 0 then self~fail(102, 15, "Incorrect syntax near 'OVER'."); spec = text~substr(p + 1, e - p - 1)~strip; u = self~masked(spec); w["BY"] = .array~new; w["ORDER"] = .array~new; w["FRAME"] = ""
    g = .TSqlText~word(u, "ROWS"); if g = 0 then g = .TSqlText~word(u, "RANGE"); if g > 0 then do; w["FRAME"] = u~substr(g)~space; spec = spec~left(g - 1)~strip; u = self~masked(spec); end; q = .TSqlText~word(u, "ORDER")
    if u~subWord(1, 2) == "PARTITION BY" then do; y = spec; if q > 0 then y = spec~left(q - 1); do x over .TSqlText~split(y~subWord(3)); ask~append(x~strip "AS" zx || ask~items); w["BY"]~append(ask~items); end; end; else if q \= 1 & spec \== "" then self~fail(102, 15, "Incorrect syntax near 'OVER'.")
    if q > 0 then do x over .TSqlText~split(spec~substr(q)~subWord(3)); x = x~strip; down = .false; t = x~word(x~words)~upper; if t == "ASC" | t == "DESC" then do; down = t == "DESC"; x = x~subWord(1, x~words - 1); end; if self~masked(x)~left(8) == "(SELECT " then x = "1"; ask~append(x "AS" zx || ask~items); w["ORDER"]~append(.array~of(ask~items, down)); end      /* ORDER BY (SELECT NULL): in any order */
    if w["ORDER"]~items = 0 & wordPos(w["F"], "ROW_NUMBER RANK DENSE_RANK NTILE LAG LEAD FIRST_VALUE LAST_VALUE") > 0 then self~fail(4112, 15, "The function '" || w["F"] || "' must have an OVER clause with ORDER BY."); if w["FRAME"] \== "" & w["ORDER"]~items = 0 then self~fail(10756, 15, "Window frame with ROWS or RANGE must have an ORDER BY clause.")
    done~append(w); text = text~left(z) || zw || (done~items - 1) || text~substr(e + 1)
  end
::method oneWindow private                 /* a window is worked out: each row gets its value at the end -> the column */
  use arg w, rows, columns
  numeric digits 38; f = w["F"]; at = columns~items + 1; keys = .array~new; by = .array~new; do x over w["BY"]; keys~append(.array~of(.false, \self~isNumber(columns[x]))); end; do x over w["ORDER"]; k = .array~of(x[2], \self~isNumber(columns[x[1]])); keys~append(k); by~append(k); end
  sorted = .array~new; do r over rows; all = .array~new; mine = .array~new; do x over w["BY"]; all[all~size + 1] = r[x]; end; k = w["BY"]~items; i = 0; do x over w["ORDER"]; k += 1; i += 1; all[k] = r[x[1]]; mine[i] = r[x[1]]; end; i = 0; do x over w["BY"]; i += 1; all[i] = r[x]; end; sorted~append(.array~of(r, all, mine)); end
  if keys~items > 0 then sorted~stableSortWith(.TSqlOrder~new(keys)); peer = .TSqlOrder~new(by); arg = 0; if w["ARGS"]~items > 0 & f \== "NTILE" then arg = w["ARGS"][1]; if arg = 0 & wordPos(f, "ROW_NUMBER RANK DENSE_RANK NTILE COUNT") = 0 then self~fail(174, 15, "The" f~lower "function requires 1 argument(s).")
  whole = .false; number = .false; if arg > 0 then do; whole = wordPos(columns[arg]~type, "TINYINT SMALLINT INT BIGINT") > 0; number = self~isNumber(columns[arg]); end; if \number & (f == "SUM" | f == "AVG") then if \whole then self~fail(8117, 16, "Operand data type" columns[arg]~type~lower "is invalid for" f~lower "operator.")
  from = 1
  do while from <= sorted~items
    g = self~partOf(sorted[from][1], w["BY"]); to = from; do while to < sorted~items; if self~partOf(sorted[to + 1][1], w["BY"]) \== g then leave; to += 1; end; n = to - from + 1
    first = .array~new; last = .array~new; dense = .array~new; k = 0; s = 1                   /* the rows with the same ORDER BY */
    do while s <= n; e = s; do while e < n; if peer~compare(.array~of(0, sorted[from + s - 1][3]), .array~of(0, sorted[from + e][3])) \= 0 then leave; e += 1; end; k += 1; do i = s to e; first[i] = s; last[i] = e; dense[i] = k; end; s = e + 1; end
    frame = self~frameOf(w, n, first, last); sum = 0; count = 0; best = .nil; done = 0
    do i = 1 to n
      r = sorted[from + i - 1][1]; v = .nil
      select
        when f == "ROW_NUMBER" then v = i
        when f == "RANK" then v = first[i]
        when f == "DENSE_RANK" then v = dense[i]
        when f == "NTILE" then do; t = w["ARGS"][1]; if t < 1 then self~fail(4116, 16, "The function 'ntile' takes only a positive int or bigint expression as its input."); q = n % t; o = n // t; if i <= o * (q + 1) then v = (i - 1) % (q + 1) + 1; else v = o + (i - 1 - o * (q + 1)) % q + 1; end
        when f == "LAG" | f == "LEAD" then do; o = 1; if w["ARGS"]~items > 1 then o = w["ARGS"][2]; if f == "LAG" then o = -o; if i + o >= 1 & i + o <= n then v = sorted[from + i + o - 1][1][arg]; else if w["ARGS"]~items > 2 then v = r[w["ARGS"][3]]; end
        otherwise
          low = max(1, frame[i][1]); high = min(n, frame[i][2])
          if f == "FIRST_VALUE" then do; if low <= high then v = sorted[from + low - 1][1][arg]; end
          else if f == "LAST_VALUE" then do; if low <= high then v = sorted[from + high - 1][1][arg]; end
          else do
            if low \= 1 | high < done then do; sum = 0; count = 0; best = .nil; done = low - 1; end
            do j = done + 1 to high; if arg = 0 then do; count += 1; iterate; end; x = sorted[from + j - 1][1][arg]; if x == .nil then iterate; count += 1
              if f == "SUM" | f == "AVG" then sum += x; else if best == .nil then best = x; else do; if number then c = sign(x - best); else do; c = 0; l = x~upper~strip("T"); z = best~upper~strip("T"); if l << z then c = -1; else if l >> z then c = 1; end; if f == "MIN" & c < 0 | f == "MAX" & c > 0 then best = x; end; end; done = high; if low \= 1 then done = n + 1
            select case f; when "COUNT" then v = count; when "SUM" then if count > 0 then v = sum; when "AVG" then if count > 0 then do; v = sum / count; if whole then v = trunc(v); else if columns[arg]~type == "DECIMAL" then v = trunc(v, max(6, columns[arg]~scale)); end; otherwise v = best; end
          end
      end
      r[at] = v
    end
    from = to + 1
  end
  if wordPos(f, "ROW_NUMBER RANK DENSE_RANK NTILE") > 0 then return .TSqlLabel~new("", "BIGINT"); if f == "COUNT" then return .TSqlLabel~new("", "INT"); if wordPos(f, "SUM AVG") = 0 then return columns[arg]; if wordPos(columns[arg]~type, "TINYINT SMALLINT") > 0 then return .TSqlLabel~new("", "INT"); if columns[arg]~type \== "DECIMAL" then return columns[arg]; l = columns[arg]~copy; l~precision = 38; if f == "AVG" then l~scale = max(6, l~scale); return l
::method frameOf private                   /* for each row of a part the first and the last row that count */
  use arg w, n, first, last
  out = .array~new; t = w["FRAME"]; if t == "" then do; do i = 1 to n; if w["ORDER"]~items = 0 then out[i] = .array~of(1, n); else out[i] = .array~of(1, last[i]); end; return out; end
  parse var t kind rest; if rest~word(1) == "BETWEEN" then do; p = .TSqlText~word(rest, "AND"); if p = 0 then self~fail(102, 15, "Incorrect syntax near 'BETWEEN'."); a = rest~substr(8, p - 8)~strip; b = rest~substr(p + 3)~strip; end; else do; a = rest; b = "CURRENT ROW"; end
  do i = 1 to n
    l = .array~of(0, 0); k = 0
    do x over .array~of(a, b); k += 1; parse var x y z
      select; when x == "UNBOUNDED PRECEDING" then l[k] = 1; when x == "UNBOUNDED FOLLOWING" then l[k] = n; when x == "CURRENT ROW" then do; l[k] = i; if kind == "RANGE" then if k = 1 then l[k] = first[i]; else l[k] = last[i]; end; when kind == "ROWS" & datatype(y, "W") & z == "PRECEDING" then l[k] = i - y; when kind == "ROWS" & datatype(y, "W") & z == "FOLLOWING" then l[k] = i + y; otherwise self~refuse("the window frame" t || "."); end; end
    out[i] = l
  end
  return out
::method partOf private
  use arg r, by
  g = "G"; do i over by; v = r[i]; if v == .nil then g = g || "N;"; else do; v = v~string; if datatype(v, "N") then v = bareNumber(v); else v = v~strip("T")~upper; g = g || v~length || ":" || v; end; end; return g
::method itemsOver private                 /* the list of a SELECT over the columns of a table; its names go into labels */
  use arg list, outer, order, names, ask, labels
  items = .array~new
  do x over .TSqlText~split(list)
    x = x~strip; if x == "*" | x~right(2) == ".*" then do; only = ""; if x \== "*" then do; only = x~left(x~length - 2)~upper; only = only~substr(only~lastPos(".") + 1); end
      do a over order; if only \== "" & only \== a then iterate; do c over outer[a]; items~append(self~overOuter(a || "." || c, outer, names, ask, .set~new) "AS" c); labels~put(c~upper); end; end; iterate; end
    om = self~outsideOf(self~masked(x)); a = self~lastAs(om); behind = ""; p = om~pos("=")
    if x~left(1) == "@" & p > 0 then do; items~append(x~left(p) self~overOuter(x~substr(p + 1), outer, names, ask, .set~new)); iterate; end
    if a > 0 then do; behind = " " || x~substr(a + 1); labels~put(x~substr(a + 3)~strip~upper); x = x~left(a - 1)~strip; end
    else if p > 1 & .TSqlText~isName(x~left(max(0, p - 1))~strip) then do; n = x~left(p - 1)~strip; behind = " AS" n; labels~put(n~upper); x = x~substr(p + 1)~strip; end
    else do; a = self~bareAlias(x, om); if a > 0 then do; n = x~substr(a)~strip; behind = " AS" n; labels~put(n~upper); x = x~left(a - 1)~strip; end; end
    if behind == "" & .TSqlText~isName(x) then do; n = x~substr(x~lastPos(".") + 1); behind = " AS" n; labels~put(n~upper); end; items~append(self~overOuter(x, outer, names, ask, .set~new) || behind)
  end
  return items

/* FROM (VALUES (1, 'a'), (2, 'b')) V (N, T) */
::method valuesTable private
  use arg text, alias, names
  rows = .array~new; first = .nil
  do group over .TSqlText~split(text~substr(7))
    if group~left(1) \== "(" then self~fail(102, 15, "Incorrect syntax near 'VALUES'."); items = .TSqlText~split(group~substr(2, .TSqlText~closing(group, 1) - 2)); if first == .nil then first = items
    if items~items \= first~items then self~fail(10709, 16, "The number of columns for each row in a table value constructor must be the same.")
    l = .array~new; do x over items; v = self~value(x); if v \== .nil then v = v~string; l~append(v); end; rows~append(l)
  end
  if names~items \= first~items then self~fail(word("8158 8159", 1 + (names~items > first~items)), 16, "'" || alias || "' has" word("more fewer", 1 + (names~items > first~items)) "columns than were specified in the column list."); labels = .array~new
  do i = 1 to first~items
    l = self~typeOf(first[i], .nil); if l \== .nil then if \self~holds(l, rows, i) then l = .nil; if l \== .nil then labels~append(l~named(names[i])); else labels~append(self~guess(names[i], first[i], rows, i))
  end
  return self~keepRows(labels, rows, alias, .array~new)

/* ---- ALTER TABLE (v0.1-dev25) ----  The engine cannot change a table: a new one is made, with the rows of the old one. */
::method alterTable private
  expose house tranCount identityInsert
  use arg statement
  t = self~table(statement~word(3)); rest = statement~subWord(4); upper = .TSqlText~mask(rest)~upper
  if upper~word(1) == "WITH" & wordPos(upper~word(2), "CHECK NOCHECK") > 0 then do; rest = rest~subWord(3); upper = upper~subWord(3); end
  new = .TSqlTable~new(t~name); new~nextIdentity = t~nextIdentity; new~increment = t~increment; new~system = t~system; new~columns = t~columns~copy; new~keys = t~keys~copy; from = .array~new; do i = 1 to t~columns~items; from~append(i); end
  r = self~db~execute("SELECT * FROM" t~name~upper); if r~status \== .Error~SUCCESS then self~engineFault(r, t~name, t); full = r~rows~items > 0
  select
    when upper~word(1) == "ADD" then do item over .TSqlText~split(rest~subWord(2))
      iu = .TSqlText~mask(item)~upper; if iu~word(1) == "CONSTRAINT" then do; item = item~subWord(3); iu = iu~subWord(3); end; w = iu~word(1); if w~pos("(") > 0 then w = w~left(w~pos("(") - 1); k = .nil
      select
        when w == "PRIMARY" | w == "UNIQUE" then do
          k = .array~of(word("U P", 1 + (w == "PRIMARY"))); do c over .TSqlText~split(self~keyColumns(item)); col = new~column(c~strip~word(1)); if col == .nil then self~fail(1911, 16, "Column name '" || c~strip~word(1) || "' does not exist in the target table or view."); k~append(col~name~upper)
            if w == "PRIMARY" & col~nullable then self~fail(8111, 16, "Cannot define PRIMARY KEY constraint on nullable column in table '" || t~name || "'."); end
          if w == "PRIMARY" then do x over new~keys; if x[1] == "P" then self~fail(1779, 16, "Table '" || t~name || "' already has a primary key defined on it."); end; new~keys~append(k)
        end
        when w == "FOREIGN" then self~refuse("FOREIGN KEY (it would not be enforced as SQL Server enforces it).")
        when w == "CHECK" then self~refuse("CHECK constraints.")
        when w == "DEFAULT" then do
          p = .TSqlText~word(iu, "FOR"); if p = 0 then self~fail(102, 15, "Incorrect syntax near 'DEFAULT'."); n = item~substr(p + 3)~strip~word(1); col = new~column(n); if col == .nil then self~fail(1752, 16, "Column '" || n || "' in table '" || t~name || "' is invalid for creating a default constraint.")
          col2 = self~columnLike(col); d = item~substr(8, p - 8)~strip; do while d~left(1) == "(" & .TSqlText~closing(d, 1) = d~length; d = d~substr(2, d~length - 2)~strip; end; col2~default = d; new~columns[new~columns~index(col)] = col2
        end
        otherwise do
          values = .false; if iu~right(11) == "WITH VALUES" then do; values = .true; item = item~subWord(1, item~words - 2); end; list = .array~new; col = self~columnOf(item, new, list, t~name)
          if new~column(col~name) \== .nil then self~fail(2705, 16, "Column names in each table must be unique. Column name '" || col~name || "' in table '" || t~name || "' is specified more than once.")
          if full & \col~nullable & col~default == "" & \col~identity then self~fail(4901, 16, "ALTER TABLE only allows columns to be added that can contain nulls, or have a DEFAULT definition specified, or the column being added is an identity or timestamp column, or alternatively if none of the previous conditions are satisfied the table must be empty to allow addition of this column. Column '" || col~name || "' cannot be added to non-empty table '" || t~name || "' because it does not satisfy these conditions.")
          new~columns~append(col); if col~identity then from~append("I"); else if col~default \== "" & (values | \col~nullable) then from~append(.array~of(self~defaultOf(col))); else from~append(.array~of("NULL"))
          do x over list; k = .array~of("U"); if x~left(7) == "PRIMARY" then k = .array~of("P"); k~append(col~name~upper); new~keys~append(k); end
        end
      end
    end
    when upper~word(1) == "DROP" & upper~word(2) == "COLUMN" then do
      rest = rest~subWord(3); optional = rest~upper~left(9) == "IF EXISTS"; if optional then rest = rest~subWord(3)
      do n over .TSqlText~split(rest)
        col = new~column(n~strip); if col == .nil then do; if optional then iterate; self~fail(4924, 16, "ALTER TABLE DROP COLUMN failed because column '" || n || "' does not exist in table '" || t~name || "'."); end
        do k over new~keys; if k~section(2)~hasItem(col~name~upper) then self~fail(4922, 16, "ALTER TABLE DROP COLUMN" col~name "failed because one or more objects access this column."); end
        if new~columns~items = 1 then self~fail(4923, 16, "ALTER TABLE DROP COLUMN failed because '" || col~name || "' is the only data column in table '" || t~name || "'. A table must have at least one data column.")
        i = new~columns~index(col); new~columns~delete(i); from~delete(i)
      end
    end
    when upper~word(1) == "ALTER" & upper~word(2) == "COLUMN" then do
      old = new~column(rest~word(3)); if old == .nil then self~fail(4924, 16, "ALTER TABLE ALTER COLUMN failed because column '" || rest~word(3) || "' does not exist in table '" || t~name || "'.")
      do k over new~keys; if k~section(2)~hasItem(old~name~upper) then self~fail(4922, 16, "ALTER TABLE ALTER COLUMN" old~name "failed because one or more objects access this column."); end; if old~identity then self~refuse("ALTER COLUMN of an IDENTITY column.")
      col = self~columnOf(rest~subWord(3), new, .array~new, t~name); col~name = old~name; col~default = old~default; new~columns[new~columns~index(old)] = col
    end
    otherwise self~refuse("ALTER TABLE" upper~subWord(1, 2) || ".")
  end
  lines = .array~new; names = .array~new; own = .false; do i = 1 to from~items; if from[i] \== "I" then names~append(new~columns[i]~name); if from[i] \== "I" & new~columns[i]~identity then own = .true; end
  do row over r~rows
    l = .array~new; do i = 1 to from~items; f = from[i]; if f == "I" then iterate; if f~isA(.array) then do; l~append(f[1]); iterate; end; v = row~values[t~columns[f]~name~upper]; if v == .nil then l~append("NULL"); else l~append("'" || v~string~changeStr("'", "''") || "'"); end
    if l~items = 0 then iterate; lines~append("(" || l~makeString("L", ", ") || ")")
  end
  mine = tranCount = 0; keep = identityInsert; if mine then self~begin; signal on syntax
  next = new~nextIdentity; self~dropTable("DROP TABLE" t~name); self~makeTable(new); if own then identityInsert = new~name~upper
  do k = 1 to lines~items by 200; ignore = self~moreRows(new~name "(" || names~makeString("L", ", ") || ")", lines~section(k, 200)); end; identityInsert = keep
  if own & new~nextIdentity \= next then do; new~nextIdentity = next; house~saveCatalog(self~folder); end
  signal off syntax; if mine then self~commit; return
syntax:
  c = condition("O"); identityInsert = keep; if mine then self~rollback; raise syntax 93.900 array(self~faultText(c))
::method columnLike private
  use arg c
  n = .TSqlColumn~new(c~name, c~type); n~length = c~length; n~precision = c~precision; n~scale = c~scale; n~nullable = c~nullable; n~identity = c~identity; n~default = c~default; return n
::method makeTable private                 /* in the engine and in the catalogue, from its description */
  expose house
  use arg t
  ddl = .array~new; do c over t~columns; ddl~append(c~name~upper self~engineType(c) || self~notNull(c)); end; n = 0
  do k over t~keys; l = k~section(2)~makeString("L", ", "); if k[1] == "P" then ddl~append("PRIMARY KEY (" || l || ")"); else do; n += 1; ddl~append("CONSTRAINT UQ_" || t~name~upper || "_" || n "UNIQUE (" || l || ")"); end; end
  r = self~db~execute("CREATE TABLE" t~name~upper "(" || ddl~makeString("L", ", ") || ")"); if r~status \== .Error~SUCCESS then self~engineFault(r, t~name); self~catalog[t~name~upper] = t; house~saveCatalog(self~folder)

/* ---- MERGE (v0.1-dev25) ----
   The source gets numbers, and so does a copy of the target where it is needed.  The queries over both say which row goes which way;
   the first WHEN that fits a row has it.  Then the rows are written one by one, by the key, or the whole table anew when it has none. */
::method merge private
  expose tranCount rowCount noCount
  use arg statement, answers
  made = self~madeTables~items; signal on syntax name early; text = statement~subWord(2); if text~word(1)~upper == "INTO" then text = text~subWord(2); m = .TSqlText~mask(text)~upper
  u = .TSqlText~word(m, "USING"); if u = 0 then self~fail(102, 15, "Incorrect syntax near 'MERGE'."); o = .TSqlText~word(m, "ON", u); w = .TSqlText~word(m, "WHEN", u); if o = 0 | w = 0 then self~fail(102, 15, "Incorrect syntax near 'USING'.")
  x = self~withoutHint(text~left(u - 1)); t = self~table(x~word(1)); ta = x~word(x~words); if x~words = 1 then ta = t~name; on = text~substr(o + 2, w - o - 2)~strip
  x = self~innerTables("FROM" self~withoutHint(self~viewsIn("FROM" text~substr(u + 5, o - u - 5)~strip)~substr(5)))~subWord(2); sa = x~word(x~words); if x~words = 1 then sa = self~bareName(x)
  sink = .array~new; self~select("SELECT * FROM" x, sink); labels = sink[1]~columns; source = sink[1]~rows; numbered = .array~new; i = 0; do l over source; i += 1; y = l~section(1, labels~items); do while y~size < labels~items; y~append(.nil); end; y = y~copy; y[labels~items + 1] = i; numbered~append(y); end
  all2 = labels~copy; all2~append(.TSqlLabel~new("ZQS", "INT")); st = self~keepRows(all2, numbered, sa, .array~new) sa
  /* the clauses */
  clauses = .array~new; starts = .array~new; p = w; output = ""
  do while p > 0; n = m~substr(p)~space; if n~abbrev("WHEN MATCHED ") | n~abbrev("WHEN NOT MATCHED ") then starts~append(p); p = .TSqlText~word(m, "WHEN", p + 4); end; if starts~items = 0 then self~fail(102, 15, "Incorrect syntax near 'WHEN'.")
  stop = m~length + 1; p = .TSqlText~word(m, "OUTPUT", starts~lastItem); if p > 0 then do; output = text~substr(p + 6); stop = p; q = .TSqlText~word(.TSqlText~mask(output)~upper, "OPTION"); if q > 0 then output = output~left(q - 1); end; starts~append(stop); loose = .false
  do i = 1 to starts~items - 1
    c = text~substr(starts[i], starts[i + 1] - starts[i])~strip; cm = .TSqlText~mask(c)~upper; kind = "M"; n = 2; if cm~word(2) == "NOT" then do; kind = "T"; n = 3; if cm~subWord(4, 2) == "BY SOURCE" then do; kind = "S"; loose = .true; n = 5; end; else if cm~subWord(4, 2) == "BY TARGET" then n = 5; end
    h = 0; p = .TSqlText~word(cm, "THEN"); do while p > 0; if wordPos(cm~substr(p + 4)~word(1), "UPDATE DELETE INSERT") > 0 | cm~substr(p + 4)~strip~left(7) == "INSERT(" then do; h = p; leave; end; p = .TSqlText~word(cm, "THEN", p + 4); end; if h = 0 then self~fail(102, 15, "Incorrect syntax near 'THEN'.")
    b = c~wordIndex(n) + c~word(n)~length; extra = c~substr(b, h - b)~strip; if extra \== "" then do; if extra~word(1)~upper \== "AND" then self~fail(102, 15, "Incorrect syntax near '" || extra~word(1) || "'."); extra = extra~subWord(2); end
    action = c~substr(h + 4)~strip; verb = action~left(6)~upper; cols = .array~new; values = .array~new; if (kind == "T") \== (verb == "INSERT") then self~fail(10711, 15, "An action of type '" || verb || "' is not allowed in the" word("'WHEN_MATCHED'_clause 'WHEN_NOT_MATCHED'_clause", 1 + (kind == "T"))~translate(" ", "_") "of a MERGE statement.")
    if verb == "UPDATE" then do z over .TSqlText~split(action~subWord(3))
      q = .TSqlText~mask(z)~pos("="); if q = 0 then self~fail(102, 15, "Incorrect syntax near '" || z || "'."); n = z~left(q - 1)~strip; sign = n~right(1); if pos(sign, "+-*/%") > 0 then n = n~left(n~length - 1)~strip; n = n~substr(n~lastPos(".") + 1); col = t~column(n); if col == .nil then self~fail(207, 16, "Invalid column name '" || n || "'."); if col~identity then self~fail(8102, 16, "Cannot update identity column '" || col~name || "'.")
      v = z~substr(q + 1)~strip; if v~upper == "DEFAULT" then v = self~defaultOf(col); if pos(sign, "+-*/%") > 0 then v = ta || "." || col~name sign "(" || v || ")"; cols~append(col); values~append(v)
    end
    if verb == "INSERT" then do
      z = action~substr(7)~strip; if z~upper~space == "DEFAULT VALUES" then do c2 over t~columns; if \c2~identity then do; cols~append(c2); values~append(self~defaultOf(c2)); end; end
      else do
        if z~left(1) == "(" then do; e = .TSqlText~closing(z, 1); do n over .TSqlText~split(z~substr(2, e - 2)); col = t~column(n~strip~substr(n~strip~lastPos(".") + 1)); if col == .nil then self~fail(207, 16, "Invalid column name '" || n || "'."); cols~append(col); end; z = z~substr(e + 1)~strip; end; else do c2 over t~columns; if \c2~identity then cols~append(c2); end
        if z~left(6)~upper \== "VALUES" then self~fail(102, 15, "Incorrect syntax near 'INSERT'."); z = z~substr(7)~strip; do v over .TSqlText~split(z~substr(2, .TSqlText~closing(z, 1) - 2)); if v~upper == "DEFAULT" then v = self~defaultOf(cols[values~items + 1]); values~append(v); end
        if values~items \= cols~items then self~fail(word("109 110", 1 + (values~items > cols~items)), 15, "The number of values in the VALUES clause must match the number of columns specified in the INSERT statement.")
      end
    end
    clauses~append(.array~of(kind, extra, verb, cols, values))
  end
  /* the target */
  never = on~space(0) == "1=0"; width = t~columns~items; all = .array~new; tt = ""
  if \never | loose then do
    r = self~db~execute("SELECT * FROM" t~name~upper); if r~status \== .Error~SUCCESS then self~engineFault(r, t~name, t); tl = .array~new; do c2 over t~columns; tl~append(.TSqlLabel~from(c2~name, c2)); end; tl~append(.TSqlLabel~new("ZQI", "INT")); numbered = .array~new
    do row over r~rows; l = .array~new; do c2 over t~columns; v = row~values[c2~name~upper]; if v \== .nil then v = v~string; l~append(v); end; all~append(l); l = l~copy; l~append(all~items); numbered~append(l); end; tt = self~keepRows(tl, numbered, ta, .array~new) ta
  end
  both = ""; matchedT = .set~new; matchedS = .set~new; doneT = .set~new; doneS = .set~new; plan = .array~new
  if \never then do; both = "FROM" tt "JOIN" st "ON" on; do x over self~asked("SELECT" ta || ".ZQI," sa || ".ZQS" both); matchedT~put(x[1] + 0); matchedS~put(x[2] + 0); end; end
  do c over clauses
    list = ""; i = 0; do v over c[5]; i += 1; list ||= "," v "AS V" || i; end; where = ""; if c[2] \== "" then where = " WHERE" c[2]
    select case c[1]
      when "M" then if \never then do x over self~asked("SELECT" ta || ".ZQI," sa || ".ZQS" || list both || where)
        n = x[1] + 0; k = x[2] + 0; if doneS~hasIndex(n k) then iterate; doneS~put(n k); if doneT~hasIndex(n) then self~fail(8672, 16, "The MERGE statement attempted to UPDATE or DELETE the same row more than once. This happens when a target row matches more than one source row. A MERGE statement cannot UPDATE/DELETE the same row of the target table multiple times. Refine the ON clause to ensure a target row matches at most one source row, or use the GROUP BY clause to group the source rows.")
        doneT~put(n); plan~append(.array~of(c[3], n, k, c[4], x~section(3)))
      end
      when "S" then do x over self~asked("SELECT" ta || ".ZQI" || list "FROM" tt || where); n = x[1] + 0; if matchedT~hasIndex(n) | doneT~hasIndex(n) then iterate; doneT~put(n); plan~append(.array~of(c[3], n, 0, c[4], x~section(2))); end
      otherwise do x over self~asked("SELECT" sa || ".ZQS" || list "FROM" st || where); k = x[1] + 0; if matchedS~hasIndex(k) | doneS~hasIndex("T" k) then iterate; doneS~put("T" k); plan~append(.array~of("INSERT", 0, k, c[4], x~section(2))); end
    end
  end
  key = .nil; do k over t~keys; if k[1] == "P" | key == .nil then key = k~section(2); end; if key == .nil then do c2 over t~columns; if c2~identity then key = .array~of(c2~name); end
  mine = tranCount = 0; changed = .array~new; anew = .false; if mine then self~begin; signal on syntax
  do x over plan
    if x[1] == "INSERT" then iterate; old = all[x[2]]; src = .nil; if x[3] > 0 then src = source[x[3]]; new = .nil
    if x[1] == "UPDATE" then do; new = old~copy; l = .array~new; do i = 1 to x[4]~items; col = x[4][i]; lit = self~literalFor(col, x[5][i]); l~append(col~name "=" lit); v = self~plainValue(self~fitLiteral(col, lit)); if wordPos(col~type, "DECIMAL MONEY") > 0 then if v \== .nil then if datatype(v, "N") then do; numeric digits 40; v = format(v, , col~scale)~strip; end; new[t~columns~index(col)] = v; end; end
    if key == .nil then do; anew = .true; all[x[2]] = new; end
    else do
      where = .array~new; do k over key; col = t~column(k); v = old[t~columns~index(col)]; if v == .nil then where~append(k "IS NULL"); else where~append(k "=" self~literalFor(col, v)); end
      if new == .nil then self~change("DELETE FROM" t~name "WHERE" where~makeString("L", " AND "), "DELETE", .array~new); else self~change("UPDATE" t~name "SET" l~makeString("L", ", ") "WHERE" where~makeString("L", " AND "), "UPDATE", .array~new)
    end
    changed~append(.array~of(old, new, src, x[1]))
  end
  names = .array~new; do c2 over t~columns; names~append(c2~name); end
  if anew then do
    r = self~db~execute("DELETE FROM" t~name~upper); if r~status \== .Error~SUCCESS then self~engineFault(r, t~name, t); left = .array~new; do l over all; if l \== .nil then left~append(l); end
    lines = self~linesOf(t~columns, left); do k = 1 to lines~items by 200; ignore = self~moreRows(t~name "(" || names~makeString("L", ", ") || ")", lines~section(k, 200)); end
  end
  do i = 1 to plan~items
    x = plan[i]; if x[1] \== "INSERT" then iterate; lines = .array~new; group = .array~new
    do while i <= plan~items; y = plan[i]; if y[4] \== x[4] | lines~items = 200 then leave; l = .array~new; do j = 1 to y[4]~items; l~append(self~literalFor(y[4][j], y[5][j])); end; lines~append("(" || l~makeString("L", ", ") || ")"); group~append(y); i += 1; end; i -= 1
    n = .array~new; do col over x[4]; n~append(col~name); end; sink = .array~new; self~insert("INSERT INTO" t~name "(" || n~makeString("L", ", ") || ") OUTPUT INSERTED.* VALUES" lines~makeString("L", ", "), sink)
    do j = 1 to group~items; changed~append(.array~of(.nil, sink[1]~rows[j], source[group[j][3]], "INSERT")); end
  end
  if output \== "" then out = self~outputOf(output~strip, t, changed, "MERGE", sa, labels)
  signal off syntax; if mine then self~commit; self~dropMade(made); rowCount = changed~items
  if output \== "" & out \== .nil then do; answers~append(self~counted(out)); return; end
  if \noCount then answers~append(.TSqlAnswer~done("MERGE", rowCount)); return
syntax:
  c = condition("O"); if mine then self~rollback; self~dropMade(made); raise syntax 93.900 array(self~faultText(c))
early:
  c = condition("O"); self~dropMade(made); raise syntax 93.900 array(self~faultText(c))
::method asked private
  use arg query
  sink = .array~new; self~select(query, sink); return sink[1]~rows
::method withoutHint private               /* T WITH (HOLDLOCK) AS x -> T x */
  use arg text
  m = .TSqlText~mask(text)~upper; p = .TSqlText~word(m, "WITH"); if p > 0 then do; o = m~pos("(", p); if o > 0 then text = text~left(p - 1) || text~substr(.TSqlText~closing(text, o) + 1); end
  out = .array~new; depth = 0; w = text~strip; p = .TSqlText~word(.TSqlText~mask(w)~upper, "AS"); if p > 0 then w = w~left(p - 1)~strip w~substr(p + 2)~strip; return w

/* ---- temporary tables and table variables (v0.1-dev23) ----
   #Orders is the table ZQP<session>_ORDERS of the database where it was made, @Lines is ZQV<session>N<number>.  Each statement gets those
   names before anything else looks at it, and a message gets ours back.  The lists of tables do not show them.  A temporary table goes
   with the line, or with the call of sp_executesql that made it; a table variable with its batch, and a ROLLBACK leaves its rows alone. */
::method ownTables                         /* .Array of .Array(name with #, name in the engine, database) */
  expose own
  if \var("own") then own = .array~new
  return own
::method tableVariables                    /* the same for @ */
  expose lists
  if \var("lists") then lists = .array~new
  return lists
::method catalogOf private
  expose house database
  use arg name
  if name~upper == database~upper then return self~catalog
  if \house~exists(name) then return .directory~new; return house~catalog(house~folder(name))
::method ownEngineName                     /* #x -> its name in the engine, or "" */
  expose database
  use arg name
  do t over self~ownTables
    if t[1] == name~upper then if self~catalogOf(t[3])~hasIndex(t[2]) then do; if t[3]~upper == database~upper then return t[2]; return t[3] || ".dbo." || t[2]; end
  end
  return ""
::method ownNames private
  expose variables spid database
  use arg statement
  masked = .TSqlText~mask(statement)~upper; if masked~pos("#") = 0 & masked~pos("@") = 0 then return statement
  first = masked~word(1); out = .MutableBuffer~new; i = 1; done = 1; dropped = first == "DROP" & masked~word(2) == "TABLE"; optional = dropped & masked~subWord(3)~left(9) == "IF EXISTS"; gone = .false
  do while i <= masked~length
    c = masked~subChar(i); if \.TSqlText~nameChar(c) then do; i += 1; iterate; end
    e = i; do while e <= masked~length; if \.TSqlText~nameChar(masked~subChar(e)) then leave; e += 1; end
    name = masked~substr(i, e - i); begin = i; i = e
    if c == "@" then do
      if first == "DECLARE" then if wordPos(masked~substr(e)~translate(" ", "(")~word(1), "TABLE AS") > 0 then if \masked~left(begin - 1)~strip("T")~right(4)~abbrev("FROM") then iterate
      v = variables[name]
      if \v~isA(.TSqlOwnTable) then do; l = masked~left(begin - 1)~strip("T"); if wordPos(l~word(max(1, l~words)), "FROM JOIN INTO UPDATE") > 0 then self~fail(1087, 15, 'Must declare the table variable "' || statement~substr(begin, e - begin) || '".'); iterate; end
      out~append(statement~substr(done, begin - done)); done = e; if v~database~upper \== database~upper then self~refuse("a table variable after USE."); out~append(v~engine); iterate
    end
    if c \== "#" then iterate
    do p over .array~of("TEMPDB.DBO.", "TEMPDB..", "DBO."); if begin > p~length then if masked~substr(begin - p~length, p~length) == p then do; begin -= p~length; leave; end; end
    shown = statement~substr(e - name~length, name~length); before = masked~left(begin - 1)~strip("T"); last = before~word(before~words)
    new = (first == "CREATE" & last == "TABLE" & before~words = 2) | (last == "INTO" & wordPos(first, "SELECT WITH") > 0 & before~word(max(1, before~words - 1)) \== "INSERT")
    if name~left(2) == "##" then self~refuse("global temporary tables (" || shown || ").")
    engine = self~ownEngineName(name); out~append(statement~substr(done, begin - done)); done = e
    if new then do
      if engine \== "" then self~fail(2714, 16, "There is already an object named '" || shown || "' in the database.")
      engine = ("ZQP" || spid || "_" || name~substr(2)~changeStr("#", "_")~changeStr("@", "_")~changeStr("$", "_"))~upper; if self~catalog~hasIndex(engine) then self~dropTable("DROP TABLE" engine)      /* of a server that was stopped */
      do k = self~ownTables~items to 1 by -1; if self~ownTables[k][1] == name then self~ownTables~delete(k); end; self~ownTables~append(.array~of(name, engine, database))
    end
    else if engine == "" then do
      if optional then do; gone = .true; out~append("ZQP0_NOT_THERE"); iterate; end
      if dropped then self~fail(3701, 11, "Cannot drop the table '" || shown || "', because it does not exist or you do not have permission.")
      self~fail(208, 16, "Invalid object name '" || shown || "'.")
    end
    out~append(engine)
  end
  out~append(statement~substr(done)); return out~string
::method ownText                           /* a message with the names that the client knows */
  use arg text
  do t over self~ownTables; if text~caselessPos(t[2]) > 0 then text = text~caselessChangeStr("dbo." || t[2], "dbo." || t[1]~lower)~caselessChangeStr(t[2], t[1]~lower); end
  do v over self~tableVariables; if text~caselessPos(v~engine) > 0 then text = text~caselessChangeStr("dbo." || v~engine, v~name)~caselessChangeStr(v~engine, v~name); end
  return text
::method dropOwn private                   /* those made after the first n */
  expose database
  use arg n
  home = database
  do while self~ownTables~items > n
    t = self~ownTables~lastItem; self~ownTables~delete(self~ownTables~last); if \self~catalogOf(t[3])~hasIndex(t[2]) then iterate
    database = t[3]; ignore = self~guardedDrop(t[2]); database = home
  end
::method guardedDrop private
  use arg name
  signal on syntax; self~dropTable("DROP TABLE" name); return .true
syntax:
  return .false
::method declareTable private
  expose variables spid database number
  use arg name, masked, item
  if variables[name~upper]~isA(.TSqlOwnTable) then self~fail(134, 15, "The variable name '" || name || "' has already been declared. Variable names must be unique within a query batch or stored procedure.")
  if \var("number") then number = 0; number += 1; engine = "ZQV" || spid || "N" || number; if self~catalog~hasIndex(engine) then self~dropTable("DROP TABLE" engine)
  v = .TSqlOwnTable~new(name, engine, database, "CREATE TABLE" engine item~substr(item~pos("("))); self~tableVariables~append(v); self~createTable(v~ddl); variables[name~upper] = v
::method dropVariables private
  use arg n
  do while self~tableVariables~items > n; v = self~tableVariables~lastItem; if self~catalogOf(v~database)~hasIndex(v~engine) then ignore = self~guardedDrop(v~engine); self~tableVariables~delete(self~tableVariables~last); end
::method holdVariables private             /* before a ROLLBACK -> .Array of .Array(variable, its table, its rows) */
  out = .array~new
  do v over self~tableVariables
    t = self~catalog[v~engine]; if t == .nil then iterate; r = self~db~execute("SELECT * FROM" v~engine); if r~status \== .Error~SUCCESS then iterate
    rows = .array~new; do row over r~rows; l = .array~new; do c over t~columns; l~append(row~values[c~name~upper]); end; rows~append(l); end; out~append(.array~of(v, t~nextIdentity, rows))
  end
  return out
::method putVariables private
  expose identityInsert house
  use arg held
  keep = identityInsert
  do h over held
    v = h[1]; if self~catalog~hasIndex(v~engine) then self~dropTable("DROP TABLE" v~engine); self~createTable(v~ddl); t = self~catalog[v~engine]
    if t~identityColumn \== .nil then identityInsert = v~engine; names = .array~new; do c over t~columns; names~append(c~name); end; lines = self~linesOf(t~columns, h[3])
    do k = 1 to lines~items by 200; ignore = self~moreRows(v~engine "(" || names~makeString("L", ", ") || ")", lines~section(k, 200)); end; identityInsert = keep
    if t~nextIdentity \= h[2] then do; t~nextIdentity = h[2]; house~saveCatalog(self~folder); end
  end
::method intoAt private                    /* where INTO stands in SELECT ... INTO, or 0 */
  use arg masked
  p = .TSqlText~word(masked, "INTO"); if p = 0 then return 0; f = .TSqlText~word(masked, "FROM"); if f > 0 & f < p then return 0; return p
::method selectInto private
  expose rowCount noCount house
  use arg statement, upper, answers
  p = self~intoAt(upper); rest = statement~substr(p + 4)~strip; e = verify(rest~upper, "ABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789_$.", "N"); if e = 0 then e = rest~length + 1
  name = self~tableName(rest~left(e - 1)); if name == "" then self~fail(102, 15, "Incorrect syntax near 'INTO'."); query = statement~left(p - 1)~strip rest~substr(e)
  if self~catalog~hasIndex(name~upper) then self~fail(2714, 16, "There is already an object named '" || name || "' in the database.")
  sink = .array~new; other = self~otherDatabase(.TSqlText~mask(query)~upper); if other == .nil then self~select(query, sink); else self~selectIn(other, query, sink)
  if sink~items = 0 then self~fail(194, 15, "A SELECT INTO statement cannot contain a SELECT statement that assigns values to a variable."); a = sink[1]
  self~createTable("CREATE TABLE" name "(" || self~columnsLike(a~columns, a~rows, name, , .true) || ")"); lines = self~linesOf(a~columns, a~rows)
  do k = 1 to lines~items by 200; ignore = self~moreRows(name, lines~section(k, 200)); end
  rowCount = lines~items; if \noCount then answers~append(.TSqlAnswer~done("SELECT", rowCount))

/* ---- queries kept as tables while a statement runs (v0.1-dev22) ----
   WITH, and a SELECT in parentheses behind FROM or JOIN, are asked by themselves; what they give is a table of this statement, with its
   types.  The engine's own tables in parentheses know less: no TOP in them, no join behind them, no arithmetic in the WHERE over them. */
::method madeTables private
  expose made
  if \var("made") then made = .array~new
  return made
::method dropMade private
  expose made house
  use arg keep
  gone = .false
  do while self~madeTables~items > keep; name = made~lastItem; made~delete(made~last); ignore = self~db~execute("DROP TABLE" name); self~catalog~remove(name); gone = .true; end
  if gone then house~saveCatalog(self~folder)           /* else a transaction, which reads the catalogue from its file, brings the name back (v0.1-dev26) */

::method keepAs                            /* query, its name, the names of its columns or none -> the name of the table */
  expose spid scope variables
  use arg query, about, names = (.array~new)
  keep = scope; sink = .array~new; if .TSqlText~word(.TSqlText~mask(query)~upper, "SELECT") \= 1 then self~fail(102, 15, "Incorrect syntax near '" || query~word(1) || "'.")
  self~select(query, sink); scope = keep; a = sink[1]
  return self~keepRows(a~columns, a~rows, about, names)
::method keepRows
  expose spid serial
  use arg columns, rows, about, names
  if \var("serial") then serial = 0; serial += 1; table = "ZQT" || spid || "N" || serial
  if names~items > 0 & names~items \= columns~items then self~fail(word("8158 8159", 1 + (names~items > columns~items)), 16, "'" || about || "' has" word("more fewer", 1 + (names~items > columns~items)) "columns than were specified in the column list.")
  ddl = self~columnsLike(columns, rows, about, names); lines = self~linesOf(columns, rows)
  self~madeTables~append(table); ignore = self~hideSystem(table, "CREATE TABLE" table "(" || ddl || ")", lines~section(1, 200))
  do k = 201 to lines~items by 200; ignore = self~moreRows(table, lines~section(k, 200)); end
  return table
::method columnsLike private               /* the columns of an answer as CREATE TABLE has them.  into: SELECT ... INTO this table, which has its own errors */
  use arg columns, rows, about, names = (.array~new), into = .false
  seen = .set~new; ddl = .array~new; i = 0
  do c over columns
    i += 1; n = c~name; if names~items > 0 then n = names[i]
    if n == "" then do; if into then self~fail(1038, 15, "An object or column name is missing or empty. For SELECT INTO statements, verify each column has a name. For other statements, look for empty alias names."); self~fail(8155, 16, "No column name was specified for column" i "of '" || about || "'."); end
    if seen~hasIndex(n~upper) then do; if into then self~fail(2705, 16, "Column names in each table must be unique. Column name '" || n || "' in table '" || about || "' is specified more than once."); self~fail(8156, 16, "The column '" || n || "' was specified multiple times for '" || about || "'."); end
    seen~put(n~upper); t = c~type; if t == "" then t = "NVARCHAR"
    if wordPos(t, "CHAR VARCHAR NCHAR NVARCHAR") > 0 then do; w = c~length; do r over rows; if r[i] \== .nil then if w \= -1 then w = max(w, r[i]~length); end; if w < 1 | w > 4000 then w = "MAX"; t = t || "(" || w || ")"; if w == "MAX" & t~left(4) == "CHAR" then t = "VAR" || t; if w == "MAX" & t~left(5) == "NCHAR" then t = "NVAR" || t~substr(2); end
    if t == "DECIMAL" then t = "DECIMAL(" || max(c~precision, 1) || "," || c~scale || ")"
    if \.TSqlText~isName(n) then self~refuse("a name with a blank or a sign in it (" || n || ")."); ddl~append(n t)
  end
  return ddl~makeString("L", ", ")
::method linesOf private                   /* rows as VALUES has them */
  use arg columns, rows
  lines = .array~new; do r over rows; l = .array~new; do i = 1 to columns~items; v = r[i]; if v == .nil then l~append("NULL"); else l~append("'" || v~string~changeStr("'", "''") || "'"); end; lines~append("(" || l~makeString("L", ", ") || ")"); end
  return lines
::method moreRows private
  expose noCount rowCount
  use arg table, lines
  a = noCount; b = rowCount; noCount = .true; signal on syntax; self~insert("INSERT INTO" table "VALUES" lines~makeString("L", ", "), .array~new); noCount = a; rowCount = b; return .true                /* v0.1-dev22 gave nothing back: more than 200 rows failed */
syntax:                                    /* a refused row: the counts come again after it */
  c = condition("O"); noCount = a; rowCount = b; raise syntax 93.900 array(self~faultText(c))

/* FROM (SELECT ...) Q [(a, b)] -> FROM ZQT1N1 Q, in the FROM of this query.  Those of its subqueries stay as they are */
::method innerTables
  use arg tail
  from = 1
  do forever
    masked = .TSqlText~mask(tail)~upper; p = 0; depth = 0
    do i = 1 to masked~length
      c = masked~subChar(i)
      if c == "(" then do; depth += 1; if depth = 1 & i >= from then if masked~substr(i + 1)~strip("L")~left(7) == "SELECT " | masked~substr(i + 1)~strip("L")~left(6) == "VALUES" then do; b = masked~left(i - 1)~strip("T"); if wordPos(b~word(b~words), "FROM JOIN") > 0 | b~right(1) == "," then do; p = i; leave; end; end; end
      else if c == ")" then depth -= 1
      else if depth = 0 & c == "W" then if .TSqlText~word(masked, "WHERE", i) = i then leave
    end
    if p = 0 then return tail
    close = .TSqlText~closing(tail, p); if close = 0 then self~fail(102, 15, "Incorrect syntax near '('.")
    rest = tail~substr(close + 1)~strip("L"); if rest~word(1)~upper == "AS" then rest = rest~subWord(2); e = 1; do while e <= rest~length; if \.TSqlText~nameChar(rest~subChar(e)) then leave; e += 1; end
    alias = rest~left(e - 1); if alias == "" | wordPos(alias~upper, "ON WHERE GROUP ORDER JOIN INNER LEFT RIGHT FULL CROSS") > 0 then self~fail(102, 15, "Incorrect syntax near ')'.")
    rest = rest~substr(e); names = .array~new
    if rest~strip("L")~left(1) == "(" then do; rest = rest~strip("L"); q = .TSqlText~closing(rest, 1); do n over .TSqlText~split(rest~substr(2, q - 2)); names~append(n~strip); end; rest = rest~substr(q + 1); end
    inner = tail~substr(p + 1, close - p - 1)~strip; if inner~left(6)~upper == "VALUES" then table = self~valuesTable(inner, alias, names); else table = self~keepAs(inner, alias, names)
    tail = tail~left(p - 1) || table alias || rest; from = p + 1
  end

/* WHERE CASE ... END = 1, which the engine does not take: of one table.  The table is asked for with the value of each CASE as one
   more column, and the WHERE looks at that column. */
/* ---- EXISTS (... WHERE B.X = A.Y AND more) beside AND or OR becomes A.Y IN (SELECT B.X ...), with NULL minded on both sides ---- */
::method existsIn
  use arg text
  from = 1
  do forever
    masked = .TSqlText~mask(text)~upper; w = .TSqlText~word(masked, "WHERE"); p = self~wordAt(masked, "EXISTS", from); if w = 0 | p = 0 then return text; o = masked~pos("(", p); if o = 0 then return text; e = .TSqlText~closing(text, o)
    before = masked~substr(w + 5, p - w - 5)~strip; stop = masked~length + 1; do x over .array~of("GROUP", "ORDER", "HAVING", "OFFSET"); q = .TSqlText~word(masked, x, w); if q > 0 & q < stop then stop = q; end
    if from = 1 & (before == "" | before == "NOT") & masked~substr(e + 1, stop - e - 1)~strip == "" then return text
    from = e; not = masked~left(p - 1)~strip("T"); start = p; not = not~word(not~words) == "NOT"; if not then start = masked~left(p - 1)~strip("T")~length - 2
    query = text~substr(o + 1, e - o - 1)~strip; m = .TSqlText~mask(query)~upper; b = .TSqlText~word(m, "WHERE"); g = .TSqlText~word(m, "FROM"); if b = 0 | g = 0 then iterate
    bad = .false; do x over .array~of("GROUP", "HAVING", "UNION", "EXCEPT", "INTERSECT", "FETCH"); if .TSqlText~word(m, x) > 0 then bad = .true; end; if .TSqlText~word(m, "OR", b) > 0 then bad = .true; if bad then iterate
    table = query~substr(g + 4, b - g - 4)~strip; if table~pos(",") > 0 | table~words > 3 then iterate; inner = table~word(table~words)~upper; inner = inner~substr(inner~lastPos(".") + 1)"."
    condition = query~substr(b + 5)~strip; c = .TSqlText~mask(condition)~upper; at = 1; hit = .nil
    do while hit == .nil
      t = c~substr(at); parse var t l "=" z; l = l~strip; z = z~strip("L")~word(1); k = at + t~pos("=") ; after = c~substr(k); after = after~substr(after~wordIndex(1) + z~length)~strip("L")
      if t~pos("=") > 0 & z \== "" & l~verify("ABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789_$#@.") = 0 & z~verify("ABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789_$#@.") = 0 & l~pos(".") > 0 & z~pos(".") > 0 & l~abbrev(inner) \= z~abbrev(inner) & (after == "" | after~word(1) == "AND") then do
        if l~abbrev(inner) then hit = .array~of(l, z); else hit = .array~of(z, l); more = condition~left(at - 1); rest = ""; if after \== "" then rest = condition~right(after~length)~subWord(2)
        if rest \== "" then more = more || rest; else if more \== "" then more = more~subWord(1, more~words - 1)
      end
      else do; n = .TSqlText~word(c, "AND", at); if n = 0 then leave; at = n + 4; end
    end
    if hit == .nil then iterate; outer = hit[2]~left(hit[2]~pos(".")); if (" ".TSqlText~mask(more)~upper)~translate(" ", "(,+-*/=<>")~pos(" "outer) > 0 then iterate
    new = hit[2] word("IN NOT", 1 + not); if not then new = new "IN"; new = new "(SELECT" hit[1] "FROM" table "WHERE" hit[1] "IS NOT NULL"; if more~strip \== "" then new = new "AND" more~strip; new = new")"
    if not then new = "("hit[2] "IS NULL OR" new")"; else new = "("hit[2] "IS NOT NULL AND" new")"; text = text~left(start - 1) || new || text~substr(e + 1); from = start + new~length
  end

/* ---- CASE over a join: the columns that it and the rest read go into one table, under names of their own.  -> .Array(list, tail) or .nil ---- */
::method caseOverJoin private
  use arg list, tail
  if self~wordAt(.TSqlText~mask(list tail)~upper, "CASE", 1) = 0 then return .nil; masked = .TSqlText~mask(tail)~upper; if masked~pos("SELECT ") > 0 | .TSqlText~mask(list)~upper~pos("SELECT ") > 0 then return .nil
  stop = masked~length + 1; do x over .array~of("WHERE", "GROUP", "ORDER", "HAVING", "OFFSET"); p = .TSqlText~word(masked, x); if p > 0 & p < stop then stop = p; end
  from = tail~left(stop - 1); if .TSqlText~word(from~upper, "JOIN") = 0 & .TSqlText~split(from)~items < 2 then return .nil; if self~wordAt(.TSqlText~mask(from)~upper, "CASE", 1) > 0 then return .nil
  sources = self~sources(tail); if sources == .nil then return .nil; names = .directory~new; ask = .array~new; items = .array~new
  do x over .TSqlText~split(list)
    if x == "*" | x~right(2) == ".*" then do; q = x~left(max(0, x~length - 2))~upper; do s over sources; if q == "" | s[2]~upper == q then do c over s[1]~columns; items~append(self~overJoin(s[2] || "." || c~name, sources, names, ask) "AS" c~name); end; end; iterate; end
    m = .TSqlText~mask(x)~upper; a = self~lastAs(m); behind = ""; p = m~pos("=")
    if x~left(1) == "@" & p > 0 then do; items~append(x~left(p) self~overJoin(x~substr(p + 1), sources, names, ask)); iterate; end
    if a > 0 then do; behind = " " || x~substr(a + 1); x = x~left(a - 1)~strip; end
    else if p > 1 & .TSqlText~isName(x~left(max(0, p - 1))~strip) then do; behind = " AS" x~left(p - 1)~strip; x = x~substr(p + 1)~strip; end
    else do; a = self~bareAlias(x, .TSqlText~mask(x)); if a > 0 then do; behind = " AS" x~substr(a)~strip; x = x~left(a - 1)~strip; end; end
    if behind == "" & .TSqlText~isName(x) then behind = " AS" x~substr(x~lastPos(".") + 1); items~append(self~overJoin(x, sources, names, ask) || behind)
  end
  after = self~overJoin(tail~substr(stop), sources, names, ask); if ask~items = 0 then return .nil
  return .array~of(items~makeString("L", ", "), "FROM" self~keepAs("SELECT" ask~makeString("L", ", ") from, "the join") after)
::method overJoin private                  /* a piece of the query with the names of that table */
  use arg text, sources, names, ask
  masked = .TSqlText~mask(text)~upper; out = .MutableBuffer~new; i = 1
  do while i <= text~length
    c = masked~subChar(i); if c == "'" then do; e = masked~pos("'", i + 1); if e = 0 then e = text~length; out~append(text~substr(i, e - i + 1)); i = e + 1; iterate; end
    if \.TSqlText~nameChar(c) then do; out~append(text~subChar(i)); i += 1; iterate; end
    e = i; do while e <= text~length; if \.TSqlText~nameChar(masked~subChar(e)) & masked~subChar(e) \== "." then leave; e += 1; end
    w = text~substr(i, e - i); i = e
    if .TSqlText~isName(w) & masked~substr(e)~strip("L")~left(1) \== "(" then if self~columnOrNil(w, sources) \== .nil then do; k = w~upper; if names[k] == .nil then do; names[k] = "ZQJ" || ask~items; ask~append(w "AS" names[k]); end; w = names[k]; end
    out~append(w)
  end
  return out~string

/* STRING_AGG(x, ',') WITHIN GROUP (ORDER BY y DESC) -> STRING_AGG(x, ',', y, 1); 0: upwards */
::method within
  use arg text
  from = 1
  do forever
    masked = .TSqlText~mask(text)~upper; p = self~wordAt(masked, "STRING_AGG", from); if p = 0 then return text; from = p + 10; o = masked~pos("(", p); if o = 0 then return text; e = .TSqlText~closing(text, o); if e = 0 then return text
    rest = masked~substr(e + 1); if rest~word(1) \== "WITHIN" then iterate; g = masked~pos("(", e); if g = 0 then self~fail(102, 15, "Incorrect syntax near 'WITHIN'."); z = .TSqlText~closing(text, g); if z = 0 | masked~substr(e + 1, g - e - 1)~space \== "WITHIN GROUP" then self~fail(102, 15, "Incorrect syntax near 'WITHIN'.")
    inner = text~substr(g + 1, z - g - 1)~strip; if inner~subWord(1, 2)~upper~space \== "ORDER BY" then self~fail(102, 15, "Incorrect syntax near 'GROUP'."); more = ""
    do x over .TSqlText~split(inner~subWord(3)); w = x~word(x~words)~upper; down = w == "DESC"; if wordPos(w, "ASC DESC") > 0 then x = x~subWord(1, x~words - 1); more = more || "," x || "," down; end
    text = text~left(e - 1) || more || text~substr(e, 1) || text~substr(z + 1)
  end

::method caseInWhere
  use arg tail
  masked = .TSqlText~mask(tail)~upper; w = .TSqlText~word(masked, "WHERE"); if w = 0 then return tail
  stop = masked~length + 1; do x over .array~of("GROUP", "ORDER", "HAVING", "OFFSET"); p = .TSqlText~word(masked, x, w); if p > 0 & p < stop then stop = p; end
  condition = tail~substr(w + 5, stop - w - 5); if self~wordAt(.TSqlText~mask(condition)~upper, "CASE", 1) = 0 then return tail
  if self~wordAt(.TSqlText~mask(condition)~upper, "SELECT", 1) > 0 then return tail; from = tail~substr(5, w - 5)~strip
  if from~pos(",") > 0 | .TSqlText~word(from~upper, "JOIN") > 0 then return tail; t = self~table(from~word(1)); alias = from~word(from~words); if from~words = 1 then alias = t~name
  list = .array~of("*"); at = 1
  do forever
    m = .TSqlText~mask(condition)~upper; s = self~wordAt(m, "CASE", at); if s = 0 then leave; depth = 1; i = s + 4; e = 0
    do while e = 0; c = self~wordAt(m, "CASE", i); x = self~wordAt(m, "END", i); if x = 0 then return tail; if c > 0 & c < x then do; depth += 1; i = c + 4; iterate; end; depth -= 1; i = x + 3; if depth = 0 then e = x + 2; end
    name = "ZQW" || list~items; list~append(condition~substr(s, e - s + 1) "AS" name); condition = condition~left(s - 1) || name || condition~substr(e + 1); at = s + name~length
  end
  table = self~keepAs("SELECT" list~makeString("L", ", ") "FROM" from, alias)
  return "FROM" table alias "WHERE" condition || " " || tail~substr(stop)

/* ---- UPDATE and DELETE ... FROM with a join ----
   The join is asked for the key of the table that is changed, and for the new values; then each row is changed by its key. */
::method joinedChange
  expose tranCount rowCount noCount spid serial
  use arg statement, verb, answers, top = "", output = ""
  upper = .TSqlText~mask(statement)~upper; at = 2; if verb == "DELETE" & upper~word(2) == "FROM" then at = 3; target = statement~word(at); f = .TSqlText~word(upper, "FROM", upper~wordIndex(at))
  tail = self~crossJoins(self~innerTables(statement~substr(f))); sources = self~sources(tail); if sources == .nil then self~refuse(verb "... FROM with this FROM."); t = .nil
  do s over sources; if s[2]~upper == target~upper then do; t = s[1]; alias = s[2]; end; end
  if t == .nil then do s over sources; if s[1]~name~upper == self~bareName(target) then do; t = s[1]; alias = s[2]; end; end
  if t == .nil then self~fail(208, 16, "Invalid object name '" || target || "'.")
  key = .nil; do k over t~keys; if k[1] == "P" | key == .nil then key = k~section(2); end; if key == .nil then do c over t~columns; if c~identity then key = .array~of(c~name); end
  if key == .nil & sources~items > 1 then self~refuse(verb "... FROM with a second table: the table" t~name "has no key, so its rows cannot be told apart.")
  width = t~columns~items; list = .array~new; do c over t~columns; list~append(alias || "." || c~name "AS K" || (list~items + 1)); end; sets = .array~new
  if verb == "UPDATE" then do
    p = .TSqlText~word(upper, "SET"); if p = 0 then self~fail(102, 15, "Incorrect syntax near '" || target || "'.")
    do item over .TSqlText~split(statement~substr(p + 3, f - p - 3))
      q = .TSqlText~mask(item)~pos("="); if q = 0 then self~fail(102, 15, "Incorrect syntax near '" || item || "'."); c = item~left(q - 1)~strip; sign = c~right(1); if pos(sign, "+-*/%") > 0 then c = c~left(c~length - 1)~strip; c = c~substr(c~lastPos(".") + 1); col = t~column(c)
      if col == .nil then self~fail(207, 16, "Invalid column name '" || c || "'."); if col~identity then self~fail(8102, 16, "Cannot update identity column '" || col~name || "'.")
      v = item~substr(q + 1)~strip; if v~upper == "DEFAULT" then v = self~defaultOf(col); if pos(sign, "+-*/%") > 0 then v = alias || "." || c sign "(" || v || ")"; sets~append(col); list~append(v "AS V" || sets~items)
    end
  end
  head = ""; if top \== "" then head = "TOP (" || top || ") "; all = .nil
  if key == .nil then do                                 /* no key: the rows get numbers in a copy, and the table is written anew */
    r = self~db~execute("SELECT * FROM" t~name~upper); if r~status \== .Error~SUCCESS then self~engineFault(r, t~name, t); all = .array~new; labels = .array~new; do c over t~columns; labels~append(.TSqlLabel~from(c~name, c)); end; labels~append(.TSqlLabel~new("ZQI", "INT")); numbered = .array~new
    do row over r~rows; l = .array~new; do c over t~columns; v = row~values[c~name~upper]; if v \== .nil then v = v~string; l~append(v); end; all~append(l); l = l~copy; l~append(all~items); numbered~append(l); end
    table = self~keepRows(labels, numbered, t~name, .array~new); rest = .TSqlText~word(.TSqlText~mask(tail)~upper, "WHERE"); if rest = 0 then tail = "FROM" table alias; else tail = "FROM" table alias tail~substr(rest); list~append(alias || ".ZQI AS ZQI")
  end
  sink = .array~new; self~select("SELECT" head || list~makeString("L", ", ") tail, sink); rows = sink[1]~rows; seen = .set~new; changed = .array~new; mine = tranCount = 0; if mine then self~begin
  signal on syntax
  do r over rows
    old = r~section(1, width); new = old~copy; do i = 1 to sets~items; k = t~columns~index(sets[i]); new[k] = self~plainValue(self~fitLiteral(sets[i], self~literalFor(sets[i], r[width + i]))); if wordPos(sets[i]~type, "DECIMAL MONEY") > 0 then if new[k] \== .nil then if datatype(new[k], "N") then do; numeric digits 40; new[k] = format(new[k], , sets[i]~scale)~strip; end; end
    if key == .nil then do; n = r[r~size] + 0; if verb == "DELETE" then all[n] = .nil; else all[n] = new; changed~append(.array~of(old, new)); iterate; end
    where = .array~new; id = ""; do k over key; col = t~column(k); v = old[t~columns~index(col)]; if v == .nil then do; where~append(k "IS NULL"); id ||= "N:"; end; else do; where~append(k "=" self~literalFor(col, v)); id ||= v~length || ":" || v; end; end; if seen~hasIndex(id) then iterate; seen~put(id)
    if verb == "DELETE" then one = "DELETE FROM" t~name; else do; l = .array~new; do i = 1 to sets~items; l~append(sets[i]~name "=" self~literalFor(sets[i], r[width + i])); end; one = "UPDATE" t~name "SET" l~makeString("L", ", "); end
    self~change(one "WHERE" where~makeString("L", " AND "), verb, .array~new); if rowCount > 0 then changed~append(.array~of(old, new))
  end
  if key == .nil & changed~items > 0 then do
    r = self~db~execute("DELETE FROM" t~name~upper); if r~status \== .Error~SUCCESS then self~engineFault(r, t~name, t); left = .array~new; do l over all; if l \== .nil then left~append(l); end; names = .array~new; do c over t~columns; names~append(c~name); end
    lines = self~linesOf(t~columns, left); do k = 1 to lines~items by 200; ignore = self~moreRows(t~name "(" || names~makeString("L", ", ") || ")", lines~section(k, 200)); end
  end
  if output \== "" then out = self~outputOf(output, t, changed, verb)
  signal off syntax; if mine then self~commit; rowCount = changed~items
  if output \== "" & out \== .nil then do; answers~append(self~counted(out)); return; end
  if \noCount then answers~append(.TSqlAnswer~done(verb, rowCount)); return
syntax:
  c = condition("O"); if mine then self~rollback; raise syntax 93.900 array(self~faultText(c))

::method plainValue private                /* 'it''s' -> it's, NULL -> .nil */
  use arg literal
  l = literal~string; if l~upper == "NULL" then return .nil; if l~left(1)~upper == "N" & l~subChar(2) == "'" then l = l~substr(2); if l~left(1) == "'" then return l~substr(2, l~length - 2)~changeStr("''", "'"); return l

/* OUTPUT INSERTED.a, DELETED.b * 2 AS c, 1 [INTO table [(columns)]] (v0.1-dev24).  rows: .Array of .Array(old, new).  -> the answer, or .nil: it went into a table */
::method outputOf private
  use arg output, t, rows, verb, from = "", labelsOf = (.array~new)      /* from: how the source of a MERGE is called, with its columns */
  from = from~upper
  masked = .TSqlText~mask(output)~upper; p = .TSqlText~word(masked, "INTO"); into = ""; if p > 0 then do; into = output~substr(p + 4)~strip; output = output~left(p - 1)~strip; end
  items = .array~new
  do x over .TSqlText~split(output)
    label = .nil; m = .TSqlText~mask(x)~upper; a = self~lastAs(m); if a > 0 then do; label = x~substr(a + 4)~strip~strip("B", "'"); x = x~left(a - 1)~strip; end; else do; a = self~bareAlias(x, .TSqlText~mask(x)); if a > 0 then do; label = x~substr(a)~strip~strip("B", "'"); x = x~left(a - 1)~strip; end; end
    x = x~strip; parse upper var x side "." n
    if (side == "INSERTED" | side == "DELETED") & n == "*" then do c over t~columns; items~append(.array~of(x, c~name, c, side)); end
    else if (side == "INSERTED" | side == "DELETED") & .TSqlText~isName(n) then do; c = t~column(n); if c == .nil then self~fail(207, 16, "Invalid column name '" || x~substr(side~length + 2) || "'."); if label == .nil then label = c~name; items~append(.array~of(x, label, c, side)); end
    else if x~upper == "$ACTION" then do; if label == .nil then label = "$action"; items~append(.array~of(x, label, .TSqlLabel~new("", "NVARCHAR", 10), "$")); end
    else if from \== "" & side == from & n == "*" then do z = 1 to labelsOf~items; items~append(.array~of(x, labelsOf[z]~name, labelsOf[z], z)); end
    else if from \== "" & side == from & .TSqlText~isName(n) then do; z = 0; do q = 1 to labelsOf~items; if labelsOf[q]~name~upper == n then z = q; end; if z = 0 then self~fail(207, 16, "Invalid column name '" || n || "'."); if label == .nil then label = labelsOf[z]~name; items~append(.array~of(x, label, labelsOf[z], z)); end
    else do; if label == .nil then label = ""; items~append(.array~of(x, label, .nil, "")); end
    side = items~lastItem[4]; if side == "INSERTED" & verb == "DELETE" | side == "DELETED" & verb == "INSERT" then self~fail(4104, 16, 'The multi-part identifier "' || items~lastItem[1] || '" could not be bound.')
  end
  lines = .array~new
  do r over rows
    l = .array~new
    do i over items; if i[4] == "$" then v = r[4]; else if datatype(i[4], "W") then do; v = .nil; if r[3] \== .nil then v = r[3][i[4]]; end; else if i[3] \== .nil then do; v = r[1 + (i[4] == "INSERTED")]; if v \== .nil then v = v[t~columns~index(i[3])]; end; else v = self~value(self~outputText(i[1], t, r, verb, from, labelsOf)); if v \== .nil then v = v~string; l~append(v); end; lines~append(l)
  end
  labels = .array~new; k = 0
  do i over items
    k += 1; if i[3]~isA(.TSqlLabel) then labels~append(i[3]~named(i[2])); else if i[3] \== .nil then do; l = .TSqlLabel~from(i[2], i[3]); ignore = self~holds(l, lines, k); labels~append(l); end; else labels~append(self~guess(i[2], i[1], lines, k))
  end
  if into == "" then return .TSqlAnswer~table(labels, lines)
  written = self~linesOf(labels, lines); do k = 1 to written~items by 200; ignore = self~moreRows(into, written~section(k, 200)); end; return .nil
::method outputText private                /* an expression with the values of the row in place of INSERTED.a and DELETED.a */
  use arg text, t, r, verb, from = "", labelsOf = (.array~new)
  masked = .TSqlText~mask(text)~upper; out = ""; i = 1; sides = .array~of("INSERTED.", "DELETED."); if from \== "" then sides~append(from || ".")
  do while i <= text~length
    hit = .false
    do side over sides
      if masked~substr(i, side~length) \== side then iterate; if i > 1 then if .TSqlText~nameChar(masked~subChar(i - 1)) then iterate; e = i + side~length; do while .TSqlText~nameChar(masked~substr(e, 1)); e += 1; end
      if side \== "INSERTED." & side \== "DELETED." then do
        v = .nil; z = 0; do q = 1 to labelsOf~items; if labelsOf[q]~name~upper == masked~substr(i + side~length, e - i - side~length) then z = q; end; if z = 0 then self~fail(4104, 16, 'The multi-part identifier "' || text~substr(i, e - i) || '" could not be bound.'); if r[3] \== .nil then v = r[3][z]
        if v == .nil then v = "NULL"; else if wordPos(labelsOf[z]~type, "INT BIGINT SMALLINT TINYINT BIT DECIMAL MONEY FLOAT") = 0 then v = "'" || v~changeStr("'", "''") || "'"; out ||= v; i = e; hit = .true; leave
      end
      c = t~column(masked~substr(i + side~length, e - i - side~length)); if c == .nil | side == "INSERTED." & verb == "DELETE" | side == "DELETED." & verb == "INSERT" then self~fail(4104, 16, 'The multi-part identifier "' || text~substr(i, e - i) || '" could not be bound.')
      v = r[1 + (side == "INSERTED.")]; if v \== .nil then v = v[t~columns~index(c)]; if v == .nil then v = "NULL"; else v = self~literalFor(c, v); out ||= v; i = e; hit = .true; leave
    end
    if \hit then do; out ||= text~subChar(i); i += 1; end
  end
  return out

/* ---- WITH ---- */
::method with
  use arg statement, answers
  mine = self~madeTables~items; signal on syntax
  text = statement~subWord(2); known = .directory~new
  do forever
    e = 1; do while e <= text~length; if \.TSqlText~nameChar(text~subChar(e)) then leave; e += 1; end
    name = text~left(e - 1); text = text~substr(e)~strip("L"); names = .array~new; if name == "" then self~fail(102, 15, "Incorrect syntax near 'WITH'.")
    if text~left(1) == "(" then do; q = .TSqlText~closing(text, 1); do n over .TSqlText~split(text~substr(2, q - 2)); names~append(n~strip); end; text = text~substr(q + 1)~strip("L"); end
    if text~word(1)~upper \== "AS" & text~upper~left(3) \== "AS(" then self~fail(102, 15, "Incorrect syntax near '" || name || "'."); text = text~substr(3)~strip("L")
    if text~left(1) \== "(" then self~fail(102, 15, "Incorrect syntax near 'AS'."); q = .TSqlText~closing(text, 1); if q = 0 then self~fail(102, 15, "Incorrect syntax near '('.")
    query = self~withNames(text~substr(2, q - 2)~strip, known); text = text~substr(q + 1)~strip("L")
    if known~hasIndex(name~upper) then self~fail(239, 16, "Duplicate common table expression name '" || name || "' was specified.")
    if self~names(query, name) then known[name~upper] = self~recursive(query, name, names); else known[name~upper] = self~keepAs(query, name, names)
    if text~left(1) \== "," then leave; text = text~substr(2)~strip("L")
  end
  if wordPos(text~word(1)~upper, "SELECT INSERT UPDATE DELETE") = 0 then self~fail(102, 15, "Incorrect syntax near '" || text~word(1) || "'.")
  if text~word(1)~upper \== "SELECT" then do; t = text~word(2); if wordPos(t~upper, "INTO FROM") > 0 then t = text~word(3); if known~hasIndex(t~upper) then self~refuse("a change of the query of WITH."); end
  self~perform(self~withNames(text, known), answers); self~dropMade(mine); return
syntax:
  c = condition("O"); self~dropMade(mine); raise syntax 93.900 array(self~faultText(c))
/* does this query read a table of this name? */
::method names private
  use arg query, name
  d = .directory~new; d[name~upper] = "ZQ"; return self~withNames(query, d) \== query
/* the names of WITH behind FROM, JOIN and the commas between become the tables that were made; each keeps its name as alias */
::method withNames private
  use arg text, known
  if known~items = 0 then return text
  masked = .TSqlText~mask(text)~upper; out = .MutableBuffer~new; i = 1; expects = .false; inFrom = .array~of(.false); depth = 1
  do while i <= masked~length
    c = masked~subChar(i)
    if \.TSqlText~nameChar(c) then do
      if c == "(" then do; depth += 1; inFrom[depth] = .false; expects = .false; end; else if c == ")" then depth = max(1, depth - 1); else if c == "," then expects = inFrom[depth] == .true
      out~append(text~subChar(i)); i += 1; iterate
    end
    e = i; do while e <= masked~length; if \.TSqlText~nameChar(masked~subChar(e)) & masked~subChar(e) \== "." then leave; e += 1; end; w = masked~substr(i, e - i); new = text~substr(i, e - i)
    if expects & known~hasIndex(w) then do
      after = masked~substr(e)~strip("L"); n = after~word(1); q = n~verify("ABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789_#$"); if q > 0 then n = n~left(q - 1)
      if n == "" | wordPos(n, "ON WHERE GROUP ORDER HAVING JOIN INNER LEFT RIGHT FULL CROSS UNION EXCEPT INTERSECT OFFSET SET FOR") > 0 then new = known[w] new~substr(new~lastPos(".") + 1); else new = known[w]
    end
    expects = wordPos(w, "FROM JOIN") > 0; if w == "FROM" then inFrom[depth] = .true; else if wordPos(w, "WHERE GROUP ORDER HAVING UNION EXCEPT INTERSECT SELECT SET") > 0 then inFrom[depth] = .false
    out~append(new); i = e
  end
  return out~string
/* first UNION ALL more, where more reads the name itself: the rows of the last round go into the next, until there are none */
::method recursive private
  use arg query, name, names
  masked = .TSqlText~mask(query)~upper; p = .TSqlText~word(masked, "UNION"); if p = 0 then self~fail(252, 16, "Recursive common table expression '" || name || "' does not contain a top-level UNION ALL operator.")
  if masked~substr(p)~word(2) \== "ALL" then self~fail(252, 16, "Recursive common table expression '" || name || "' does not contain a top-level UNION ALL operator.")
  first = query~left(p - 1)~strip; more = query~substr(p)~subWord(3); if self~names(first, name) then self~fail(246, 16, "No anchor member was specified for recursive query '" || name || "'.")
  sink = .array~new; self~select(first, sink); columns = sink[1]~columns; all = sink[1]~rows~copy; last = sink[1]~rows; rounds = 0
  if names~items = 0 then do c over columns; names~append(c~name); end
  do while last~items > 0
    rounds += 1; if rounds > 100 then self~fail(530, 16, "The statement terminated. The maximum recursion 100 has been exhausted before statement completion.")
    at = self~madeTables~items; known = .directory~new; known[name~upper] = self~keepRows(columns, last, name, names); sink = .array~new; self~select(self~withNames(more, known), sink); self~dropMade(at)
    if sink[1]~columns~items \= columns~items then self~fail(205, 16, "All queries combined using a UNION, INTERSECT or EXCEPT operator must have an equal number of expressions in their target lists.")
    last = sink[1]~rows; all~appendAll(last)
  end
  return self~keepRows(columns, all, name, names)

::method selectFrom private
  expose scope rowCount variables
  use arg statement, answers
  statement = self~commaJoins(self~within(statement)); masked = .TSqlText~mask(statement)~upper
  if .TSqlText~word(masked, "UNION") + .TSqlText~word(masked, "EXCEPT") + .TSqlText~word(masked, "INTERSECT") > 0 then do; self~combined(statement, answers); return; end
  if self~intoAt(masked) > 0 then self~refuse("SELECT ... INTO in this place.")
  body = statement~substr(7)~strip
  bm = .TSqlText~mask(body)~upper
  distinct = ""
  if bm~word(1) == "DISTINCT" then do; distinct = "DISTINCT "; body = body~subWord(2); bm = bm~subWord(2); end
  else if bm~word(1) == "ALL" then do; body = body~subWord(2); bm = bm~subWord(2); end
  top = ""
  if bm~word(1) == "TOP" | bm~left(4) == "TOP(" then do
    rest = body~substr(4)~strip
    if rest~left(1) == "(" then do
      close = .TSqlText~closing(rest, 1)
      top = self~value(rest~substr(2, close - 2))
      body = rest~substr(close + 1)~strip
    end
    else do
      top = self~value(rest~word(1))
      body = rest~subWord(2)
    end
    if \datatype(top, "W") then self~fail(1060, 15, "The number of rows provided for a TOP or FETCH clauses row count parameter must be an integer.")
    bm = .TSqlText~mask(body)~upper
    percent = bm~word(1) == "PERCENT"; if percent then do; body = body~subWord(2); bm = bm~subWord(2); end; ties = bm~subWord(1, 2) == "WITH TIES"; if ties then body = body~subWord(3)
    if percent | ties then do; self~topOf(("SELECT" distinct)~strip, top, body, percent, ties, answers); return; end
  end
  f = .TSqlText~word(bm, "FROM"); w = .TSqlText~word(bm, "WHERE")
  if f = 0 & w > 0 then do                 /* SELECT 1 WHERE EXISTS (...): over one row (v0.1-dev26) */
    body = body~left(w - 1) || "FROM" self~keepRows(.array~of(.TSqlLabel~new("ZQD", "INT")), .array~of(.array~of(1)), "one", .array~new) body~substr(w); bm = .TSqlText~mask(body)~upper; f = .TSqlText~word(bm, "FROM")
  end
  if f = 0 then do; list = body; tail = ""; end
  else do; list = body~left(f - 1); tail = body~substr(f); end
  if list~strip = "" then self~fail(102, 15, "Incorrect syntax near 'FROM'.")
  tail = self~existsIn(self~schemaViews(self~crossJoins(self~innerTables(tail)))); new = self~caseOverJoin(list, tail); if new \== .nil then do; list = new[1]; tail = new[2]; end
  tail = self~caseInWhere(tail)
  sources = self~sources(tail); if sources \== .nil then self~namesKnown(list, tail, sources)
  items = .array~new                                     /* each: expression, label, column or .nil */
  assign = .array~new
  do item over .TSqlText~split(list)
    if item = "" then self~fail(102, 15, "Incorrect syntax near ','.")
    im = .TSqlText~mask(item)
    select
      when item == "*" | item~right(2) == ".*" then do
        if sources == .nil then self~refuse("* over a table in parentheses or without FROM.")
        prefix = ""
        if item \== "*" then prefix = item~left(item~length - 2)~upper
        found = .false
        do s over sources
          if prefix \== "" & s[2]~upper \== prefix then iterate      /* a table with an alias has that name only (v0.1-dev20) */
          found = .true
          do c over s[1]~columns
            if c~name~left(3) == "ZQW" then iterate       /* of caseInWhere */
            items~append(.array~of(s[2] || "." || c~name, c~name, c))
          end
        end
        if \found then self~fail(4104, 16, 'The multi-part identifier "' || item || '" could not be bound.')
      end
      when item~left(1) == "@" & im~pos("=") > 0 then do
        p = im~pos("=")
        assign~append(item~left(p - 1)~strip~upper)
        items~append(.array~of(item~substr(p + 1)~strip, "", .nil))
      end
      otherwise do
        expression = item; label = .nil
        up = im~upper
        a = self~lastAs(up)
        if a > 0 then do; expression = item~left(a - 1)~strip; label = item~substr(a + 4)~strip~strip("B", "'"); end
        else do
          p = im~pos("=")
          if p > 1 & .TSqlText~isName(item~left(max(0, p - 1))~strip) & im~subChar(p + 1) \== "=" & pos(im~subChar(max(1, p - 1)), "<>!") = 0 then do
            label = item~left(p - 1)~strip; expression = item~substr(p + 1)~strip
          end
          else do
            q = self~bareAlias(item, im)
            if q > 0 then do; label = item~substr(q)~strip~strip("B", "'"); expression = item~left(q - 1)~strip; end
          end
        end
        col = .nil
        if .TSqlText~isName(expression) & sources \== .nil then col = self~columnIn(expression, sources)
        if label == .nil then do
          if col \== .nil then label = col~name
          else if .TSqlText~isName(expression) then label = expression~substr(expression~lastPos(".") + 1)
          else label = ""
        end
        items~append(.array~of(expression, label, col))
      end
    end
  end
  if assign~items > 0 & assign~items \= items~items then self~fail(141, 15, "A SELECT statement that assigns a value to a variable must not be combined with data-retrieval operations.")
  scope = sources
  parts = .array~new
  byTerms = self~groupTerms(tail)
  apart = .directory~new                                 /* items that are worked out here, from the sums of the engine */
  joins = self~wordAt(.TSqlText~mask(list || " " || tail)~upper~changeStr("(", " ("), "STRING_AGG", 1) > 0; if joins then do      /* the engine has no such sum */
    here = self~groupsHere(self~ground(tail), items, sources, byTerms, distinct \== "", top); if here == .nil then self~refuse("STRING_AGG in this query."); rows = here
  end
  else do
  do i = 1 to items~items
    g = self~ground(items[i][1])
    sums = self~sumsApart(g, sources, byTerms)
    if sums == .nil then sums = self~groupedApart(g, sources, byTerms)
    if sums \== .nil then do
      apart[i] = sums
      g = sums[2][1]
    end
    parts~append(g "AS C" || i)
  end
  do i over apart
    do k = 2 to apart[i][2]~items; parts~append(apart[i][2][k] "AS G" || i || "X" || k); end
  end
  tail = self~ground(tail); whole = tail; here = .nil      /* here: the rows, when the groups are worked out by this package */
  sorting = .nil
  if assign~items = 0 then sorting = self~sortHere(tail, items, distinct \== "")
  if assign~items = 0 & sorting == .nil & byTerms~items > 0 then sorting = self~sortGroups(tail, items, distinct \== "", apart, sources, byTerms)
  if sorting == .nil then tail = self~orderBy(tail, items, distinct \== "")
  else do
    tail = sorting["tail"]
    do term over sorting["hidden"]; parts~append(term); end
  end
  if tail = "" then tail = "FROM SYSIBM.SYSDUMMY1"
  h = .TSqlText~word(.TSqlText~mask(tail)~upper, "HAVING")
  if h > 0 then tail = self~havingFor(tail, h)
  if assign~items = 0 then do                            /* groups and DISTINCT sums of such values */
    far = .false; do t over byTerms; if self~loose(t, whole) then far = .true; end
    all = whole; do i = 1 to items~items; all = all || ", " || self~ground(items[i][1]); end; am = .TSqlText~mask(all)~upper; p = am~pos("(DISTINCT "); do while p > 0; e = .TSqlText~closing(all, p); if e > 0 then if self~loose(all~substr(p + 10, e - p - 10), whole) | self~kindOf(all~substr(p + 10, e - p - 10), whole) == "TEXT" then far = .true; p = am~pos("(DISTINCT ", p + 1); end
    if far then here = self~groupsHere(whole, items, sources, byTerms, distinct \== "", top)
  end
  if tail == .nil then do; here = self~groupsHere(whole, items, sources, byTerms, distinct \== "", top); tail = whole; end
  do i over apart while here == .nil
    if distinct \== "" | .TSqlText~word(.TSqlText~mask(tail), "C" || i) > 0 then do; here = self~groupsHere(whole, items, sources, byTerms, distinct \== "", top); if here \== .nil then leave; end
    if distinct \== "" | .TSqlText~word(.TSqlText~mask(tail), "C" || i) > 0 then self~refuse("DISTINCT or ORDER BY on" items[i][1] || ", a sum with more than one sign.")
  end
  /* without case, as SQL Server: GROUP BY by the engine, DISTINCT here over what it gave (v0.1-dev11) */
  if assign~items = 0 then tail = self~groupFold(tail, items, parts, apart)
  if assign~items = 0 & here == .nil then if self~apartTexts(byTerms, tail, whole) then here = self~groupsHere(whole, items, sources, byTerms, distinct \== "", top)      /* 'ab', 'AB' and 'ab ' are one group also in a join and beside sums of the text (v0.1-dev31) */
  folding = .array~new
  if distinct \== "" & .TSqlText~word(.TSqlText~mask(tail), "OFFSET") = 0 then do i = 1 to items~items
    if items[i][3] \== .nil then if items[i][3]~isText then folding~append(i)
  end
  if distinct \== "" & here == .nil then do i = 1 to items~items      /* 1, 1.0 and 1.00 are one value of a FLOAT, and of what is worked out with decimals (v0.1-dev29) */
    g = self~ground(items[i][1]); if \folding~hasItem(i) then if self~kindOf(g, tail) == "TEXT" then do; if .TSqlText~word(.TSqlText~mask(tail), "OFFSET") > 0 then do; if items[i][3] == .nil then self~refuse("DISTINCT over texts that are worked out, with OFFSET."); end; else folding~append(i); end
    if self~loose(g, tail) then do; if .TSqlText~word(.TSqlText~mask(tail), "OFFSET") > 0 then self~refuse("DISTINCT over decimals that are worked out, with OFFSET."); folding~append("N" || i); end
  end
  sql = "SELECT" distinct || parts~makeString("L", ", ") tail
  if top \== "" & sorting == .nil then do
    if .TSqlText~word(.TSqlText~mask(tail), "OFFSET") > 0 then self~fail(10741, 15, "A TOP can not be used in the same query or sub-query as a OFFSET.")
    sql = sql "FETCH FIRST" top "ROWS ONLY"
    if top = 0 | folding~items > 0 then sql = "SELECT" distinct || parts~makeString("L", ", ") tail    /* TOP is cut after the folding */
  end
  if here == .nil then do
    r = self~db~execute(sql)
    if r~status \== .Error~SUCCESS then do
      u = r~message~string~upper
      if u~pos("AGGREGATE FROM SOURCE IS NOT") + u~pos("AGGREGATE PROJECTION IS OUTSIDE") + u~pos("HAVING EXPRESSION IS OUTSIDE") + u~pos('UNDERSTAND MESSAGE "ITEMS"') > 0 then here = self~groupsHere(whole, items, sources, byTerms, distinct \== "", top)
      if here == .nil & u~pos("UNKNOWN OR AMBIGUOUS WHERE") > 0 & sources \== .nil then self~nameMissing(self~outsideOf(self~masked(statement)), sources, statement)      /* the engine does not say which (v0.1-dev28) */
      if here == .nil then self~engineFault(r, list~strip)
    end
  end
  rows = .array~new
  if here \== .nil then do; rows = here; sorting = .nil; folding = .array~new; end
  else if top \== 0 then do row over r~rows
    v = row~values
    line = .array~new(items~items)
    do i = 1 to items~items
      x = v["C" || i]
      if apart~hasIndex(i) then x = self~sumsTogether(apart[i], i, v)
      if x \== .nil then x = x~string
      line[i] = x
    end
    if sorting \== .nil then do
      extra = .array~new
      do k over sorting["names"]
        x = v[k]
        if k~left(1) == "C" then if apart~hasIndex(k~substr(2)) then x = line[k~substr(2)]
        if sorting["worked"] \== .nil then if sorting["worked"]~hasIndex(k) then x = self~sumsTogether(sorting["worked"][k], k, v)
        if x \== .nil then x = x~string
        extra~append(x)
      end
      line = .array~of(line, extra)
    end
    rows~append(line)
  end
  if sorting \== .nil then do
    /* sorted here without case, then OFFSET, FETCH and TOP (v0.1-dev12) */
    if folding~items > 0 then do
      seen = .set~new; kept = .array~new
      do pair over rows
        key = self~foldedKey(pair[1], items~items, folding)
        if \seen~hasIndex(key) then do; seen~put(key); kept~append(pair); end
      end
      rows = kept
      folding = .array~new
    end
    rows~stableSortWith(.TSqlOrder~new(sorting["keys"]))
    first = sorting["skip"] + 1
    last = rows~items
    if sorting["take"] \== "" then last = min(last, first + sorting["take"] - 1)
    if top \== "" then last = min(last, first + top - 1)
    kept = .array~new
    do i = first to last; kept~append(rows[i][1]); end
    rows = kept
  end
  if folding~items > 0 then do
    seen = .set~new; kept = .array~new
    do line over rows
      key = self~foldedKey(line, items~items, folding)
      if seen~hasIndex(key) then iterate
      seen~put(key); kept~append(line)
      if top \== "" then if kept~items = top then leave
    end
    rows = kept
  end
  end
  if assign~items > 0 then do
    if rows~items > 0 then do i = 1 to assign~items
      if \variables~hasIndex(assign[i]) then self~fail(137, 15, 'Must declare the scalar variable "' || assign[i]~lower || '".')
      variables[assign[i]] = self~typedLike(variables[assign[i]], rows[rows~items][i])
    end
    rowCount = rows~items
    return
  end
  labels = .array~new
  do i = 1 to items~items
    if items[i][3] \== .nil then labels~append(.TSqlLabel~from(items[i][2], items[i][3]))
    else do
      l = self~typeOf(items[i][1], sources)
      if l \== .nil then if self~holds(l, rows, i) then do
        labels~append(l~named(items[i][2]))
        iterate
      end
      g = self~guess(items[i][2], items[i][1], rows, i, self~sortWith(items[i][1]~upper, sources)); if g~type == "BIGINT" then if self~onlyInts(items[i][1], sources) then self~fail(8115, 16, "Arithmetic overflow error converting expression to data type int.")
      if g~type == "BIGINT" then do; numeric digits 40; over = .false; do row over rows; if row[i] \== .nil then if row[i] > 9223372036854775807 | row[i] < -9223372036854775808 then over = .true; end
        if over then do; if self~onlyInts(items[i][1], sources, "BIGINT INT SMALLINT TINYINT BIT", 9223372036854775807) then self~fail(8115, 16, "Arithmetic overflow error converting expression to data type bigint."); g~type = "DECIMAL"; g~precision = 38; g~scale = 0; end; end
      labels~append(g)
    end
  end
  /* what the engine keeps as a text and SQL Server shows another way */
  do i = 1 to labels~items
    l = labels[i]
    if l~type == "CHAR" | l~type == "NCHAR" then do row over rows
      if row[i] \== .nil then row[i] = row[i]~left(l~length)
    end
    if l~type == "FLOAT" then do row over rows
      if row[i] \== .nil then if datatype(row[i], "N") then row[i] = row[i] + 0
    end
  end
  rowCount = rows~items
  answers~append(self~counted(.TSqlAnswer~table(labels, rows)))

/* can one value of this have more than one form: 1, 1.0, 1.00?  A DECIMAL column has the places of its type. */
::method loose private
  use strict arg e, statement
  x = self~sortOf(e~strip~upper, statement); return x == "FLOAT" | x == "DECIMAL" & \.TSqlText~isName(e~strip)
::method foldedKey
  use arg line, n, folding
  key = ""
  do i = 1 to n
    x = line[i]
    if x == .nil then key ||= "N;"
    else do
      if folding~hasItem(i) then x = x~upper~strip("T"); else if folding~hasItem("N" || i) then if datatype(x, "N") then x = bareNumber(x)
      key ||= x~length || ":" || x
    end
  end
  return key

/* ORDER BY where the engine would sort a text by its characters (a join, a calculation beside it, DISTINCT, a
   subquery): the rows are sorted here.  .nil when the engine's own order will do, or when this cannot be done. */
::method sortHere
  use arg tail, items, distinct
  signal on syntax
  masked = .TSqlText~mask(tail)~upper
  p = .TSqlText~word(masked, "ORDER")
  if p = 0 then return .nil
  if .TSqlText~word(masked, "GROUP") > 0 then return .nil
  rest = tail~substr(p)
  o = .TSqlText~word(.TSqlText~mask(rest)~upper, "OFFSET")
  skip = 0; take = ""
  if o > 0 then do
    paging = rest~substr(o)~upper~translate("  ", "()")
    rest = rest~left(o - 1)
    skip = paging~word(2)
    f = wordPos("FETCH", paging)
    if f > 0 then take = paging~word(f + 2)
    if \datatype(skip, "W") then return .nil
    if take \== "" then if \datatype(take, "W") then return .nil
  end
  before = tail~left(p - 1)
  tables = self~sourcesOrNil(before)
  if tables == .nil then return .nil
  keys = .array~new; names = .array~new; hidden = .array~new
  text = .false; engineCan = .true; terms = .TSqlText~split(rest~subWord(3))
  if tables~items > 1 | distinct | masked~pos("SELECT") > 0 then engineCan = .false
  do item over .TSqlText~split(rest~subWord(3))
    down = .false
    w = item~word(item~words)~upper
    if w == "ASC" | w == "DESC" then do; down = w == "DESC"; item = item~subWord(1, item~words - 1); end
    item = item~strip
    n = 0
    if datatype(item, "W") then do
      if item < 1 | item > items~items then return .nil
      n = item + 0
    end
    else do i = 1 to items~items while n = 0
      if items[i][2]~upper == item~upper then n = i
      else if self~ground(items[i][1])~space(0)~upper == item~space(0)~upper then n = i
    end
    col = .nil
    if n > 0 then do
      col = items[n][3]
      name = "C" || n
    end
    else do
      if distinct then return .nil                       /* SQL Server wants it in the list; the engine says so */
      if .TSqlText~isName(item) then col = self~columnOrNil(item, tables)
      name = "S" || (hidden~items + 1)
      hidden~append(item "AS" name); if terms~items > 1 | col == .nil then do; engineCan = .false; text = .true; end         /* the engine sorts by one such term only, and that a column (v0.1-dev28) */
    end
    if col == .nil then engineCan = .false
    isText = .false
    if col \== .nil then isText = col~isText
    if isText then text = .true
    keys~append(.array~of(down, isText))
    names~append(name)
  end
  if engineCan | \text then return .nil
  d = .directory~new
  d["tail"] = before~strip; d["keys"] = keys; d["names"] = names; d["hidden"] = hidden
  d["skip"] = skip; d["take"] = take
  return d
syntax:
  return .nil

/* ORDER BY in a query with GROUP BY, sorted here when one of its terms is worked out here or is not in the list (v0.1-dev18):
   ORDER BY YEAR(D), ORDER BY SUM(N) + Id.  .nil when the engine can do it, or when a term is not of the groups. */
::method sortGroups
  use arg tail, items, distinct, apart, sources, terms
  masked = .TSqlText~mask(tail)~upper
  p = .TSqlText~word(masked, "ORDER")
  if p = 0 | masked~pos("SELECT") > 0 | sources == .nil then return .nil
  rest = tail~substr(p); skip = 0; take = ""
  o = .TSqlText~word(.TSqlText~mask(rest)~upper, "OFFSET")
  if o > 0 then do
    paging = rest~substr(o)~upper~translate("  ", "()"); rest = rest~left(o - 1)
    skip = paging~word(2); f = wordPos("FETCH", paging)
    if f > 0 then take = paging~word(f + 2)
    if \skip~datatype("W") | (take \== "" & \take~datatype("W")) then return .nil
  end
  keys = .array~new; names = .array~new; hidden = .array~new; worked = .directory~new; needed = .false
  do item over .TSqlText~split(rest~subWord(3))
    down = .false; w = item~word(item~words)~upper
    if w == "ASC" | w == "DESC" then do; down = w == "DESC"; item = item~subWord(1, item~words - 1); end
    item = item~strip; n = 0
    if item~datatype("W") then do
      if item < 1 | item > items~items then return .nil
      n = item + 0
    end
    else do i = 1 to items~items while n = 0
      if items[i][2]~upper == item~upper then n = i
      else if self~ground(items[i][1])~space(0)~upper == item~space(0)~upper then n = i
      else if items[i][3] \== .nil & .TSqlText~isName(item) then if items[i][3]~name~upper == self~bareName(item) then n = i
    end
    isText = .false
    if n > 0 then do
      if items[n][3] \== .nil then isText = items[n][3]~isText
      if apart~hasIndex(n) then needed = .true
      names~append("C" || n)
    end
    else do
      if distinct then return .nil
      name = "S" || (names~items + 1)
      a = self~sumsApart(item, sources, terms)
      if a == .nil then a = self~groupedApart(item, sources, terms)
      if a == .nil & .TSqlText~isName(item) then do
        col = self~columnOrNil(item, sources)
        if col == .nil then return .nil
        inIt = .false
        do t over terms; if self~bareName(t) == self~bareName(item) then inIt = .true; end
        if \inIt then self~fail(8127, 16, 'Column "' || item || '" is invalid in the ORDER BY clause because it is not contained in either an aggregate function or the GROUP BY clause.')
        isText = col~isText; hidden~append("MIN(" || item || ") AS" name)
      end
      else if a == .nil then hidden~append(item "AS" name)
      else do
        worked[name] = a
        do k = 1 to a[2]~items; hidden~append(a[2][k] "AS" name || "X" || k); end
      end
      needed = .true; names~append(name)
    end
    keys~append(.array~of(down, isText))
  end
  if \needed then return .nil
  d = .directory~new
  d["tail"] = tail~left(p - 1)~strip; d["keys"] = keys; d["names"] = names; d["hidden"] = hidden
  d["skip"] = skip; d["take"] = take; d["worked"] = worked
  return d

/* GROUP BY a text column of one table without case: group by UPPER(RTRIM(column)), answer with MIN(column), which is
   one of the spellings as stored.  Left as it was when the column is used in any other way in the list, in HAVING
   or in ORDER BY, beside a subquery or in a join: the engine would refuse or mean something else. */
::method groupFold
  use arg tail, items, parts, apart = (.directory~new)
  masked = .TSqlText~mask(tail)~upper
  g = .TSqlText~word(masked, "GROUP")
  if g = 0 | masked~pos("SELECT") > 0 then return tail
  tables = self~sourcesOrNil(tail)
  if tables == .nil then return tail
  if tables~items \= 1 then return tail
  stop = masked~length + 1
  h = .TSqlText~word(masked, "HAVING")
  o = .TSqlText~word(masked, "ORDER")
  f = .TSqlText~word(masked, "OFFSET")
  do q over .array~of(h, o, f)
    if q > 0 & q < stop then stop = q
  end
  head = tail~left(g - 1)
  by = tail~left(stop - 1)~substr(g)~subWord(3)
  rest = tail~substr(stop)
  terms = .TSqlText~split(by)
  do t = 1 to terms~items
    term = terms[t]~strip
    if verify(term~upper, "ABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789_.") > 0 then iterate
    col = self~columnOrNil(term, tables)
    if col == .nil then iterate
    if \col~isText then iterate
    name = col~name~upper
    mine = .array~new
    o = .TSqlText~word(.TSqlText~mask(rest)~upper, "ORDER")
    if o > 0 then having = rest~left(o - 1)
    else having = rest
    good = \self~mentions(having, name)
    do i = 1 to items~items while good
      if apart~hasIndex(i) then iterate                  /* it asks for MIN(T) and sums, and is worked out here */
      same = .false
      if items[i][3] \== .nil then same = items[i][3]~name~upper == name
      if same then mine~append(i)
      else if self~mentions(items[i][1], name) then good = .false
    end
    /* ORDER BY the item itself came here as its name Ci: it is sorted by the folded key Ki instead */
    if \good then iterate
    terms[t] = "UPPER(RTRIM(" || term || "))"
    do i over mine
      parts[i] = "MIN(" || term || ") AS C" || i
    end
    /* ORDER BY: the item's name Ci, or the column itself where it is not in the list, is sorted by the folded key */
    order = ""
    if o > 0 then order = rest~substr(o)
    keys = mine~copy
    if keys~items = 0 & self~mentions(order, name) then keys~append(0)
    do i over keys
      parts~append("UPPER(RTRIM(" || term || ")) AS K" || i)
      order = self~renamed(order, "C" || i, "K" || i)
      order = self~renamed(order, term~upper, "K" || i)
    end
    rest = having || order
  end
  return head || "GROUP BY" terms~makeString("L", ", ") rest

/* does GROUP BY have a text that groupFold left as it is? */
::method apartTexts private
  use strict arg terms, tail, whole
  m = .TSqlText~mask(tail)~upper; g = .TSqlText~word(m, "GROUP"); if g = 0 then return .false; by = m~substr(g)~space(0)
  do t over terms; if self~kindOf(t~upper, whole) \== "TEXT" then iterate; if by~pos("UPPER(RTRIM(" || .TSqlText~mask(t)~upper~space(0) || "))") = 0 then return .true; end; return .false

/* is NAME a word of this piece of SQL, outside its quoted texts? */
::method mentions
  use arg text, name
  clean = .TSqlText~mask(text)~upper
  clean = clean~translate(copies(" ", 12), ".,()+-*/=<>!")
  return wordPos(name, clean) > 0

/* ORDER BY C1 DESC, C2: the word OLD becomes NEW */
::method renamed
  use arg clause, old, new
  out = ""
  do n = 1 to clause~words
    w = clause~word(n)
    bare = w~strip("T", ",")
    if bare~upper == old then w = new || w~substr(bare~length + 1)
    out = out w
  end
  return out~strip

/* Total * 2 Doubled: where a name stands at the end of an item, with no AS, as the name of the column.  0 when none. */
::method bareAlias
  use arg item, im
  if item~words < 2 then return 0
  q = im~lastPos(" ")
  if q = 0 then return 0                                /* a text with blanks in it, alone: 'two words' */
  last = item~substr(q + 1)
  lm = im~substr(q + 1)
  if lm~left(1) == "'" then nop
  else if \.TSqlText~isName(last) | last~pos(".") > 0 then return 0
  if wordPos(last~upper, "END NULL AND OR NOT IS IN LIKE BETWEEN THEN ELSE WHEN CASE ASC DESC") > 0 then return 0
  head = im~left(q - 1)~strip
  if head = "" then return 0
  if pos(head~right(1), "+-*/%=<>|,(") > 0 then return 0
  if wordPos(head~word(head~words)~upper, "AND OR NOT IS IN LIKE BETWEEN THEN ELSE WHEN CASE AS DISTINCT") > 0 then return 0
  depth = 0
  do i = 1 to head~length
    c = head~subChar(i)
    if c == "(" then depth += 1
    else if c == ")" then depth -= 1
  end
  if depth \= 0 then return 0
  return q + 1

/* The last AS of an item that stands outside of parentheses (CAST(x AS INT) has one inside). */
::method lastAs
  use arg up
  found = 0
  from = 1
  do forever
    p = .TSqlText~word(up, "AS", from)
    if p = 0 then return found
    found = p - 1
    if found < 1 then found = 0
    from = p + 2
    if up~subChar(max(1, p - 1)) \== " " then found = 0
  end

/* The type of a column that is worked out: by its values. */
/* The type of an expression where it can be read off the expression and not off the values (v0.1-dev15): a variable or
   a parameter, a text, a column, CAST and CONVERT, and the functions whose type is known.  Else .nil, and guess is asked. */
::method typeOf
  expose variables
  use arg expression, sources
  e = expression~strip
  do while e~left(1) == "("
    if .TSqlText~closing(e, 1) \= e~length then leave
    e = e~substr(2, e~length - 2)~strip
  end
  if e == "" then return .nil
  text = .TSqlLabel~new("", "NVARCHAR", 4000)
  if e~left(1) == "'" then if .TSqlText~mask(e)~pos("'", 2) = e~length then return text
  if e~left(1) == "@" then if verify(e~upper, "ABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789_@#$") = 0 then do
    v = variables[e~upper]
    if v == .nil then return .nil
    if \v~isA(.TSqlTyped) then return .nil
    return v~label
  end
  if .TSqlText~isName(e) then do
    if sources == .nil then return .nil
    col = self~columnOrNil(e, sources)
    if col == .nil then return .nil
    l = .TSqlLabel~from("", col)
    l~nullable = .true; l~identity = .false
    return l
  end
  p = e~pos("(")
  if p > 1 then if .TSqlText~isName(e~left(p - 1)~strip) then if .TSqlText~closing(e, p) = e~length then do
    f = e~left(p - 1)~strip~upper
    inner = e~substr(p + 1, e~length - p - 1)
    select
      when f == "CAST" then do
        m = .TSqlText~mask(inner)~upper
        a = 0; x = .TSqlText~word(m, "AS")
        do while x > 0; a = x; x = .TSqlText~word(m, "AS", x + 2); end
        if a = 0 then return .nil
        return .TSqlLabel~ofType(inner~substr(a + 2), , 30)
      end
      when f == "COUNT_BIG" then return .TSqlLabel~new("", "BIGINT")
      when f == "CONVERT" then return .TSqlLabel~ofType(.TSqlText~split(inner)[1], , 30)
      when wordPos(f, "FORMAT QUOTENAME TRANSLATE SOUNDEX STRING_ESCAPE PARSENAME STRING_AGG LEFT RIGHT SUBSTRING UPPER LOWER LTRIM RTRIM TRIM REPLACE REVERSE REPLICATE SPACE STUFF STR CONCAT CONCAT_WS DATENAME CHAR NCHAR DB_NAME SUSER_SNAME") > 0 then return text
      when wordPos(f, "PATINDEX UNICODE ISDATE DIFFERENCE LEN DATALENGTH CHARINDEX YEAR MONTH DAY DATEPART DATEDIFF ASCII ISNUMERIC") > 0 then return .TSqlLabel~new("", "INT")
      when f == "COALESCE" then do                       /* texts only: with a number among them the values are asked */
        do part over .TSqlText~split(inner)
          l = self~typeOf(part, sources)
          if l == .nil then return self~floating(e, sources)
          if wordPos(l~type, "CHAR VARCHAR NCHAR NVARCHAR") = 0 then return self~floating(e, sources)
        end
        return text
      end
      when f == "MIN" | f == "MAX" | f == "ISNULL" | f == "NULLIF" then do
        l = self~typeOf(.TSqlText~split(inner)[1], sources)
        if l == .nil then return .nil
        /* the other value of ISNULL can be longer: the engine does not cut it */
        if f == "ISNULL" & wordPos(l~type, "CHAR VARCHAR NCHAR NVARCHAR") > 0 then return text
        return l
      end
      otherwise return self~floating(e, sources)
    end
  end
  parts = .TSqlText~split(e, "+")
  if parts~items > 1 then do
    do part over parts
      l = self~typeOf(part, sources)
      if l == .nil then return self~floating(e, sources)
      if wordPos(l~type, "CHAR VARCHAR NCHAR NVARCHAR") = 0 then return self~floating(e, sources)
    end
    return text
  end
  return self~floating(e, sources)

/* What is worked out with a FLOAT goes out as FLOAT: a client reads it with GetDouble (v0.1-dev29). */
::method floating private
  expose scope
  use strict arg e, sources
  if self~sortWith(e~upper, sources) == "FLOAT" then return .TSqlLabel~new("", "FLOAT"); return .nil
::method sortWith private
  expose scope
  use strict arg e, sources
  old = .nil; if var("scope") then old = scope; scope = sources; x = self~sortOf(e, ""); scope = old; return x

/* Can every value of this column go out under the label?  A DECIMAL gets all the places of its type. */
::method holds
  use arg l, rows, i
  numeric digits 40
  width = 0
  do row over rows
    v = row[i]
    if v == .nil then iterate
    select
      when wordPos(l~type, "INT BIGINT SMALLINT TINYINT BIT") > 0 then do
        if \datatype(v, "W") then return .false
        most = 2147483647
        if l~type == "BIGINT" then most = 9223372036854775807
        if l~type == "SMALLINT" then most = 32767
        if l~type == "TINYINT" then do; most = 255; if v < 0 then return .false; end
        if l~type == "BIT" then if v \= 0 & v \= 1 then return .false
        if v > most | v < -most - 1 then return .false
      end
      when l~type == "DECIMAL" | l~type == "MONEY" then do
        if \datatype(v, "N") then return .false
        if trunc(abs(v))~length > l~precision - l~scale & trunc(v) \= 0 then return .false
      end
      when l~type == "FLOAT" then if \datatype(v, "N") then return .false
      when l~type == "UNIQUEIDENTIFIER" then if v~length \= 36 | v~countStr("-") \= 4 then return .false
      when l~type == "DATETIME" | l~type == "DATETIME2" | l~type == "DATE" then if v~subChar(5) \== "-" | v~subChar(8) \== "-" then return .false
      when l~type == "TIME" then if v~subChar(3) \== ":" then return .false
      otherwise width = max(width, v~length)
    end
  end
  if wordPos(l~type, "DECIMAL MONEY") > 0 then do row over rows
    if row[i] \== .nil then row[i] = format(row[i], , l~scale)~strip
  end
  if width > l~length & l~length > 0 & l~type~pos("CHAR") > 0 then return .false
  return .true

::method guess
  use arg name, expression, rows, i, sort = ""
  l = .TSqlLabel~new(name)
  kind = ""; if sort == "DECIMAL" then kind = sort        /* also when every value is whole: a client reads it with GetDecimal (v0.1-dev29) */
  width = 1
  scale = 0
  eu = expression~upper~strip
  if eu~left(6) == "COUNT(" & .TSqlText~closing(eu, 6) = eu~length then kind = "INT"
  else if eu == "SCOPE_IDENTITY()" | eu == "@@IDENTITY" then do      /* SQL Server gives NUMERIC(38,0): (decimal)cmd.ExecuteScalar() must work */
    l~type = "DECIMAL"; l~precision = 38; l~scale = 0
    return l
  end
  else do row over rows
    v = row[i]
    if v == .nil then iterate
    if self~wholeNumber(v) & kind \== "TEXT" & kind \== "DECIMAL" then do
      numeric digits 40
      if abs(v) > 2147483647 then kind = "BIGINT"
      else if kind == "" then kind = "INT"
    end
    else if self~plainNumber(v) & kind \== "TEXT" then do
      kind = "DECIMAL"
      if v~pos(".") > 0 then scale = max(scale, v~length - v~pos("."))
    end
    else kind = "TEXT"
    width = max(width, v~length)
  end
  if kind == "" & sort == "FLOAT" then do; l~type = "FLOAT"; return l; end
  if kind == "" & sort == "INT" then kind = sort           /* no row, or NULL alone */
  if kind == "TEXT" then do
    stamps = 0; n = 0
    do row over rows
      v = row[i]
      if v == .nil then iterate
      n += 1
      if (v~length = 23 | v~length = 27) & v~subChar(5) == "-" & v~subChar(11) == " " & v~subChar(14) == ":" & v~subChar(20) == "." then stamps += 1
    end
    if n > 0 & stamps = n then do
      l~type = "DATETIME"
      if width = 27 then l~type = "DATETIME2"
      return l
    end
  end
  select
    when kind == "INT" | kind == "BIGINT" then l~type = kind
    when kind == "DECIMAL" then do
      /* SQL Server gives an average and a quotient of decimals at least six places */
      if eu~left(4) == "AVG(" | eu~pos("/") > 0 | eu~pos("TSQLDIV") > 0 then scale = max(scale, 6)
      l~type = "DECIMAL"; l~precision = 38; l~scale = min(scale, 37)
      /* every value has all the places of its column: 2.5 under a scale of 6 is 2.500000 (v0.1-dev5) */
      do row over rows
        v = row[i]
        if v == .nil then iterate
        have = 0; if v~pos(".") > 0 then have = v~length - v~pos(".")
        if have < l~scale then do
          if have = 0 then v ||= "."
          row[i] = v || copies("0", l~scale - have)
        end
      end
    end
    otherwise do
      l~type = "NVARCHAR"; l~length = 4000
      if width > 4000 then l~length = -1
    end
  end
  return l

/* A number as a number is written: 7, -7, 10.50, 0.5.  Not 007, not 1E3, not ' 7'. */
::method wholeNumber
  use arg v
  t = v
  if t~left(1) == "-" then t = t~substr(2)
  if t == "" | verify(t, "0123456789") > 0 then return .false
  return t == "0" | t~left(1) \== "0"
::method plainNumber
  use arg v
  t = v
  if t~left(1) == "-" then t = t~substr(2)
  parse var t whole "." fraction
  if whole == "" | verify(whole, "0123456789") > 0 | verify(fraction, "0123456789") > 0 then return .false
  return whole == "0" | whole~left(1) \== "0"

/* The tables after FROM with the names they go by: an array of (table, alias).  .nil when one of them is no plain table. */
::method sources
  use arg tail
  if tail = "" then return .nil
  masked = .TSqlText~mask(tail)~upper
  stop = masked~length + 1
  do w over .array~of("WHERE", "GROUP", "ORDER", "HAVING", "OFFSET")
    p = .TSqlText~word(masked, w)
    if p > 0 & p < stop then stop = p
  end
  from = tail~left(stop - 1)~substr(5)~strip
  fm = .TSqlText~mask(from)~upper
  if fm~pos("(") > 0 & fm~pos("(") < 3 then return .nil
  list = .array~new
  text = from
  do forever
    tm = .TSqlText~mask(text)~upper
    cut = 0; skip = 0
    p = .TSqlText~word(tm, "JOIN")
    c = 0
    depth = 0
    do i = 1 to tm~length
      ch = tm~subChar(i)
      if ch == "(" then depth += 1
      else if ch == ")" then depth -= 1
      else if ch == "," & depth = 0 then do; c = i; leave; end
    end
    if p > 0 & (c = 0 | p < c) then do; cut = p; skip = 4; end
    else if c > 0 then do; cut = c; skip = 1; end
    if cut = 0 then piece = text
    else piece = text~left(cut - 1)
    pu = piece~upper
    do w over .array~of(" ON ", " INNER", " LEFT", " RIGHT", " FULL", " CROSS", " OUTER")
      q = .TSqlText~mask(pu)~pos(w)
      if q > 0 then do; piece = piece~left(q - 1); pu = piece~upper; end
    end
    piece = piece~strip
    if piece~left(1) == "(" then return .nil
    if piece \= "" then do
      name = piece~word(1)
      alias = piece~word(2)
      if alias~upper == "AS" then alias = piece~word(3)
      t = self~table(name)
      if alias = "" then alias = t~name
      list~append(.array~of(t, alias))
    end
    if cut = 0 then leave
    text = text~substr(cut + skip)
  end
  return list

::method columnIn
  use arg expression, sources
  name = expression
  prefix = ""
  if name~pos(".") > 0 then do
    prefix = name~left(name~lastPos(".") - 1)~upper
    if prefix~pos(".") > 0 then prefix = prefix~substr(prefix~lastPos(".") + 1)
    name = name~substr(name~lastPos(".") + 1)
  end
  found = .nil
  do s over sources
    if prefix \== "" & s[2]~upper \== prefix then iterate      /* a table with an alias has that name only (v0.1-dev20) */
    c = s[1]~column(name)
    if c \== .nil then do
      if found \== .nil then self~fail(209, 16, "Ambiguous column name '" || name || "'.")
      found = c
    end
  end
  return found

/* ORDER BY a name that the select list gave, or a number: the engine sorts by what it gave back. */
::method orderBy
  use arg tail, items, distinct = .false
  masked = .TSqlText~mask(tail)
  p = .TSqlText~word(masked, "ORDER")
  if p = 0 then return tail
  rest = tail~substr(p)
  rm = .TSqlText~mask(rest)
  o = .TSqlText~word(rm, "OFFSET")
  after = ""
  if o > 0 then do; after = " " || rest~substr(o); rest = rest~left(o - 1); end
  by = rest~subWord(3)
  fm = masked~left(p - 1)
  joined = .TSqlText~word(fm, "JOIN") > 0 | .TSqlText~split(fm)~items > 1
  grouped = .TSqlText~word(fm, "GROUP") > 0
  if grouped then joined = .false
  /* a text column is sorted without case, as SQL Server's usual collation sorts it: ann, Bob, cy (v0.1-dev8).
     Done for a plain column of a table, in a SELECT without GROUP BY and without DISTINCT; elsewhere the
     engine's order by the characters stays. */
  tables = .nil
  if \grouped & \distinct & .TSqlText~mask(tail)~upper~pos("SELECT") = 0 then tables = self~sourcesOrNil(tail~left(p - 1))     /* not beside a subquery: the engine wants a column of the list there */
  byColumn = .array~new; folds = .false; allBare = .true
  out = .array~new
  do item over .TSqlText~split(by)
    dir = ""
    w = item~word(item~words)
    if w == "ASC" | w == "DESC" then do; dir = " " || w; item = item~subWord(1, item~words - 1); end
    key = item~space(0)
    plain = ""                                           /* the column itself, when this item is one */
    if datatype(key, "W") then do
      if key < 1 | key > items~items then self~fail(108, 15, "The ORDER BY position number" key "is out of range of the number of items in the select list.")
      plain = self~ground(items[key][1])
      if joined then item = self~ground(items[key][1])
      else item = "C" || key
    end
    else do
      plain = item
      do i = 1 to items~items
        if items[i][2]~upper == key then do; plain = self~ground(items[i][1]); leave; end
      end
    end
    if \datatype(key, "W") then do i = 1 to items~items
      same = items[i][2]~upper == key | self~ground(items[i][1])~space(0) == key
      if \same then if items[i][3] \== .nil then same = items[i][3]~name~upper == key
      if \same then if items[i][1]~pos(".") > 0 then same = items[i][1]~substr(items[i][1]~lastPos(".") + 1)~upper == key
      if same then do
        if joined then item = self~ground(items[i][1])     /* the engine sorts joined rows by the column itself */
        else item = "C" || i
        leave
      end
    end
    out~append(item || dir)
    /* the same item by the column itself, when it is a plain column of the one table: NAME, or UPPER(NAME) for a text */
    bare = ""
    if tables \== .nil then if tables~items = 1 then if plain \== "" then if verify(plain~upper, "ABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789_.") = 0 then do
      col = self~columnOrNil(plain, tables)
      if col \== .nil then do
        bare = col~name~upper
        if col~isText then do; bare = "UPPER(" || bare || ")"; folds = .true; end
      end
    end
    byColumn~append(bare || dir)
    if bare == "" then allBare = .false
  end
  /* the engine takes a function in ORDER BY only beside columns, not beside the names C1, C2: so all or none */
  if folds & allBare then out = byColumn
  return tail~left(p - 1) || "ORDER BY" out~makeString("L", ", ") || after

::method sourcesOrNil
  use arg tail
  signal on syntax
  return self~sources(tail)
syntax:
  return .nil

::method columnOrNil
  use arg name, tables
  signal on syntax
  return self~columnIn(name, tables)
syntax:
  return .nil

/* INFORMATION_SCHEMA.TABLES, INFORMATION_SCHEMA.COLUMNS, sys.tables, sys.databases: written as tables just before they are read. */
::method schemaViews
  expose house database
  use arg tail
  masked = .TSqlText~mask(tail)~upper
  views = .array~of("INFORMATION_SCHEMA.TABLES", "INFORMATION_SCHEMA.COLUMNS", "INFORMATION_SCHEMA.VIEWS", "SYS.TABLES", "SYS.VIEWS", "SYS.DATABASES", "SYS.COLUMNS", "SYS.OBJECTS", "SYS.SCHEMAS", "SYS.TYPES")
  do v over views
    p = masked~pos(v)
    if p = 0 then iterate
    name = v~changeStr(".", "_")
    c = self~catalog
    if c~hasIndex(name) then do
      ignore = self~db~execute("DROP TABLE" name)
      c~remove(name)
    end
    select
      when v == "INFORMATION_SCHEMA.TABLES" then do
        ddl = "CREATE TABLE" name "(TABLE_CATALOG NVARCHAR(128), TABLE_SCHEMA NVARCHAR(128), TABLE_NAME NVARCHAR(128), TABLE_TYPE VARCHAR(10))"
        rows = .array~new
        do key over c~allIndexes~sort
          if \c[key]~system then rows~append("('" || database || "', 'dbo', '" || c[key]~name || "', 'BASE TABLE')")
        end
        w = self~views; do key over w~allIndexes~sort; rows~append("('" || database || "', 'dbo', '" || w[key][1] || "', 'VIEW')"); end
      end
      when v == "INFORMATION_SCHEMA.COLUMNS" then do
        ddl = "CREATE TABLE" name "(TABLE_CATALOG NVARCHAR(128), TABLE_SCHEMA NVARCHAR(128), TABLE_NAME NVARCHAR(128), COLUMN_NAME NVARCHAR(128), ORDINAL_POSITION INT, COLUMN_DEFAULT NVARCHAR(4000), IS_NULLABLE VARCHAR(3), DATA_TYPE NVARCHAR(128), CHARACTER_MAXIMUM_LENGTH INT, NUMERIC_PRECISION INT, NUMERIC_SCALE INT)"
        rows = .array~new
        do key over c~allIndexes~sort
          if c[key]~system then iterate
          n = 0
          do col over c[key]~columns
            n += 1
            len = "NULL"; if col~isText then len = col~length
            prec = "NULL"; sc = "NULL"
            if col~type == "DECIMAL" | col~type == "MONEY" then do; prec = col~precision; sc = col~scale; end
            else if col~type == "INT" then do; prec = 10; sc = 0; end
            else if col~type == "BIGINT" then do; prec = 19; sc = 0; end
            else if col~type == "SMALLINT" then do; prec = 5; sc = 0; end
            else if col~type == "TINYINT" then do; prec = 3; sc = 0; end
            def = "NULL"; if col~default \== "" then def = "'(" || col~default~changeStr("'", "''") || ")'"
            nul = "'NO'"; if col~nullable then nul = "'YES'"
            rows~append("('" || database || "', 'dbo', '" || c[key]~name || "', '" || col~name || "', " || n || ", " || def || ", " || nul || ", '" || col~type~lower || "', " || len || ", " || prec || ", " || sc || ")")
          end
        end
      end
      when v == "INFORMATION_SCHEMA.VIEWS" | v == "SYS.VIEWS" then do
        w = self~views; rows = .array~new; n = 0; if v == "SYS.VIEWS" then ddl = "CREATE TABLE" name "(name NVARCHAR(128), object_id INT, schema_id INT, type CHAR(2), type_desc NVARCHAR(60))"; else ddl = "CREATE TABLE" name "(TABLE_CATALOG NVARCHAR(128), TABLE_SCHEMA NVARCHAR(128), TABLE_NAME NVARCHAR(128), VIEW_DEFINITION NVARCHAR(4000))"
        do key over w~allIndexes~sort; n += 1; if v == "SYS.VIEWS" then rows~append("('" || w[key][1] || "'," self~objectNumber(w[key][1]) || ", 1, 'V', 'VIEW')"); else rows~append("('" || database || "', 'dbo', '" || w[key][1] || "', '" || ("CREATE VIEW" w[key][1] "AS" w[key][2])~left(4000)~strip("T")~changeStr("'", "''") || "')"); end
      end
      when v == "SYS.SCHEMAS" then do; ddl = "CREATE TABLE" name "(name NVARCHAR(128), schema_id INT, principal_id INT)"; rows = .array~of("('dbo', 1, 1)", "('guest', 2, 2)", "('INFORMATION_SCHEMA', 3, 3)", "('sys', 4, 4)"); end
      when v == "SYS.TYPES" then do
        ddl = "CREATE TABLE" name "(name NVARCHAR(128), system_type_id TINYINT, user_type_id INT, schema_id INT, max_length SMALLINT, precision TINYINT, scale TINYINT, is_nullable BIT, is_user_defined BIT)"; rows = .array~new
        do t over self~typeNumbers; k = self~typeNumbers[t]; rows~append("('" || t~lower || "'," k[1] || "," k[1] || ", 4," k[2] || "," k[3] || "," k[4] || ", 1, 0)"); end
      end
      when v == "SYS.OBJECTS" then do
        ddl = "CREATE TABLE" name "(name NVARCHAR(128), object_id INT, schema_id INT, parent_object_id INT, type CHAR(2), type_desc NVARCHAR(60))"; rows = .array~new
        do key over c~allIndexes~sort; if c[key]~system then iterate; rows~append("('" || c[key]~name || "'," self~objectNumber(c[key]~name) || ", 1, 0, 'U', 'USER_TABLE')"); end
        w = self~views; do key over w~allIndexes~sort; rows~append("('" || w[key][1] || "'," self~objectNumber(w[key][1]) || ", 1, 0, 'V', 'VIEW')"); end
      end
      when v == "SYS.COLUMNS" then do
        ddl = "CREATE TABLE" name "(object_id INT, name NVARCHAR(128), column_id INT, system_type_id TINYINT, user_type_id INT, max_length SMALLINT, precision TINYINT, scale TINYINT, is_nullable BIT, is_identity BIT, is_computed BIT)"; rows = .array~new
        do key over c~allIndexes~sort
          if c[key]~system then iterate; n = 0; id = self~objectNumber(c[key]~name)
          do col over c[key]~columns; n += 1; rows~append(self~columnRow(id, n, col, col~nullable, col~identity)); end
        end
        w = self~views; do key over w~allIndexes~sort; n = 0; id = self~objectNumber(w[key][1]); do col over self~columnsOfView(w[key][1]); n += 1; rows~append(self~columnRow(id, n, col, .true, .false)); end; end
      end
      when v == "SYS.TABLES" then do
        ddl = "CREATE TABLE" name "(name NVARCHAR(128), object_id INT, schema_id INT, type CHAR(2), type_desc NVARCHAR(60))"
        rows = .array~new
        n = 0
        do key over c~allIndexes~sort
          n += 1
          if \c[key]~system then rows~append("('" || c[key]~name || "', " || self~objectNumber(c[key]~name) || ", 1, 'U', 'USER_TABLE')")
        end
      end
      otherwise do
        ddl = "CREATE TABLE" name "(name NVARCHAR(128), database_id INT)"
        rows = .array~new
        n = 0
        do d over house~names
          n += 1
          rows~append("('" || d || "', " || n || ")")
        end
      end
    end
    saved = self~hideSystem(name, ddl, rows)
    do while p > 0                         /* each time that it stands there (v0.1-dev27) */
      tail = tail~left(p - 1) || name || tail~substr(p + v~length); masked = .TSqlText~mask(tail)~upper; p = masked~pos(v, p + name~length)
    end
  end
  return tail

/* object_id: a number that the name alone decides, so that it stays while other tables come and go (v0.1-dev27).  Ours, not SQL Server's */
::method objectNumber
  use arg name
  numeric digits 20; n = 17; u = name~upper; do i = 1 to u~length; n = (n * 131 + u~subChar(i)~c2d) // 1000000007; end; return n + 100000000
::method objectIds private                 /* OBJECT_ID('dbo.T') as a value: its number or NULL */
  use arg text
  from = 1
  do forever
    masked = .TSqlText~mask(text)~upper; p = masked~pos("OBJECT_ID(", from); if p = 0 then return text; from = p + 1; if p > 1 then if .TSqlText~nameChar(masked~subChar(p - 1)) | masked~subChar(p - 1) == "." then iterate
    e = .TSqlText~closing(text, p + 9); if e = 0 then return text; parts = .TSqlText~split(text~substr(p + 10, e - p - 10)); n = parts[1]~strip; if n~left(1)~upper == "N" & n~substr(2, 1) == "'" then n = n~substr(2); if n~left(1) \== "'" then self~refuse("OBJECT_ID of something that is not a text in quotes.")
    n = n~strip("B", "'")~changeStr("[", "")~changeStr("]", ""); short = n~substr(n~lastPos(".") + 1); key = short~upper; id = "NULL"; kind = ""; if parts~items > 1 then kind = parts[2]~strip~strip("L", "N")~strip("B", "'")~upper
    if self~catalog~hasIndex(key) then do; if \self~catalog[key]~system & (kind == "" | kind == "U") then id = self~objectNumber(short); end; else if self~views~hasIndex(key) & (kind == "" | kind == "V") then id = self~objectNumber(short)
    text = text~left(p - 1) || id || text~substr(e + 1); from = p + id~length
  end
::method columnsOfView private             /* a view that cannot be asked any more has none */
  use arg name
  signal on syntax; return self~answerFor("SELECT TOP 0 * FROM" name)~columns
syntax: return .array~new
::method typeNumbers                       /* name -> .Array(number, bytes, digits, decimals), as sys.types of SQL Server has them */
  d = .directory~new; do x over "TINYINT:48:1:3:0 SMALLINT:52:2:5:0 INT:56:4:10:0 BIGINT:127:8:19:0 BIT:104:1:1:0 DECIMAL:106:17:38:38 NUMERIC:108:17:38:38 MONEY:60:8:19:4 FLOAT:62:8:53:0 DATE:40:3:10:0 TIME:41:5:16:7 DATETIME:61:8:23:3 DATETIME2:42:8:27:7 CHAR:175:8000:0:0 VARCHAR:167:8000:0:0 NCHAR:239:8000:0:0 NVARCHAR:231:8000:0:0 UNIQUEIDENTIFIER:36:16:0:0"~makeArray(" ")
    d[x~left(x~pos(":") - 1)] = x~substr(x~pos(":") + 1)~makeArray(":"); end; return d
::method columnRow private
  use arg id, n, col, nullable, identity
  k = self~typeNumbers[col~type]; if k == .nil then k = .array~of(231, 8000, 0, 0); bytes = k[2]; digits = k[3]; places = k[4]
  if wordPos(col~type, "CHAR VARCHAR NCHAR NVARCHAR") > 0 then do; bytes = col~length; if bytes == "" then bytes = -1; if bytes \= -1 & col~type~left(1) == "N" then bytes = bytes * 2; end
  if col~type == "DECIMAL" then do; digits = max(1, col~precision); places = col~scale; bytes = 5; if digits > 9 then bytes = 9; if digits > 19 then bytes = 13; if digits > 28 then bytes = 17; end
  return "(" || id || ", '" || col~name || "'," n || "," k[1] || "," k[1] || "," bytes || "," digits || "," places || "," (nullable == .true) || "," (identity == .true) || ", 0)"

::method hideSystem
  expose noCount rowCount house
  use arg name, ddl, rows
  keepCount = noCount; keepRows = rowCount
  noCount = .true
  sink = .array~new
  signal on syntax
  self~createTable(ddl)
  self~catalog[name]~system = .true; house~saveCatalog(self~folder)
  if rows~items > 0 then self~insert("INSERT INTO" name "VALUES" rows~makeString("L", ", "), sink)
  noCount = keepCount; rowCount = keepRows
  return .true
syntax:
  c = condition("O"); noCount = keepCount; rowCount = keepRows; raise syntax 93.900 array(self~faultText(c))

/* A value with what is known of its kind: a text stays a text, also when it reads like a number. */
::class TSqlTyped public
::attribute value
::attribute text
::attribute label                                        /* the declared type, a TSqlLabel; .nil when it is not known (v0.1-dev15) */
::method init
  expose value text label
  use arg value, text = .false, label = .nil
  if label \== .nil then text = label~isText
/* The type as it is written in a declaration: p~declare("nvarchar(20)").  A type that is not known changes nothing. */
::method declare
  expose text label
  use arg written
  l = .TSqlLabel~ofType(written)
  if l == .nil then return
  label = l; text = l~isText

/* Rows as (answer, sort values): NULL is the lowest, a text goes without case and without the blanks at its end. */
::class TSqlOrder subclass Comparator
::method init
  expose keys
  use arg keys
::method compare
  expose keys
  use arg left, right
  do i = 1 to keys~items
    a = left[2][i]; b = right[2][i]
    c = 0
    if a == .nil then do
      if b \== .nil then c = -1
    end
    else if b == .nil then c = 1
    else do
      number = \keys[i][2]
      if number then number = datatype(a, "N") & datatype(b, "N")
      if number then do
        if a < b then c = -1
        else if a > b then c = 1
      end
      else do
        x = a~upper~strip("T"); y = b~upper~strip("T")
        if x << y then c = -1
        else if x >> y then c = 1
      end
    end
    if keys[i][1] then c = -c
    if c \= 0 then return c
  end
  return 0

/* A table variable: its name as it was written, the table of the engine, the database and how it is made */
::class TSqlOwnTable public
::attribute name get
::attribute engine get
::attribute database get
::attribute ddl get
::method init
  expose name engine database ddl
  use arg name, engine, database, ddl

::routine w0                               /* where WHERE begins, or the end */
  use arg w, text
  if w = 0 then return text~length + 1; return w
::routine bareNumber                       /* 2.00 -> 2, 0.50 -> 0.5 */
  use strict arg v
  v = v + 0; if v~pos(".") > 0 & v~pos("E") = 0 then v = v~strip("T", "0")~strip("T", "."); return v
