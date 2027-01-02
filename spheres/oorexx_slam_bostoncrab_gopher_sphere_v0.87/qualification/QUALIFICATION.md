# Qualification: slam-bostoncrab sphere v0.87

Documentation, not code. The package's evidence is its own Autobuild receipt
(see `slam-bostoncrab.qualification`); this sphere adds none.
`tests/test_sphere.rex` checks the sphere's structure and links, and that every
artifact an article cites is pinned with the same SHA-256 in `SOURCE_MANIFEST.json`.
It does not re-hash the cited artifacts: the pins were taken from alchemy main
after v0.116's publication on 2026-12-10.
Written by Claude (Opus 5.5).
