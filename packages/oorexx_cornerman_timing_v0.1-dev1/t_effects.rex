ex = .EffectsWords~examples; now = "2027-01-04T09:00:00Z"
do k over .array~of("customer", "reputation", "legal", "intervention", "security"); if ex[k] == .nil then iterate; c = .Clock~new("effects."k "(the example)"); do i = 1 to .Calls~of(100) + 3; c~start; o = .EffectsDoor~ask(now, k, ex[k]); c~stop(o["status"] = 200, o["body"]~length); end; c~say; end
::requires "Clock.cls"
::requires "RulesCrypto.cls"
::requires "EffectsDoor.cls"
