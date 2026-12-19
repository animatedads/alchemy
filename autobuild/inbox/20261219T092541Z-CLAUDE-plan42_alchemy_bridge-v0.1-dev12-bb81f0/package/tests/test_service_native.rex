/* Native ooRexx 5.3 r13938, deterministic: no shell/network and no external service. */
say 'OO_REXX_NATIVE_START'
ct = .TestContainer~new
transport = .TestTransport~new
ct~set('transport.isolated', transport)
service = .AlchemyPlan42Service~new(ct, 'tools/plan42_bridge.py', 'native')
call expect service~version == 'plan42.integration/0.1', 'service version'
call expect service~intentions~items == 5, 'intention count'
call expect service~reload, 'reload'
refused = service~inspect('../../etc/passwd;echo')
call expect refused~at('status') == 'input-refused', 'unsafe path rejected'
call expect transport~calls == 0, 'unsafe path makes no transport call'
transport~answer = '{"ok":true,"operation":"discover","executed":false}'
report = service~discover
call expect report~at('operation') == 'discover', 'discovery JSON decoded'
call expect report~at('executed') == .false, 'discovery reports non-execution'
call expect transport~calls == 1, 'one mocked transport call'
call expect transport~last~command == 'python3', 'bridge command'
call expect transport~last~args[1] == 'tools/plan42_bridge.py', 'bridge path'
call expect transport~last~args[2] == 'discover', 'discovery verb'
transport~answer = '{"ok":true,"operation":"native-plan","executed":false}'
report = service~nativePlan('generated/plan42/a.rex','standalone')
call expect report~at('operation') == 'native-plan', 'native-plan decodes'
call expect transport~last~args[2] == 'native-plan', 'native-plan verb'
call expect transport~last~args[3] == '--source', 'source option'
call expect transport~last~args[5] == '--mode', 'mode option'
refused = service~compile('tools/test.json', 'oorexx', 'generated/plan42/a.rex;touch')
call expect refused~at('status') == 'input-refused', 'unsafe compile refused'
call expect transport~calls == 2, 'unsafe compile makes no transport call'
transport~answer = '{this is not JSON'
bad = service~discover
call expect bad~at('status') == 'input-refused', 'invalid bridge response is refused'
call expect transport~calls == 3, 'invalid reply was not retried'
say 'PASS native Plan42 facade and safe invocations'
exit 0
expect: procedure
 use arg truth, desc
 if \truth then do
   say 'FAIL:' desc
   exit 1
 end
 return
::class TestContainer public
::method init
 expose entries
 entries = .directory~new
::method set
 expose entries
 use arg key, value
 entries~put(value, key)
::method get
 expose entries
 use arg key
 return entries~at(key)
::class TestTransport subclass ExternalTransport public
::attribute calls
::attribute last
::attribute answer
::method init
 self~calls = 0
 self~answer = '{"ok":true}'
::method execute
 use arg call
 self~calls = self~calls + 1
 self~last = call
 r = .ExternalResult~new
 r~stdout = self~answer
 return r
::requires 'external/ExternalCall.cls'
::requires 'plan42/AlchemyPlan42Service.cls'
