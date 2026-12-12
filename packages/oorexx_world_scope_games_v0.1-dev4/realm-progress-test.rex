/* Separate-process test of actual Forgotten Realm progress and shared file store. */
parse arg mode root
store=.GameFileSaveStore~new(root)
select
  when mode='write' then do
    g=.RealmSession~new
    service=.GameSaveService~new(store)
    service~register('realm',.RealmProgress~new(g))
    call check service~save('new'), 'never-instantiated definitions saved'
    g~heading(1,0)
    do 9
      g~tick
    end
    call check g~state('elder')=='ACTIVE', 'actual elder active'
    call check g~interact('elder','GREET'), 'greet'
    call check g~interact('elder','DELIVER'), 'deliver'
    elder=g~planner~lookup('elder')
    log=g~scripts~log
    call check service~save('active'), 'active checkpoint'
    call check g~planner~lookup('elder')==elder & g~scripts~log==log, 'capture does not unload or emit lifecycle events'
    call check g~journal~load('elder')==.nil, 'capture does not alter journal'
    g~heading(-1,0); g~tick
    call check g~state('elder')=='READY', 'elder suspended'
    call check service~save('ready'), 'suspended checkpoint'
    do 4
      g~tick
    end
    call check g~state('elder')=='DORMANT', 'elder unloaded'
    call check service~save('dormant'), 'unloaded checkpoint'
    autosave=.GameAutoSave~new(service,1,2)
    autosave~tick(1)
    call check store~read('auto-1')\==.nil, 'shared rotating autosave'
  end
  when mode='read' then do
    do slot over .array~of('active','ready','dormant','auto-1','new')
      g=.RealmSession~new
      service=.GameSaveService~new(store)
      service~register('realm',.RealmProgress~new(g))
      call check service~load(slot), slot 'load in second interpreter'
      call check g~clock~ticks=0 & g~state('elder')=='DORMANT' & g~planner~lookup('elder')==.nil, slot 'fresh session stays dormant'
      saved=g~journal~load('elder')
      if slot=='new' then call check saved==.nil, 'never-created actor remains absent'
      else do
        call check saved['QUESTDONE'] & saved['GREETED'] & saved['VISITS']=1, slot 'persisted quest and visits'
        g~heading(1,0)
        do 9
          g~tick
        end
        elder=g~planner~lookup('elder')
        call check elder\==.nil & elder~questDone & elder~visits=2, slot 'fresh actor restored and new visit'
        call check elder~dialogue~pos('Thank you')>0, slot 'consequences visible'
      end
    end
  end
  otherwise exit 2
end
exit 0
check: procedure
  use strict arg ok,label
  if \ok then do
    say 'FAIL' label
    exit 1
  end
  say 'PASS' label
  return
::requires 'RealmProgress.cls'
