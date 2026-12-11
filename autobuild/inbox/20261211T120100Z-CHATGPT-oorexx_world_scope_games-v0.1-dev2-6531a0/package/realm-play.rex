/* Turn-based terminal play using the same presenter as ooDialog. */
p=.RealmPresenter~new
say 'Forgotten Realm: meet the elder and deliver the supplies.'
say 'E/W/N/S move ten units per turn | G greet | D deliver | Q quit'
do forever
  say p~status
  pull cmd
  select
    when cmd='Q' then leave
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
::requires 'RealmGame.cls'
