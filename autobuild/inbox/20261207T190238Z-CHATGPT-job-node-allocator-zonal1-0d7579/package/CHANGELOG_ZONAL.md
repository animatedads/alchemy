# Zonal placement increment

- Add explicit per-resource zone policy, canonical manifest digest and route evidence.
- Preserve v0.6 core API, add zonal revision; legacy compositions reject zoned requests.
- Hard zone intersection before scoring; fresh verify/renew/ledger replay checks.
- Trusted clock, bounded expiry, proof and ownership requirements; exact renewal fence.
- Network request schema /2; no silent downgrade to /1.
- Numeric digits 30 for actual epoch milliseconds.
- Durable manager delegates live policy revalidation; cannot bypass after restart.
