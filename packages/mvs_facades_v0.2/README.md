# MVS modern facades v0.2

Architecture: Tom Dyer. Code: Muse. Clean room shapes only; no IBM code.

MVS 3.8j TK5 thinks it is the 1960s. Modern code thinks it is a cloud
API. Both are right from where they sit; these facades are the
translator that never tells either side. Everything lives offworld on
the host. SQL/DB2/MQ and HFS/USS are separate packages
(mvs_db2, mvs_alchemy_services, mvs_uss_hfs, mvs_json runtime).

## Pieces (`src/Facades.cls`, JSON/XML runtime copied from mvs-json)

1. **z/OSMF-shaped REST gateway** `.RestGateway` — POST
   `/zosmf/restjobs/jobs`, GET job/output, GET/PUT
   `/zosmf/restfiles/ds/{name}`, dataset list by pattern, POST
   `/zosmf/restconsoles/consoles/{name}`. JSON and XML in/out on the
   same runtime, same errors. Bearer token, TLS-required mode,
   link-down = 504 `FACADE-TIMEOUT` named (NAT/VLAN/fibre break).
   Backend seam: `.StubHerculesBackend` behavioural stub;
   `.CardReaderBackend` writes JCL to the Hercules card-reader file
   (000C) for real submission. Subclass the stub to plug own work.
   Also registers `zosmf/*` on the JSON/XML `ServiceRegistry`.
2. **SYSLOG/SMF forwarding** `.SyslogForwarder` — parses WTO, IEF403I/
   IEF404I job start/end, IEF472I ABEND (severity 3), JES2 $HASP into
   structured JSON + RFC5424-shaped syslog, SMF record types named.
   Collector stub; collector down drops are counted, never silent.
3. **TLS front-end model** `.TlsFrontEnd` — stunnel config (992
   tn3270s, 990 ftps), openssl commands, plaintext on 3270/21 refused
   named, expired-cert fault, expiry warning. Model only: terminate
   real TLS with stunnel/openssl in front of Hercules.
4. **Git-to-PDS sync** `.GitPdsSync` — flattens repo paths to
   HLQ.TYPE(MEMBER), member collisions refused named (never
   overwritten), lines over 80 columns refused (never truncated),
   IEBUPDTE deck generated with EBCDIC conversion proof in named
   code page (CP1047 default).
5. **RACF-lite** `.RacfLite` — LDAP/RADIUS directory is truth, RAKF
   ADDUSER/CONNECT/ALTUSER REVOKE/RESUME batch generated diff-only.
   Disable in directory propagates to revoke same sync; revoked
   logon refused ICH408I-shaped.
6. **Cron/scheduler** `.Scheduler` — interval jobs, MAXCC
   dependencies (downstream SKIPPED named), retries, cross-OS
   trigger stub (OS4LINE) on success.

## Run

    rexx tests/run_tests.rex    # 38 checks
    rexx demo/demo_facades.rex  # PowerShell-shaped REST submit, NAT break, syslog

## Limits

In-process model, logical ticks, stub backend job execution is
deterministic simulation (MAXCC/ABEND from JCL markers), no real HTTP
socket listener (gateway handle() is the seam), TLS is config/model
not a terminator, RAKF batch generated not applied to live TK5,
scheduler cross-OS trigger is a stub list. Named refusals throughout.

## Update 6: mvsMF and S/370 backend (Claude)
Update 6 has mvsMF z/OSMF-compatible REST behind HTTPD 4.5.1:8080.
.S370Backend subclass seam: ooRexx S/370 machine object, deck EBCDIC
80-byte cards to 000C, console 0009 say/listener line, printer 000E file;
mvsmfUrl proxy seam. Stub fallback named when no machine supplied.
Requires plain names, src on REXX_PATH.
