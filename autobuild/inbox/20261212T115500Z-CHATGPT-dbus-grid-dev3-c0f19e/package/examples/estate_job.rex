/* Estate-emulator MI job entrypoint. No Queue Fabric / Alchemy dependency. */
q = .DBusNativeQualification~new
say 'DBUS-QUAL JOB START'
say 'VERSION' q~interpreterVersion
say 'NATIVE_ABI' q~marker
say 'CONNECTOR_STATUS' q~connectorStatus
if q~marker \== 'DBUS_NATIVE_ABI_V0_1_OK' then exit 42
say 'DBUS-QUAL JOB PASS'
::requires '../src/DBusNativeQualification.cls'
