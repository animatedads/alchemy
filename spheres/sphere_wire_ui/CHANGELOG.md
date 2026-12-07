# Changelog

## 2026-12-07 — Android estate alignment
- Reconcile Android source checkpoints onto current main; repair the dev24 DEX archive layout and independently verify APK signature, alignment, manifest and native closure.
- See `packages/oorexx_android_native/ESTATE_ALIGNMENT_20261207.md` for hashes, reproducible repair, deployment authority and target acceptance gates.
- Android remains a consumer of sealed semantic packages and estate-authenticated services; target load/use proof is still required. No handset or production deployment claim.

## 0.1 — Android runtime dependency clarification (2026-10-23)
- Add `wire-ui.android-native-runtime-dependency` to the Wire UI authority sphere.
- Distinguish semantic dependency locking, native ELF closure, APK installation, JNI dispatch, interpreter execution and Wire activation.
- Preserve dev22-fixed as the handset-confirmed JNI proof; dev23/dev24 remain unresolved.
- Documentation only: no claim of APK rebuild or device qualification.

## 0.1
- Establish authoritative row/list/workspace documentation for shared Wire UI adoption across FlyLo and Federation-company UIs.
- Initial sphere scaffold.
