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

