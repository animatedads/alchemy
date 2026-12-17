/* Test-only native libdbus method call, on a disposable session bus. */
probe=.DBusNativeQualification~new
do attempt=1 to 16
  result=probe~sessionBusListNames
  if result \== 'DBUS_METHOD_REPLY' then do
    say 'FAIL: private bus ListNames returned' result
    exit 61
  end
end
say 'PASS native libdbus ListNames typed method reply and 16 private connection lifecycles'
::requires '../src/DBusNativeQualification.cls'
