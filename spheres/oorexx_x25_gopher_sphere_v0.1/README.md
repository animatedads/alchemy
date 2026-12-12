# X.25 / XTP Gateway Gopher Sphere v0.1

**Architecture:** Tom Dyer. **Coding:** ChatGPT (GPT-6). **This sphere written by:** ChatGPT (GPT-6), 2026-10-25.

Canonical architecture lives in `docs/{X25_FAMILY_SPEC,XTP_GATEWAY_SPEC,SEMANTIC_MAPPING,OPEN_QUESTIONS,NOT_CLAIMED}.md`.

Source now admitted for review only: `packages/oorexx_x25_v0.1-dev1/src/{X25Packet,X25VirtualCircuit}.cls`, tested by three real ooRexx scripts and a deterministic runner. That is **not** a whole X.25 implementation.

Read `X25_SPHERE.md` for authority, current qualified boundaries, outstanding dependencies and what to work on next. This sphere documents the source and does not confer live deployment authority.

**27 Oct 2026 update:** `packages/oorexx_x25_v0.1-dev2` supersedes dev1 for the laboratory codec and VC skeleton after Claude's F1–F6 review; see `X25_SPHERE.md` and `docs/QUALIFICATION.md` inside the dev2 package. XTP dev30's `docs/DIAG_REGISTRY.md` is authoritative for gateway refusal VALUE 16–23. No LAPB or live network qualification is claimed.

**29 Oct 2026 dev3:** Read [DEV3_LAPB.md](DEV3_LAPB.md) after the main sphere. `packages/oorexx_x25_v0.1-dev3` adds standalone user-space ooRexx modulo-8 LAPB frame/CRC/bit-stuff model, injected-T1/N2 flow/retransmission states, and six interpreter test suites. No serial, LLC2, XOT-peer, XTP authentication or deployment qualification is inferred. Architecture Tom Dyer; coding and continuation note ChatGPT GPT-6.

**12 Dec 2026 dev4:** Read [DEV4_ESTATE.md](DEV4_ESTATE.md) for the new ooRexx r13938 estate-job contract, local nine-suite evidence, and the exact Autobuilder branch/ready SHA. The **dev4 source is submitted to Autobuilder, not yet accepted or published on main**. A real dev17 emulator residency/failover scenario is a mandatory integration test, NOT_RUN locally without the full estate. No live network or deployment claim.
