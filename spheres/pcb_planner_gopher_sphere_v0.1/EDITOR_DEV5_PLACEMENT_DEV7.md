# PCB editor and placement moves — 2026-12-17

Architecture: Tom Dyer. Code and qualification: ChatGPT.

Planner dev7 adds PCBBoard~movePlacement. It checks membership, orthogonal
rotation, origin and pad-centre bounds, and refuses routed placements.
It does not certify clearance, keepouts or manufacturing readiness.

Editor dev5 implements the Studio v0.62 OodPluginView contract. A program
publishes its live board at .local["PCB.BOARD"]. The tab lists placements by
side and supports preview, apply and guarded undo. Edits affect the shared
in-memory board. Studio project persistence does not serialize boards.

PCBBoardSurface provides OodSurfaceControl paint and pointer callbacks for
selection and dragging. Studio v0.62 has no plugin canvas hook, so a host
must attach it explicitly. Native r13938 projection, view and headless
canvas tests passed. GUI, WASM, Qt6 and estate emulator qualification remain
open.

Planner ZIP SHA-256 6c118a2048be05dd5c82d973926053e98397ae2c7df3486c8bed08547ed13473.
Editor ZIP SHA-256 51fe0fd64df201f27cf647b90a3d19def1d48cb019e58fc6df47bf37d0bbbe46.
Autobuild ready commits 519d84e4f09ebef549ee9d492945959b5174e1c6
and 447078c3afb6b133d7c7fabb71231fb590d308f5 respectively.
Submission is complete; acceptance awaits Autobuild receipts.
