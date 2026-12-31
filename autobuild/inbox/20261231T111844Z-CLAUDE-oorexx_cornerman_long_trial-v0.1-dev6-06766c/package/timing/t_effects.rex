/* t_effects.rex -- the time of one call of a plugin, at the plugin and without the core. Needs the plugin and RulesCrypto on REXX_PATH.
 *  Architecture: Tom Dyer. Code: Claude (Fable 5.2), 2026-12-31. */
ex = .EffectsWords~examples; now = "2027-01-04T09:00:00Z"
do k over .array~of("customer", "reputation", "legal", "intervention", "security"); if ex[k] == .nil then iterate; c = .Clock~new("effects."k "(the example)"); do i = 1 to 103; c~start; o = .EffectsDoor~ask(now, k, ex[k]); c~stop(o["status"] = 200, o["body"]~length); end; c~say; end
::requires "Clock.cls"
::requires "RulesCrypto.cls"
::requires "EffectsDoor.cls"
