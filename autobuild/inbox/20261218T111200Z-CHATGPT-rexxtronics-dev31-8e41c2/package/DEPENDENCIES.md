# Dependencies — Rexx-tronics v0.1-dev19

## ooRexx Units v0.1-dev4

Pinned unchanged under `deps/oorexx_units_v0.1-dev4/`. It remains the sole units/dimensions/quantity authority.

Archive SHA-256: `b0916df3d8b68f1681f219e0e8770e490a6f7c00165cc5959b84d14354d4fa46`.

## ooRexx Maths v0.8

Pinned unchanged under `deps/oorexx_maths_v0.8/`. Maths remains the authority for vector, matrix, quaternion and 3-D transform semantics.

Archive SHA-256: `a28fdc39d375b5fa871fd229ee30ddcf2cdc3f2ee0c4e65861ad4907876d0793`.

## ooRexx Physics World v0.1-dev16

Pinned unchanged under `deps/oorexx_physics_world_v0.1-dev16/`. Physics remains the peer authority for mechanics, contact/deformable/fracture topology, acoustics, optics, free-surface fluids, thermal behaviour, reciprocal electromechanics, rotating machinery and modal vibration.

Archive SHA-256: `d6c31e80cb34e1fbfa83c332d14a7fec25d848b2ad2683b892c29bbf56d22a87`.

Physics dev16 itself requires Maths v0.8, Units v0.1-dev4 and RxMath. Rexx-tronics consumes its public domain models; it does not copy their solver laws.

## ooRexx runtime

Qualified with Open Object Rexx 5.3.0 r13196 Internal Test Version from the user-supplied debug package.

## Optional external peer catalogues

These libraries are intentionally **not embedded** in Rexx-tronics. They remain independently versioned peer authorities and are loaded through `REXX_PATH` / integration-test environment variables.

### ooRexx Common Parts v0.1-dev10

User-supplied archive SHA-256: `c40143bbc84fe199d91518396fe44249ea74cb08a102b1943b90581a4f9a3b79`.

Set `OOREXX_PARTS_ROOT` to its package root (the directory containing `src/PartsCatalog.cls`).

The supplied dev10 archive retains several upstream/stale-fixture qualification boundaries observed under ooRexx 5.3.0 r13196 and is not modified by Rexx-tronics:

- `CommonParts~metricBolt` writes to local `g[...]` before `g` is constructed, so the supplied full `standardBenchSet`/full test path aborts there;
- `test_manufacturing_boundary.rex` still expects legacy textual material token `silicon`, while the current definition uses the exact Materials identity;
- `ManufacturedPartProjection.cls` uses `::attribute stateRef get set`, which r13196 rejects as an invalid `::ATTRIBUTE` subkeyword form;
- `test_grok_dev5_extension.rex` still calls `metricBolt` with an older extra argument;
- `CommonPartFamilies~representativeCatalog` currently asks `STEEL-8.8-REFERENCE` for `POISSON_RATIO`, which Materials dev5 does not define.

Rexx-tronics therefore runs only unaffected peer fixtures and its own mixed-catalogue projection tests; it does not patch or silently rewrite the peer package.

### ooRexx Materials v0.1-dev5

User-supplied archive SHA-256: `b8ca79da3bf72785ed0929e5d5f559bd4f3697c32736cdbc7b181f0dd21f37ee`.

Set `OOREXX_MATERIALS_ROOT` to its package root (the directory containing `src/MaterialsCatalog.cls`). The supplied dev5 catalogue contains 34 definitions; its supplied catalogue, engineering-extension, rugby-material and laser-material tests pass unchanged when the shared Units path is present.

### ooRexx Physical Manufacturing v0.1-dev2

User-supplied archive SHA-256: `1af458dd513efbe3dd65d35efc942215a46c9a1e7cd7a59412870acc58104177`.

Set `OOREXX_MANUFACTURING_ROOT` to its package root (the directory containing `rexx/MachineDynamics.cls`).

## Journal Pointed State v0.1 (dev21)

The exact supplied `oorexx_journal_pointed_state_v0.1` tree is pinned under
`deps/` for qualification. `RexxTronicsJournalParticipant` consumes its public
`JournalPointedState` / `StateOfNationController` participant contract. The
runtime root can be overridden with `REXXTRONICS_JPS_ROOT`.

JPS v0.1 is explicitly an in-process history primitive. Rexx-tronics does not
claim that it provides durable process-restart persistence.
