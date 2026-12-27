numeric digits 30
service=.LogService~new("s370-safety30-test")
mem=.LogMemoryTarget~new("memory",.Log~INTERNAL)
service~addTarget(mem)
sink=.IBM370LoggingEvidenceSink~new(service,.Log~INFO,.Log~INTERNAL)
rule=.LogRule~new("s370-evidence","s370.emulator",sink~class~id,"recordEvent", -
  .Log~INTERNAL,.Log~INTERNAL,.Log~INFO,.LogConditionAlways~new,.array~of("memory"),.array~of(.Log~BODY))
service~addRule(rule)
m=.IBM4361Machine~new(65536)
m~powerOn
m~setEvidenceSink(sink)
cc=m~channels~testIO(x2d("001F"),m~storage)
call assertEq 3,cc,"TIO CC remains architectural"
call assertEq 1,mem~count,"Logging target receives one event"
logEvent=mem~events[1]
call assertTrue logEvent~isA(.LogEvent),"target object is genuine LogEvent"
call assertEq "s370.emulator",logEvent~component,"Logging component"
payload=logEvent~payload
call assertTrue payload~isA(.Directory),"payload stays structured"
call assertEq "s370.io.attempt",payload["eventType"],"event family"
call assertEq "0x001F",payload["ioAddressHex"],"canonical device address"
call assertEq "s370.evidence/1",payload["schema"],"payload schema"
say "PASS test_safety30_logging_adapter"
exit 0
assertEq: procedure
  use arg expected,actual,label
  if expected \== actual then do; say "FAIL" label "expected="expected "actual="actual; exit 1; end
return
assertTrue: procedure
  use arg value,label
  if \value then do; say "FAIL" label; exit 1; end
return
::requires "IBM4361.cls"
::requires "IBM370LoggingEvidence.cls"
