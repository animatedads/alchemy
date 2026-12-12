# SSC / Deployment native repair candidate — v0.1-dev1

Architecture: Tom Dyer. Repair implementation: ChatGPT GPT-6.

This **Autobuild review package** contains exact patched native ooRexx class files for
Semantic Source Store dev29 and General Deployment dev5, and native in-memory
regressions. It must be applied by the owning components, not by including two
versions of those public classes simultaneously.

Changes: SQL SUCCESS check corrected; non-stale edits return without branching,
stale edits preserve both candidates in a CONFLICT branch; SSC MCP dispatcher
exposes authenticated read-only source.get_deployment_package with an exact
sealed-deployment-exact-closure policy; Deployment sealed resolver no longer
uses the implicit ooRexx RESULT variable as an object reference.

Base Git repository: animatedads/alchemy, review branch
chatgpt/ssc-requires-20261115. Do not use this repair package as a replacement
for the full SSC Store or General Deployment component source trees.

Native qualification: tests/run_native.sh tests repaired classes with in-memory
fixtures on actual ooRexx. Autobuild must report a real result/receipt.
A PASS here does NOT replace SSC real database integration, estate emulator
failure/recovery, verified operator identity, zonal ownership and deployed
service checks.

Estate emulator acceptance: run on one MI, split two MIs, and 2-live+spare;
kill the active MI during a read-only sealed-package request, verify exact
dependency IDs and hashes on takeover, reject a floating package, and verify
unauthorized principal, wrong-zone relay, replay, and source-acceptance denial.
Emulator result is NOT_RUN in this package; provide receipt separately.
