/* FtLibrary.cls - external libraries for the Fortran interpreter.
   Architecture: Tom Dyer. Written by Muse (Muse Spark 1.3),
   27 December 2026.

   An external library is host ooRexx code the host explicitly
   registers with the engine. An interpreted Fortran program
   reaches a library only by USE-ing its registered name, and
   reaches nothing else on the host: no file, clock, network or
   unregistered object. That is the whole security model, and it
   is why registration is the host's act, never the program's.

   Declare a library with its handler object, then one line per
   procedure with a Fortran signature:

     lib = .FtLibrary~new("STATS", .StatsLib~new)
     lib~function("MEAN", "REAL", .array~of("REAL ARRAY"), "mean")
     lib~subroutine("SCALE", .array~of("REAL ARRAY", "REAL"), "scale")
     engine~registerLibrary(lib)

   Types are INTEGER, REAL, DOUBLE, COMPLEX, LOGICAL and
   CHARACTER, each optionally followed by ARRAY. Argument values
   arrive converted to the declared type (arrays as ooRexx .array,
   complex as FtComplex) in one .array argument to the handler
   method. A subroutine handler writes OUT and INOUT results back
   into that array; the engine copies them to the Fortran targets.
   A function handler returns its result, converted to the
   declared type. A handler that raises answers the Fortran
   program REFUSE LIBRARY_FAULT:<library>:<procedure>; it does
   not crash the host. A bad declaration is a host programming
   error and raises at declaration time, loudly, in the host. */
::class FtLibrary public

::method init
  expose name handler procs
  use arg name, handler
  name = name~strip~translate
  if name = "" | name~verify("ABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789_") \= 0 then -
    raise syntax 98.910 additional ("bad library name:" name)
  procs = .directory~new

::attribute name get
::attribute handler get
::attribute procs get

::method function
  expose procs
  use arg procName, returnType, argTypes, methodName
  self~declare(procName, "FUNCTION", returnType, argTypes, methodName)
  return self

::method subroutine
  expose procs
  use arg procName, argTypes, methodName
  self~declare(procName, "SUBROUTINE", "", argTypes, methodName)
  return self

::method declare private
  expose procs
  use arg procName, kind, returnType, argTypes, methodName
  procName = procName~strip~translate
  if procName = "" | -
     procName~verify("ABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789_") \= 0 then -
    raise syntax 98.911 additional ("bad procedure name:" procName)
  if procs~hasIndex(procName) then -
    raise syntax 98.912 additional ("duplicate procedure:" procName)
  if \argTypes~isA(.array) then -
    raise syntax 98.913 additional ("arg types must be an .array:" procName)
  checked = .array~new
  do t over argTypes
    checked~append(self~checkType(t, procName))
  end
  if kind = "FUNCTION" then returnType = self~checkType(returnType, procName)
  d = .directory~new
  d["kind"] = kind
  d["type"] = returnType
  d["args"] = checked
  d["method"] = methodName
  procs[procName] = d
  return

::method checkType private
  use arg t, procName
  t = t~strip~translate
  base = t
  if t~right(6) = " ARRAY" then base = t~left(t~length - 6)~strip
  if wordpos(base, "INTEGER REAL DOUBLE COMPLEX LOGICAL CHARACTER") = 0 then -
    raise syntax 98.914 additional ("bad type" t "for" procName)
  return t
