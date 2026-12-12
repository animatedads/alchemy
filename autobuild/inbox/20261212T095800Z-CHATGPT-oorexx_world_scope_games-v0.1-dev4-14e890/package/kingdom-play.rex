/* Architecture: Tom Dyer. Native terminal play, one command per turn. */
g = .KingdomSession~new
v = .KingdomView~new(g)
say 'Living Kingdom: protect West and reduce East guard to zero.'
say 'L/R pan | B build | F fortify | A toggle auto | X raid | T advance 30 seconds | Q quit'
do forever
  say g~status
  say 'Camera:' v~camera ' visible objects:' v~commands~items
  pull cmd
  select
    when cmd = 'Q' then leave
    when cmd = 'L' then v~pan(-40)
    when cmd = 'R' then v~pan(40)
    when cmd = 'B' then say 'Built:' g~west~build
    when cmd = 'F' then say 'Fortified:' g~west~fortify
    when cmd = 'A' then g~west~automatic = \g~west~automatic
    when cmd = 'X' then g~raid
    when cmd = 'T' then g~advance(30)
    otherwise say 'Unknown command'
  end
  if g~east~guard = 0 & g~west~guard > 0 then do
    say 'West wins!'
    leave
  end
end
exit 0
::requires 'Kingdom.cls'
