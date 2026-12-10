/* Architecture: Tom Dyer. Implementation: ChatGPT GPT-6.2. */
score=.GameScore~new
health=.GameHealth~new(2)
health~damaged~subscribe(.GameScoreAward~new(score,5),'AWARD')
health~destroyed~subscribe(.GameScoreAward~new(score,25),'AWARD')
call check 'first damage event', health~hit & health~remaining=1 & score~points=5
call check 'destruction event', health~hit & health~remaining=0 & score~points=30
call check 'no repeated destruction', \health~hit & score~points=30
lives=.GameLives~new(1)
call check 'life counter reaches zero', lives~lose=0
call check 'life counter saturates', lives~lose=0
crate=.CrasherCrate~new(9,8,'steel',score)
snap=crate~snapshot
snap['broken']=.true
snap['x']=100
call check 'crate snapshot cannot mutate crate', \crate~broken & crate~x=9
call check 'crate first hit', crate~hit & crate~hits=1 & score~points=35
call check 'crate destruction', crate~hit & crate~broken & score~points=60
g=.CrateCrasher~new
commands=g~commands
call check 'initial frame 27 commands', commands~items=27
call check 'frame background', commands[1][1]='background' & commands[1][4]=240
call check 'frame steel crate', commands[2][1]='steel' & commands[2][2]=9
call check 'frame ball', commands[27][1]='ball' & commands[27][2]=118
commands[27][2]=999
call check 'frame is detached', g~commands[27][2]=118
call check 'no ooDialog drawing method', \g~hasMethod('DRAW')
say '14 PASS'
exit 0
check: procedure
  use strict arg label, ok
  if \ok then do
    say 'FAIL' label
    exit 1
  end
  say 'PASS' label
  return
::requires 'CrateCrasher.cls'
