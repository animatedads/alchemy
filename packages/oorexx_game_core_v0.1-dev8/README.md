# ooRexx Game Core v0.1-dev6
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

## dev6 — world residency and scripting (2026-12-11)

Architecture: Tom Dyer. Implementation: ChatGPT GPT-6.2.
The previous dev5 source and tests are unchanged. WorldScope.cls extends
GameCore.cls using the existing GameSignal, GameClock and GameScene rather
than a new runtime or language. Seven lifecycle/trigger classes plus
ScopeForecast; independent of rendering and screen visibility.

```rexx
player = .WorldPoint~new(0,0,0)
velocity = .WorldPoint~new(40,0,0)
forecast = .ScopeForecast~new(player,velocity,2)
planner = .ScopePlanner~new(player,4,forecast)
limits = .ScopeRange~new(80,100,250,350)
tower = .WorldScope~new('tower',.WorldPoint~new(1000,0,20),limits,provider)
tower~when('PREPARED',scripts,'PREPARETOWER')
tower~when('ACTIVATED',scripts,'STARTTOWER')
tower~when('DEACTIVATED',scripts,'PAUSETOWER')
planner~add(tower)
scene~add(planner)
```

provider and scripts are game-defined objects, not included in this example;
see scope-test.rex for runnable implementations. The ranges are ordered
activation < deactivation <= preparation < unload. Values share world units
(e.g. metres). The planner owns simulation admission; do not also add the
managed actors directly to the scene. Actual position alone controls activation.
Preparation considers the shortest distance to the predicted straight movement
segment as well as actual position. Forecast is optional. Unload beyond the
outer radius unless forecast still predicts preparation interest. Retained actors
keep identity and state across activation/deactivation; provider owns durable
state restoration after unload. A teleport may enter the activation radius
before preparation completes: no unready instance is published or ticked.

Provider: begin(id) returns a job. job~step returns PENDING, READY or FAILED;
job~instance returns a tick-capable object once READY. job~close cancels and
releases resources, including failed or incomplete jobs. Preparation steps
must be short and nonblocking; actual I/O scheduling belongs to the provider.
Budget limits cooperative steps per tick, not bytes, memory or wall time.
One step per eligible job per tick, nearest actual distance first, stable ID
order for ties. Failed jobs remain FAILED until unloaded; no hot retry loop.
Provider contract violations and exceptions are fail-fast, not silently ignored.

State: DORMANT -> PREPARING -> READY -> ACTIVE -> READY -> DORMANT.
FAILED is an explicit preparation outcome. Lifecycle events: PREPARING,
PREPARED, ACTIVATED, DEACTIVATED, UNLOADED, FAILED. PREPARED is not fired on
suspension. ScopeEvent carries id, phase and instance (nil before successful
preparation and after unload). Bind trusted methods with scope~when(phase,
target,message); existing signal dispatch is synchronous. ScopeBinding checks
method availability and filters phase. DistanceTrigger independently emits
ENTER/EXIT, suitable for alarms, quests and sound, without controlling residency.
Use a single simulation activity; callbacks must not re-enter the planner or
mutate its lifecycle/collection during tick. No arbitrary eval or new DSL.

World scope is not ooRexx lexical scope or a security boundary. planner~lookup
and planner~activeSnapshot expose active objects only; detached collection,
live member identity. Render/collision consumers must use the current active
snapshot, not retained references; lifecycle handlers may see prepared objects.
Objects already held by callers are not revoked by unload. Distances are frozen
per tick, then deactivation/unload, preparation, activation, and active ticking.
All admitted actors are active before simulation ticking begins.

Estate Event Runtime v0.1-dev1 (animatedads/alchemy) uses EventSource~when(filter)
~fire(target,message) with configurable delivery. Scope events deliberately
reuse the existing local GameSignal to preserve standalone/WASM operation;
future optional EventSource adapter should carry detached IDs/phase, not live
objects, and use SYNC for deterministic game actions. Do not turn game events
into RAISE USER exceptions. No external event adapter implemented yet.

Qualification: 42 new native assertions in scope-test.rex (including real
GameScene/GameClock, 3D distance, hysteresis, budget, prediction, cancellation,
failure, scripted lifecycle and active lookup), plus 83 prior assertions.
Limitations: one observer, linear scope scan, point anchors, cooperative
fixture provider only. No actual asset I/O, asynchronous worker, spatial index,
route planner, byte/memory budget, persistence implementation, 3D renderer or
multiplayer qualification. A real world requires chunk bounds, observer
aggregation, spatial lookup, measured lead-time/resource budgets and a
completion queue committed at simulation boundaries. No estate emulator
needed for this standalone qualification.

## dev7: common persistence prototype
Architecture Tom Dyer; implementation ChatGPT GPT-6.2.
`Persistence.cls` adds GameState (stable identity/key scalar records),
GameSaveService (register existing actors; saveState(state,id) and
restoreState(state,id)), GameMemorySaveStore, GameFileSaveStore and
GameAutoSave (simulation tick or explicit checkpoint). File provider takes
an existing directory and uses alternating numbered files with generation
headers, validating complete records before selecting latest. Single writer;
no fsync or checksum guarantee, no transactional restoration, migration,
object factory/reconstruction or relationship resolution yet. Save/load must
be called at a quiescent simulation boundary. Scalars only; game code owns
meaning of IDs. Autosave rotation resets when service is recreated. No
integration into WorldScope or games yet. No estate storage adapter yet.
Run `rexx persistence-test.rex` in a dedicated test directory. Do not use
production save directories for tests.

## dev8 process restart gate
`sh restart-test.sh` writes an elder fixture in one native interpreter process,
then reconstructs a fresh fixture in a second process and verifies visits and
quest completion. This is a persistence service fixture, not Forgotten Realm
integration. POSIX shell gate; Windows/WASM and power-loss durability unqualified.
