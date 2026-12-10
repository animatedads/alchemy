/* GridResolver.cls -- a workaround for an ooRexx defect (rexxos_grid_emulator v0.1-dev8, 10 Dec 2026).
   Architecture: Tom Dyer.  Coding: Claude (Opus 5.5), grid chat.
   .InetAddress's init calls SockGetHostByName (librxsock), which uses gethostbyname(): its result is one static buffer
   per process, so two threads resolving at once can read a buffer the other is overwriting, and hostEntToStem
   segfaults.  Reproduced in plain ooRexx 5.3.0 (eight threads creating .InetAddress("127.0.0.1", port): SIGSEGV in
   three runs of three); it is the crash the grid driver had in process mode, where many threads send at once.
   gridSerializeResolver() replaces .InetAddress's init, once per process, with one that runs the original under a
   process-wide lock.  The lock covers the resolution only, never a connect or a read.  Remove it when rxsock is
   fixed (getaddrinfo, or a mutex around gethostbyname). */
::routine gridSerializeResolver public
  if .local~hasIndex("GRID.RESOLVER.INIT") then return .false
  .local["GRID.RESOLVER.INIT"]=.InetAddress~method("INIT")
  src=.array~of( ,
    'orig=.local["GRID.RESOLVER.INIT"]', ,
    '.GridResolveLock~enter', ,
    'signal on any name failed', ,
    'self~run(orig, "A", arg(1, "A"))', ,
    '.GridResolveLock~leave', ,
    'return', ,
    'failed:', ,
    '.GridResolveLock~leave', ,
    'raise propagate')
  .InetAddress~define("INIT", .Method~new("INIT", src))
  return .true

::class GridResolveLock public
::method module_version class
  return "0.1-dev8"
::method module_lastChanged class
  return "2026-12-10"
::method enter class
  expose busy
  if \var("BUSY") then busy=0
  guard on when busy=0
  busy=1
::method leave class
  expose busy
  busy=0

::requires "socket.cls"
