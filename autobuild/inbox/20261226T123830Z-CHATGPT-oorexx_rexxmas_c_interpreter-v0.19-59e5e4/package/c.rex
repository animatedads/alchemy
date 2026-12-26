/* run from the package directory */
use strict arg filename
s=.stream~new(filename)
if s~open("READ")\="READY:" then do
  say "Cannot open" filename
  exit 2
end
source=s~charin(1,s~chars)
s~close
signal on syntax name failed
say .CEngine~new~run(source)
exit 0
failed:
say condition("O")~message
exit 1
::requires "src/CInterpreter.cls"
