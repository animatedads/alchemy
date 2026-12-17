/* Pure signature gate tests. No bus or payload access. */
probe=.DBusNativeQualification~new
if probe~checkListNamesSignature('as') \== 'DBUS_METHOD_REPLY' then exit 71
do signature over .array~of('', 's', 'a{sv}', 'ass')
  if probe~checkListNamesSignature(signature) \== 'DBUS_REPLY_SIGNATURE_MISMATCH' then exit 72
end
say 'PASS exact ListNames reply signature and four rejected signatures'
::requires '../src/DBusNativeQualification.cls'
