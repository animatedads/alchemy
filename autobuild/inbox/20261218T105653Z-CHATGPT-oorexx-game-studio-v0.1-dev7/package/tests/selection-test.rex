s=.CratePickSelection~new
checks=0
call check s~text==''
a=.AdapterStub~new
s~pick(a,'front',.nil,1,2)
call check s~text=='Last pick: Crate #3'
s~pick(a,'top',.nil,0,0)
call check s~text==''
s~pick(a,'top',.nil,5,6)
call check s~text=='Last pick: ball'
s~pick(a,'front',.nil,7,8)
call check s~text=='Last pick: Crate'
s~pick(.BrokenAdapter~new,'front',.nil,1,2)
call check s~text=='Pick unavailable'
say checks 'selection checks PASS'
exit 0
check: procedure expose checks
  use strict arg ok
  if \ok then exit 1
  checks+=1
  return
::class AdapterStub
::method pickOwner
  use strict arg view,control,x,y
  if x=0 then return .nil
  owner=.directory~new
  select
    when x=1 then do
      owner['KIND']='crate'
      owner['INDEX']=3
    end
    when x=5 then owner['KIND']='ball'
    otherwise owner['KIND']='crate'
  end
  return owner
::class BrokenAdapter
::method pickOwner
  raise syntax 98.900 array('test failure')
::requires 'CratePickSelection.cls'
