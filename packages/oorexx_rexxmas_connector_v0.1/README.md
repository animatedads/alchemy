# Rexxmas library connector 0.1

Architecture: Tom Dyer. Implementation: Luna / ChatGPT (GPT-6.2 Sol).
Shared by design across C, C++, Objective-C, not yet integrated into their engines.
Pure ooRexx 5.3.0 r13938, no native loader, external dependency, interpreter-specific
pointer, compiler, OS call or library-specific implementation in the core.
Source file: src/RexxmasConnector.cls. Run `sh run_tests.sh` from package root.

## Interface
- ParamContract(name, kind, options Directory) options keys exact case:
  INT and INT_OUT bits 1..64, signed 0/1; BYTES_IN/BYTES_OUT count OR lengthParam
  (name of an INT parameter), optional exact=1 for fixed-length output; CSTRING_IN
  maxCount (default 1048576), canonical bytes excluding terminating NUL;
  RETURN_ARG argument (name or 1-based ordinal of a pointer parameter).
  VOID return uses empty string. No null/secret/stateful contract supported yet.
- FunctionContract(name, params Array, returns ParamContract, stateful=0).
- LibraryContract(library, contractVersion, headers Directory optional, functions
  Directory optional); addFunction(f). Headers are metadata, not parsed by core.
- Subclass LibraryProvider, init(id,kind,abi), implement invoke(name,values).
  Kind MODELLED, DUMMY, NATIVE, RECORDED; NATIVE is only a label in this package;
  actual native implementation lives in a separate trusted isolated MI module.
  Canonical values: named Directory, normalized decimal INT, binary String
  BYTES_IN, CSTRING_IN no NUL, BYTES_OUT integer capacity, INT_OUT token 1.
  Returns ConnectorResult(returnValue, outputs Directory). Output lengths are
  actual string byte lengths; INT_OUT normalized decimal. RETURN_ARG returns
  the exact contract token; adapter maps it to original guest pointer.
- LibraryConnector(contract,defaultProvider); override(name,provider).
  call(name,values,site Directory including guestAbi). The ordered journal
  records rexxmas.connector.event/1, seq, library, contractVersion, function,
  site, guestAbi, providerId, providerKind, providerAbi, inputs, outputs,
  returnValue, status, diagnostics, writes, redaction, replayable. Entries name,
  kind, count (canonical string length), sha256 (lowercase), data. Binary strings
  are never byte-swapped by the core; typed numeric boundaries are explicit.
  Values and result slots are checked before returning validated result.
- GuestBridge abstract methods guestAbi, bytesIn, bytesOut, intIn, site.
  Adapter MUST check every guest pointer, alignment, lifetime, bounds, taint,
  output overlap, null, capacity and alias rule before call; commit output writes
  only after all results are validated. Pending output requires finishWrites(seq,
  auditIds Array, success=1). No subsequent call until finish. On failure,
  finishWrites(seq, auditIds,0); event nonreplayable. Core cannot prove that guest
  writes happened or roll back partial guest changes; adapter owns atomic commit.
- RecordedProvider(events): exact ordered library/version/function/guest ABI and
  canonical input bytes+digest. Output evidence validated and no live fallback.
  Cursor advances only after core checks the result; failed guest commit is a
  nonreplayable boundary, not a retry of a live call. Use a fresh provider for rewind.
- ConnectorCodec encode/decode reversible single-line ASCII tagged length-prefixed
  hex. freeze/thaw wraps digest and schema; detects accidental corruption, NOT a
  signature or authentication: trust/protect recordings externally. Journal is
  detached from core internal objects. No persistent filesystem access.
- ConnectorHash SHA-256 pure ooRexx; ConnectorInteger encode/decode (value/bytes,
  bits 8/16/32/64, signed 0/1, order BE/LE) handles explicit two's complement.

## Limits and trust
Only stateless contracts. Host-only trusted configuration and providers; no guest
symbol access whatsoever. No HANDLE, floating point, variadic, callbacks, errno,
native pointers, struct layouts, nullable or secrets. Secret-marked contracts
refuse before payload capture. Do not pass secret bytes in unmarked contracts or
site metadata. No per-field security redaction or protected evidence store yet.
Public core does not itself sandbox host providers, enforce native isolation or
authenticate recordings. Inputs/output bytes bounded at 1 MiB; pure Rexx SHA-256
is for correctness/portability, not high-throughput. Decoder limits depth and size.
Core operates synchronously; do not share one connector concurrently across sessions.
Untrusted input is canonicalized by the engine adapter before invoking this API.
C, C++ and ObjC adapter qualification plus actual OpenSSL module are separate
milestones. No vendor ABI or real OpenSSL execution is claimed by the fixture gate.
