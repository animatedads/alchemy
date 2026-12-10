# SPASH Ogg resident seek + sparse page catalogue — Gopher sphere v0.2

Architecture: Tom Dyer. Implementation and documentation: ChatGPT GPT-6.

The prior Gopher v0.1 sphere is immutable and Autobuilder accepted. This v0.2 adds article ogg.index.waypoints while preserving ogg.seek.start and ogg.seek.storage.

Discover native Ogg decoder, Storage Fabric locality and structural Ogg metadata by reading the three articles after gopher context spash-ogg-seek. The new index reuses the MediaByteSource protocol; it does not duplicate MediaSeekIndex or claim that Ogg page/granule offsets can directly decode. Structural scan is local O(page count) headers/lacing only. Future jobs can use the sparse waypoints via memory and eventually a source-fenced durable sidecar. No private recording or decoded PCM goes to the repository.

Qualification status: native TP07 bounded libav seek previously passed shallow-time sample comparisons and under-1% compressed reads. The page/chain index has synthetic multiplex and 1 GiB+ virtual source fixtures. The index alone neither proves a real chained-media decode nor codec output continuity; the full SPASH original-audio enhancement A/B is still separate.

The Gopher sphere's JSON check and Autobuilder receipt qualify its *documentation structure*. They do not elevate implementation or codec validation.
