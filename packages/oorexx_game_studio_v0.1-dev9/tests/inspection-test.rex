s=.CratePickSelection~new
a=.PickStub~new
game=.CrateCrasher~new
checks=0
s~pick(a,.nil,.nil,0,0)
s~refresh(game)
call check s~text=='Crate #1 | steel | hits: 0'
fake=.GameStub~new
s~refresh(fake)
call check s~text=='Crate #1 | steel | hits: 1'
fake~destroy
s~refresh(fake)
call check s~text==''
s~pick(a,.nil,.nil,0,0)
fake~removeAll
s~refresh(fake)
call check s~text==''
s~pick(.BallStub~new,.nil,.nil,0,0)
s~refresh(game)
call check s~text=='Last pick: ball'
say checks 'inspection checks PASS'
exit 0
check: procedure expose checks
  use strict arg ok
  if \ok then do
    say 'FAIL inspection check' checks+1
    exit 1
  end
  checks+=1
  return
::class PickStub
::method pickOwner
  d=.directory~new
  d['KIND']='crate'
  d['INDEX']=1
  return d
::class BallStub
::method pickOwner
  d=.directory~new
  d['KIND']='ball'
  return d
::class GameStub
::attribute brokenCount get
::attribute cratesLeft get
::method init
  expose brokenCount cratesLeft destroyed
  brokenCount=0
  cratesLeft=1
  destroyed=.false
::method brickAt
  expose destroyed
  use strict arg n
  d=.directory~new
  d['kind']='steel'
  d['hits']=1
  d['broken']=destroyed
  return d
::method destroy
  expose destroyed
  destroyed=.true
::method removeAll
  expose brokenCount cratesLeft
  brokenCount=0
  cratesLeft=0
::requires 'CratePickSelection.cls'
::requires 'CrateCrasher.cls'
