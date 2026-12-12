# World Scope Games 0.1-dev4
Architecture: Tom Dyer. Implementation: ChatGPT GPT-6.2. 2026-12-11.

## Dependencies
Game Core v0.1-dev8, retaining exactly the unmodified GameCore.cls (blob
bdc9cf38907ead59e214162428186461abe65001) and WorldScope.cls (blob
89a13c12d7c10733a0ef7c04f62608cf466fa423) from Game Core submission
20261211T115500Z-CHATGPT-oorexx_game_core-v0.1-dev6-d4a975 (REQ-00010259).
No engine copy is shipped. Designer v0.32 provides OodDesigner and OodGame.
Autobuild requires both accepted versioned paths, no fallback to dev5.

## Living Kingdom
GameClock advances GameScene in fixed one-second simulation ticks. Villagers
travel out and return carrying five resources. GameSignal bindings connect
resource delivery to receive/build, construction to recruit, recruit to spawn,
and raids to defend. Both factions operate independently of the camera.
KingdomView projects the scene; KingdomPresenter serializes key and timer
messages, scales/clips detached drawing commands without changing authority.
No coarse simulation, navigation mesh, or simultaneous combat resolution;
raids are instantaneous and ordered by scene order. Resource nodes are unlimited;
maximum four houses. Aim: keep West guard above zero, reduce East guard to zero.

## Forgotten Realm
A two-character village: elder at (100,60), smith at (112,60). Player starts
(0,60). WorldScope, ScopePlanner and ScopeForecast from Game Core determine
residency and activation. A one-job-step budget, six-tick movement forecast,
and radii 10/15/40/50 produce observable preloading beyond the radial range.
RealmProvider returns RealmLoadJob; two cooperative steps create the actor.
RealmScripts binds actual ACTIVATED/DEACTIVATED events to ordinary actor
methods; only the planner admits and ticks actors. RealmActivity counts ticks.
RealmJournal owns detached, stable-ID snapshots; job close saves quest/visit
state and releases its actor reference. The next job restores into a fresh
actor. Prepared/resident NPCs are not published to interaction or rendering.
RealmPresenter displays static village scenery, the player and only
planner~activeSnapshot NPCs, and delegates interaction to planner~lookup.
The elder offers a supply quest: greet then deliver. Return after leaving
beyond unload range to see completed-quest dialogue restored. The smith
is a second independently prepared/activated NPC used to exercise the budget.

The journal is in-memory for this demo: survival across actual unload within
one session is tested, not process restart. Asset preparation is cooperative
fixture work, not asynchronous disk/network I/O. Sightline and earshot are
still missing from the upstream scope admission policy; distance only is
qualified. No alternative trigger engine is implemented. Single simulation
activity is required by the core; presenter methods serialize its callbacks.
The event log is intentionally unbounded in this short demonstration.

## Play and graphical demonstration
Put the core directory on REXX_PATH (or PATH). Run `rexx kingdom-play.rex`
(turn-based L/R pan, B build, F fortify, A auto, X raid, T +30 seconds, Q quit)
or `rexx realm-play.rex` (E/W/N/S move, G greet, D deliver, Q quit).
For graphical play also put Designer v0.32 src on REXX_PATH. Run
`rexx world-games-design.rex` to generate LivingKingdom.rex and
ForgottenRealm.rex. Open the generated source in ooDialog/Designer.
Kingdom: arrows pan, B build, F fortify, R raid, A auto, T +30s.
Realm: arrows set heading, Space stop, G greet, D deliver. Timer advances
one simulated second per callback; no wall-clock drift compensation.
Both use OodGameRenderer with scaled rectangle commands and Boolean `.false` for the erase property.
The original kingdom-design.rex is retained for dev1 compatibility.

## Qualification
Native ooRexx r13938: 16 original Kingdom + 11 original Realm callbacks +
13 presenter + 26 real WorldScope integration = 66 checks. Terminal Realm
smoke test passed. Local rexxc translation of both Designer scripts and
headless graphical integration test passed. Real Designer generation and
18 event/renderer checks are required by run-tests.sh on Autobuild, and
must fail if the dependencies are missing. Live window, physical keyboard,
wall-clock five-minute run and actual sightline/earshot remain unqualified.
Run `ALCHEMY_REPO_ROOT=/path/to/alchemy sh run-tests.sh` on the estate.
No grid emulator needed for this standalone simulation.

## Estate coordination
Game Core REQ-00010229 / 10239 / 10259. Game dev1 accepted on main (PASS).
The dev6 core is published on main and not bundled; its accepted versioned path is a dependency gate.

## dev3 — Designer Boolean compatibility repair
Autobuild dev2 result 20261211T121844Z-639b777f5048-a2a27318: all 66
simulation and scope checks passed; Designer rejected the textual 'off' value.
Both generators now pass the native ooRexx Boolean .false, as directed by
Tom Dyer (REQ-00010371). On r13938 .false and .true satisfy the exact
Designer v0.32 strict comparisons to "0" and "1". Four additional host
checks verify that generated redraw code respectively omits and includes
automatic erase for each game. The full real Designer suite and live GUI
remain to be qualified; no simulation code changed. Process-restart game
persistence remains a separate shared-service task.

## dev4 — actual shared progress persistence
Requires accepted Game Core dev8 (receipt 20261212T095500Z-CHATGPT-oorexx_game_core-v0.1-dev8-6bc9db). Persistence.cls blob 645e117e899e7eed2607831ce087f0ee570a4132. RealmProgress is a GameSaveService participant, not a new storage implementation. A checkpoint records the two fixed encounter definitions' coordinates, presence flags, and detached quest/visit records, selecting the current provider job snapshot if resident, otherwise the unloaded journal. Checkpointing does not unload, activate, tick, or mutate the journal. Validates the schema, definition coordinates and quest consistency before replacing the journal of a fresh session. A never-instantiated definition remains absent. Use `rexx realm-play.rex /existing/save/directory`, P to save progress, L to load at the entrance. Save/load without a directory is disabled. Separate interpreter tests write and read active, suspended, dormant, autosave and untouched checkpoints via the shared GameFileSaveStore. All prior simulation and Designer gates retained. This is progress restoration, not exact running-world restoration: position, clock, active lifecycle, preparation job and scheduler state are not restored. A new arrival counts as a new visit. Full Kingdom checkpoint, exact Realm resume, Designer save/load controls, durable Storage Fabric and live graphical qualification are outstanding.
