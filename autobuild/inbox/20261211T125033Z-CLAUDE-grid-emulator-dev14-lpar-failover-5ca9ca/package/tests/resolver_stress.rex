/* resolver_stress.rex THREADS PER [serial] -- many threads construct .InetAddress at once.  rexxos_grid_emulator
   v0.1-dev8, Claude (Opus 5.5); architecture Tom Dyer.  Without serial this reproduces an ooRexx defect (SockGetHostByName
   is not thread-safe: SIGSEGV); with serial, GridResolver.cls holds a lock around it and the run must pass. */
/* many threads construct .InetAddress at once (each calls SockGetHostByName, which is not thread-safe) */
parse arg threads per mode .
if threads=="" then threads=8
if per=="" then per=3000
if mode=="serial" then say "serialized:" gridSerializeResolver()
w=.Worker~new
do t=1 to threads; w~go(per); end
do until w~done=threads; call SysSleep 0.2; end
say "PASS" threads "threads x" per "InetAddress, no crash"
::class Worker
::attribute done
::method init
  expose done
  done=0
::method go unguarded
  expose done
  use arg per
  reply
  do i=1 to per; a=.InetAddress~new("127.0.0.1", 1000+i//50); end
  self~finished
::method finished
  expose done
  done+=1
::requires "socket.cls"
::requires "GridResolver.cls"
