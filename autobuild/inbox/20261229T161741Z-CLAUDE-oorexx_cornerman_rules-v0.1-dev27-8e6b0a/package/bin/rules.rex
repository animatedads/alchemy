/* rules.rex -- the rules service on files, for a person at a shell.
 *  rexx bin/rules.rex languages
 *  rexx bin/rules.rex check endpoint.json [YYYY-MM-DD]
 *  rexx bin/rules.rex select endpoint.json facts.json [YYYY-MM-DD]
 *  rexx bin/rules.rex decide endpoint.json facts.json [YYYY-MM-DD]
 *  rexx bin/rules.rex dmn model.dmn name version
 *  Architecture: Tom Dyer. Code: Claude (Opus 5.6), 2026-12-23. */
parse arg what file more
s = .RulesService~new(.RulesMemoryStore~new, date("S"))
select
  when what == "languages" then r = s~languages
  when what == "check" then r = s~check(text(file), more~strip)
  when what == "select" then r = s~select("", "", text(more~word(1)), more~word(2), text(file))
  when what == "decide" then r = s~decide("", "", text(more~word(1)), more~word(2), text(file))
  when what == "dmn" then do
    r = s~convert(text(file), more~word(1), more~word(2))
    if r~hasIndex("text") then do; say r["text"]; do n over r["notSupported"]; call lineout "stderr", "not carried over:" n["what"] n["name"] || ":" n["why"]; end; exit 0; end
  end
  otherwise do; say "use: languages, check, select, decide or dmn"; exit 2; end
end
say .RulesSay~json(r)
exit r~hasIndex("error")
text: procedure
  parse arg f
  if \.File~new(f)~exists then do; call lineout "stderr", "no such file:" f; exit 2; end
  s = .stream~new(f); s~open("read"); t = s~charIn(1, s~chars); s~close
  return t
::requires "RulesCrypto.cls"
::requires "RulesService.cls"
