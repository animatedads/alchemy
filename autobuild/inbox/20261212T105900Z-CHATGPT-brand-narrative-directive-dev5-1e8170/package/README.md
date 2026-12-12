# Brand Narrative Directive v0.1-dev5

API: brand.narrative.directive/0.1. Connector-neutral, non-dispatching bridge from governed Brand evidence to an external narrative authority.

Dev5 fixes the source layout regression in dev4. Each implementation package now imports the exact classes it needs instead of assuming a public loader's sibling requires share scope. The six dev4 implementation blobs were reconstructed and matched against Git; the unmodified public loader failed with Error 98.909 (ALCHEMYOBJECT not found) on ooRexx 5.3.0 r13938. The corrected loader and inherited tests pass on that interpreter with the recovered reviewed Brand dependencies.

No narrative activation, publication, dispatch, live customer data access or policy authority is added. Dynamic Story remains independently owned. Communications review is evidence only; Librarian correction, retraction, conflict and declared-origin data do not establish truth, bias, independence or publication authority.

Qualification:
- qualification/autobuild_runtime.sh direct: exact r13938, manifest via integration.json, compile and direct tests with explicit repository roots.
- qualification/autobuild_runtime.sh estate: current Grid Emulator dev17, synthetic UK-resident service, 24 requests, site loss, committed-result replay, zone refusal and split-brain audit. Test authority is mocked; the service cannot publish. The scenario is a mandatory gate, not a claimed pass.
- Local run: 27 compile targets, 17 inherited domain/contract programs plus the new probe; old September strict enforcer 0 errors/0 warnings. Local Brand dependencies are the September reviewed patch line with Crypto v0.8.3, actual Communications dev14 and Librarian dev7. Repository/estate runner uses Git source roots and Crypto v0.8.6. Host qualification is required.
