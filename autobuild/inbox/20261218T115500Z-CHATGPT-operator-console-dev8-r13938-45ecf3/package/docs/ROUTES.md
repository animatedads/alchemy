# Native HTTPS routes

GET `/` — inbox; optional `filter`, `q`, `component` (exact componentId).
GET `/request?id=REQ...` — Rasen Falcon request detail, thread and context links.
GET `/spheres` — sphere catalogue with `componentKind=sphere`; optional `q` and exact `component` filter.
GET `/sphere?id=SPHERE_ID&component=CANONICAL_COMPONENT_ID` — authoritative `sphere.check` Gopher provenance, error on missing checker.
GET `/ssc?object=SEMANTIC_OBJECT_ID&mode=history|objects` — exact SSC `source.history` / `source.objects_in` query.
POST `/ssc/manifest` — exact accepted dependency package manifest; verified session/CSRF and a known `objectId`; source files not returned.
GET `/assets/operator.css` — native CSS.
GET `/healthz` — loopback health, not a statement of live authorisation readiness.
POST `/respond/prepare`, `/respond/commit`, `/respond/cancel`, `/request/read` — original Rasen Falcon dev4 two-phase human message and read receipt semantics.

Backend failures remain failures, never fake Gopher/SSC state. Demo fixture uses synthetic records, with writes disabled. No arbitrary SSC operation dispatch endpoint is exposed to the browser.
