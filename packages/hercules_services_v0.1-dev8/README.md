# Hercules Services v0.1-dev8

Host-local ooRexx control plane for Hercules plus a generic non-Z machine projection.

Reference deployments:

- **ED209C -> ED209Z**
- **ED209I -> ED209ZZ**

The same package runs on each Hercules host. Production control is deliberately
host-local: local systemd + local resident Hercules Rexx agent. Cross-host
composition happens above Hercules Services through normalized machine views.

Native controls include start/stop/restart, IPL/IPLC, DEVLIST, QD and DEVINIT.
Ordinary Alchemy tasks see POWER, BOOT, BLOCK_STORAGE, REMOVABLE_MEDIA and
CONSOLE rather than CUUs and Hercules command syntax.

`config/ed209zz.properties` contains the ED209I reference naming convention;
its systemd unit and IPL device must be verified on ED209I before live mutation.

## dev3 management compatibility increment

`src/HerculesManagementCompatibility.cls` adds `hercules.management/0.1`:
CPC/partition/profile projections over Hercules Services plus a z/OSMF-style
MVS system/service inventory facade.  The layer uses `oorexx_logging_v0.7` for
structured correlated management evidence.  See
`docs/MANAGEMENT_COMPATIBILITY.md` and `QUAL/DEV3_RESULTS.txt`.

## dev4 — MVS Alchemy live service-status bridge

Dev4 adds `src/HerculesMasServiceBridge.cls`, an observation-only bridge from
MVS Alchemy Services into the z/OSMF-style management service directory.
QUEUE, DB2P, SMTP, IMAP and PATH are refreshed from MAS authority and each
refresh is correlated through ooRexx Logging v0.7.

The exact MAS pre8 archive used for qualification is retained under `reference/`.
See `docs/MAS_SERVICE_BRIDGE.md`.

## dev5 live qualification repair

Dev5 carries the two source repairs found by the ED209C dev3 qualification and
adds `scripts/qualify_ed209c_live.sh`.  That script is the authoritative live
environment acceptance for the Hercules resident-agent path; fake backends and
fixture tests cannot satisfy it.  See `docs/LIVE_ENVIRONMENT_QUALIFICATION.md`.

## dev6 live launch repair

The ED209C dev5 environment run proved that `mvs-tk5/run/hercules.stdin` was not an established live Hercules HMC input path: staging and ooRexx compilation passed, but the `exec ... &&` command never appeared in the Hercules log and the resident agent never created `agent.ready`.

Dev6 removes that assumption. `scripts/qualify_ed209c_live.sh` now uses the Hercules HTTP JSON syslog endpoint (`/cgi-bin/api/v1/syslog?command=...`) to inject observation/control commands through Hercules' own `panel_command()` path. Before launch it captures:

- the actual Hercules process stdin binding;
- `rexx` runtime state;
- `shcmdopt` state;
- `help exec` output;
- the exact resident-agent launch command.

If the resident agent still fails to start it also captures `rexx list` and the live Hercules log tail. Fixture tests still cannot satisfy live acceptance.

## dev7 — live-found resident-agent repairs

The first successful live ED209C/Hercules transaction exposed two defects that
were invisible to fixture qualification. dev7 incorporates the live repairs:

- the Hercules `exec` command passes the request directory without literal
  quote characters in command mode;
- the resident agent calls `AWSCMD(command, 'response', 'SYSTEM')`, passing the
  response stem name as required by Hercules integrated Rexx.

The observed live baseline produced 72 typed devices, device 0480 as tape,
`devlist` rc=0 with 75 Hercules response lines, and a correlated Logging v0.7
`LIVE_DEVLIST COMMIT`. See `QUAL/DEV7_RESULTS.txt` for the distinction between
that repaired staging run and a fresh unchanged-dev7 archive qualification.

## dev8 — estate qualification and observation results

`deviceObservation` retains the DEVLIST result, completion flag and typed
inventory. Callers can distinguish a failed request from a successful empty
inventory. The existing `devices` accessor remains available.

Run `tests/run_qualification.sh` with `rexx` and `rexxc` on PATH, or set
`REXX_BIN` and `REXXC_BIN` explicitly. The runner expands the pinned
reference archives in a private temporary directory and exercises the
management and MAS bridge tests as well as the host-local fixture tests.
Live ED209C qualification remains a separate authorised environment run.

Architecture: Tom Dyer. Coding and update: ChatGPT.
