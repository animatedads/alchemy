# ooRexx Chromecast continuity sphere v0.1

Architecture: Tom Dyer. Source: `packages/oorexx_chromecast`.

Read `packs/chromecast/00-sphere.json` first, then the integration article.

The Git package began as v0.1-dev1 with CASTV2 framing, DNS-SD decoding, device and controller objects. Later additive source commits added `CastLiveProbe` and `CastDiscoveryCollector`; these are not a new published version or a live-qualified release. Socket Provider dev16 SHA-256: `fe2fa086bd4f1e072b8d455e6adb4475482b8db6a35118329f6b3f6e6253c8c2`.

Critical rule: acquire multicast UDP and secure TLS streams through the estate Socket Provider and its backend. Chromecast owns DNS-SD/CASTV2 only. Never substitute shell openssl, Python orchestration, or direct raw sockets. The grid emulator can check MI integration/failover but cannot emulate physical Chromecast acceptance. Native r13196 and physical-device qualification remain separate evidence states.
