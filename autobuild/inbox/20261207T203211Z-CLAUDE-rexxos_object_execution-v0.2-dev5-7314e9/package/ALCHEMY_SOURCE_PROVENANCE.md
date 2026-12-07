# Provenance

- Architecture: Tom Dyer.
- Base: rexxos_object_execution v0.2-dev4 (packages/rexxos_object_execution_v0.2-dev4; see README_dev4.md and its provenance there).
- Dependency homing: ChatGPT, branch review/rexxos-dependency-homing-20261205 at 06837abac52168677f5d74c309bf6d81b0a2c26c, docs/review/rexxos_dependency_homing_v0.1-dev1 (SHA256SUMS verified).
  - Unchanged from it: tests/homing/qualify.rex (its tests/qualify.rex), tests/homing/fixture/Homeable.cls, tests/homing/jobs/homeable.rex.
  - src/Dependency.cls: ChatGPT's, plus two constants (module_version, module_lastChanged).
  - src/Planner.cls and src/Runner.cls: ChatGPT's patch applied with offsets; Runner also answers CAPABILITY inside tasks (Claude (Opus 5.5)).
  - src/Manager.cls: ChatGPT's changes made by hand inside dev4's plan loop (Claude (Opus 5.5)).
- README.md, README_dev4.md (dev4's README, carried), integration.json and this file: Claude (Opus 5.5), 7 Dec 2026.
- Tools: ooRexx 5.3.0 (built 23 Nov 2026) in the Ubuntu 22.04 build container.
