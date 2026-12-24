/* check_crypto.rex -- the digests of this package come from OpenSSL through
 *  Foreign Runtime, and not from the slow pure ooRexx version. Every program
 *  here that uses them loads RulesCrypto.cls.
 *  Architecture: Tom Dyer. Code: Claude (Opus 5.6), 2026-12-23. */
bad = 0; if .RulesCrypto~state \== .RulesCrypto~provider then do; bad = 1; say "digest by" .RulesCrypto~state; end
call time "R"; do i = 1 to 100; x = .RulesBook~digest(copies("a", 1500) || i); end; ms = time("E") * 10
if ms > 20 then do; bad = 1; say "one digest takes" format(ms, , 2) "ms"; end
do d over .array~of("tests", "bin")
  call SysFileTree d || "/*.rex", "f.", "FO"
  do i = 1 to f.0
    s = .stream~new(f.i); t = s~charIn(1, s~chars); s~close; uses = .false; n = f.i~substr(f.i~lastPos("/") + 1)
    if n == "unit_core.rex" | n == "time_gateway.rex" then iterate   /* these run in Cornerman, which installs its own */
    do c over .array~of("Desk", "Book", "Service", "Gateway", "Impact", "Report", "Make"); if t~pos('::requires "Rules' || c || '.cls"') > 0 then uses = .true; end
    if uses & t~pos('::requires "RulesCrypto.cls"') = 0 then do; bad = 1; say n "does not load RulesCrypto.cls"; end
  end
end
if bad then say "FAIL check_crypto"; else say "PASS check_crypto:" .RulesCrypto~state || "," format(ms, , 2) "ms for 1,500 bytes"
exit bad
::requires "RulesBook.cls"
::requires "RulesCrypto.cls"
