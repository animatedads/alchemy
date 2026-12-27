# Codex long-run handoff — Safety29

## Run this exact guest, not a similarly named OS/360 image

Safety29's authority trajectory uses the **Jay Maynard February 2003 turnkey
OS/360 MVT** system supplied as:

- archive: `TURNKEYMVTJAY1(1).zip`
- member: `os360mvt/dasd/mvtres.350`
- extracted file: `MVTRES.350`
- size: `7107490` bytes
- SHA-256: `095b44517a85bfdd65764d22af8378e30c1437cd8539ed582e1eb45fea7c5b49`
- archive MD5: `4546e62e4f77663d29d2c5fd641fb8d1`
- IPL device: X'0350' / 3330-family DASD
- console: X'001F' / 3215

**Do not run `OS360RICK1.zip` for this trajectory. Do not substitute another
OS/360 or MVT variant.** The project has multiple historically distinct OS/360
corpora and their boot paths are not assumed equivalent.

The Safety29 seal re-hashed the member directly from `TURNKEYMVTJAY1(1).zip`
and obtained the SHA-256 and MD5 values above. `run_mvt_long.sh` independently
refuses any media whose SHA-256 differs unless alternate-media mode is explicitly
enabled.

## Suggested preparation

Extract only the pinned member if desired:

```sh
unzip -p 'TURNKEYMVTJAY1(1).zip' os360mvt/dasd/mvtres.350 > MVTRES.350
sha256sum MVTRES.350
# must be:
# 095b44517a85bfdd65764d22af8378e30c1437cd8539ed582e1eb45fea7c5b49
```

Set the same runtime/dependency roots used by qualification, then run:

```sh
./run_mvt_long.sh \
  /absolute/path/to/MVTRES.350 \
  evidence/codex_mvt_long_run.log \
  12h \
  0 \
  100000 \
  1000
```

The fourth argument (`0`) means no guest-tick cap. The `12h` value is merely an
outer host wall-time limit. Increase it if the environment permits.

## What to return

Return the entire `evidence/codex_mvt_long_run.log`, plus the process exit code.
Do not summarize away the final `RING`, `REGS`, `CRS`, `CLOCK`, `OPCODES`,
`STOP`, `NEXT`, or `HOST_SYNTAX` records. If the wrapper ends with RC124/137/143,
that is a host termination, not a guest failure; preserve the last flushed
progress record as the reached point.

The last sealed independent full-MVT frontier before this long run is Safety27
X'8C'/SRDL at IA `0071D0`, ICOUNT `641846`. Safety28 implements that operation
and the following normal X'5D' Divide; Safety29 broadens the control surface.
