/* Negative: explicit unreachable bus MUST NOT report a method reply. */
probe=.DBusNativeQualification~new
result=probe~sessionBusListNames
if result == 'DBUS_METHOD_REPLY' then do
  say 'FAIL: invalid session bus address unexpectedly succeeded'
  exit 62
end
if result \== 'SESSION_BUS_UNAVAILABLE' then do
  say 'FAIL: unexpected negative result' result
  exit 63
end
say 'PASS unavailable private bus refused without method reply'
::requires '../src/DBusNativeQualification.cls'
