# ooRexx WebDAV v0.1-dev8

The WebDAV application retains the dev7 streaming contract. This candidate adds
an estate runner with explicit interpreter selection and a live TLS qualification
harness. HTTPS owns transport, Storage owns publication and byte sources, and
WebDAV owns DAV semantics.

## Native estate gate

Set `WEBDAV_REXX` to the ooRexx 5.3.0 r13938 executable and
`WEBDAV_STORAGE_ROOT` to the Storage dev23-precision2 package root.
Autobuilder can supply the Storage root through `ALCHEMY_REPO_ROOT`.
Run `bash tests/run_estate.sh`. The gate verifies the exact interpreter
revision and four Storage source hashes before running the isolated suite.
The HTTPS and Queue fixtures in this gate do not qualify live services.

## Live TLS gate

Set `HTTPS_ZIP`, `OOREXX` (the r13938 prefix), `FOREIGN_RUNTIME_ROOT`
(the built v0.17.1 root) and `WEBDAV_STORAGE_ROOT`, then run
`bash tests/qualify_live_tls.sh`. The harness verifies the HTTPS archive
and runs its suite, the native WebDAV suite, and a loopback TLS server.
It checks a 16 MiB PUT and GET, concurrent GETs and an interrupted PUT.
The test certificate is explicitly trusted by curl. The fixture creates
temporary files and stops its own server on exit.

See VALIDATION.txt for the gates actually run.
