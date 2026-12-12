/* Regression for PARSE ARG stringification of a passed GridProxy-like object.
 * USE STRICT ARG must retain an object passed into a dynamic .Routine. */
probe=.ArgSentinel~new
r=.Routine~newFile("tests/process/probe_object.rex")
if r~call("MI-TEST",probe,"work")\==.true then do
  say "NOTNOTES_ROUTINE_OBJECT_TRANSPORT_NATIVE_FAIL"
  exit 1
end
say "NOTNOTES_ROUTINE_OBJECT_TRANSPORT_NATIVE_PASS"
exit 0
::class ArgSentinel public
::method verify
  use strict arg name
  return name=="MI-TEST"
