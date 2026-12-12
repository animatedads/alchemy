parse arg mode root
s=.GameSaveService~new(.GameFileSaveStore~new(root))
a=.Fixture~new
s~register('elder',a)
select
 when mode='write' then do
  a~visits=2; a~quest='COMPLETE'
  if \s~save('realm') then exit 1
 end
 when mode='read' then do
  if \s~load('realm') then exit 2
  if a~visits\=2 | a~quest\=='COMPLETE' then exit 3
 end
 otherwise exit 4
end
say 'PASS separate process' mode
exit 0
::requires 'Persistence.cls'
::class Fixture
::attribute visits
::attribute quest
::method init
 expose visits quest
 visits=0; quest='NEW'
::method saveState
 expose visits quest
 use strict arg state,id
 state~put(id,'visits',visits)
 state~put(id,'quest',quest)
::method restoreState
 expose visits quest
 use strict arg state,id
 visits=state~get(id,'visits')+0
 quest=state~get(id,'quest')
