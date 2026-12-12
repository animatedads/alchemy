# Photo Survey World v0.1-dev26 — low-parallax gate + preserved estate job

Architecture: Tom Dyer. Implementation: ChatGPT.

Based on the existing Library dev25 archive SHA256 0f5a0c4461a890ffe4d28c8db79a4da9231a3f353a89abf96f75d085fa78245f, not the older dev24 tree. Preserves dev25's `SurveyTrackJob`, its full three-view input contract and replay/failover scenario, vertical-FOV nil-lens correction, and two Autobuilder integration gates.

Dev26 adds a fail-closed minimum inter-ray parallax gate: at least one pair must satisfy `1 - dot(d1,d2)^2 > 0.000001` before the Maths-backed normal solve. Below this observability floor, the solver returns `REJECTED_LOW_PARALLAX` with no point and no implicit SurveyWorld mutation. The threshold is an acceptance policy, not a full numerical condition number or covariance model. High residuals and real-image feature identities still require separate validation.

Native local qualification: ooRexx 5.3.0 r13938 from the user-supplied ubuntu2404 DEB; sealed Maths v0.14; all 20 non-Macrospace regression scripts PASS (dev25's 19 plus the new low-parallax regression). Maths v0.14 Math3D 74 assertions PASS in this session. ZIP integrity and complete source manifest checked. Python provider tests NOT_RUN. Grid emulator dev17 process/failover test NOT_RUN locally because this container has no complete estate source closure; it remains a separate Autobuilder gate, not a claimed PASS. The integration descriptor runs `run_native_geometry.sh` against estate Maths v0.21 and `run_estate_geometry.sh` against Grid emulator dev17; neither estate-host gate is inherited from this local v0.14 test.

Evidence limitations: no six-image room correspondences have been authenticated here. Projector-chimney geometry still has unresolved metrics. Both side alcoves, not a one-sided step, remain authoritative topology.
