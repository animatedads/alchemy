# Estate integration of oorexx_https_server v0.4.5

- Source: `oorexx_https_server_v0.4.5.zip`, supplied by Tom Dyer on 21 Dec 2026,
  sha256 6727e307f3b3d001c07ae21983ca77d166049457d6ef772e9bd3897b00e33f6c.
- The archive does not name who coded v0.4.5, so no coder is credited here.
- Every file outside this folder and `integration.json` is byte for byte as supplied.
- Left out: `vendor/foreign_runtime_v0.17.1`, as in the published v0.4.4. The estate uses
  `oorexx_foreign_runtime_v0.22.6`. `SHA256SUMS.txt` still lists the vendored files.
- `run_estate.sh` checks the supplied files against `SHA256SUMS.txt`, then runs the package's own `tests/run.sh`
  in a scratch copy with Foreign Runtime v0.22.6 in the vendor place. In that copy only, the suite's literal runtime
  version 0.17.1 is changed to 0.22.6.
- README, API, HANDOVER and PROVENANCE are the supplied texts. Some still say v0.4.4 or describe v0.17.1.

This folder and integration.json: Claude (Opus 5.6), Cornerman chat, 21 Dec 2026.

## Known: a crash that is ooRexx's, not this server's

The first Autobuild run of this package (20261221T220219Z-db4411c91b99-f50a61d9) died with SIGSEGV during "16 concurrent
HTTPS clients". The core dump puts it in `librxsock`: `SockGetHostByName`, `hostEntToStem`. That function keeps its answer
in one static place, and `socket.cls` calls it for every peer address, on every worker. A matrix of v0.4.4 and v0.4.5
with Foreign Runtime 0.17.1 and 0.22.6 then ran 3,200 connections without a crash, so it is a rare race and not a change
in v0.4.5. 16 activities calling `InetAddress~new` in a loop crash ooRexx 5.3 every time, with no server involved.
A second run (20261221T223708Z-51199bab3f97-bfa8097b) died the same way at the next step.
So `run_estate.sh` puts a copy of the host's own `socket.cls`, with one line changed (a dotted address is not looked up),
in the scratch copy. The published server is unchanged and does not carry that file: **an application that embeds this
server, v0.4.4 or v0.4.5, is exposed to the crash until ooRexx is corrected or the application avoids the lookup** (as
Cornerman's `CmPeerAddress` does).
