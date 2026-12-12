# Estate emulator qualification boundary (r13938)

The gateway is **portable ooRexx source** executing inside an HTTPS service worker on an MI; it does not start, bind, select a node, create a new queue, or contact RTO2 directly. Connect Selector / service placement own the carrier and delivery choice. The server's TLS handling and Foreign Runtime dependency remain in the established HTTPS package.

## Qualification stages

1. **COMPLETE: interpreter** — `oorexx-5.3.0-13938.ubuntu2404.x86_64.deb`, extracted without installing system-wide, reports ooRexx 5.3.0 r13938.
2. **COMPLETE: class/dispatcher** — isolated HTTPS-shape tests execute the actual dev2 gateway, RPC Service Core dev1 and JSON-RPC Fabric dev3 on r13938; registration and batch/security checks pass.
3. **PENDING: hosted HTTPS runtime** — prepare exact versioned source roots with the platform registry, including HttpsServer v0.4.8+, matching Foreign Runtime, TLS bridge config, private-CA keys and peer credential proof.
4. **PENDING: estate emulator** — deploy on the approved MI in the actual `rexxos_grid_emulator` target and exercise named-service identity, LDAP authorization, remote connection, node loss, replay and changed service placement. No synthetic host-mode test equals this.
5. **PENDING: production** — failover, revocation, certificate generation rollover, bounded POST intake, load tests, health checks, and audited authorization.

`tests/fixtures/https_server.cls` is test-only. Runtime production sources must resolve exactly, **not** via whichever matching source `find` encounters first. The RPC package has no `LD_LIBRARY_PATH` or `REXX_PATH` hardcoded for production and no owned native binaries; the registry/platform deployment must provide them. This package's tests explicitly name versioned RPC dependencies.

No direct socket/Queue Fabric call is added. No non-authorized retry can occur inside gateway dispatch. Do not assert MU–MI communication was exercised merely because an MI worker can import the class.
