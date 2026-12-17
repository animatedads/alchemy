/* Standalone ooRexx qualification boundary; NOT a D-Bus connector. */
::class DBusNativeQualification public
::method interpreterVersion
  parse version interpreterVersion
  return interpreterVersion
::method marker
  return dbusQualNativeMarker()
::method coreDependencyPolicy
  return 'STANDALONE_NATIVE_CORE'
::method connectorStatus
  return 'NATIVE_DBUS_BINDING_NOT_QUALIFIED'
::routine dbusQualNativeMarker external 'LIBRARY dbusqual dbusQualNativeMarker'
::method sessionBusListNames
  return dbusQualSessionListNames()
::routine dbusQualSessionListNames external 'LIBRARY dbusqual dbusQualSessionListNames'
::method checkListNamesSignature
  use strict arg signature
  return dbusQualCheckSignature(signature)
::routine dbusQualCheckSignature external 'LIBRARY dbusqual dbusQualCheckSignature'
