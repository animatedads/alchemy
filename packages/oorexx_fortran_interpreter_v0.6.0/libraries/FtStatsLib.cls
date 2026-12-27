/* FtStatsLib.cls - example external library for the Fortran
   interpreter. Architecture: Tom Dyer. Written by Muse
   (Muse Spark 1.3), 27 December 2026.

   The pattern every external library follows: a handler object,
   a declared Fortran signature per procedure, and registration
   by the host. Fortran reaches it with USE STATS and nothing
   else on the host.

     .FtStatsLib~register(engine)

   Procedures: MEAN(REAL ARRAY) -> REAL,
   STDEV(REAL ARRAY) -> REAL (population),
   SCALE(REAL ARRAY, REAL) subroutine, in place,
   SORT(REAL ARRAY) subroutine, ascending, in place. */
::class FtStatsLib public

::method register class
  use arg engine
  lib = .FtLibrary~new("STATS", .FtStatsLib~new)
  lib~function("MEAN", "REAL", .array~of("REAL ARRAY"), "mean")
  lib~function("STDEV", "REAL", .array~of("REAL ARRAY"), "stdev")
  lib~subroutine("SCALE", .array~of("REAL ARRAY", "REAL"), "scale")
  lib~subroutine("SORT", .array~of("REAL ARRAY"), "sort")
  engine~registerLibrary(lib)
  return engine

::method mean
  use arg args
  a = args[1]
  if a~items = 0 then raise syntax 98.920 additional ("MEAN of empty array")
  total = 0
  do v over a
    total = total + v
  end
  return total / a~items

::method stdev
  use arg args
  a = args[1]
  if a~items = 0 then raise syntax 98.921 additional ("STDEV of empty array")
  m = self~mean(args)
  total = 0
  do v over a
    total = total + (v - m) * (v - m)
  end
  numeric digits 18
  v = total / a~items
  if v = 0 then return 0
  x = v
  do 40
    x = (x + v / x) / 2
  end
  return x

::method scale
  use arg args
  a = args[1]
  do i = 1 to a~items
    a[i] = a[i] * args[2]
  end
  return 0

::method sort
  use arg args
  a = args[1]
  do i = 1 to a~items - 1
    do j = i + 1 to a~items
      if a[j] < a[i] then do
        t = a[i]; a[i] = a[j]; a[j] = t
      end
    end
  end
  return 0

::requires "FtLibrary.cls"
