/* custom_injector.rex - a provided fault injector class, instead of
 * a declarative plan.  The manager is constructed with the class;
 * decide(event) is ordinary ooRexx and can inspect the payload.
 * This one refuses any write containing SECRET, and makes every
 * host command fail on its second use.
 *
 * Run from this directory:  rexx custom_injector.rex
 */
signal on syntax name blewUp
call writeFile "input.txt", "nothing to see here" || "0a"x
call writeFile "secret.txt", "the SECRET plans" || "0a"x

mgr = .FaultSecurityManager~new(.SecretGuard)
runner = .FaultRunner~new(mgr)
say "=== ordinary file ==="
rc = runner~runFile("transform_file.rex", "input.txt output.txt")
say "rc="rc "injected="mgr~injectedCount
say "=== secret file ==="
mgr~reset
rc = runner~runFile("transform_file.rex", "secret.txt output.txt")
say "rc="rc "injected="mgr~injectedCount
say "output.txt: ["readFile("output.txt")"]"
exit 0

blewUp:
  say "SYNTAX:" condition("O")~message
  exit 1

::class SecretGuard subclass FaultInjector
::method decide
  use arg event
  if event~kind = "stream.write", \event~data~isNil, ,
     event~data~pos("SECRET") > 0 then do
    say "(injector: refusing a write containing SECRET to" ,
        event~target")"
    return .Fault~diskFull
  end
  if event~kind = "command", event~occurrence = 2 then ,
    return .Fault~commandFailure(28)
  return .nil

::routine writeFile
  use arg name, data
  s = .stream~new(name)
  s~open("write replace")
  s~charout(data)
  s~close
::routine readFile
  use arg name
  s = .stream~new(name)
  if s~query("exists") = "" then return ""
  s~open("read")
  data = s~charin(1, s~chars)
  s~close
  return data
::requires "../faultinject.cls"
