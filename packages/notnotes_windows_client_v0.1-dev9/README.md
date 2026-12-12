# notnotes_windows_client v0.1-dev9 — shared renderer alignment

This package is based on Wire UI Windows v0.1-dev9 and includes the source of Mini NotNotes v0.1-dev13 and Initech Helpdesk v0.1-dev3 for the next integration phase.

**Not a finished NotNotes Windows client yet.** The Win32 smoke shell still uses the qualification bootstrap; the live intention service is not yet connected. Read `docs/NOTNOTES_WINDOWS_DESIGN.md` for the intended interface, precise boundaries, and Windows acceptance gates.

Build with `scripts/build-windows.ps1` and stage with `scripts/stage-app.ps1`, supplying a compatible Windows ooRexx SDK/runtime. No actual Windows execution has been performed in this environment.

## dev2 Windows intention smoke test

Set `NOTNOTES_DATA_ROOT` to a persistent writable directory before launching. Enter `get me a report on my TPS reports` in the text field and select **Ask NotNotes**. The response should be projected into the status label. Try `END SESSION` and relaunch to inspect persisted TPS evidence. No Windows runtime qualification has yet been performed.

## dev3 integration / qualification boundary

Rebased the Initech helpdesk classes to dev5 (instrumentation intention discovery), replaced the Win32 HWND text-field read in the host with renderer ABI 5 semantic `read_property`, fixed a UTF-8 conversion buffer overrun, and encoded snapshot newlines with ooRexx `x2c("0A")`. Native Win64 execution remains unverified. The dev5 helpdesk dependency set is included as source for Windows qualification; its Windows platform behavior and full dependency closure are not yet proven. Do not treat static pytest as live acceptance.

## dev4: pre-Windows smoke hardening

Fixes invalid NUL byte in renderer source, malformed Rexx newline expressions, stale revision application order, build-time SDK root forwarding, and executable-relative staging. Synthetic MailReader rows are no longer presented as NotNotes documents. See `docs/WINDOWS_FIRST_RUN.md` for Windows acceptance. Not a live-qualified Win64 build.

## dev5: reconciliation and first-run blocker repairs

Library review (22 October) identifies newer NotNotes v0.4 transport/version work,
the NotNotes v0.6.1 paper/corpus work, and a separate Java/Swing client stream.
These are **not** evidence that the Windows client is already integrated with
those revisions. The Windows host continues using its included helpdesk source.

This increment fixes the malformed literal CR/LF replacements in the ooRexx
bootstrap and the F5 reprojection lifecycle: a deliberate native projection
destruction must not leave a WM_QUIT queued for the next projection. F5 is now
caught in the message loop even while a child input control has focus.

Open integration: real NotNotes bounded document list; selected document details;
full intention/transport negotiation against latest authority; Win64 runtime tests.

## dev6: Windows event lifetime and sphere

See `docs/WINDOWS_SPHERE.md`. Fix failed event posts and abandoned reprojection queue allocations. No Win64 execution is claimed.

## dev7 — F5 thread-queue ownership

Fix pending-event draining to use the thread queue rather than an HWND filter; add a pre-apply guard against CR/LF in semantic property values. Source tests only, not Win64 qualification.

# December 7 2026 — revision-bound native projection
- Shared ABI 6 is identical in the standalone renderer and NotNotes client. A native event owns its event-time renderedRevision, stable row identity and optional definition-bound input before enqueue. The renderer has no application or permission authority.
- The projection boundary parses and validates the complete local snapshot or delta before property mutation. Deltas must advance exactly one revision. A malformed response or partially applied native change fences all input and discards/rebuilds the native projection from an authoritative resident snapshot without replaying an action. The watermark survives F5.
- Bounded range responses are correlated to exact list, requested start, revision and authoritative total; the exact row count, ordinal sequence and unique stable IDs are checked before native writes. Hex row fields carry identities containing delimiters without rewriting them.
- The Windows SDK host uses EXTERNAL_CALL_PATH; staging puts runtime DLLs alongside the executable to satisfy Windows import resolution. Corrected ooRexx Directory context and sendWith argument array; explicit binary LF.
- NotNotes retains its existing local Helpdesk source as a smoke application. The 47 existing flattened ::requires references are reconciled to the exact included file basenames, not newer unrelated dependencies. Removed a binding to the absent qualification-only class. The local TPS instrumentation response has been executed against an isolated temporary data root; no fabricated collection rows.
## Qualification, 2026-12-07
Linux x86_64: portable C++17 projection suite PASS, including UBSan run; ooRexx 5.3.0 r13196 resident actual CallProgram smoke PASS and Rexx script tests PASS for both. Standalone: 26 source checks PASS. NotNotes: 35 source checks PASS, 5 explicitly superseded fixture checks skipped.
The Win32 source is not compiled/executed here (no Windows SDK/toolchain). This is not a canonical cross-renderer transcript PASS. It is a tested local embedded bridge candidate. Exact definition/content address, published ResourceRef resolution, opaque workspaceContext, positive-list observation, committed-definition deauthorisation, remote Wire/Queue Fabric ordering and native Win64 behavior are still unqualified. No LDAP, HTTPS or production NotNotes connection is claimed. Do not deploy this legacy local service shell as an estate authentication or business authority.

## Dev9 — 12 December 2026
Rebased the native presentation and projection layer to the exact accepted Wire UI Windows dev14 source, including ordered responsive layout, strict UTF-8 validation, bounded row projection and the shared portable regression suites. The ABI stays at 6. The private runtime stage retains an explicit SHA-256 lock of 12 shared files and the receiver checks every byte against the accepted package and its PASS receipt. NotNotes's own host still uses the embedded local intention bootstrap, not the estate remote application path; it now validates definition UTF-8 as well. Existing resident TPS smoke test is retained and extended with rejected detail, empty collection and byte-identical resnapshot checks. No new business or authentication authority; no production data access, live XTP, native Windows or full conformance claim. This is a source-aligned candidate, not a new qualification result until the receiver reports.
