/* TSqlAnswer.cls - what a statement gives back: rows with their labels, a count, a message or a fault.
 * Part of mssqlshim.  Architecture: Tom Dyer.  Code: Claude (Fable 5.2); moved out of TSqlDialect.cls by
 * Claude (Sonnet 5.6) in v0.1-dev10, so that TSqlProcedures.cls can use it too. */
::requires "TSqlText.cls"

::class TSqlLabel public
::attribute name
::attribute type
::attribute length
::attribute precision
::attribute scale
::attribute nullable
::attribute identity
::method init
  expose name type length precision scale nullable identity
  use arg name, type = "", length = 0, precision = 0, scale = 0
  nullable = .true; identity = .false
/* A type as it is written: "decimal(10,2)", "nvarchar (max)", "int OUTPUT".  .nil for one that this server does not
   keep (VARBINARY, SQL_VARIANT ...).  length: what CHAR and its kin mean without one: 1 in a DECLARE, 30 in a CAST. */
::attribute cast                                         /* the type and its arguments as TSqlFunctions~cast wants them */
::attribute castArguments
::method ofType class
  use arg written, name = "", length = 1
  t = written~strip~upper
  if t~word(1) == "AS" then t = t~subWord(2)
  arguments = ""
  base = t~word(1)
  p = t~pos("(")
  if p > 0 then if t~left(p - 1)~words = 1 then do
    base = t~left(p - 1)~strip
    arguments = t~substr(p + 1, max(0, t~pos(")") - p - 1))~space(0)
  end
  l = self~new(name)
  if base == "INTEGER" then base = "INT"
  if base == "DEC" | base == "NUMERIC" then base = "DECIMAL"
  if base == "SYSNAME" then do; base = "NVARCHAR"; arguments = "128"; end
  if base == "NTEXT" then do; base = "NVARCHAR"; arguments = "MAX"; end
  if base == "TEXT" then do; base = "VARCHAR"; arguments = "MAX"; end
  l~cast = base; l~castArguments = arguments
  select
    when wordPos(base, "INT BIGINT SMALLINT TINYINT BIT DATETIME DATETIME2 DATE TIME UNIQUEIDENTIFIER") > 0 then l~type = base
    when base == "SMALLDATETIME" then l~type = "DATETIME"
    when base == "FLOAT" | base == "REAL" then do; l~type = "FLOAT"; l~castArguments = ""; end
    when base == "MONEY" | base == "SMALLMONEY" then do
      l~type = "MONEY"; l~precision = 19; l~scale = 4
      if base == "SMALLMONEY" then l~precision = 10
    end
    when base == "DECIMAL" then do
      l~type = "DECIMAL"; l~precision = 18; l~scale = 0
      if arguments \== "" then do
        parse var arguments p "," s
        if \datatype(p, "W") | (s \== "" & \datatype(s, "W")) then return .nil
        l~precision = p; if s \== "" then l~scale = s
      end
    end
    when wordPos(base, "CHAR NCHAR VARCHAR NVARCHAR") > 0 then do
      l~type = base
      if arguments == "MAX" then l~length = -1
      else if arguments == "" then do; l~length = length; l~castArguments = length; end
      else if datatype(arguments, "W") then l~length = arguments
      else return .nil
    end
    otherwise return .nil
  end
  return l
::method isText
  expose type
  return wordPos(type, "CHAR VARCHAR NCHAR NVARCHAR DATETIME DATETIME2 DATE TIME UNIQUEIDENTIFIER") > 0
::method named
  use arg name
  l = self~copy
  l~name = name
  return l
::method from class
  use arg name, column
  l = self~new(name, column~type, column~length, column~precision, column~scale)
  l~nullable = column~nullable; l~identity = column~identity
  return l

::class TSqlAnswer public
::attribute kind
::attribute columns
::attribute rows
::attribute count
::attribute word
::attribute fault
::method init
  expose kind columns rows count word fault
  use arg kind
  columns = .nil; rows = .nil; count = .nil; word = ""; fault = .nil
::method done class
  use arg word = "", count = .nil
  a = self~new("DONE"); a~word = word; a~count = count
  return a
::method error class
  use arg fault
  a = self~new("ERROR"); a~fault = fault
  return a
::method info class
  use arg number, message
  a = self~new("INFO"); a~fault = .TSqlFault~new(number, 0, message)
  return a
::method table class
  use arg columns, rows
  a = self~new("ROWS"); a~columns = columns; a~rows = rows; a~count = rows~items; a~word = "SELECT"
  return a

