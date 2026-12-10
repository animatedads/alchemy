# Keynote NOC v0.1-dev5 — browser qualification increment
Date: 10 December 2026. Architecture: Tom Dyer. Implementation: CHATGPT.

Recovered dev4 HTML, renderer and native JSON from Git at
9fe399324cd4f91b7a69088368169bb6f2b41b54 and verified Git blob identities.
The baseline real Chromium probe reproduced two faults: failed reload
left the selected queue depth 7 and four centres on screen; keyboard
Enter on a marker moved focus to BODY. Corrected the presentation
only: clear every previous projection on request start/failure, reject
superseded success/failure responses, restore keyboard focus after
marker activation, and explicitly label history as sample order rather
than elapsed time, with original observation labels on point tooltips.
The server-owned authority, native JSON and protected method are unchanged.

## Reproduction
Run in this design directory:
    node tests/test_keynote_renderer.mjs
    python tests/test_keynote_browser.py --screenshots /tmp/keynote-browser
Requires Python Playwright and Chromium (CHROMIUM_PATH defaults to
/usr/bin/chromium). Python is a test harness only. Chromium 144.0.7559.96
executed the actual module and DOM, including keyboard focus, mixed-time
suppression, filters, links, narrow viewport, rejection and overlapping
reload tests. Exact HTML and JSON remain dev4 Git blobs
66cf39b6c34ef3a165c93e045a98834e4ccc5d52 and
e4858db0df90f69876d7ee23ba667ca9a261a1ab. Browser code SHA256
9ca3f883e7ce23a7c19172cb1eeea154a89b2202e663d12e034d210b6c8b8242;
test SHA256 067c6e7f0fba3268938e223d04c56248d0b7df4acc198dc2276711b75d2fc04b;
run transcript SHA256 cb54f5a34c38f0bcff2d2e3e804fd28c2e4d893451d74d1dbf5c637846da0b2e.
Earlier dev4 Node DOM-contract test reran successfully unchanged.

## Boundaries
Loopback HTTP navigation was blocked by the execution environment;
the test injects the fixture fetch response and loads the exact page
and module in Chromium. This is browser interaction/layout evidence,
not network, Wire protocol, production, pixel-perfect, or WebGL conformance.
Map remains schematic; labels at its edge and the long raw object inspector
are visual refinements still required. No live data, deployment, real
person records or raw media. No new native ooRexx qualification claim.

Rasen Falcon resolves POI sphere v0.3 and the grid emulator v0.1-dev8;
the latter is not exercised in this browser-only increment. Time Service
v0.10 still has the same defective TimeClockInterval blob
126d08c462ff2d044d2754ba9c17e7c226ebbfdb. The earlier Time correction
remains an isolated candidate. Dev4's crypto profile was fallback only;
current estate crypto v0.8.6 and the current grid/MI/XTP/LDAP integration
must be qualified separately. No production promotion or SSC acceptance.
