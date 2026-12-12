probe=.DBusNativeQualification~new
result=probe~sessionBusListNames
if result \== 'DBUS_METHOD_REPLY' then do
  say 'FAIL: private bus ListNames returned' result
  exit 61
end
say 'PASS native libdbus ListNames method reply on private session bus'
::requires '../src/DBusNativeQualification.cls'
