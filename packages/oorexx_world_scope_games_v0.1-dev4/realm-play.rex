/* Turn-based terminal play using the same presenter as ooDialog. */
parse arg root
session=.RealmSession~new
p=.RealmPresenter~new(session)
store=.nil
if root\=='' then do
  store=.GameFileSaveStore~new(root)
  service=.GameSaveService~new(store)
  service~register('realm',.RealmProgress~new(session))
end
say 'Forgotten Realm: meet the elder and deliver the supplies.'
say 'E/W/N/S move ten units per turn | G greet | D deliver | Q quit'
if store\==.nil then say 'P save progress | L load progress at fresh entrance (not full savegame)'
do forever
  say p~status
  pull cmd
  select
    when cmd='Q' then leave
    when cmd='P' & store\==.nil then do
      say 'Progress saved:' service~save('realm')
      iterate
    end
    when cmd='L' & store\==.nil then do
      candidate=.RealmSession~new
      loader=.GameSaveService~new(store)
      loader~register('realm',.RealmProgress~new(candidate))
      if loader~load('realm') then do
        session=candidate; service=loader; p=.RealmPresenter~new(session)
        say 'Progress restored at entrance.'
      end
      else say 'No saved progress.'
      iterate
    end
    when cmd='E' then p~key(39)
    when cmd='W' then p~key(37)
    when cmd='N' then p~key(38)
    when cmd='S' then p~key(40)
    when cmd='G' then do
      say 'Greeted:' p~key(71)
      iterate
    end
    when cmd='D' then do
      say 'Delivered:' p~key(68)
      iterate
    end
    otherwise iterate
  end
  p~tick
end
exit 0
::requires 'RealmProgress.cls'
