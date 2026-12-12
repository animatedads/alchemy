# Alchemy Location Grid Service — v0.1-dev3 (estate adapter)
Architecture Tom Dyer; coding/test/description ChatGPT GPT-6; original world-model handoff Claude Opus 5.5.

This is the new estate resident-service adapter of the Location world model, not the entire world model. It implements the real GridService class contract: init, state get/set, effects and handle. The Grid emulator owns live/backup, fencing and UK residency. Provider/hash tokens and temporal rectangular jurisdiction overlaps are deliberately synthetic. No claim of true Cyprus borders or postcode data, SLAM provider adaptation, permanent database persistence, or deployed service.

Native local qualification: ooRexx r13938, 16/16 synthetic Grid ABI tests. Mandatory host qualification: run_emulator.sh executes accepted rexxos_grid_emulator_v0.1-dev17, requires accepted repository and real native runtime. It fails when the dependency is missing; no emulator stub may stand in for the RTO2 acceptance.

The full Place/Event/TimeRef world-object candidate and 55/55 native tests remain in the separate ChatGPT dev3 ZIP and MUST be incorporated into a later versioned publication; they are not asserted as belonging to this narrower estate-adapter package. Future work: capability-discovered Storage Fabric database provider, IntentionService/SLAM binding, lawful zoning policy and real country/height/mesh datasets.

No incoming address, path or request triggers remote data access. Coordinate CRS is explicitly EPSG:4326; no implicit transformation.

Candidate r2: corrected emulator classfile path relative to scenario directory following the real dev17 readAll resolution failure on r1. Old r1 receipt FAIL preserved; exact source/test unchanged.
