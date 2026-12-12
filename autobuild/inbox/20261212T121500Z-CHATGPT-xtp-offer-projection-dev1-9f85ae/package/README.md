# XTP endpoint offer projection v0.1-dev1

Architecture: Tom Dyer. Coding and qualification: ChatGPT, 12 December 2026.

An additive, read-only SocketOfferProvider decorator for the XTP dev38 adapter.
It projects an interactive byte stream only for explicit session-mode addresses
with a non-empty service; message mode remains message-oriented. Multicast
messages retain multicast capability, not an interactive byte stream. Invalid
session/group combinations and absent service names are not offered. It never
infers secure transport from caller metadata. Other transport offers pass
through unchanged. Each observation retains the exact address object and
re-evaluates the delegate on every turn. Existing historical profiles are not
rewritten. Use the dev38 XTP-owned runtime for actual acquisition, never a stale
bundled adapter; this package neither loads nor replaces that runtime.

The contract test is independent of native XTP. Local qualification: nine
assertions on ooRexx 5.3.0 r13938 with the archived Socket Provider dev16 core.
Autobuilder tests against the repository's Socket Provider source. A full
core reconciliation, live dev38 integration and estate emulator run remain
separate acceptance gates. No live or security qualification is claimed here.
