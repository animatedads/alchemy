# Alchemy source provenance: `oorexx_photo_world`

- Current development delivery: `oorexx_photo_world_v0.1-dev22.zip`
- Delivery SHA-256: `bb8242c85da6ff39378b73a640da1401a9e1bcb0832e19899082bf897cd87787`
- Library path: `/oorexx_photo_world_v0.1-dev22.zip`
- Qualification state: standards/archive gates PASS; native dev22 camera-translation regression NOT RUN in the ChatGPT container.
- Last fully native-qualified delivery: `oorexx_photo_world_v0.1-dev21.zip`, SHA-256 `ab63a8fcd453623cc371ccfda71f60588256260251d6f71deb338a6e85b97707`.

## Source authority

Git source carries the dev22 correspondence/translation solver, regression and qualification metadata. The release ZIP retains dev21's exact sealed dependency snapshots for reproducibility; those copies do not become source authority and are not duplicated into Git.

Current estate source has moved to Maths v0.20 candidate (v0.19 last qualified canonical baseline recorded by the sphere), Physics World dev50.2, and the upstream ooRexxPython adapter v0.2. dev22 deliberately does not silently rebase those dependencies.

## Estate applicability

The dev22 delta has no MI/MU placement, Queue/Storage Fabric, XTP, LDAP, HTTPS or service-failover path. Grid emulator v0.1-dev8 was checked and is not an applicable execution harness for this solver-only change; native ooRexx execution of `tests/test_camera_translation.rex` is the outstanding executable gate.
