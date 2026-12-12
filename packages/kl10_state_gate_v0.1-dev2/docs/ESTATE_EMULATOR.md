# Estate emulator qualification profile

This component is **host-neutral native ooRexx**, runnable in an estate MI without Python, root, inbound sockets, LDAP, HTTPS, queue/MU credentials, or fabric effects.

- Required: Linux user-space ooRexx 5.3.0 with `rexx` and `rexxc`, POSIX `mktemp`, `bash`, and a writable temporary directory.
- Installed interpreter verified in development: user-supplied `oorexx-5.3.0-13938.ubuntu2404.x86_64.deb` was extracted in a temporary root, with `LD_LIBRARY_PATH` pointed to its extracted `usr/local/lib`. No system package was installed.
- Run in MI: `./run_tests.sh`, collect console output, `rexx -v`, `sha256sum src/KL10StateGate.cls` and the estate identity/zone.
- Safety: no socket, no subprocess with guest authority, no key material, no filesystem overwrite except isolated synthetic fixtures, and no scheduler/service registration.
- Status: local native validation PASS; estate emulator MI qualification **not performed** until a suitable host launches the same command and supplies a transcript.
- Source authority: this package does not replace the accepted KL10 emulator source or the 512K replay implementation.
