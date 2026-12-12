/* Architecture Tom Dyer; implementation ChatGPT. Resident task journal.
   Internal trusted service: principal and task coordinates originate in the
   authenticated application, not in raw browser requests. No recovery code. */
::class DiplomacyMiTasks public
::method init
  expose state
  state='0'
::attribute state
::method effects
  use strict arg request
  return 'NONE'
::method handle
  expose state
  use strict arg request,world
  parse var request verb game task owner payload
  if \self~token(game,40) | \self~token(task,40) | \self~token(owner,80) then return 'DENIED'
  name='task.'||game||'.'||task
  old=world~read(name)
  if verb=='OPEN' then do
    if payload\=='' then return 'DENIED'
    if old\=='' then return 'EXISTS'
    world~write(name,owner||'|OPEN|')
    state=state+1
    return 'OPEN'
  end
  if old=='' then return 'DENIED'
  parse var old actual '|' status '|' sealed
  if actual\==owner then return 'DENIED'
  select
    when verb=='SUBMIT' then do
      if payload~length>131072 | payload~length//2\=0 then return 'INVALID'
      if payload\=='' then if payload~verify('0123456789ABCDEF')\=0 then return 'INVALID'
      if status=='SEALED' then do
        if sealed==payload then return 'SUBMITTED'
        return 'CLOSED'
      end
      if status\=='OPEN' then return 'CLOSED'
      world~write(name,owner||'|SEALED|'||payload)
      state=state+1
      return 'SUBMITTED'
    end
    when verb=='READ' then do
      if payload\=='' then return 'DENIED'
      return status||'|'||sealed
    end
    otherwise return 'DENIED'
  end
::method token private
  use strict arg value,limit
  return value~length>0 & value~length<=limit & value~verify('ABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789_-')=0
