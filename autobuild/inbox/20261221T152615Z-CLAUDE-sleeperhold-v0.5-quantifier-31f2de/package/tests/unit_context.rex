/* unit_context.rex -- Sleeper Hold context and caching checks (v0.2; facts moved to unit_slots.rex in v0.3).
 * Architecture: Tom Dyer. Code: Claude (Opus 5.5), 2026-12-05.
 * Expected costs worked by hand from prices.src before this test was run. */
parse source . . me
pkg = filespec('location', me)'..' || .File~separator
fails = 0

templates = .ShTemplates~new~load(pkg || 'templates.src')
lexicon = .ShLexicon~new~load(pkg || 'concepts.src')
sources = .ShSources~new~load(pkg || 'sources.src')
q = 'A test question about a PHIA estimate.'

/* 1. cache keys: policy shared, session per tenant, bytes deterministic */
h1 = .ShHold~new(q, lexicon, sources, templates)
h2 = .ShHold~new(q, lexicon, sources, templates)
b1 = .ShContextBuilder~new(h1, templates, '0.2', 'TENANT-A')
b2 = .ShContextBuilder~new(h2, templates, '0.2', 'TENANT-B')
fails += expect(b1~policyBlock~sha256 == b2~policyBlock~sha256, 'policy block is the same for two tenants')
fails += expect(b1~sessionBlock(q)~sha256 \== b2~sessionBlock(q)~sha256, 'session block differs between tenants')
fails += expect(b1~sessionBlock(q)~sha256 == b1~sessionBlock(q)~sha256, 'session block is deterministic')
fails += expect(b1~policyBlock~tokens >= 512, 'policy block reaches the 512-token cache minimum ('b1~policyBlock~tokens')')
fails += expect(b1~sessionBlock(q)~text~pos('TENANT TENANT-A') = 1, 'tenant line comes first in the session block')
fails += expect(.ShBlock~digest('abc') == 'ba7816bf8f01cfea414140de5dae2223b00361a396177a9cb410ff61f20015ad', 'SHA-256 of abc')

/* 2. facts: moved to unit_slots.rex in v0.3 (the fact guard's slotted registry) */

/* 3. cost model, worked by hand (Haiku 5.5: in 0.10, out 0.50, write5m 0.125, hit 0.01, min 512) */
price = .ShPrices~new~load(pkg || 'prices.src')~row('claude-haiku-5-5')
P = .ShBlock~new('POLICY', .array~of(copies('x', 2400)), .true)     /* 600 tokens */
S = .ShBlock~new('SESSION', .array~of(copies('y', 400)), .true)     /* 100 tokens */
X = .ShBlock~new('STATE', .array~of(copies('z', 800)))               /* 200 tokens */
T = .ShBlock~new('TURN', .array~of(copies('w', 400)))                /* 100 tokens */
fails += expect(P~tokens = 600 & S~tokens = 100 & X~tokens = 200, 'token estimate is characters / 4')
reqs = .array~of(.array~of(P, S, X, T), .array~of(P, S, X, T))
lc = .ShCostModel~ledgerRun(reqs, .array~of(0, 0), price)
/* request 1: write 700 x 0.125 + 300 x 0.10 = 117.5; request 2: read 700 x 0.01 + 300 x 0.10 = 37 -> 154.5 per million */
fails += expect(abs(lc[1] - 0.0001545) < 1e-12, 'ledger run priced by hand: 0.0001545 (got' lc[1]')')
tc = .ShCostModel~transcriptRun(.array~of(600, 1000), .array~of(0, 0), price)
/* request 1: write 600 x 0.125 = 75; request 2: read 600 x 0.01 + write 400 x 0.125 = 56 -> 131 per million */
fails += expect(abs(tc[1] - 0.000131) < 1e-12, 'transcript run priced by hand: 0.000131 (got' tc[1]')')
small = .array~of(.array~of(.ShBlock~new('POLICY', .array~of(copies('x', 400)), .true)))
sc = .ShCostModel~ledgerRun(small, .array~of(0), price)
fails += expect(abs(sc[1] - 0.00001) < 1e-12, 'a prefix under the minimum is not cached: 100 x 0.10 = 0.00001 (got' sc[1]')')

if fails = 0 then say 'PASS unit_context'
else say 'FAIL unit_context:' fails
exit fails > 0

expect: procedure
  use strict arg ok, what
  if ok then return 0
  say 'FAIL' what
  return 1

::requires "SleeperHoldContext.cls"
