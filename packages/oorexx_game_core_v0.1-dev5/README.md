# ooRexx Game Core v0.1-dev3
Architecture: Tom Dyer. Implementation: ChatGPT (GPT-6.2). 2026-12-10.

Standalone platformer core: 20 small collaborating classes. GameCore.cls and
Platform.cls are retained from dev2. Input.cls adds PlatformInput (held keys,
consumable jump edge, focus-loss reset), PlatformController (input to actor
velocity and jump), and PlatformFrame (advance fixed ticks, follow camera,
return drawing commands). Register the controller before PlatformBody in the
actor. Use one simulation thread; call press/release/clear on that thread.
Use LEFT, RIGHT, JUMP semantic keys, independent of native key codes. Press
and release are distinct; repeated press does not generate another jump.
A jump requested in midair is consumed, not buffered until landing.

Drawing contract: PlatformFrame~commands and PlatformView~commands return an
Array of Arrays [appearance, screenX, screenY, width, height], in pixels from
top left, positive Y down. Appearance names ground, brick, reward, spent,
player; renderer rounds fractional coordinates. At a 20Hz render timer, advance
three 1/60-second simulation ticks (not variable elapsed time). The caller owns
real-time scheduling and must handle timing drift; this is not a 60 FPS claim.

Run with native ooRexx from this directory: rexx test.rex; rexx demo.rex;
rexx platform-test.rex; rexx input-test.rex. All four are required for acceptance.
Local qualification on ooRexx 5.3.0 r13938: 37 checks/scenarios passed. Autobuild
qualification is separate. The installed build-host r13762 remains untested.

Limitations: no native graphical surface, asset sprites, live keyboard adapter,
audio, multiplayer, full designer integration, initial-overlap correction, or
moving platforms. Equal-distance simultaneous collision contacts choose the first
tile. Reward blocks emit once but do not spawn collectible objects. Physics and
rendering are separate. Local GameSignal is inherited; future estate event adapter
should use oorexx_event_runtime and oorexx_socket_event_runtime_adapter rather
than duplicate distributed event infrastructure. TCP/IP first, XTP optional;
WASM has no native rxsock. No grid dependency for standalone simulation.

Estate coordination: lane oorexx-game-development; REQ-00009835 identifies
existing event/runtime and designer components; REQ-00009847 communicates the
renderer contract to the designer owner. Grid emulator dev8 is relevant when
hosting multiplayer services, not standalone physics. No code from other lanes
modified. No external game assets included.

## dev4 — visual composition
Architecture: Tom Dyer. Implementation: ChatGPT GPT-6.2.
`Visual.cls` requires `Input.cls`. Existing classes and their APIs remain unchanged.
`SpriteFrame(asset,duration)` names a renderer-resolved asset and a positive integer duration in simulation ticks. `SpriteAnimation(frames)` loops the supplied frames; `SpriteVisual(bounds,animation)` exposes appearance and tick. Register the visual as an actor component to advance it. `SceneLayer(factor)` holds visual objects and applies horizontal camera parallax; zero is screen-fixed, one is world-fixed. `LayeredView` extends `PlatformView`, adding behind/ahead layers in insertion order. Pass it instead of PlatformView to PlatformFrame. Commands retain the five-field array contract. The renderer must resolve asset IDs to imagery; no bitmap loader, graphical presentation or double buffer is implemented here. Existing designer remains compatible but new asset IDs require renderer support. Animation tick counts are not wall-clock seconds. No collectible spawning or multiplayer changes in this increment.

## dev5 — shared gameplay capabilities and Crate Crasher refactor, stage 1
Original Crate Crasher game design and code: MuSE (Meta Muse). Estate architecture: Tom Dyer. Refactor: ChatGPT GPT-6.2.
`Gameplay.cls` adds GameHealth(positive integer hits), with `damaged` and `destroyed` GameSignal events; `GameScore` with `add(amount)` and read-only `points`; `GameLives(count)` with saturating `lose` and read-only `remaining`; and `GameScoreAward(score,amount)` with `award(event)` for event subscriptions. No game-specific logic in these classes.
`CrateCrasher.cls` is a stage-1 refactor of the supplied MuSE engine. `CrasherCrate(x,y,kind,score)` owns a health object and subscribes event-driven awards. `brickAt(n)` returns a detached snapshot. The engine delegates score and lives, and exposes `commands` as five-field arrays `[appearance,x,y,width,height]` in pixels; appearance IDs background, steel, steel-cracked, normal, paddle, ball, bonus. The old `draw(dc,area)` method is deliberately removed: a renderer adapter must replace the call in MuSE's design before graphical execution. Platformer files are unchanged. Original MuSE regression test is copied without modification. No game assets included.
Stage 1 intentionally preserves the original movement, collision and bonus rules, including their limitations; the engine still coordinates ball and paddle state directly and is not yet a complete decomposition. No swept rebound, multiple bonuses, fixed-speed vector normalization, or GUI test yet. Standalone tests do not require the grid emulator. MuSE original ZIP remains untouched.
