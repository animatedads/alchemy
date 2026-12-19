/* Load matching upstream classes and invoke the original native routine. */
v=DBusVersion()
say 'DBUS_VERSION' v
if pos('library dbusoorexx=',v)=0 | pos('runtime dbus=',v)=0 then exit 1
if \ .DBus~isA(.class) then exit 2
say 'PASS original native library and ooRexx class package'
::requires 'dbus.cls'
