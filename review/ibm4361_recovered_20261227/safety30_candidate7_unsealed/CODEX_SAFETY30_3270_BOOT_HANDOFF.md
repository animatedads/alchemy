# Codex handoff — Safety30 candidate3 — Jay MVT connected-3270 boot

Status: **UNSEALED EXPERIMENTAL CANDIDATE**.  Safety29 remains the sealed recovery head.

## Exact guest authority

Run only the Jay Maynard February 2003 OS/360 MVT turnkey used by this project.

- host archive expected: `TURNKEYMVTJAY1(1).zip`
- archive SHA-256: `f2e5a31c26267284c9d77d7b106c7a65d1f2d4f0767d5ca70f99ebff6a350d7d`
- config member: `os360mvt/mvt.cnf`
- config SHA-256: `741c7d19cf29ed2718d8638cf8a77b0c47d7a208a4e08c29b90b0256edb57dc1`
- IPL member: `os360mvt/dasd/mvtres.350`
- MVTRES SHA-256: `095b44517a85bfdd65764d22af8378e30c1437cd8539ed582e1eb45fea7c5b49`
- boot-procedure member: `os360mvt/html/iplmvt.html`
- boot-procedure SHA-256: `14a387fd29ddcfd00d37740f54455319e6a5a9a879253dead7f86b362859b240`
- IPL address: X'0350'

Do **not** substitute OS360RICK1, TK5, or another MVT/MVS image.

## Why candidate3 exists

The exact turnkey boot instructions say that after `ipl 350`, the first MVT
startup messages (`IEA218I` and `IEA101A`) are displayed on the **3270
console**.  Safety29 attached only the 3215 at X'001F'; its long run therefore
proved CPU liveness but did not reproduce Jay's operator environment.

Candidate3 adds:

- connected local non-SNA IBM 3270 at X'00C0';
- IBM 1403 output printers at X'000E' and X'001E';
- the exact seven supplied 3330 DASD packs;
- the existing 3215 at X'001F'.

The 3270 transport is emulator-local.  It is not a TN3270 server.  Guest CCWs
and data streams remain real channel/device operations.

The boot probe watches byte-exact 3270 output.  It supplies ENTER only after:

1. the guest itself has emitted EBCDIC `IEA101A`; and
2. the 3270 has a genuine Read Buffer/Read Modified CCW pending.

No guest memory is patched to advance boot.

## Run

Set the same external dependency roots used for Safety29, then:

```sh
export REXX=/path/to/oorexx-5.3.0-r13196/rexx
export ALCHEMY_OBJECTS_ROOT=/path/to/alchemy_objects_v0.8
export OOREXX_CRYPTO_ROOT=/path/to/oorexx_crypto_v0.8.3
export MSQLSHIM_ROOT=/path/to/msqlshim_v0.21.2

./run_mvt_3270_boot.sh \
  /absolute/path/to/TURNKEYMVTJAY1\(1\).zip \
  evidence/codex_safety30_3270_boot.log \
  12h \
  0 \
  25000
```

`MAX_TICKS=0` is unlimited.  The 12-hour value is only an outer host limit and
may be increased.  A host timeout/TERM is evidence termination, not a guest
architectural failure.

## Evidence to return

Return the complete log and especially any records beginning:

- `3270_OUT`
- `1403_001E_OUT`
- `1403_000E_OUT`
- `MILESTONE`
- `OPERATOR ENTER`
- `PROGRESS`
- `END`

Do not terminate merely because execution revisits an address.  If the old
Safety29 periodic IA family reappears, let the probe run long enough to prove
whether connected 00C0 changes it.
