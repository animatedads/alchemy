/* Both versions in one program, v0.14 first on the path. Architecture: Tom Dyer. Code: Claude (Opus 5.6), 2026-12-29. */
a = old(); b = .SecurityEffectBuild~RELEASE; if a == "0.14" & b == "0.15" then do; say "PASS test_v015_beside_v014"; exit 0; end; say "FAIL" a b; exit 1
::requires "SecurityEffectV015.cls"
::requires "beside_v014.cls"
