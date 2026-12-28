/* unguarded_threads.rex -- does UNGUARDED read-only work run in parallel
 * across threads of one ooRexx process?
 * Architecture: Tom Dyer (per-core MIs, unguarded threads inside each).
 * Code: Claude (Opus 5.5), 2026-12-21.
 * Read-only lookups on one shared directory: one thread, then two threads
 * in the same process. Run two copies of this at once to compare with two
 * processes. On ooRexx 5.3.0 (two cores) two threads took about three times
 * one thread's time; two processes ran side by side. The interpreter has
 * one kernel lock (ActivityManager.hpp: one currentActivity); UNGUARDED
 * removes the per-object guard, not that lock. */
d = .directory~new
do i = 1 to 1000; d['k'i] = i; end
w = .worker~new(d)
n = 400000
t = .DateTime~new; r = w~spin(n); one = (.DateTime~new - t)~totalSeconds
say 'one thread, n:' format(one,,3) 's'
t = .DateTime~new
q = .queue~new
do 2; w~start('spinq', n, q); end
do until q~items = 2; call SysSleep 0.01; end
two = (.DateTime~new - t)~totalSeconds
say 'two threads, n each:' format(two,,3) 's  (parallel would be about' format(one,,3)'; serial about' format(one*2,,3)')'

::class worker
::constant module_version "0.23"
::constant module_lastChanged "2026-12-21"
::method init
  expose d; use arg d
::method spin unguarded
  expose d; use arg n
  s = 0
  do i = 1 to n; s = s + d['k'||(i//1000)+1]; end
  return s
::method spinq unguarded
  use arg n, q
  r = self~spin(n); q~queue(r)
