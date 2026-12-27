# Source provenance

This cut was created against the user-supplied ooRexx/API roll-up on 2026-08-24 and validated with ooRexx 5.3.0 r13196.

## Shared house components — referenced, not carried

Required at validation/runtime by `REXX_PATH`:

- Alchemy Objects v0.8 (`AlchemyObject.cls` and its package-owned dependencies)
- ooRexx Crypto v0.1 (`crypto.cls`)
- msqlshim v0.21a manual hotfix (`MySQLDeflate.cls`; internal directory label may still read v0.22)
- ooRexx Journal Pointed State v0.1 (`JournalPointedState.cls`) for the optional live journal adapter
- ooRexx Logging v0.7 (`LoggingCore.cls`) for Safety30 structured diagnostic evidence; SHA-256 of the supplied API-corpus package: `df271691ec0bb497367feadacf9ee36cb7d2e70d7f2266599360cc89d36ab7cc`

The IBM component ZIP contains no shared library copies. Journal Pointed State is a live in-process dependency only; it is not part of the IBM durable freeze-file format. Logging is likewise an observation adapter dependency only: logger/service/target objects are excluded from architectural state and are not serialized into machine freeze files.

## Architectural/reference sources

- IBM System/370 Principles of Operation, including the IPL implied CCW and command-chaining sequence.
- Hercules Emulator V3.12 User Reference Guide.
- SDL Hercules Hyperion `esa390.h` and related source as an independent implementation oracle.
- CBT Tape OS/360 page describing the February 2003 Rick Fochtman and Jay Maynard MVT distributions.

No Hercules implementation code is copied into the IBM machine implementation. No OS/360/MVT media is embedded in this package.

## Safety11 continuation

Safety11 is derived from the sealed safety10 handover archive.  Permanent source
changes are limited to System/370 AL (`X'5E'`) and the generic object-scope
`removeLiveMethod()` executor seam.  The AL semantics were first proved as a
live method against the exact real-MVT frontier using the sealed safety10 class
path and the supplied `MVTRES.350` image.  Permanent promotion is additionally
qualified by a same-microstate live-candidate -> remove-override -> permanent
class-method equivalence test.

External architectural oracle: Hercules System/370 `add_logical` implementation
and opcode table, used only as independent semantic evidence; no Hercules code
is vendored into this package.

## Safety12 continuation

Safety12 is derived from sealed safety11.  The only permanent instruction
promotion is System/370 X'56' O / Or.  Live semantics were proved first against
the exact real-MVT frontier using the sealed safety11 class path and supplied
MVTRES.350.  Permanent promotion is additionally checked by same-microstate
candidate->remove->permanent equivalence.  Hercules general-instruction source
was used only as an independent semantic oracle; no Hercules code is vendored.

## Safety13 continuation

Safety13 is derived from sealed safety12.  The only permanent instruction
promotion is System/370 X'D4' NC / And Character.  The exact real-MVT path was
proved first as an object-scope live method against the sealed safety12 class
path.  Permanent promotion is independently checked by same-microstate
candidate->remove->permanent equivalence.  The implementation preserves
left-to-right destructive overlap and 24-bit address wrap.  No OP00 is added;
address-zero execution is reserved for program-interruption/control-flow
archaeology.

## Safety18 continuation

Safety18 is derived from sealed safety17. The only permanent semantic promotion
is System/370 primary X'62' into the narrow architectural operation-exception
positive allow-list. The exact real-MVT state was first retried under an
object-scope live classifier with journal rewind; no synthetic OP62 instruction
exists. The supplied `oorexxapis(20260901-105327).zip` was inspected for current
integration context and contains Maths v0.5 / Foreign Runtime v0.22.5, but
Safety18 does not add either as a runtime dependency. They remain prospective
independent precision/proof providers for later hexadecimal-floating-point work.

## Safety25 continuation

Safety25 is derived from sealed Safety24 SHA-256
`c9d9fb68aad6dda41c4347f1e9ab0b3ae14a30030ac491183e0fb16801ffe4c2`.
The only permanent instruction promotion is System/370 X'4B' SH / Subtract
Halfword.  Architectural semantics are grounded in IBM System/370 Principles
of Operation GA22-7000-6 and navigated through assistant-authored `s370mvs`
sphere v0.4-dev1 SHA-256
`3e55bc5497ee6d266aec9e6396ed688d486b3b92e68105b88b7a318e215e113f`.
Exact guest evidence uses the original supplied MVTRES.350 SHA-256
`095b44517a85bfdd65764d22af8378e30c1437cd8539ed582e1eb45fea7c5b49`.
The current API roll-up is `oorexxapis(20260906-192237).zip` SHA-256
`aa1709f24b4a8473fcfb99f36c11c4bb718b9ce0e30d7a4f439d5df8cbdfeafb`.
No historical guest media or external shared-library source is embedded.


## Safety30 candidate4 continuation

Candidate4 is derived from user-supplied Safety30 candidate3 handover SHA-256 `bebaedc055d87b79e72998bcb741dfab00eb19ad1b64491ccd47c46ffcc45603`. The current API roll-up is user-supplied `oorexxapis(20260916-015729).zip`, SHA-256 `bd12388cdb358fd8d318fcdee84f13d6b77eee81e8066b2e209a5ccb37018352`. The current LLM Gopher sphere roll-up supplied alongside it is `sphere(20260916-015726).zip`, SHA-256 `a586d09799437a35432861e5b0548de1ec6e273abc689ac013b50fd8f7165245`.

Historical guest evidence uses user-supplied `TURNKEYMVTJAY1(5).zip`, SHA-256 `f2e5a31c26267284c9d77d7b106c7a65d1f2d4f0767d5ca70f99ebff6a350d7d`. The authoritative IPL member remains `os360mvt/dasd/mvtres.350`, SHA-256 `095b44517a85bfdd65764d22af8378e30c1437cd8539ed582e1eb45fea7c5b49`. All seven Jay DASD images are extracted and SHA-256 pinned by `prepare_jay_mvt_topology.sh`; none is embedded in this package.

Candidate4's Logging integration is observational. `IBM370IO.cls` and `IBM4361.cls` expose diagnostic event sinks that are excluded from architectural/checkpoint state; `IBM370LoggingEvidence.cls` is the external ooRexx Logging v0.7 bridge. No Logging source is vendored. The short A/B qualification demonstrates identical guest IC/IA/PSW and I/O-decision distribution at tick 1001 with and without the new Logging path.
