/* qualify.rex [workDir] -- RexxOS Object Execution v0.2-dev4 qualification
   Architecture: Tom Dyer.  Code: Claude (Opus 5.5); dev4 adds the slow-method
   scenario and the round-2 grant checks in 'hung' (ChatGPT's acceptance list,
   REQ-00006095).
   Every run: isolated directories per node, source shared by symlink, the same
   unmodified job script, result compared with the single-process reference. */
parse arg base
here = filespec('location', .context~package~name)
src = .File~new(here'../src')~absolutePath
job = .File~new(here'../jobs/life.rex')~absolutePath
if base = '' then base = '/tmp/rexxos-qualify-'time('S')
call SysFileTree base, x., 'DO'
if x.0 > 0 then address system 'rm -rf' base
call SysMkDir base
q = .Qualify~new(base, src, job)
q~log('START', 'work='base)
q~unitArena
q~unitStaleEpoch
ref = q~reference
q~scenario('single',   .array~of('Node1 LIVE 10100 mu=A'), ref, .nil)
q~scenario('locality', .array~of('Node1 LIVE 100 mu=A', 'Node2 LIVE 10200 mu=B'), ref, .nil)
q~scenario('capacity', .array~of('Node1 LIVE 100 mu=A', 'Node2 LIVE 10000 mu=B'), ref, .nil)
q~scenario('kill',     .array~of('Node1 LIVE 100 mu=A', 'Node2 LIVE 10200 mu=B', 'Node3 SPARE 10200 mu=B'), ref, 'KILL')
q~scenario('hung',     .array~of('Node1 LIVE 100 mu=A', 'Node2 LIVE 10200 mu=B', 'Node3 SPARE 10200 mu=B'), ref, 'STOP')
-- dev4: a healthy method longer than the lease, with a spare standing by
slow = .File~new(here'../jobs/slow_method.rex')~absolutePath
a = q~localRun(slow, 5)
parse value a[a~items] with 'rounds' . 'digest' slowRef .
q~check(datatype(slowRef, 'W'), 'slow-method reference: single process, digest='slowRef)
run = q~scenario('slow-method', .array~of('Node1 LIVE 2 mu=A', 'Node2 SPARE 2 mu=B'), slowRef, .nil, slow, 5)
q~check(q~grep(run'/submit/log', 'FENCED') = 0, 'slow-method: a 5 s method (lease 3 s) fenced no node')
q~check(q~grep(run'/submit/log', 'PROMOTE') = 0, 'slow-method: no spare was promoted')
q~check(q~grep(run'/Node1/log', 'COMPUTED P1 round=1') > 0, 'slow-method: Node1 computed the round itself')
exit q~summary

::requires 'Qualify.cls'
