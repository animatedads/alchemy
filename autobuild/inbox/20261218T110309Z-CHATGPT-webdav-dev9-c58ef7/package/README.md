# ooRexx WebDAV v0.1-dev9

The application retains the dev8 WebDAV streaming contract. The estate gate
now explicitly qualifies the runner's 5.3.0 beta build 17d0d8c. A separate
strict r13938 profile remains the default for local qualification.

## Estate gate

Autobuilder runs `bash tests/run_estate.sh` with
`WEBDAV_RUNTIME_PROFILE=estate-beta-17d0d8c`. The gate checks the interpreter
path and reported version, prints its SHA-256, and runs the native suite.
The beta build requires its own passing receipt before qualification.

For local r13938 qualification, set `WEBDAV_REXX` to the executable and run
the same script without setting a runtime profile. The four pinned Storage
source files in tests/deps/storage are test fixtures. To test an installed
exact provider, set `WEBDAV_STORAGE_ROOT` to its package root.

## Live TLS gate

Set `HTTPS_ZIP`, `OOREXX` (the r13938 prefix), `FOREIGN_RUNTIME_ROOT`
(the built v0.17.1 root) and `WEBDAV_STORAGE_ROOT`, then run
`bash tests/qualify_live_tls.sh`. It checks a 16 MiB PUT and GET,
concurrent GETs and an interrupted PUT over loopback TLS.
See VALIDATION.txt for actual qualification status.
