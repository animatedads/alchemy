# Wire UI Windows engineering sphere 0.5

# December 7 2026 — revision-bound native projection
- Shared ABI 6 is identical in the standalone renderer and NotNotes client. A native event owns its event-time renderedRevision, stable row identity and optional definition-bound input before enqueue. The renderer has no application or permission authority.
- The projection boundary parses and validates the complete local snapshot or delta before property mutation. Deltas must advance exactly one revision. A malformed response or partially applied native change fences all input and discards/rebuilds the native projection from an authoritative resident snapshot without replaying an action. The watermark survives F5.
- Bounded range responses are correlated to exact list, requested start, revision and authoritative total; the exact row count, ordinal sequence and unique stable IDs are checked before native writes. Hex row fields carry identities containing delimiters without rewriting them.
- The Windows SDK host uses EXTERNAL_CALL_PATH; staging puts runtime DLLs alongside the executable to satisfy Windows import resolution. Corrected ooRexx Directory context and sendWith argument array; explicit binary LF.
- NotNotes retains its existing local Helpdesk source as a smoke application. The 47 existing flattened ::requires references are reconciled to the exact included file basenames, not newer unrelated dependencies. Removed a binding to the absent qualification-only class. The local TPS instrumentation response has been executed against an isolated temporary data root; no fabricated collection rows.
## Qualification, 2026-12-07
Linux x86_64: portable C++17 projection suite PASS, including UBSan run; ooRexx 5.3.0 r13196 resident actual CallProgram smoke PASS and Rexx script tests PASS for both. Standalone: 26 source checks PASS. NotNotes: 35 source checks PASS, 5 explicitly superseded fixture checks skipped.
The Win32 source is not compiled/executed here (no Windows SDK/toolchain). This is not a canonical cross-renderer transcript PASS. It is a tested local embedded bridge candidate. Exact definition/content address, published ResourceRef resolution, opaque workspaceContext, positive-list observation, committed-definition deauthorisation, remote Wire/Queue Fabric ordering and native Win64 behavior are still unqualified. No LDAP, HTTPS or production NotNotes connection is claimed. Do not deploy this legacy local service shell as an estate authentication or business authority.

## Dev11 update — December 7 2026
The explicit `--estate-qualification` mode uses the actual pinned Server v0.17 objects, not a local replacement protocol. Source, portable projection, legacy resident bootstrap, real server bridge and actual resident CallProgram passed locally. See ref.wire-ui-windows.estate-bridge for bounded definition barrier, opaque workspace action, policy rejection, observation and deauthorisation evidence. Resource bindings are rejected rather than resolved; native Win64, production admission and remote exchange still unqualified. NotNotes dev8 is unchanged.

## Dev12 update
Actual Server v0.17 bounded collection window qualification passes (200,000 total, 100-row demand, 50-row final partial window, stable identity selection, server-owned workspace, reordered window, cold row definition and invalid batch fencing). See ref.wire-ui-windows.collection-window. Portable preflight plus actual embedded CallProgram projection pass; no Win64 or live production admission claim. Resource resolution still fails closed; NotNotes dev8 remains unchanged.

## Dev13 candidate
Published text consumption, strict UTF-8 and complete state preflight; Crypto 0.8.6. Local exhaustive UTF-8 test PASS. Real server and integrated qualification require receiver results; no production or Win64 claim. Earlier 0.3 articles remain historical.

## Dev14 candidate
Dev13 receiver PASS (five tests). Dev14 ordered root-child layout and viewport reflow, literal labels, explicit empty uncached cells. Portable planner locally PASS including UBSan. Native Win64 and receiver qualification remain open.
