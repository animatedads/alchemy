/* Package must not need any Alchemy or BSF4ooRexx modules. */
probe = .DBusNativeQualification~new
if probe~coreDependencyPolicy \== 'STANDALONE_NATIVE_CORE' then exit 30
if probe~connectorStatus \== 'NATIVE_DBUS_BINDING_NOT_QUALIFIED' then exit 31
say 'PASS independent package and truthful native connector status'
::requires '../src/DBusNativeQualification.cls'
