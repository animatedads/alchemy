/* switch.rex - interactive CLI. Architecture Tom Dyer, code Muse. */
parse arg startup
sw = .CiscoSwitch~new
if startup \= "" then do
  sw~writeMemory(startup) /* sets file; then reload if existed */
end
sess = .CiscoSession~new(sw)
do forever
  call charout , sess~prompt" "
  line = linein()
  if line = "quit" then leave
  out = sess~exec(line)
  if out \= "" then say out
end
::requires "CiscoSession.cls"
