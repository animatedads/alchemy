/* ABI / private-bus qualification only. Not the dbusoorexx binding.
 * Loads the *system* libdbus native API; does not implement D-Bus framing.
 * No bus policy change, no system-bus access, no permanent connection.
 */
#include <oorexxapi.h>
#include <dlfcn.h>
#include <cstring>

namespace {
struct DBusConnection;
struct DBusMessage;
using InitThreads = int (*)();
using GetPrivate = DBusConnection *(*)(int, void *);
using NewCall = DBusMessage *(*)(const char *, const char *, const char *, const char *);
using SendBlocking = DBusMessage *(*)(DBusConnection *, DBusMessage *, int, void *);
using GetType = int (*)(DBusMessage *);
using GetSignature = const char *(*)(DBusMessage *);
using MsgUnref = void (*)(DBusMessage *);
using ConnClose = void (*)(DBusConnection *);
using ConnUnref = void (*)(DBusConnection *);

struct LibDBus {
    void *handle{nullptr};
    InitThreads threads{nullptr};
    GetPrivate getPrivate{nullptr};
    NewCall newCall{nullptr};
    SendBlocking send{nullptr};
    GetType type{nullptr};
    GetSignature signature{nullptr};
    MsgUnref msgUnref{nullptr};
    ConnClose close{nullptr};
    ConnUnref connUnref{nullptr};
    LibDBus() {
        handle = dlopen("libdbus-1.so.3", RTLD_NOW | RTLD_LOCAL);
        if (!handle) return;
        threads = reinterpret_cast<InitThreads>(dlsym(handle, "dbus_threads_init_default"));
        getPrivate = reinterpret_cast<GetPrivate>(dlsym(handle, "dbus_bus_get_private"));
        newCall = reinterpret_cast<NewCall>(dlsym(handle, "dbus_message_new_method_call"));
        send = reinterpret_cast<SendBlocking>(dlsym(handle, "dbus_connection_send_with_reply_and_block"));
        type = reinterpret_cast<GetType>(dlsym(handle, "dbus_message_get_type"));
        signature = reinterpret_cast<GetSignature>(dlsym(handle, "dbus_message_get_signature"));
        msgUnref = reinterpret_cast<MsgUnref>(dlsym(handle, "dbus_message_unref"));
        close = reinterpret_cast<ConnClose>(dlsym(handle, "dbus_connection_close"));
        connUnref = reinterpret_cast<ConnUnref>(dlsym(handle, "dbus_connection_unref"));
    }
    ~LibDBus() { if (handle) dlclose(handle); }
    bool complete() const {
        return threads && getPrivate && newCall && send && type && signature && msgUnref && close && connUnref;
    }
};
const char *checkListNamesSignature(const char *signature) {
    return signature && std::strcmp(signature, "as") == 0
        ? "DBUS_METHOD_REPLY" : "DBUS_REPLY_SIGNATURE_MISMATCH";
}
}

RexxRoutine1(CSTRING, dbusQualCheckSignature, CSTRING, signature)
{
    (void)context;
    return checkListNamesSignature(signature);
}

RexxRoutine0(CSTRING, dbusQualNativeMarker)
{
    (void)context;
    return "DBUS_NATIVE_ABI_V0_1_OK";
}

RexxRoutine0(CSTRING, dbusQualSessionListNames)
{
    (void)context;
    LibDBus db;
    if (!db.handle) return "NO_LIBDBUS";
    if (!db.complete()) return "LIBDBUS_SYMBOL_MISSING";
    if (!db.threads()) return "LIBDBUS_THREAD_INIT_FAILED";
    // Zero is DBUS_BUS_SESSION. Never ask for DBUS_BUS_SYSTEM.
    DBusConnection *conn = db.getPrivate(0, nullptr);
    if (!conn) return "SESSION_BUS_UNAVAILABLE";
    DBusMessage *request = db.newCall("org.freedesktop.DBus", "/org/freedesktop/DBus",
                                      "org.freedesktop.DBus", "ListNames");
    if (!request) { db.close(conn); db.connUnref(conn); return "REQUEST_ALLOCATION_FAILED"; }
    // A fixed timeout bounds both unavailable peers and slow/hostile bus daemons.
    DBusMessage *reply = db.send(conn, request, 1500, nullptr);
    db.msgUnref(request);
    const char *result = "BUS_REPLY_UNAVAILABLE";
    if (reply) {
        if (db.type(reply) != 2) result = "DBUS_NON_METHOD_REPLY";
        else {
            const char *signature = db.signature(reply);
            // ListNames has an array-of-strings return signature. Never
            // extract or expose bus names in this qualification fixture.
            result = checkListNamesSignature(signature);
        }
        db.msgUnref(reply);
    }
    db.close(conn);
    db.connUnref(conn);
    return result;
}

RexxRoutineEntry dbusqual_routines[] = {
    REXX_TYPED_ROUTINE(dbusQualCheckSignature, dbusQualCheckSignature),
    REXX_TYPED_ROUTINE(dbusQualNativeMarker, dbusQualNativeMarker),
    REXX_TYPED_ROUTINE(dbusQualSessionListNames, dbusQualSessionListNames),
    REXX_LAST_ROUTINE()
};
RexxPackageEntry DbusQual_package_entry = {
    STANDARD_PACKAGE_HEADER
    REXX_CURRENT_INTERPRETER_VERSION,
    "DbusQualStandalone",
    "0.1.5",
    NULL,
    NULL,
    dbusqual_routines,
    NULL
};
OOREXX_GET_PACKAGE(DbusQual);
