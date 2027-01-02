/* PlBench.cls - step a PL/I program forward and back.                       */
/* Architecture: Tom Dyer. Code: Claude (Fable 5.2).                          */
/*                                                                            */
/* The engine cannot undo a statement. It does not need to: a run is the same */
/* every time, since the program can reach no clock, file or network of the   */
/* host. So "back one step" is "run again from the start and stop one         */
/* statement sooner". That costs the time of the run so far; it is never      */
/* wrong.                                                                     */
/*                                                                            */
/*   b = .PlBench~new(engine, source, input, args)                            */
/*   r = b~start          stop before the first statement                     */
/*   r = b~step(n)        n statements forward (1 where nothing is given)     */
/*   r = b~back(n)        n statements back                                   */
/*   r = b~goto(n)        stop when n statements are done                     */
/*   r = b~continue       run on to the next breakpoint, stop or the end      */
/* Each answers the result of the engine: outcome PAUSED with why, line,      */
/* frames (procedure, line, vars for each active block) and the output so     */
/* far; or the outcome with which the program ended. b~at is the number of    */
/* statements done, b~finished whether the program has ended.                 */
/*                                                                            */
/* Breakpoints and stops are set on the engine: breakAt(line), stopOnChange   */
/* (name), stopOnCondition(name). They count only in continue.                */
/*                                                                            */
/* A host that is asked for files or programs (fileHost, commander) is asked  */
/* again on every replay. Its close message gets ended = PAUSED: undo there.  */
::options digits 80 novalue error
::requires "PlEngine.cls"

::class PlBench public
::method module_version
  return "0.121"
::method module_lastChanged
  return "2027-01-01"
::attribute engine unguarded
::attribute source unguarded
::attribute input unguarded
::attribute args unguarded
::attribute at unguarded
::attribute finished unguarded
::attribute last unguarded

::method init
  expose engine source input args at finished last
  use arg engine, source, input = "", args = .nil
  at = 0
  finished = .false
  last = .nil

/* run again from the start and stop when n statements are done */
::method goto
  expose engine source input args at finished last
  use arg n
  if n < 0 then n = 0
  engine~pauseAtStep = n + 1
  engine~armAfter = 999999999999
  last = self~again(n + 1, 999999999999)
  engine~pauseAtStep = 0
  engine~armAfter = -1
  at = last["steps"]
  finished = (last["outcome"] \== "PAUSED")
  return last

/* from the start once more: what a host gave is as it was, and a CICS dialogue is counted as one run */
::method again
  expose engine source input args
  use arg stop, arm
  do h over .array~of(engine~sqlHost, engine~cicsHost, engine~dliHost)
    if h \== .nil then if h~hasMethod("restart") then h~restart
  end
  if engine~cicsHost \== .nil then return engine~cicsHost~converse(engine, source, input, stop, arm)
  return engine~run(source, input, args)

::method start
  return self~goto(0)

::method step
  expose at
  use arg n = 1
  return self~goto(at + n)

::method back
  expose at
  use arg n = 1
  return self~goto(at - n)

/* run on from where the program stands to the next breakpoint, stop or the end */
::method continue
  expose engine source input args at finished last
  engine~pauseAtStep = 0
  /* a breakpoint where the program already stands does not stop it again; a bench that */
  /* was never started stands nowhere, and the first statement may have one              */
  engine~armAfter = (last == .nil)~?(-1, at)
  last = self~again(0, engine~armAfter)
  engine~armAfter = -1
  at = last["steps"]
  finished = (last["outcome"] \== "PAUSED")
  return last
