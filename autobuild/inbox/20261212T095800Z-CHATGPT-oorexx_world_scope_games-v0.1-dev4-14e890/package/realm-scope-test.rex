/* Real WorldScope dev6 integration, not manual lifecycle calls. */
s=.RealmSession~new
call check 'initially dormant', s~state('elder')=='DORMANT' & s~planner~activeSnapshot~items=0
call check 'dormant interaction denied', \s~interact('elder','GREET')
s~heading(1,0); s~tick
call check 'forecast prepares beyond radial range', s~player~x=10 & s~state('elder')=='PREPARING'
call check 'budget excludes second job', s~state('smith')=='DORMANT'
s~tick
call check 'prepared before arrival', s~player~x=20 & s~state('elder')=='READY'
call check 'resident not admitted', s~planner~lookup('elder')==.nil
s~heading(-1,0); s~tick
call check 'reversal unloads predicted resident', s~state('elder')=='DORMANT'
s~heading(1,0)
do 8
  s~tick
end
call check 'actual approach activates elder', s~player~x=90 & s~state('elder')=='ACTIVE'
first=s~planner~lookup('elder'); activity=first~components[1]
call check 'active tick occurs exactly once', first~active & first~visits=1 & activity~ticks=1
call check 'second character resident but inactive', s~state('smith')=='READY' & s~planner~lookup('smith')==.nil
call check 'quest interaction', s~interact('elder','GREET') & s~interact('elder','DELIVER') & first~questDone
s~heading(-1,0); s~tick; s~tick
call check 'departure suspends', s~state('elder')=='READY' & \first~active
call check 'suspended actor inaccessible', s~planner~lookup('elder')==.nil & \s~interact('elder','GREET')
old=activity~ticks
s~tick; s~tick; s~tick
call check 'actual unload', s~player~x=40 & s~state('elder')=='DORMANT'
call check 'suspended and unloaded actor no further ticks', activity~ticks=old
saved=s~journal~load('elder')
call check 'quest state persisted at close', saved['QUESTDONE'] & saved['VISITS']=1
saved['QUESTDONE']=.false
call check 'journal snapshots detached', s~journal~load('elder')['QUESTDONE']
s~heading(1,0)
do 5
  s~tick
end
second=s~planner~lookup('elder')
call check 'new object same stable identity', second\==first & second~name==first~name
call check 'quest and visit restored', second~questDone & second~visits=2
call check 'restored dialogue', second~dialogue=='Thank you for restoring our village supplies.'
call check 'second instance ticks once', second~components[1]~ticks=1
call check 'three provider jobs', s~starts('elder')=3
elderLog=''
do event over s~scripts~log~makeArray(' ')
  if event~left(6)=='elder:' then elderLog=strip(elderLog event)
end
call check 'ordered elder lifecycle', elderLog=='elder:PREPARING elder:PREPARED elder:UNLOADED elder:PREPARING elder:PREPARED elder:ACTIVATED elder:DEACTIVATED elder:UNLOADED elder:PREPARING elder:PREPARED elder:ACTIVATED'
p=.RealmPresenter~new
call check 'renderer excludes dormant characters', p~commands~items=3
p~key(39)
do 9
  p~tick
end
call check 'renderer includes activated character', p~commands~items=4
call check 'player interaction through presentation', p~key(71) & p~key(68) & p~status~pos('Thank you')>0
say 'PASS 26 actual WorldScope integration checks'
exit 0
check: procedure
  use strict arg label,ok
  if \ok then do
    say 'FAIL' label
    exit 1
  end
  say 'PASS' label
  return
::requires 'RealmGame.cls'
