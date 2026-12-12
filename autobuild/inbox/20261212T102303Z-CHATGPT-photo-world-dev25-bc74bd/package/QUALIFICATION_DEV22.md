# Photo Survey World v0.1-dev22 qualification

## Scope

Dev22 adds persistent image-point feature tracks and a Maths-backed camera-translation solve for explicit known 3-D point / image-point correspondences. It does not automatically identify room corners and does not change the authoritative chimney-breast/two-alcove topology.

## Local execution state

- ooRexx native regression `tests/test_camera_translation.rex`: **NOT_RUN in the ChatGPT container** because no `rexx` executable is installed.
- Existing dev21 native qualification remains historical evidence for the unchanged dev21 source paths only; it is not promoted to a dev22 PASS.
- `oorexx_standards_enforcer.py` is run directly against the final dev22 ZIP.
- `MANIFEST.sha256` and ZIP integrity are verified against the final dev22 bytes.

## Estate applicability

The dev22 delta contains no MI/MU placement, Queue Fabric, Storage Fabric, XTP, LDAP, HTTPS or service failover behaviour. The rexxos grid emulator therefore does not exercise the changed solver path and is not an appropriate qualification harness for this increment. Native ooRexx execution is the relevant gate.

## Current dependency drift

The package retains dev21's sealed dependency snapshots for reproducibility; it does not silently rewrite them. Current estate/Git source observed during this increment includes Maths v0.20 candidate (v0.19 qualified baseline in the Photo sphere), Physics World v0.1-dev50.2, and `alchemy_oorexxpython_upstream_adapter_v0.2`. The new dev22 solver uses no new Python crossing. Future provider work must target the upstream adapter rather than extending the retired Macrospace native line.
