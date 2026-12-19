# Game Studio 0.1-dev9
Architecture: Tom Dyer. Implementation: ChatGPT GPT-6.2.
First external Designer component plugin candidate. Depends on accepted Game Core dev8 and Designer v0.59. No copied engine or editor. The plugin's catalogue is a standalone overlay, not a replacement for Designer's index.txt. Merge the worldscope stanza into the Designer plugin index, and install the worldscope folder alongside its other plugins. Keep Game Core and plugin dependencies on REXX_PATH; install GameScopeSettings.cls alongside the generated runtime (or in the project library). Automatic dependency packaging and browser loading are not yet qualified. The v0.59 generic descriptor builder edits world position and four distances; GameScopeSettings validates via the existing ScopeRange and constructs WorldScope. OodWorldScopeComponent exposes attach(planner,provider,id) for the form INIT, after the game creates its planner/provider; it subscribes to scope events and forwards them to the ordinary form event methods. The planner is the only ticking authority. No custom canvas, scene editing, persistence UI, or custom tab yet. Native settings/real Game Core integration test passed 10 checks on r13938. Real Designer host integration test is included but not run locally; Autobuild is the required gate. Do not claim native GUI/WASM support from this test.

Dev2 fixes the v0.59 host localisation failure: the plugin overrides resources in its own package and declares strings.en. Adds language table assertions to the host test. Host acceptance is pending.
Dev3 corrects the host test's erroneous Directory assumption: .resources is a StringTable, confirmed on r13938. The localisation content and fallback assertions remain. Crate3DAdapter projects existing Crate Crasher commands into the public OodScene3D API, with reusable bounded nodes, no physics or renderer. One unit equals 20 game pixels; X and Z represent game X and Y. Nodes are pooled by appearance, not stable actor identities; picking is not yet mapped to actors. The host gate requires accepted ood3d dev2. No graphical qualification claimed.

## Dev4: two-view Crate Crasher application candidate
Run `rexx src/CrateCrasher3D.rex` with accepted Game Core dev8, Game Studio src, and the ood3d dev2 **built** platform runtime on REXX_PATH, using the corresponding ooDialog host. On Qt6 the native renderer library must be available. The app uses one scene, perspective and overhead views, and one queued-input simulation loop with nominal 50ms sleep (not real-time compensation). Arrow/A/D moves; Up/W/Space launches; P pauses; R restarts. Buttons offer the same actions. No new renderer. Six native play-session checks pass on r13938; the dialog compiles only, live Qt6/WASM and shutdown behavior are unqualified. Existing 36 host checks are retained in the manifest, not rerun locally. No picking mapping yet.

## Dev5: resolving 3D picks

The adapter maps currently visible renderer nodes to game objects. Crates
resolve to their index in the game engine's brick collection, even when
pooled nodes are reused after a crate disappears. Other objects resolve
to their kind and game coordinates. An unknown or hidden node returns
nil. Pass the game to `update(commands, game)` to enable crate indices.
`pickOwner(view, control, x, y)` delegates to the viewport's pick API.

The headless tests cover pool reuse, hidden nodes, missing picks and
game replacement. Live Qt6/WASM picking and mouse-event wiring remain
unqualified. The dialog still provides keyboard and button controls.

## Dev6: click to inspect

Click either viewport to show the last picked object in the status line.
Static-control click notifications capture the cursor in control coordinates
and queue the pick for the rendering loop. A missed pick clears the label.
The selection formatter has headless tests. Live Qt6/WASM event delivery,
cursor conversion and overlay hit testing still require host qualification.
If mouse support is unavailable, keyboard and button controls remain usable.

## Dev7: ordered input

Keyboard and button actions are applied in arrival order before each
simulation tick. Multiple moves are retained, pause and restart take effect
at their position in the sequence, and unknown keys cannot launch the ball.
Restart clears the previous pick label. The loop processes at most 64 queued
actions per tick. Host keyboard delivery remains unqualified.

## Dev8: live crate inspection

A selected crate displays its kind and hit count from the game engine.
The label refreshes on each frame and clears when the crate is destroyed
or the index is no longer valid. Other objects retain their last-pick label.
The renderer remains independent of game state.

## Dev9: input replay journal

The dialog records each simulation tick and its ordered keys in a bounded
in-memory journal. Replay reconstructs a fresh session from the initial state.
After the capacity is exceeded the live game continues and replay is refused
because the recording is incomplete. The journal copies input arrays.
Disk persistence and interactive replay controls remain future work.
