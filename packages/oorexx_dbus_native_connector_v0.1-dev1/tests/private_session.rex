/* Run exclusively under dbus-run-session. */
if value('DBUS_SESSION_BUS_ADDRESS',,'ENVIRONMENT')='' then exit 3
bus=.DBus~session
if \bus~query('connected') then exit 4
if \bus~query('authenticated') then exit 5
bus~close
say 'PASS original native session connection, authentication and close'
::requires 'dbus.cls'
