# World scope games 0.1-dev1 — partial demonstration
Architecture: Tom Dyer. Implementation: ChatGPT GPT-6.2. 2026-12-11.

## Dependencies and status
Game Core v0.1-dev5 from animatedads/alchemy main, GameCore.cls blob
bdc9cf38907ead59e214162428186461abe65001. No engine copy is shipped. Game Core
and ooDialog Designer v0.31 are existing estate facilities. WorldScope could
not be located in dev5 or in the estate catalogue; REQ-00010229 requests the
real package and contracts. Do not regard RealmContent as a scope manager.

## Living Kingdom
GameClock advances GameScene in fixed one-second simulation ticks, which tick
GameActor subclasses and their components using the existing introspection.
Each villager travels out and returns carrying five resources. GameSignal
bindings connect delivery to receive/build, construction to recruit, recruit
to spawn, and raid to defend. Each faction develops autonomously; the player
can change West's policy or issue orders. Both settlements remain simulated
regardless of camera. KingdomView only projects the scene into existing
[appearance,x,y,w,h] pixel commands (180px horizontal viewing window).
No coarse simulation, navigation mesh, or simultaneous combat resolution;
raids are instantaneous and ordered by scene order. Resource nodes are
unlimited. Four houses maximum per settlement. The aim is to keep West's
guard above zero while reducing East's guard to zero.

Native terminal: put the pinned core directory on REXX_PATH (or PATH), then
`rexx kingdom-play.rex`. T advances 30 simulated seconds; this is turn-based.
L/R pan, B build, F fortify, A toggle automatic construction, X raid, Q quit.
Graphical design: put Designer's src on REXX_PATH as well, then
`rexx kingdom-design.rex LivingKingdom.rex`; open the generated program with
Designer/ooDialog. Keep Kingdom.cls and GameCore.cls and OodGame.cls resolvable.
Left/right pans, B builds, F fortifies, R raids, A toggles auto, T advances 30
seconds. Timer advances one simulated second per callback; real elapsed-time
compensation is not implemented. Status sequence is stock, lifetime gathered,
houses, population, guard, raids received, for each faction. Renderer uses
OodGameRenderer, palette and erase-off approach from Designer v0.31. The
source generator syntax was checked with rexxc but the actual generation,
GUI execution and five-minute wall-clock run are unqualified.

## Forgotten Realm (content only)
RealmVillageDefinition carries stable ID and location, and materializes a
RealmVillager from a detached saved-state directory. The actor accepts
activate(reason), suspend(reason), interact(action), saveState and dialogue.
Activation is idempotent, interaction is refused while inactive, and a quest
consequence survives materialization with a saved snapshot. These are game-side
methods, not a proposal for WorldScope API names. No distance, sightline,
earshot, residency, prediction or persistence authority is implemented here.
The test calls lifecycle methods explicitly; it does NOT qualify WorldScope
or demonstrate a playable exploration game. Awaiting dependency resolution.

## Qualification
Run `ALCHEMY_REPO_ROOT=/path/to/alchemy sh run-tests.sh` with ooRexx on PATH.
The runner requires the pinned package in the clone (no network or fallback).
Native r13938: 16 Kingdom tests, 11 Realm content callback tests. The Kingdom
300-tick run compares camera-static and camera-alternating sessions; East
changes from stock 0, gathered 0, houses 0, population 1, guard 20, raids 0 to
475, 595, 4, 5, 0, 10. No grid emulator needed for local single-process scope.
The manifest qualifies only these native domain/content tests, not the missing
WorldScope integration or the ooDialog host. A later increment must close both.
