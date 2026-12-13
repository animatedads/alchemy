# Brand Narrative Directive v0.1-dev6

API: `brand.narrative.directive/0.1`.

Dev6 is a qualification rebase of dev5, not a semantic redesign. The dev5 loader repair and NO_DISPATCH/publication-authority-NONE boundary are retained. The estate gate now targets the latest accepted Grid Emulator line, `rexxos_grid_emulator_v0.1-dev20`, whose Autobuild receipt is PASS. The newer dev21 candidate is not used because its Autobuild receipt is FAIL.

The exact ooRexx r13938 gate remains fail-closed. Dev5 Autobuild did not exercise Brand semantics: the runner exposed r13762, so both direct and estate gates stopped at the runtime-version check. Dev6 records that failure explicitly rather than weakening the requirement.

Qualification:
- manifest integrity;
- exact ooRexx 5.3.0 r13938;
- direct compile/regression suite;
- deterministic synthetic estate scenario on accepted Grid Emulator dev20;
- no publication, dispatch, customer-data or policy authority is granted by the probe.
