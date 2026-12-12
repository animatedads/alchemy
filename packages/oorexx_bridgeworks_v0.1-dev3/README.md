# Bridgeworks v0.1-dev3 — candidate

Architecture: Tom Dyer. Implementation: ChatGPT GPT-6.2. 2026-12-11.
Lane: bridgeworks-game. A bridge-building puzzle using existing ooRexx libraries.
No copied assets, no independent physics integrator, no browser-only game logic.

## Play
Generate the round-trippable ooDialog program using rexx bridgeworks_design.rex Bridgeworks.rex
with the same REXX_PATH as run_tests.sh; then rexx Bridgeworks.rex in an ooDialog host.
Choose node A and B using the cycling buttons. Add road, steel or aluminium, or remove.
Both road sections are mandatory. Stay within 1000 game credits. Example fills a lower
truss; Clear starts again. Test bridge applies a 120 kg moving load over 4 m at 2 m/s.
Edit again restores the authored design rather than the deformed state. The timer
drives three logical ticks at 60 Hz each callback; Advance manually advances three
more ticks. Actual real-time performance is unmeasured. Colours indicate stress and
fracture; the score line gives cost and peak stress/capacity.

## Estate authority and implementation
- Game Core dev6: GameClock, GamePosition and GameSignal.
- Physics World dev51: MechanicalMaterial, DeformableNode, DeformableLink,
  DeformableBody, DeformableSolver, BrittleFractureLaw and fracture events.
- Materials dev5: CommonMaterials reference density and Young modulus;
  6061-T6 yield stress from catalogue; steel's missing yield strain from
  Physics MechanicalMaterial~mildSteel. Fracture strain and damping are Physics
  development defaults. Failure at elastic limit is a conservative game rule.
- Maths v0.21, Units dev4: vector/dimension authority. Physics runner refers to
  Maths v0.16; this candidate selects latest estate version, compatibility pending.
- ooDialog Designer v0.32: OodDesign and OodGameRenderer commands. DRAWAREA with erase
  off follows Platformer. OodDialog is not needed for headless mechanics.

## Model boundary
Pin-jointed 2D axial members with three deck nodes and two possible truss joints.
The two bank supports are fixed. Member mass is lumped at endpoints plus explicit
50 kg node mass; section area 0.0005 m2. Euler pinned solid circular equivalent
compression limit is an input to Physics' existing fracture law, not an actual
beam bending/buckling solver. The load is a moving nodal force split between the
adjacent road endpoints, not a rigid wheel/contact model. Excess road centre
displacement (45 mm) fails the level. Physics runs 80 explicit substeps per game
tick; stability and performance have not been qualified. No hydraulic joints,
rope, timber, arbitrary placement, multi-level campaign, or true vehicle contact.
Node selection is buttons, not drag-and-drop. Rendering uses small rectangles
along each member and the existing game renderer. The failed configuration is
not an engineering safety assessment.

## Qualification
ALCHEMY_REPO_ROOT=/path/to/estate sh run_tests.sh
Actual ooRexx tests are mandatory; no skipping. This chat has no interpreter
and no direct git network access. Source is submitted using GitHub contents API
with the Autobuild branch/ready marker protocol. No local PASS or acceptance claimed.
The generated GUI still requires native/WASM execution and event concurrency checks.

## dev2
Desktop report: Error 91.999 STATUS and COMMANDS. The generated form previously declared Bridgeworks, shadowing the imported game class. Form name now BridgeworksDialog, while its title and model API remain unchanged. Regression asserts both constructor references and the absence of the conflicting declaration. Native graphical retest required; no GUI PASS claimed. Timer/button redraw concurrency is a separate qualification item.

## dev3 — explicit maths modes
The GUI starts in RXMATH mode; the model API defaults to REFERENCE. Maths mode switches only while BUILD. Both reuse the existing Physics World solver and identical 80-substep integration. A single context is retained per game; gravity, force and node vectors share that context. RXMATH is explicit BINARY64 scalar square roots via the estate MathRxMathProvider; vector arithmetic still uses ooRexx and constructs evidence. This is NOT a fully native or Foreign Runtime batched solver. No silent fallback. test_modes.rex compares sampled positions, stresses, peak utilisation, outcome and timing, and checks unsupported/overload failure; original reference fixtures remain mandatory. Timings reported without assuming speedup. GUI qualification and actual speedup pending.
