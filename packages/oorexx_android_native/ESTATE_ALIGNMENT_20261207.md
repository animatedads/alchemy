# Android estate alignment — 2026-12-07

Baseline: main commit 199df47a3da747e72347058bbca3fcf7d58f2754. The old dev18/dev19 branch was 2761 commits behind. Its source checkpoints are retained, not treated as a qualified release.

## Qualification evidence
- Original dev24 SHA256: b1876d88de0f3347b0773829c5d955ead9c42c57bd9b7bd7f0973849d522cb0d.
- Repaired dev24 SHA256: 2222b206032e1f3565b0fc877423752ac093685c86ed54412eb75c676d648303 (4,854,614 bytes).
- Repair only: relocate ../dex/classes.dex to classes.dex, remove obsolete signing data, align and re-sign with a temporary development key. All nine original nonsignature payloads byte-identical. No native rebuild.
- Android build-tools 35.0.1: signature v2/v3 verified; zipalign -c -P 16 4 passed; aapt dump badging passed (API 26–35, arm64-v8a, org.oorexx.android.proof.dev24).
- Layout and existing native closure audit passed, with RPATH/RUNPATH warnings. Regression tests passed (repair and refusal of unrelated traversal).
- Java source in supplied dev24 archive declares nativeStart in org.oorexx.wire.mobile.WireOoRexxRuntime, matching the exported host symbol. This is not proof of live JNI invocation.
- New development key is not the original key or estate release key; installation on a device with an existing differently signed package is not an update. Do not remove existing data without approval.

## Reproduce
From this package: python3 -m unittest -v test_repair_dev24
Then python3 repair_dev24.py ORIGINAL.apk NEW.apk --build-tools /path/to/android-sdk/build-tools/35.0.1 --keystore /path/to/test.jks --alias TEST_ALIAS
Supply the keystore password interactively. No key is committed. The script refuses a pre-existing output and fails closed if any verification fails.

## Current estate authority
- Wire UI sphere: Android is a renderer/consumer, not application state authority.
- oorexx-deployment.dependencies: resolve dependencies before target mutation; production semantic authority is qualified sealed SSC deployments; legacy manifests are development intake. Explicit resolved REXX_PATH is launch state, not dependency authority.
- oorexx-deployment.native-loadability: target probe is the authority, static ARM64 closure is only evidence.
- rasenfalcon.wire: Office mail/notes remain behind mTLS; server owns revisions, ACLs, events and stable mailbox identities. This APK does not bypass Office authentication, implement its own LDAP/HTTPS, or provide grid transports.
- rexxos-grid-plan v0.12: Android proof does not authorize changes on estate nodes or to Auth/keys.

## Remaining acceptance gates
Install repaired proof on an ARM64 handset, collect Java and private native startup logs, establish successful CallProgram and exact return sentinel. Then rebuild from pinned Android ooRexx source, qualify native loader and semantic dependencies independently, and connect Wire renderer through the estate's approved interfaces. Dev18 host is a historical source checkpoint with unverified interpreter return-code and lifecycle behavior, not the native binary in the repaired APK. No production deployment or handset pass claimed.
