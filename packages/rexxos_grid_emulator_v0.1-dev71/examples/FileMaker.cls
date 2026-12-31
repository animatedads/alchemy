/* FileMaker.cls -- the bulldozer test's application.  Architecture: Tom Dyer.  Written by Claude (Opus 5.5),
   10 Dec 2026.  A plain loop that creates files through the Storage Fabric.  No checkpoint, replication, retry or
   failover code: surviving a bulldozer is the estate's job. */
::class FileMaker public
::method init
  expose count
  use arg data, rows
  count=rows; if \datatype(count, "W") then count=1000
::method run
  expose count
  use arg sf
  do i=1 to count
    sf~create("bulldozer/file"i~right(4, 0)".txt", "file" i "of" count": square" i*i", cube" i*i*i)
  end
