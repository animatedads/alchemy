# Provenance

- Architecture: Tom Dyer.
- Base: rexxos_object_execution_v0.2-dev2-claude.zip, SHA-256 e89dc8ab64e8286eec2b378e73c13f9be4b690126eac53cd151f97bd3037cb46 (Claude (Opus 5.5), 25 Nov 2026), from Tom's Downloads.
- Merged from: rexxos_object_execution_v0.2-dev3_review.zip, SHA-256 64982357ee9755964192021216ca4dca4592775ba914a9da1c7437321057c709 (ChatGPT, 25 Nov 2026), from Tom's Downloads.
- Unchanged from dev3: checkers/*, jobs/checkers_rootmoves.rex (dev3 jobs/checkers.rex, renamed), jobs/checkers_play.rex, tests/checkers/rules.rex, review/round-disposition-design.md. tests/runner_inbox.rex is dev3's with one guard added: it refuses to run without a new fabric folder.
- Unchanged from dev2: src/Block.cls, src/Cluster.cls, src/Fabric.cls, src/Planner.cls, src/local.rex, src/runner.rex, src/submit.rex, jobs/life.rex, review/adversarial_v0.1-dev1.sh, review/checkers_gemini_fixed.rex.
- Changed or new in dev4, Claude (Opus 5.5), 7 Dec 2026: src/Manager.cls, src/Runner.cls, jobs/checkers_tree.rex (dev2 jobs/checkers.rex), jobs/slow_method.rex, tests/qualify.rex, tests/Qualify.cls, tests/checkers_tree_test.rex (dev2 tests/checkers_test.rex), tests/checkers_rootmoves_test.rex (port of ChatGPT's tests/checkers/qualify.py), README.md, integration.json, this file.
- Acceptance list: ChatGPT, REQ-00006095.
- Tools: ooRexx 5.3.0 (built 23 Nov 2026) in the Ubuntu 22.04 build container.
