/* test_plan_service.rex ROOT - newshell_llm v0.1-dev14: NshPlanService, plans as a resident service.
   No grid: a fake world stands for the grid's GridWorld (read, write, send; send refused
   for a request the service said has no effect). The grid's own failover is tested in
   rexxos_grid_emulator dev19 (nshplan.scn). Run with the MI profile; starts no programs.
   Architecture: Tom Dyer. Coding: Claude (Opus 5.5). No network. */
use strict arg root
s = .NshPlanService~new
store = .Directory~new; sent = .Array~new
plan = "SAFE: store~write('a', 'one'); return store~read('a')" -
       " ;; SAFE: x = store~read('a'); store~write('b', x'+two'); return store~read('b')" -
       " ;; ONCE: notify~tell('ops', 'deployed' store~read('b')); return 'told ops'" -
       " ;; SAFE: store~write('c', 'done'); return 'c'"
call check ask('define deploy' plan) == 'defined deploy 4 steps', 'define: 4 steps checked'
call check ask('define deploy' plan) == 'defined deploy 4 steps (already)', 'the same definition again is answered'
call check ask("define deploy SAFE: return 1")~pos('exists') > 0, 'a different definition under the same name is refused'
call check ask("define bad SAFE: return .File~new('x')")~pos('.file is not allowed') > 0, 'a step with a dot name is refused at define'
call check ask("define bad2 MAYBE: return 1")~pos('SAFE or ONCE') > 0, 'a step kind other than SAFE or ONCE is refused'
call check s~effects('step deploy 3') == 'EXTERNAL' & s~effects('step deploy 2') == 'NONE', 'effects: the ONCE step is EXTERNAL, a SAFE step NONE'
call check ask('step deploy 2')~pos('HELD deploy at step 1') = 1, 'step 2 before step 1: HELD at step 1'
call check ask('step deploy 1') == 'step deploy 1 SAFE RAN: one', 'step 1 RAN'
call check ask('step deploy 1') == 'step deploy 1 done earlier: one', 'step 1 again: done earlier, not run again'
call check ask('step deploy 2') == 'step deploy 2 SAFE RAN: one+two' & store['b'] == 'one+two', 'step 2 RAN, stored b'
-- step 3 answered UNCERTAIN by the grid: its result never reached the service; step 4 must wait
call check ask('step deploy 4')~pos('HELD deploy at step 3') = 1, 'after an UNCERTAIN step 3, step 4 is HELD'
call check ask('resolve deploy 4 done')~pos('refused') = 1, 'only the next step can be resolved'
call check ask('resolve deploy 3 done') == 'plan deploy step 3 resolved done' & sent~items = 0, 'an operator resolves step 3; nothing sent'
call check ask('step deploy 4') == 'step deploy 4 SAFE RAN: c', 'step 4 RAN'
call check ask('status deploy') == 'plan deploy 4/4', 'status: 4/4'
-- the ONCE step, sent again with a new id after a resolution, is answered done earlier
call check ask('step deploy 3') == 'step deploy 3 done earlier: resolved by an operator', 'the resolved step is not run'
-- a second plan: the ONCE step runs and is seen outside once
call check ask("define tell SAFE: return 0 ;; ONCE: notify~tell('ops', 'hello'); return 'sent'") == 'defined tell 2 steps', 'define tell'
call ask 'step tell 1'
call check ask('step tell 2') == 'step tell 2 ONCE RAN: sent' & sent~items = 1 & sent[1] == 'ops hello', 'a ONCE step acts outside once'
-- a SAFE step that acts outside: the world refuses it before it happens
call check ask("define sneaky SAFE: notify~tell('ops', 'x'); return 1") == 'defined sneaky 1 steps', 'define sneaky (the check cannot know)'
r = ask('step sneaky 1')
call check r~pos('FAILED sneaky step 1') = 1 & r~pos('SERVICE EFFECT NOT DECLARED') > 0 & sent~items = 1, 'a SAFE step that calls notify FAILS; nothing sent'
call check ask('step sneaky 1')~pos('FAILED') = 1, 'and is still not done'
-- the state round trip: a backup given the state answers the same
st = s~state
b = .NshPlanService~new; b~state = st
call check b~state == st, 'state round trip ('st~length 'chars)'
call check b~handle('status deploy', .FakeWorld~new(.false, store, sent)) == 'plan deploy 4/4', 'the backup sees deploy 4/4'
call check b~handle('step deploy 2', .FakeWorld~new(.false, store, sent)) == 'step deploy 2 done earlier: one+two', 'and step 2 done earlier, with its result'
call check ask('step nosuch 1') == 'no plan nosuch' & ask('step deploy 9')~pos('steps 1 to 4') > 0, 'no plan; no such step'
call check ask('define a/b SAFE: return 1')~pos('plan name') > 0, 'a plan name with / is refused'
call check .ShellPlatform~spawned = 0, 'no program was started'
say 'TEST_PLAN_SERVICE: ALL OK'
exit 0

ask: procedure expose s store sent
  use strict arg request
  w = .FakeWorld~new(s~effects(request) == 'EXTERNAL', store, sent)
  return s~handle(request, w)

check: procedure
  use arg ok, label
  if \ok then do; say 'FAILED:' label; exit 85; end
  say 'ok  ' label
  return

::requires 'ShellPlanService.cls'
::requires 'ShellPlatform.cls'

::class FakeWorld                      -- as GridWorld: read, write, and send only when declared
::method init
  expose allowed store sent
  use strict arg allowed, store, sent
::method read
  expose store
  use strict arg name
  if store~hasIndex(name) then return store[name]
  return ''
::method write
  expose store
  use strict arg name, data
  store[name] = data
  return .true
::method send
  expose allowed sent
  use strict arg name, text = ''
  if \allowed then raise syntax 93.900 array('SERVICE EFFECT NOT DECLARED: effects(request) said NONE, then handle used the outside world')
  sent~append(name text)
  return .true
