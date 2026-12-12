# MVS Intention Runner v0.1-dev12 — offline JES evidence core

Development increment based on dev11 source, verified against ooRexx 5.3.0 r13938 (2026-12-10). This package contains the read-only discovery/projection and intention core, fixture-based CLI and tests. The dev11 terminal/session acquisition adapters remain separately available in dev11; this increment neither changes nor runs live terminal, transport or guest access.

## Changes

- Build the job catalogue before merging completion evidence, independent of feed order.
- Deduplicate identical job rows; incompatible rows and contradictory or invalid gate facts are represented as CONFLICT. Retain original observations, not a last-writer winner.
- Explicit current completion evidence cannot fall back to legacy outcome classification. Require accepted, started, ended and retained spool, a completed row with end time, and the facility verdict. A success assertion must agree with zero completion code. Historical completed rows can still produce explicitly labelled legacy outcomes.
- Reject a mismatched row subject or explicitly mismatched guest identity; preserve rejected observations in the raw snapshot but do not publish them as admissible intention evidence. Scope/authority conflict diagnostics survive.
- Select only completed failed or failed-legacy compile outcomes. Incomplete or conflicting observations cannot masquerade as failures.
- Qualification is offline and native ooRexx, using independent source objects and TSV fixtures. Tests have isolated scratch directories when invoked by the qualification script.

## Qualification

`bash tools/estate_qualify.sh` requires ooRexx 5.3.0 r13938 and the Intention Service source directory in `INTENTION_SRC`. For estate Autobuilder, the integration manifest binds the repository first-class Intention Service package. No live services are contacted. Local qualification used the exact dev11 embedded Intention Service reference snapshot; the repository-current dependency is an additional Autobuilder gate, not a local claim.

The archive used as local reference had SHA-256 `709ff4296094c5ab900f46067ba8287022da794316e9d2652eceae05fc8e906f`. Its original adapter qualification is not inherited. Candidate17 Terminal Machine intake and MVS Alchemy pre25 publication were observed independently; this package does not claim their runtime qualification or implement their transport bindings.
