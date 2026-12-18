# Phonom dev7 — weighted allophone evidence

Architecture: Tom Dyer. Code: ChatGPT. Based on published dev6; working candidate commit 0a186c533a9782cd58a6abfe17b384980b20fb6f. The dev6 README and qualification logs are retained as baseline history. Acceptance requires the dev7 Autobuild receipt.

The existing APIs are unchanged. Both predictors add
`~predictWeightedAllophones(history,slots,keys='',limit=8,phoneMode='PREFIX',keyMode='PREFIX',profile=.nil)`.
Each evidence slot is a Table mapping a case-sensitive admitted allophone to a relative acoustic likelihood in (0,1]. Omit impossible alternatives. Values are likelihood weights, not assumed calibrated classifier posteriors. This initial API assumes independent aligned slots, does not model deletions, insertions, timing or correlated lattice paths.

Max-pool competing aliases per canonical parent, retaining all parent hypotheses. Score each pronunciation by multiplying matching slot weights; choose the best compatible pronunciation for a word. Do not sum duplicate variants or truncate lexical candidates before acoustic/topic scoring. T9 and length constraints remain hard. Core returns BASE_SCORE, ACOUSTIC_FACTOR, SCORE and chosen PHONES. Topic candidates expose ~baseScore, ~acousticFactor, ~topicFactor and ~score separately; topic factor stays neutral until lock. No observation or learning from queries.

Example:
```rexx
t = .table~new
t['Q'] = .8
t['T'] = .2
slots = .array~of(t)
options = p~predictWeightedAllophones('i would',slots,'',5)
```

## Qualification and estate provenance

The Library's amd64 ooRexx 5.3.0 r13196 internal test DEB was extracted and executed in Debian 13. Candidate source and both accent files matched Git blobs. Full US lexicon and n-gram files matched published Git blobs. All standalone checks in the weighted fixture preceding the topic bridge passed locally, using four exact British dictionary entries (engagement, british, bat, pat), empty GB context tables, and the full US model. Original US suite passed 20 functional and 144 indexed/exhaustive comparisons; its longer held-out benchmark was interrupted by the local execution time limit. No claim of full British or Boston qualification is made locally.

Rasen Falcon programme missives and Phonom lane checked; no Phonom sphere found. SPEAR review requested in REQ-00009141. Body Slam and its Rexx/SQL backend are reused via the estate's existing build script in the first Autobuild gate, with declared-dependency and four blast reports. Body Slam architecture Tom Dyer, code Claude; Rexx/SQL Mark Hessling. Full estate checkout and librexxsql.so were unavailable in the local container, so no local estate-wide blast result is claimed. This gate is prospective qualification of the existing candidate, not a claim it ran before the original implementation.

Retain the published dev6 dependency pins (Topic Follower dev3 and Boston Crab v0.40) for the regression contract; migration to later versions and actual SPEAR acoustic calibration are separate qualification work. Foreign Runtime crypto baseline is oorexx_crypto_v0.8.6; this predictor introduces no crypto operations. Package checksums use existing standard tooling, not a new crypto implementation. Speaker likelihoods must be obtained from qualified upstream models, not invented from accent rules. Profile and speaker artefacts remain zone-scoped.
