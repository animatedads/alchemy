# Native ooRexx D-Bus connector qualification

Architecture: Tom Dyer. Implementation and qualification: ChatGPT.

The unmodified native source and matching class come from the supplied
oorexx-code-0-r14135-sandbox-rony-dbus-dbusoorexx.zip, SHA-256
2b4d54942f94720a715a96d05a342cc1666db3bac4a693e389cd4ac9b8aec70e.
The source headers identify native version 200.20150418 and class version
200.20150421. The archive revision describes the supplied tree, not a newer
native implementation version. Apache 2.0 notices are retained.

Build with ooRexx 5.3 headers, C++ compiler, pkg-config and libdbus-1
development headers. Run sh build.sh, sh tests/run.sh load,
sh tests/run.sh session and sh tests/run_grid.sh. Grid requires the estate
repository root and Grid emulator dev18. Session testing creates a disposable
bus and never requests the system bus.

Local exploratory build used supplied ooRexx r13938, libdbus runtime 1.16.6
and locally generated architecture header from the pinned Distrotech/dbus
1.8.2 public headers. Native load/version passed. This is not evidence of
a build against the estate's system development headers. Local private bus
creation was blocked by sandbox socket permissions. Autobuilder must qualify
the system-header build, private session and actual Grid MI independently.

The native source owns its original threading and callback behaviour.
Signal delivery, marshalling, service callbacks and recovery remain open.
No Alchemy or BSF dependency is introduced into the connector core.
