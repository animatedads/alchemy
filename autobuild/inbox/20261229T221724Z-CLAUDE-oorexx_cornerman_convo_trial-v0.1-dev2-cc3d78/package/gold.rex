/* gold.rex -- what the plugin says to the right codes. Architecture: Tom Dyer. Code: Claude (Opus 5.6), 2026-12-29. */
t = .TrialTalks~new("talks/talks.txt"); do id over t~order; a = .EffectsDoor~ask("2026-12-29T15:00:00Z", "customer", t~gold(id)); d = .json~new~fromJson(a["body"]); c = ""; if a["status"] = 200 then do f over d["findings"]; if wordPos(f["code"], c) = 0 then c = c f["code"]; end; say id a["status"]~left(4) d["status"]~string~left(9) t~talk(id)["about"]~left(50) c; if a["status"] \= 200 then say a["body"]; end
::requires "TrialTalks.cls"
::requires "json.cls"
::requires "RulesCrypto.cls"
::requires "EffectsDoor.cls"
