# Estate reconciliation — 2026-12-08 — v0.12-dev6-estate

Dev5 is published on main (tree b88b7b3d570509a20363dca93c95096d7206a3fa); its Autobuild core/offline Web receipt PASS is separate from field qualification. Dev6 adds the independent secured authoring fixture; see SECURED_AUTHORING_FIXTURE.md. Browser runtime and authoring model remain unchanged. Historical dev5 browser evidence below is not a dev6 field test.
Status: isolated Chromium and executable qualification on the exact closure below. Source-admission
Autobuild gate is separate from field deployment and real browser qualification.

## Provenance
- dev4 source-admitted by Autobuild: ready commit c97b13d7568ab35cf89c17868197a63ea2c1edad; exact published Git tree 60011d387183c220f71fe4a3a3f4f0d82b083727.
- Dev5 changes the Builder composition presentation and the browser qualification harness; no wire-contract, compiled Studio definitions, shared renderer, Server or business model changes.
- dev3 ZIP SHA-256 261be4f023bb5ed2adc3e8621fa61d921713ec6280860813bb82749d757a0f9a;
  exact candidate Git commit 481a02f00bdde921a5d91bec4a10173e3c26a2ea.
- dev3 initially fixed the mounted-definition authority closure and preserved the
  sealed Studio package. dev4 keeps the same WIRE-UI-DESIGN/0.7 and WIRE-UI/0.1.
- Prior November Autobuild dev2-r2 receipt was FAIL (corrupt patch, no meaningful
  tests); workstation REQ-00003491 NOT_RUN. Neither is live-host evidence.

## Faults reproduced and repaired
0. Real Chromium reproduced a false-positive SOURCE view: the five authored top-level Studio panels matched, but every nested SOURCE row had the Builder-added wui-composition-inactive class and computed display:none. Composition now applies only to direct semantic children of the shell (presentation region wrappers are transparent). Nested instances remain attached beneath the renderer-owned collection parent; their server visibility is not overwritten. The real browser now selects a visible row, filters the catalogue and verifies the resulting authoritative window.
1. The Server 0.17.1 compiled catalogue only transfers selected metadata fields.
   Live Wire snapshots were valid, with 23 authorised definitions, but every
   composition matched zero because compositionHints were omitted. Builder
   enriches the exact registered definition from its sealed compiled catalogue
   only when key and content address match. Server and shared renderer are
   unchanged. No browser-invented layout fallback. A Builder-specific v4 cache
   namespace avoids reusing prior server-truncated definitions under opaque
   content addresses, without clearing other applications’ caches.
2. Journey plans can precede the final view patch. A rapid next action was
   rejected STALE_UI_ACTION at rendered revision 8. Builder now projects its
   accessible shell label as the final perspective state patch; readiness
   requires that committed label to agree with the decoded journey state,
   active manifest, committed revision, and nonzero composition match.
3. Decorative UI controls previously bypassed the renderer's normal action
   sink. The readiness gate now routes both custom and standard controls
   through that sink, retaining current instance, exact revision and
   authoritative workspace context. The server remains the final authority.
4. Version collision: the exact JS dev7 archive is a resource branch that lacks
   the authority tracking and workspace action safeguards of dev6. Do not
   substitute it by version number. Builder refuses an incompatible runtime
   before connecting. Its resource functionality is not being merged here.
5. Server 0.17.1 has two distinct same-name archives. Launcher refuses an
   ambiguous selection, accepts either of the tested manifests, and validates
   dependency manifests before executing. Explicit --server-root/--server-zip
   wins. The unauthenticated local fixture is IPv4 loopback-only.
   Production deployment must use estate HTTPS and authentication/roles
   security-manager enforcement; the fixture is not a deployment mechanism.

## Exact dependency closure
| Dependency | SHA-256 or verified Git identity |
|---|---|
| ooRexx 5.3.0 r13196 Linux | 8add57fd2463403c9e91f3f49856e3f61b34753938abab3a617fc8063d2df4ae |
| alchemy_objects_v0.8 | 7683ed56ea99097226ea2f13f73305fb49919ba2ec822df2253ccfff59c6c073 |
| oorexx_crypto_v0.8.5 | Git main d787599d96d2a65c0f2d3111d5e00c5887e3237c; package tree fa6762f0dc984766a8c20b8811b1b30afdabb4fa; src/crypto.cls SHA-256 98165b213ebe30a673451b12fd8074bd1e5f63315d8bbc24f0e24315d67dc6d0 |
| Server v0.17.1 integration edition | 5a20d6da1866cecad9c452915616cb6926d3291c74a82c0dc69252963a96fb33 |
| Server v0.17.1 resource edition | 70e4897a40abf10174574e0442cf17635574fef3ec861b6a55804b238cc4abd5 |
| Queue Fabric v0.9-dev6 | 4477733b121dc540b3325a834cd99a2665b07dc468e09181dd7aa8f01b728d40 |
| Web Gateway v0.2 | 83118442d7c734e4a194598b0709311de7a055ae33fb4e094cccf3686b7ffcf8 |
| shared JS v0.4-dev6 | 67cc8fd08172e3efa45f9eb6bbecadaa576b3c713508b7f5d5c902208f40ebcc |
| JS dev7, incompatible negative control | 38bebd4783abc143b7365793d337f4682b0f80cac8478afa115befb0440cd15a |

The Alchemy Objects source files match the 9 Git source blobs. Crypto 0.8.5
Dev5 browser execution used ordinary ooRexx; dev6 secured authoring separately demonstrated native provider execution.

## Qualification scope
The isolated private stack demonstrates the actual ooRexx Server, Queue Fabric,
gateway, shared JS runtime, authority gate and cross-process semantic actions.
Both Server 0.17.1 editions passed a real headless Chromium 158.0.8127.0 journey via Playwright: actual visible SOURCE row click, filter form submission, all six Studio perspective clicks, exact SUMMARY flow node and keyboard resize, with active manifest and authoritative committed revisions. Negative control JS dev7 was rejected before connection. The BrowserRenderer minimal DOM fixture remains complementary evidence. Chromium in this sandbox needs the actual executable (not the system wrapper), working system Fontconfig, and an opt-in single-process test launch; no flags are applied to production browsers.

Git main has Builder dev5, Server 0.17 and JS dev4; exact Library integration
editions are not necessarily accepted main trees. The integration.json core
source-admission test deliberately limits scope to accepted Alchemy Objects
and Crypto sources, Rexx core tests and offline Web tests. Even an Autobuild
PASS for that contract does not qualify the deployed stack. Use
WUIB_REQUIRE_ESTATE=1 with all exact closure paths for the complete local check.

## Reproduction
Provision exact archive/source identities above, then run:
```sh
bash run_builder_studio.sh --runtime-dir /path/to/dependencies \
  --server-root /path/to/exact/server --oorexx-home /path/to/oorexx --port 0 --json
```
For the full local runner set explicit OOREXX_HOME, ALCHEMY_OBJECTS_SRC,
OOREXX_CRYPTO_SRC, WIRE_UI_SERVER_SRC, QUEUE_FABRIC_SRC, WUIB_GATEWAY_ROOT,
WIRE_UI_JS_SRC, WUIB_JS_ROOT and WUIB_REXX; WUIB_REQUIRE_ESTATE=1.
WUIB_TEST_BROWSER_RENDERER=1 exercises the shared BrowserRenderer with a
minimal DOM fixture. WUIB_TEST_BROWSER=1 requires Playwright and Chromium.
For this sandbox set WUIB_CHROMIUM to the actual executable, WUIB_CHROMIUM_SINGLE_PROCESS=1, FONTCONFIG_PATH=/etc/fonts and FONTCONFIG_FILE=/etc/fonts/fonts.conf. For ordinary environments omit the single-process override.
Do not run live tests against production sessions. The local browser fixture is not a deployed HTTPS/WSS or authentication/role qualification. See SECURED_DEPLOYMENT.md for the estate integration boundary.
