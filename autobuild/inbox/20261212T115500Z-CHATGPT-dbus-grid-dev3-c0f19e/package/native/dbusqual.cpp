#include <oorexxapi.h>
RexxRoutine0(CSTRING, dbusQualNativeMarker)
{
    (void)context;
    return "DBUS_NATIVE_ABI_V0_1_OK";
}
RexxRoutineEntry dbusqual_routines[] = {
    REXX_TYPED_ROUTINE(dbusQualNativeMarker, dbusQualNativeMarker),
    REXX_LAST_ROUTINE()
};
RexxPackageEntry DbusQual_package_entry = {
    STANDARD_PACKAGE_HEADER
    REXX_CURRENT_INTERPRETER_VERSION,
    "DbusQualStandalone",
    "0.1.0",
    NULL,
    NULL,
    dbusqual_routines,
    NULL
};
OOREXX_GET_PACKAGE(DbusQual);
