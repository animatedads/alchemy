/* checkers_tree_test.rex [workDir [depth [opening]]] -- checkers as an execution test
   Architecture: Tom Dyer.  Code: Claude (Opus 5.5).  Engine: Gemini, with ChatGPT's
   dev3 fixes adopted in dev4 (exact root scores, terminal before depth).
   0. dev4: split against sequential at depths 1 to 5 in one process, and depth 0 refused.
   1. The engine's own single alpha-beta search gives the reference move and eval.
   2. The split search (same script) in one process gives the reference digest.
   3. The same script on 1 node, on 3 nodes, and on 3 nodes + spare with a node
      SIGKILLed mid-search must reproduce the digest and the move.           */
parse arg base depth opening .
if depth = '' then depth = 9
if opening = '' then opening = '6,1-5,2'
here = filespec('location', .context~package~name)
src = .File~new(here'../src')~absolutePath
script = .File~new(here'../jobs/checkers_tree.rex')~absolutePath
if base = '' then base = '/tmp/rexxos-checkers-'time('S')
call SysFileTree base, x., 'DO'
if x.0 > 0 then address system 'rm -rf' base
call SysMkDir base
q = .Qualify~new(base, src)
q~log('START', 'checkers opening='opening 'depth='depth 'work='base)

do d = 1 to 5
  a = q~localRun(script, opening d 'SEQUENTIAL')
  parse value a[a~items] with 'SEQUENTIAL Black plays' sm . 'eval' se .
  b = q~localRun(script, opening d)
  parse value b[b~items] with 'DISTRIBUTED Black plays' dm . 'eval' de .
  q~check(sm \== '' & sm == dm & se == de, 'depth' d': split agrees with sequential: Black plays' dm 'eval' de)
end
a = q~localRun(script, opening 0)
q~check(pos('depth must be a whole number of at least 1', a~makeString('L', ' ')) > 0, 'depth 0 refused, not searched')

a = q~localRun(script, opening depth 'SEQUENTIAL')
parse value a[a~items] with 'SEQUENTIAL Black plays' seqMove . 'eval' seqEval .
q~check(seqMove \== '', 'sequential alpha-beta (Gemini engine, one process): Black plays' seqMove 'eval' seqEval)

t0 = time('E')
a = q~localRun(script, opening depth)
parse value a[a~items] with 'DISTRIBUTED Black plays' locMove . 'eval' locEval . 'digest' ref .
q~check(locMove == seqMove & locEval == seqEval, 'split search in one process agrees: Black plays' locMove 'eval' locEval '('format(time('E')-t0,,1)'s, digest' ref')')

args = opening depth
runs = .directory~new
runs['one']   = q~scenario('one-node', .array~of('Node1 LIVE 47 mu=A'), ref, .nil, script, args)
runs['three'] = q~scenario('three-node', .array~of('Node1 LIVE 16 mu=A', 'Node2 LIVE 16 mu=B', 'Node3 LIVE 16 mu=C'), ref, .nil, script, args)
runs['kill']  = q~scenario('three-node-kill', .array~of('Node1 LIVE 16 mu=A', 'Node2 LIVE 16 mu=B', 'Node3 LIVE 16 mu=C', 'Node4 SPARE 16 mu=C'),,
                           ref, 'KILL', script, args, 'Node2', 'task.P2.1.1', 2)
do name over .array~of('one', 'three', 'kill')
  run = runs[name]
  n = q~grepLine(run'/submit/log', 'DISTRIBUTED Black plays')
  parse var n 'DISTRIBUTED Black plays' mv . 'eval' ev .
  q~check(mv == seqMove & ev == seqEval, run~substr(run~lastpos('/') + 1)': cluster chose' mv 'eval' ev)
  do node over .array~of('Node1', 'Node2', 'Node3', 'Node4')
    c = q~grepLine(run'/'node'/log', 'COMPUTED')
    if c \== '' then q~log('WORK', run~substr(run~lastpos('/') + 1) node c~substr(c~pos('COMPUTED')))
  end
end
k = runs['kill']
q~check(q~grep(k'/submit/log', 'FENCED Node2 process exited') > 0, 'kill: Node2 fenced mid-search')
q~check(q~grep(k'/submit/log', 'PROMOTE P2 to=Node4 epoch=2 resume=0') > 0, 'kill: spare Node4 adopted P2 from round 0')
q~check(q~grep(k'/Node4/log', 'DONE P2 round=1') > 0, 'kill: Node4 re-ran P2''s lines and committed them')
exit q~summary

::requires 'Qualify.cls'
