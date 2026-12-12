# SPASH Ogg resident seek, page catalogue and source-bound snapshots — Gopher v0.3

Architecture: Tom Dyer. Implementation and documentation: ChatGPT GPT-6.

This new immutable Gopher sphere extends accepted v0.2 with `ogg.index.snapshot`, while retaining `ogg.seek.start`, `ogg.index.waypoints` and `ogg.seek.storage`. It gives SPASH, Audio V9, Media Object Access and Storage Fabric developers a precise index/persistence interface without encouraging repeated transfer of 1 GiB audio originals.

Source `SpashOggIndexSnapshot.cls` serializes the (group, serial, granule, offset) structural page index to a bounded source-identity/size-fenced manifest. Reopening it and querying a waypoint require zero reads from the original compressed source, but the source must first be verified and the manifest stored atomically by Storage Fabric. The page offsets are NOT guaranteed decoder random-access points, and Ogg CRC, packet continuation, sample timing, codec preroll and field audio enhancement are separate gates.

Observed status at source creation, 12 December 2026: v0.1 Ogg page index Autobuilder FAIL (ooRexx 99.907 EXPOSE placement); v0.2 repair and v0.3 sidecar source have new immutable Git submissions but no PASS receipt has been confirmed at that point. Gopher v0.2 itself is AUTOBUILDER PASS and Rasen Falcon readable. This v0.3 sphere has its own documentation-only qualification gate.

No private recording, user source hash, transcript or original PCM belongs in any version of this sphere.
