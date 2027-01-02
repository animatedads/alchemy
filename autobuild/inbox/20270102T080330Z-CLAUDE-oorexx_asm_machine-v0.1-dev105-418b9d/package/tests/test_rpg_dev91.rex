/* Since dev91: TIME of RPG III and of ILE RPG in fixed form.  The clock is the host's. */
nl="0A"x; passed=0; failed=0
call is "6 digits are the time",run("ibm-rpg",spec("TIME","T",6)),"MESSAGE 90507|"
call is "12 digits have a year of two",run("ibm-rpg",spec("TIME","T",12)),"MESSAGE 90507010227|"
call is "14 digits have a year of four",run("ibm-rpg",spec("TIME","T",14)),"MESSAGE 9050701022027|"
call is "another length is refused",run("ibm-rpg",spec("TIME","T",8)),"NOT_MODELLED"
call is "without a clock it is refused",none("ibm-rpg",spec("TIME","T",6)),"NOT_MODELLED"
call is "a clock that gives no time",bad("ibm-rpg",spec("TIME","T",6)),"BAD_OPERAND"
say passed "passed," failed "failed"; exit failed>0
is: parse arg what,got,want; if got==want then passed=passed+1; else do; failed=failed+1; say "FAILED" what; say "   got " got; say "   want" want; end; return
spec: procedure expose nl
  parse arg op,field,len
  c=copies(" ",80)
  a=c~overlay("C",6)~overlay(op,28)~overlay(field,43)~overlay(right(len,3),49)~overlay("0",52)
  b=c~overlay("C",6)~overlay(field,18)~overlay("DSPLY",28)
  e=c~overlay("C",6)~overlay("SETON",28)~overlay("LR",54)
  return a~strip("T")||nl||b~strip("T")||nl||e~strip("T")||nl
run: return go(arg(1),arg(2),.Fixed~new("20270102090507"))
none: return go(arg(1),arg(2),.nil)
bad: return go(arg(1),arg(2),.Fixed~new("noon"))
::routine go
  use arg chip,source,clock
  nl="0A"x
  signal on syntax name off
  m=.AsmMachines~build(chip,source); m~environment~clock=clock; m~run(60000)
  if m~fault\==.nil then do; return m~fault~code; end
  o=""; do l over m~environment~output~makearray(nl); if l~left(7)=="DSPLY  " then o=o||l~substr(8)~strip||"|"; end; return "MESSAGE" o
off:
  f=faultFrom(condition("O")); return f~code
::class Fixed
::method init
  expose t
  use arg t
::method now
  expose t
  return t
::requires "AsmMachines.cls"
