# Native D-Bus qualification boundary

This dev4 package is a disposable interoperability fixture only. No native
`dbusoorexx` C++ code is replaced, forked, or reimplemented. The existing
`dbusoorexx` + `dbus.cls` interface remains the sole production candidate.

Native routine implementation uses C API functions exported by the installed
`libdbus-1.so.3`, looked up dynamically to allow a source-only test module to
build without distribution-specific libdbus headers. It does not implement
marshalling, sockets, authentication, signals, method registration, or a bus
server. `dbus_bus_get_private(DBUS_BUS_SESSION)` is never a system bus call.
Each private connection is closed and unreferenced after an explicit 1500 ms
method-call timeout. The test does not log message payloads or bus names.
Do not promote its symbols as a production D-Bus API.

Evidence gates:
1. r13938 native ooRexx interpreter executes ABI and standalone fixtures.
2. Private session bus responds to a native libdbus method call.
3. Unreachable bus is rejected.
4. Actual Grid MI invokes that native method call on a disposable bus.
5. Original dbusoorexx source, build, API, signals and callback safety remain
   separate NOT_RUN tasks, pending authoritative source.
