/* Persistent source-only witness for the independent union byte oracle.
   Input: MODE TAB hexadecimal source. Output: RETURN/REFUSE TAB result.
   A fresh guest engine is created for every case; no Bench history held. */
signal on notready name done
do forever
  line=.input~lineIn
  if line=="" & .input~state\=="READY" then leave
  parse var line mode "09"x source
  say runOne(mode,x2c(source))
end
done:
exit 0
::routine runOne
  use strict arg mode,source
  e=.CEngine~new
  if mode\=="linux" then do
    opts=.directory~new; opts["MODE"]=mode
    e~dialect=.CDialectAix~new(opts)
  end
  signal on syntax name caught
  result=e~run(source)
  return "RETURN"||"09"x||result
caught:
  return "REFUSE"||"09"x||condition("O")~message
::requires "src/CInterpreter.cls"
::requires "src/CDialectAix.cls"
