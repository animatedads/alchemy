/* why.rex FOLDER D|H -- for each request that the plugin refused: what it said. Architecture: Tom Dyer. Code: Claude (Opus 5.6), 2026-12-29. */
parse arg folder part .; address system 'cat' folder'/'part'*.requests' with output stem o.
do i = 1 to o.0; parse var o.i st "09"x q; if st = 200 then iterate; a = .EffectsDoor~ask("2026-12-29T15:00:00Z", "customer", q); d = .json~new~fromJson(a["body"]); say st a["body"]~left(420); end
::requires "json.cls"
::requires "RulesCrypto.cls"
::requires "EffectsDoor.cls"
