/* Exercise real ooRexx -> native extension -> ooRexx return. */
probe = .DBusNativeQualification~new
version = probe~interpreterVersion
if pos('REXX-ooRexx_5.3.0', version) = 0 then do
  say 'FAIL: interpreter mismatch' version
  exit 20
end
marker = probe~marker
if marker \== 'DBUS_NATIVE_ABI_V0_1_OK' then do
  say 'FAIL: native ABI marker' marker
  exit 21
end
say 'PASS native ABI:' marker
::requires '../src/DBusNativeQualification.cls'
