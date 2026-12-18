# Operator Desk dev8 local qualification

Input: dev7 estate r13938 record, SHA-256 aec56ac1934c6ba04e520232d04050785bc68da1ba26234376a15130332e2ee8.
Interpreter: user-supplied ooRexx 5.3.0 r13938 Debian package, SHA-256 5610f2dc6369fb26995668d66d075192b9cde6b0d8f7fff273a4680aecb1ea94.

Command: sh tests/run_native.sh

Result: exit 0. Mailbox, knowledge, sealed native, package reply, sphere index gap, web UI and sealed HTML tests passed. The new package reply test passed 5/5.

Dev8 checks required package reply fields and compares the sealed policy exactly. HTTP unit tests use the isolated test-only HTTP classes. Native HTTPS, authenticated live authorities, estate emulator and site loss remain NOT_RUN. No live operations were authorized.
