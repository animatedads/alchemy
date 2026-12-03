# Failure-path qualification matrix
Architecture: Tom Dyer. Code/qualification: ChatGPT.
Cross-reference: Claude's Colab dev3 matrix, REQ-00007755.

| Scenario | HF evidence (all non-hardware) |
|---|---|
| 1. Successful operation | Managed fixture commits typed result and local receipt; actual native HTTPS/Gradio/bridge stand-in has correct result and matching event ID. Live HF account/actual GPU not tested. |
| 2. Non-square negative values | Both managed fixture and real local HTTPS/bridge match signed 2x3 by 3x2 oracle 4 -5 -4 5. |
| 3. Remote accelerator absent | Real local Gradio callback exercises actual Rexx bridge with simulated CUDA unavailable; explicit failed result and completed event, no success. |
| 4. Vendor allocation refusal | N/A as a named VM allocation. Pre-effect quota/eligibility refusals and remote completed failure tested; actual HF scheduling refusal has not been observed. |
| 5. Release does not take | N/A as named VM unassign. Actual local SSE error records possible dispatch and event ID without remote.terminal; repeats cannot redispatch. Managed kill/timeout leaves UNCERTAIN and reservation held. |
| 6. Quota | Native HF quota parser/client-contract fixtures; managed provider empty, paid, unknown balances fail closed. Real authenticated endpoint not queried. |
| 7. Refuse before dispatch | Managed precision/model, insufficient/paid/unknown quota refuse with no dispatch marker; live configuration requires exclusive account authority. |
| 8. Exact ID | Same ID reattaches; different task same ID raises; committed tamper refuses reattach. |
| 9. Remote library error | Actual local SSE error leaves uncertain/no retry; managed remote confirmed failure releases local reservation. These are different, not equivalent outcomes. |
| 10. Values/bytes disagree | Managed worker refuses remote mismatch; subsequent committed bytes tamper fails verification. |
| 11. Failure before recording endpoint | No endpoint allocation authority. Production adapter persists possible dispatch before POST; a lost response cannot be treated as no effect. Existing lost simulation and actual SSE error cover uncertainty, not live HF submission ambiguity. |
| 12. Worker killed | Kill only verified test worker after possible dispatch; UNCERTAIN and reservation retained. No assertion of remote completion. |
| 13. Cancellation | Pre-effect cancellation confirmed by worker and real local adapter; post-effect cancellation requests only, reservation held until actual terminal observation in fixture. |
| Unexpected worker condition | Native worker signal path covered through fixture remote failure and malformed output; independent hard process kill covered. Live remote release cannot be inferred. |

No GPU time, real credential, real HF quota read or remote deployment was used.
The actual HTTPS test runs the production journaled adapter and worker's
operation protocol locally, not the LIVE controller/account endpoint. dev4 independently qualifies the real OpenSSL SHA-256 Foreign Runtime
reference and verifies a 256 KiB canonical binary vector in roughly 4 ms
on this workspace. Both managed processes observed FOREIGN_OPENSSL_SHA256;
native fallback remains correct, with an explicit warning. The local SSE
error is additionally classified POLL REMOTE_ERROR without claiming that
GPU work did not occur. Storage Fabric remains unbound.
