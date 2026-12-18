# Native ooRexx Power SLAM Sydney Harbour skylines — v0.42-dev2

Architecture: Tom Dyer. New ooRexx source: ChatGPT GPT-6 (December 2026).
Previous bridge class: Claude (Opus 5.5); map classification: Tom Dyer and Claude; AHD71 elevation source: NSW Spatial Services ELVIS.

This **additive, estate-ready ooRexx package** uses the installed Power SLAM `HarbourOcclusionPanorama` scene and the `HarbourBridgeArch` class **without copying or replacing their geometry**. It opts into all 86 arch solids. A renderer creates full 360-degree SVG files with topography from actual `HarbourWordsSceneTile` and categorical W/L/X evidence. No Python is involved in the scene or its tests.

Command from the accepted package root:

```sh
export REXX_PATH="$PWD/src:$ALCHEMY_REPO_ROOT/packages/oorexx_slam_v0.1/src"
DATA="$ALCHEMY_REPO_ROOT/packages/oorexx_slam_toprope_v0.1/examples/harbour"
mkdir -p output
rexx bin/render_sydney_harbour_v042.rex "$DATA/harbour_heights.words" "$DATA/harbour_water.words" output ALL 100
```

Default sites: `KIRRIBILLI`, `CIRCULAR`, `BLUES`, `NORTH_PTZ`, `BLUES_PT`, and `OPERA_WEST_WALK`. The user-approved Blues Point PT camera is the southeast rooftop corner, model roof +2 metres. It remains an illustrative pose, not a surveyed observation.

All geometry and terrain are native ooRexx; output is SVG with a 1:1 vertical scale. Optional conversion from SVG to PNG should use an SVG rasterizer (e.g. Inkscape), **not an independent Python scene model**. If Python is needed elsewhere in the estate, use only the estate's selected Josep Maria ooRexx Python bridge.

Ground patches are horizontal 100 m sampling cells by default; mapped land is rendered at AHD71 elevation, mapped water at nominal 0 m AHD. Missing/no-data/mismatch is omitted, never inferred from elevation. Classification is approximately 50 m resolution; 100 m sampling here is a visualization downsample, not a navigation clearance authority. The terrain is composited as a background beneath native scene solids and **must not** be treated as a qualified scene-wide 3D occlusion solution: near/far terrain occlusion is not fully depth sorted. Collisions continue to use authoritative native scene methods, not the rendered SVG. Structures and cameras remain provisional and unsurveyed; no camera pose or collision clearance is newly certified.

The native estate acceptance script `tests/run_estate_qualification.sh` verifies the real height-role grid, all classified cells, fail-closed unknowns, generated SVG composition, v0.41 arch solids, and a genuine Power SLAM `BLUES_PT` scene. Use the estate emulator for end-to-end site/worker qualifications after Autobuilder acceptance.

## dev2 qualification repair

The dev1 Autobuilder run stopped before tests because directory placeholders were left unexpanded. Dev2 uses the runner-provided ALCHEMY_REPO_ROOT and checks the actual dependency paths in the shell runner. The SVG compositor now returns polygon strings to a single writer, avoiding competing stream writes. Scene and CLI tests verify terrain polygons occur within the SVG. The command-line entry point also uses valid ooRexx message invocation.
