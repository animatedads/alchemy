/* run_many.rex DIR FROM TO - programs through Muse's C++ interpreter, once with run and once with recordSession.
 * Architecture: Tom Dyer.  Code: Claude (Opus 5.6), 24 December 2026.                                    */
parse arg dir first last
do i=first to last
  s=.stream~new(dir"/i."i); s~open("read"); p=s~charin(1,s~chars); s~close
  .output~lineout("R"i once(p,0) "|" once(p,1)); .output~flush
end
exit 0
once: procedure
  use arg p,record
  e=.CppEngine~new; e~stepLimit=100000
  signal on syntax name refused
  if record then do
    r=e~recordSession(p)
    if r["status"]\=="finished" then return "REFUSE x"c2x(r["output"]) "x"c2x(r["sentence"])
    return "RETURN x"c2x(r["output"]) "x"
  end
  v=e~run(p)
  return "RETURN x"c2x(e~output) "x"
  refused:
  m=condition("O")~message
  if m==.nil then m=condition("O")~errortext
  return "REFUSE x x"c2x(m)
::requires "CppInterpreter.cls"
